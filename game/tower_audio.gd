class_name TowerAudio
extends Node

const GAINS := {
	"tick": -11.0,
	"tock": -11.0,
	"jump": -15.0,
	"land": -14.0,
	"step": -20.0,
	"low": -15.0,
	"high": -15.0,
	"toll": -7.0,
	"answer": -7.0,
	"handoff": -6.0,
	"release": -16.0,
	"open": -13.0,
	"close": -13.0,
	"lift": -14.0,
	"fall": -13.0,
	"clear": -7.0,
	"spring": -17.0,
	"keep": -9.0,
	"rewind": -13.0,
}

var music := AudioStreamPlayer.new()
var sample := AudioStreamPlayer.new()
var hall_clock := AudioStreamPlayer.new()
var sample_timer := Timer.new()
var voices: Dictionary = {}
var settings: Keepsake
var winding := 0
var silent := false


func _ready() -> void:
	music.stream = preload("res://assets/audio/belfry.ogg")
	add_child(music)
	add_child(sample)
	add_child(hall_clock)
	add_child(sample_timer)
	sample_timer.one_shot = true
	sample_timer.timeout.connect(sample.stop)
	for key in GAINS:
		var voice := AudioStreamPlayer.new()
		voice.stream = load("res://assets/audio/%s.wav" % key)
		voice.volume_db = GAINS[key]
		# Keep retries short enough to hear the next takeoff.
		if key == "rewind":
			voice.pitch_scale = 2.0
		elif key == "fall":
			voice.pitch_scale = 1.5
		add_child(voice)
		voices[key] = voice
	# These quieter mechanical strokes have their own channels. A step
	# or a spring in the puzzle should never cut off the pendulum.
	for key in ["ratchet", "gear", "weight"]:
		var voice := AudioStreamPlayer.new()
		var source := {"ratchet": "tick", "gear": "step", "weight": "spring"}
		voice.stream = voices[source[key]].stream
		voice.pitch_scale = {"ratchet": 0.62, "gear": 0.7, "weight": 0.5}[key]
		add_child(voice)
		voices[key] = voice


func wind(rooms: int) -> void:
	winding = rooms
	silent = false
	refresh()


func refresh() -> void:
	music.volume_db = -13.0 + _gain(settings.music)
	var tick_db := _gain(settings.ticking) - (13.0 if settings.quiet else 0.0)
	for key in GAINS:
		var clock: bool = key in ["tick", "tock", "spring"]
		voices[key].volume_db = GAINS[key] + (tick_db if clock else _gain(settings.effects))
	voices.ratchet.volume_db = -28.0 + tick_db + minf(winding, 12) * 0.5
	voices.gear.volume_db = -27.0 + tick_db + minf(winding, 18) * 0.4
	voices.weight.volume_db = -30.0 + tick_db + winding * 0.25


static func _gain(level: int) -> float:
	return linear_to_db(level * 0.1) if level > 0 else -80.0


func pulse(frame: int) -> void:
	var beat := frame / ClockRun.BEAT
	var step := frame % ClockRun.BEAT
	if step == 0:
		play("tick" if beat % 2 == 0 else "tock")
	if winding >= 1 and step == ClockRun.BEAT / 2 and beat % 2 == 0:
		play("ratchet")
	if winding >= 6 and step == 32 and beat % 2 == 1:
		play("gear")
	if winding >= 12 and step == 7 and beat % (4 if winding >= 18 else 8) == 3:
		play("weight")


func play(key: String) -> void:
	if key in ["rewind", "fall"]:
		silent = false
	if not silent:
		voices[key].play()


func hall_tick(frame: int) -> void:
	if silent or frame % ClockRun.BEAT != 0:
		return
	var source: AudioStreamPlayer = voices.tick if frame / ClockRun.BEAT % 2 == 0 else voices.tock
	hall_clock.stream = source.stream
	hall_clock.volume_db = source.volume_db
	hall_clock.play()


func preview(key: String) -> void:
	if silent:
		return
	var source: AudioStreamPlayer = music if key == "music" else voices[key]
	sample.volume_db = source.volume_db
	if sample.stream != source.stream or not sample.playing:
		sample.stream = source.stream
		sample.play()
	sample_timer.start(2.0)


func stop_preview() -> void:
	hall_clock.stop()
	sample.stop()
	sample_timer.stop()


func pause_room(paused: bool) -> void:
	music.stream_paused = paused
	for voice in voices.values():
		voice.stream_paused = paused


func stop_all() -> void:
	silent = true
	stop_preview()
	music.stop()
	for voice in voices.values():
		voice.stop()
