#!/usr/bin/env python3
"""godot-kit CLI. Run from the game's project root (the folder with project.godot); settings in kit.json.

  kit test [--smoke|--full] [--shards N]   headless tests, hard-capped, sharded over `heavy` slots
  kit import                                fill .godot/ (copied from another worktree when there is one)
  kit play [game args...]                   windowed playtest, recorded to <playtests>/<game>/<timestamp>/
  kit replay <run.kitlog> --verify          headless re-run; exit 0 only if every checksum matches
  kit replay <run.kitlog>                   render the run to replay.avi/.mp4 with the movie writer (opens a window)
  kit monkey <ticks> [game args]            headless recording driven by seeded random key presses
  kit report <run.kitlog>                   deaths, stalls, markers and rating as plain text
  kit capture <shot>...                     web export + Playwright ?shot=<name> -> a shotsheet

Env: GODOT (the real Godot binary), TEST_ONLY=a,b, KIT_IDLE (s without output, default 900),
KIT_TIMEOUT (s per shard, default 3600), KIT_PLAYTESTS (where playtest logs go).
"""
import json
import os
import shutil
import signal
import subprocess
import sys
import threading
import time
from pathlib import Path

for s in (sys.stdout, sys.stderr):
    try:
        s.reconfigure(encoding="utf-8", errors="replace")  # Godot prints arrows; cp1252 crashed on them
    except Exception:
        pass

WIN = os.name == "nt"
ROOT = Path.cwd()
KIT = ROOT / ".kit"
CFG = {"game": ROOT.name, "test_scene": "res://tests/run_tests.tscn", "play_scene": "", "play_args": [],
       "timings": "tests/kit_timings.json", "smoke_budget": 40, "web_preset": "Web"}
if (ROOT / "kit.json").exists():
    CFG.update(json.loads((ROOT / "kit.json").read_text(encoding="utf-8")))


def die(msg, code=2):
    print("kit: " + msg)
    sys.exit(code)


def godot():
    g = os.environ.get("GODOT") or CFG.get("godot") or shutil.which("godot")
    for cand in ([g] if g else []) + ["/Applications/Godot.app/Contents/MacOS/Godot"]:
        if cand and Path(cand).exists():
            c = Path(cand)
            if c.name.endswith("_console.exe"):
                # the _console launcher starts the real exe as a child: a cap on it would leave Godot running
                real = c.with_name(c.name.replace("_console.exe", ".exe"))
                if not real.exists():
                    die(f"{c} is the _console launcher and {real.name} isn't next to it")
                c = real
            return str(c)
    die("can't find Godot: set GODOT")


def heavy_prefix():
    """Run inside a machine-wide heavy slot when the machine has them (AsusRog: heavy.py; Mac: none)."""
    if os.environ.get("KIT_IN_SLOT"):
        return []
    for d in os.environ.get("PATH", "").split(os.pathsep):
        p = Path(d) / "heavy.py"
        if p.exists():
            return [sys.executable, str(p)]
        p = Path(d) / "heavy"
        if p.exists() and not WIN:
            return [str(p)]
    return []


def kill_tree(proc):
    """Kill Godot itself (and anything it started), not just a wrapper."""
    if proc.poll() is not None:
        return
    if WIN:
        subprocess.call(["taskkill", "/F", "/T", "/PID", str(proc.pid)], stdout=subprocess.DEVNULL,
                        stderr=subprocess.DEVNULL)
    else:
        try:
            os.killpg(proc.pid, signal.SIGKILL)
        except OSError:
            proc.kill()
    proc.wait(10)


def run_capped(cmd, log_path, total, idle, env=None):
    """Run cmd with output to log_path; kill the whole tree after `total` s, or `idle` s with no output.
    Returns (exit code, why) where why is "" / "idle" / "total"."""
    kw = {"creationflags": subprocess.CREATE_NEW_PROCESS_GROUP} if WIN else {"start_new_session": True}
    with open(log_path, "w", encoding="utf-8", errors="replace") as out:
        proc = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL,
                                env=env, **kw)
        last = [time.time()]

        def pump():
            for raw in proc.stdout:
                last[0] = time.time()
                out.write(raw.decode("utf-8", "replace"))
                out.flush()
        t = threading.Thread(target=pump, daemon=True)
        t.start()
        start = time.time()
        why = ""
        while proc.poll() is None:
            time.sleep(0.5)
            if time.time() - start > total:
                why = "total"
            elif idle and time.time() - last[0] > idle:
                why = "idle"
            if why:
                kill_tree(proc)
                out.write(f"\nkit: stopped Godot ({'no output for %d s' % idle if why == 'idle' else 'the %d s cap ran out' % total})\n")
                break
        t.join(5)
        return (142 if why else proc.returncode), why


# ------------------------------------------------------------------ import cache

def ensure_import(force=False):
    cache = ROOT / ".godot"
    marker = cache / "global_script_class_cache.cfg"
    copied = False
    if not (cache / "imported").exists():
        src = None
        try:
            out = subprocess.run(["git", "worktree", "list", "--porcelain"], capture_output=True, text=True).stdout
            for line in out.splitlines():
                if line.startswith("worktree "):
                    p = Path(line[9:].strip())
                    rel = ROOT.relative_to(git_top()) if git_top() else Path(".")
                    cand = p / rel / ".godot"
                    if cand.resolve() != cache.resolve() and (cand / "imported").exists():
                        src = cand
                        break
        except Exception:
            pass
        if src:
            print(f"kit: copying the import cache from {src}")
            shutil.copytree(src, cache, dirs_exist_ok=True, ignore=shutil.ignore_patterns("editor", "*.tmp"))
            copied = True
    stale = not marker.exists() or any(
        p.stat().st_mtime > marker.stat().st_mtime for p in ROOT.rglob("*.gd") if ".godot" not in p.parts)
    if force or copied or stale or not (cache / "imported").exists():
        KIT.mkdir(exist_ok=True)
        t = time.time()
        code, why = run_capped(heavy_prefix() + [godot(), "--headless", "--import", "--path", str(ROOT)],
                               KIT / "import.log", 1200, 600)
        print(f"kit: import {'ok' if code == 0 else 'FAILED (%s)' % (why or code)} in {time.time() - t:.0f} s")
        marker.touch()
        return code == 0
    return True


def git_top():
    try:
        return Path(subprocess.run(["git", "rev-parse", "--show-toplevel"], capture_output=True, text=True,
                                   check=True).stdout.strip())
    except Exception:
        return None


def build_id():
    try:
        h = subprocess.run(["git", "rev-parse", "--short", "HEAD"], capture_output=True, text=True).stdout.strip()
        dirty = subprocess.run(["git", "status", "--porcelain", "--untracked-files=no"], capture_output=True,
                               text=True).stdout.strip()
        return h + ("-dirty" if dirty else "")
    except Exception:
        return "nogit"


# ------------------------------------------------------------------ tests

def read_report(path):
    out = []
    if path.exists():
        for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
            try:
                out.append(json.loads(line))
            except ValueError:
                pass
    return out


def list_tests():
    rep = KIT / "list.jsonl"
    env = dict(os.environ, KIT_LIST="1", KIT_REPORT=str(rep))
    env.pop("TEST_ONLY", None)
    code, why = run_capped([godot(), "--headless", "--fixed-fps", "60", "--path", str(ROOT), CFG["test_scene"]],
                           KIT / "list.log", 300, 120, env)
    for d in read_report(rep):
        if "list" in d:
            return d["list"]
    print((KIT / "list.log").read_text(encoding="utf-8", errors="replace")[-1500:])
    die("the test runner didn't list its tests (parse error? log above)", 1)


def load_timings():
    p = ROOT / CFG["timings"]
    return json.loads(p.read_text(encoding="utf-8")) if p.exists() else {}


def cmd_test(args):
    tier = "smoke" if "--smoke" in args else "full"
    shards = int(args[args.index("--shards") + 1]) if "--shards" in args else (1 if tier == "smoke" else 4)
    total = int(os.environ.get("KIT_TIMEOUT", "3600"))
    idle = int(os.environ.get("KIT_IDLE", "900"))
    KIT.mkdir(exist_ok=True)
    last = KIT / "last"
    shutil.rmtree(last, ignore_errors=True)
    last.mkdir()
    if not ensure_import():
        die("import failed, see .kit/import.log", 1)
    t0 = time.time()
    names = list_tests()
    only = [p for p in os.environ.get("TEST_ONLY", "").split(",") if p]
    if only:
        names = [n for n in names if any(p in n for p in only)]
    timings = load_timings()
    if tier == "smoke":
        names = sorted(names, key=lambda n: (timings.get(n, 999), n))
        pick, used = [], 0.0
        for n in names:
            if n in timings and used + timings[n] <= CFG["smoke_budget"]:
                pick.append(n)
                used += timings[n]
        names = pick or names[:20]
    # longest-first onto the least-loaded shard (unknown tests count as 5 s)
    shards = max(1, min(shards, len(names)))
    buckets = [[0.0, []] for _ in range(shards)]
    for n in sorted(names, key=lambda n: -timings.get(n, 5.0)):
        b = min(buckets, key=lambda b: b[0])
        b[0] += timings.get(n, 5.0)
        b[1].append(n)
    threads, results = [], [None] * shards
    for i, (_, jobs) in enumerate(buckets):
        (last / f"jobs-{i}.txt").write_text("\n".join(jobs), encoding="utf-8")
        env = dict(os.environ, KIT_JOBS=str(last / f"jobs-{i}.txt"), KIT_REPORT=str(last / f"shard-{i}.jsonl"))
        env.pop("TEST_ONLY", None)
        # each shard gets its own fresh user:// (parallel shards writing one settings.json broke each other's
        # tests); Godot reads APPDATA on Windows, XDG_DATA_HOME on Linux
        ud = last / f"user-{i}"
        ud.mkdir()
        env["APPDATA" if WIN else "XDG_DATA_HOME"] = str(ud)
        cmd = heavy_prefix() + [sys.executable, __file__, "_shard", str(total), str(idle), str(last / f"shard-{i}.log"),
                                godot(), "--headless", "--fixed-fps", "60", "--path", str(ROOT), CFG["test_scene"]]

        def go(i=i, cmd=cmd, env=env):
            results[i] = subprocess.call(cmd, env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        th = threading.Thread(target=go)
        th.start()
        threads.append(th)
    for th in threads:
        th.join()
    wall = time.time() - t0
    return summarize(tier, shards, buckets, wall, timings)


def summarize(tier, shards, buckets, wall, timings):
    last = KIT / "last"
    passed, failed, hung, lines, done = 0, [], [], [], {}
    for i in range(shards):
        rep = read_report(last / f"shard-{i}.jsonl")
        started = None
        ended = False
        for d in rep:
            if "start" in d:
                started = d["start"]
            if "test" in d:
                started = None
                done[d["test"]] = d
                if d["ok"]:
                    passed += 1
                else:
                    failed.append(d)
            if "end" in d:
                ended = True
        log = (last / f"shard-{i}.log")
        tail = log.read_text(encoding="utf-8", errors="replace")[-600:] if log.exists() else ""
        if not ended:
            hung.append(f"shard {i}: " + (f"stopped in {started}" if started else "never finished") +
                        (" (" + tail.strip().splitlines()[-1][:120] + ")" if tail.strip() else ""))
        missing = [n for n in buckets[i][1] if n not in done]
        if missing and ended:
            hung.append(f"shard {i}: {len(missing)} tests never ran, e.g. {missing[0]}")
    for n, d in done.items():
        timings[n] = d["secs"]
    if tier == "full" and not os.environ.get("TEST_ONLY"):
        p = ROOT / CFG["timings"]
        p.write_text(json.dumps(dict(sorted(timings.items())), indent=0) + "\n", encoding="utf-8", newline="\n")
    test_time = sum(d["secs"] for d in done.values())
    report = {"tier": tier, "shards": shards, "wall_s": round(wall, 1), "test_s": round(test_time, 1),
              "passed": passed, "failed": [{"test": d["test"], "fail": d["fail"]} for d in failed], "hung": hung,
              "build": build_id(), "at": time.strftime("%Y-%m-%d %H:%M:%S")}
    (last / "report.json").write_text(json.dumps(report, indent=1), encoding="utf-8")
    ok = not failed and not hung and passed > 0
    lines.append(f"kit test {tier}: {'PASS' if ok else 'FAIL'}  {passed} passed, {len(failed)} failed, "
                 f"{len(hung)} hung  ({shards} shards, {wall / 60:.1f} min wall, {test_time / 60:.1f} min of tests)")
    for d in failed[:4]:
        lines.append(f"  FAIL {d['test']}: {(d['fail'] or ['?'])[0][:150]}")
    for h in hung[:2]:
        lines.append(f"  HUNG {h}")
    slow = sorted(done.values(), key=lambda d: -d["secs"])[:3]
    lines.append("  slowest: " + ", ".join(f"{d['test']} {d['secs']:.0f}s" for d in slow))
    lines.append(f"  report: {last / 'report.json'}  logs: {last}/shard-*.log")
    print("\n".join(lines[:10]))
    return 0 if ok else 1


def cmd_shard(args):
    total, idle, log = int(args[0]), int(args[1]), Path(args[2])
    code, why = run_capped(args[3:], log, total, idle)
    return code


# ------------------------------------------------------------------ playtests

def playtests_root():
    if os.environ.get("KIT_PLAYTESTS"):
        return Path(os.environ["KIT_PLAYTESTS"])
    return Path("D:/t3-playtests") if WIN and Path("D:/").exists() else Path.home() / "t3-playtests"


def ask(prompt, choices):
    """One console question; returns the picked word, or "" on Enter / no console."""
    while True:
        try:
            a = input(prompt).strip()
        except EOFError:
            return ""
        if a == "" or a in choices:
            return choices.get(a, "")


def cmd_play(args):
    """Kiril's playtest: things to try and the rating live in this console window (zero art), the game is plain."""
    d = playtests_root() / CFG["game"] / time.strftime("%Y%m%d-%H%M%S")
    d.mkdir(parents=True, exist_ok=True)
    try_file = ROOT / CFG.get("try_file", "playtest/try.txt")
    print("=" * 60 + f"\n PLAYTEST  {CFG['game']}  build {build_id()}\n" + "=" * 60)
    if try_file.exists():
        shutil.copy(try_file, d / "try.txt")
        print(" Things to try:")
        for i, line in enumerate(l for l in try_file.read_text(encoding="utf-8").splitlines() if l.strip()):
            print(f"   {i + 1}. {line.strip()}")
    print(" Keys: F9 drops a marker  F1 feel panel  F2 hitboxes  F11 fullscreen\n Close the game when done.\n")
    ensure_import()
    play_args = list(CFG.get("play_args", [])) + args
    cmd = [godot(), "--path", str(ROOT)] + ([CFG["play_scene"]] if CFG.get("play_scene") else []) + \
          ["--", f"--kit-record={d.as_posix()}", f"--kit-build={build_id()}"] + play_args
    subprocess.call(cmd)
    log = d / "run.kitlog"
    if not log.exists():
        print(f"kit: no recording was written (see {d})")
        return 1
    print("\n Quick rating (Enter skips any):")
    rating = {"fun": ask("   Fun?        1 meh  2 ok  3 fun   > ", {"1": "meh", "2": "ok", "3": "fun"}),
              "difficulty": ask("   Difficulty? 1 easy 2 right 3 hard > ", {"1": "easy", "2": "right", "3": "hard"})}
    try:
        rating["note"] = input("   One line (optional)              > ").strip()
    except EOFError:
        rating["note"] = ""
    with open(log, "a", encoding="utf-8") as f:
        f.write(json.dumps({"t": -1, "rating": rating}) + "\n")
    txt = report_text(log)
    (d / "report.txt").write_text(txt, encoding="utf-8")
    print("\n" + txt + f"\n saved in {d}")
    return 0


def cmd_replay(args):
    if not args:
        die("usage: kit replay <run.kitlog> [--verify]")
    log = Path(args[0]).resolve()
    head = next((d for d in read_report(log) if "kit" in d), None)
    if head is None:
        die(f"{log} has no kit header")
    if head.get("build", "").split("-")[0] != build_id().split("-")[0]:
        print(f"kit: note: recorded on build {head.get('build')}, this checkout is {build_id()}")
    ensure_import()
    base = [godot(), "--path", str(ROOT), "--fixed-fps", "60"]
    scene = [CFG["play_scene"]] if CFG.get("play_scene") else []
    user = ["--", f"--kit-replay={log.as_posix()}", "--kit-verify"] + head.get("args", [])
    if "--verify" in args:
        out = log.parent / "verify.log"
        code, why = run_capped(heavy_prefix() + [base[0], "--headless"] + base[1:] + scene + user, out,
                               int(os.environ.get("KIT_TIMEOUT", "3600")), 300)
        res = [l for l in out.read_text(encoding="utf-8", errors="replace").splitlines() if l.startswith("KIT ")]
        print("\n".join(res[-3:]) or f"kit: replay never reported (see {out})")
        return code
    avi = log.parent / "replay.avi"
    print("kit: rendering with the movie writer (this opens a window until the run ends)")
    code, why = run_capped(heavy_prefix() + base + ["--write-movie", str(avi)] + scene + user,
                           log.parent / "movie.log", int(os.environ.get("KIT_TIMEOUT", "7200")), 600)
    if shutil.which("ffmpeg") and avi.exists():
        subprocess.call(["ffmpeg", "-y", "-loglevel", "error", "-i", str(avi), "-c:v", "libx264", "-pix_fmt",
                         "yuv420p", "-crf", "23", str(avi.with_suffix(".mp4"))])
        print(f"kit: {avi.with_suffix('.mp4')}")
    else:
        print(f"kit: {avi} (no ffmpeg on PATH for the mp4)")
    return code


def cmd_monkey(args):
    """kit monkey <ticks> [game args]: a headless recording driven by seeded random key presses (no window)."""
    ticks = int(args[0]) if args else 1800
    d = playtests_root() / CFG["game"] / (time.strftime("%Y%m%d-%H%M%S") + "-monkey")
    d.mkdir(parents=True, exist_ok=True)
    ensure_import()
    acts = ",".join(CFG.get("monkey_actions", ["ui_left", "ui_right", "ui_accept"]))
    scene = [CFG["play_scene"]] if CFG.get("play_scene") else []
    cmd = heavy_prefix() + [godot(), "--headless", "--fixed-fps", "60", "--path", str(ROOT)] + scene + \
        ["--", f"--kit-record={d.as_posix()}", f"--kit-build={build_id()}", f"--kit-monkey={ticks}",
         f"--kit-monkey-actions={acts}"] + list(CFG.get("play_args", [])) + args[1:]
    code, why = run_capped(cmd, d / "record.log", int(os.environ.get("KIT_TIMEOUT", "1800")), 300)
    print(f"kit: monkey run {'ok' if code == 0 else 'stopped: %s' % (why or code)} -> {d / 'run.kitlog'}")
    return code


def fmt_t(t):
    s = int(t) // 60
    return f"{s // 60}:{s % 60:02d}"


def report_text(log):
    rows = read_report(Path(log))
    head = next((d for d in rows if "kit" in d), {})
    end = max((d.get("t", 0) for d in rows if "rating" not in d), default=0)
    out = [f"run {log}", f"game {head.get('game')} build {head.get('build')} sim {head.get('sim_version')} "
           f"seed {head.get('seed')} args {head.get('args')}", f"length {fmt_t(end)} ({end} ticks)"]
    marks = [d for d in rows if "mark" in d]
    out.append(f"markers ({len(marks)}):")
    out += [f"  {fmt_t(d['t'])}  {d['mark'] or '(no note)'}" for d in marks]
    evs = [d for d in rows if "ev" in d]
    kinds = {}
    for d in evs:
        kinds.setdefault(d["ev"], []).append(d)
    out.append("events: " + (", ".join(f"{k} x{len(v)}" for k, v in kinds.items()) or "none"))
    for k, v in kinds.items():
        for d in v[:15]:
            extra = " ".join(f"{a}={b}" for a, b in d.items() if a not in ("t", "ev"))
            out.append(f"  {fmt_t(d['t'])}  {k} {extra}")
    inputs = [d["t"] for d in rows if d.get("e") in ("k", "mb", "jb") or (d.get("e") == "jm" and abs(d.get("v", 0)) > 0.5)]
    stalls, prev = [], 0
    for t in inputs + [end]:
        if t - prev >= 15 * 60:
            stalls.append((prev, t))
        prev = t
    out.append(f"stalls (15 s+ with no presses): {len(stalls)}")
    out += [f"  {fmt_t(a)} - {fmt_t(b)} ({(b - a) // 60} s)" for a, b in stalls[:10]]
    rating = [d for d in rows if "rating" in d]
    out.append("rating: " + (json.dumps(rating[-1]["rating"]) if rating else "none"))
    return "\n".join(out) + "\n"


def cmd_report(args):
    if not args:
        die("usage: kit report <run.kitlog>")
    print(report_text(args[0]))
    return 0


def cmd_capture(args):
    here = Path(__file__).parent
    return subprocess.call([sys.executable, str(here / "capture.py")] + args)


def main():
    if len(sys.argv) < 2 or sys.argv[1] in ("-h", "--help"):
        print(__doc__)
        return 0
    cmd, args = sys.argv[1], sys.argv[2:]
    table = {"test": cmd_test, "_shard": cmd_shard, "play": cmd_play, "replay": cmd_replay, "report": cmd_report,
             "capture": cmd_capture, "monkey": cmd_monkey, "import": lambda a: 0 if ensure_import(force=True) else 1}
    if cmd not in table:
        die(f"unknown command {cmd}\n{__doc__}")
    return table[cmd](args)


if __name__ == "__main__":
    sys.exit(main())
