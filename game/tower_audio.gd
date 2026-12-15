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
var voices: Dictionary = {}
var settings: Keepsake


func _ready() -> void:
	music.stream = preload("res://assets/audio/belfry.ogg")
	music.volume_db = -13
	add_child(music)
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


func play(key: String) -> void:
	var voice: AudioStreamPlayer = voices[key]
	var soft := settings.quiet and key in ["tick", "tock", "spring"]
	voice.volume_db = GAINS[key] - (13.0 if soft else 0.0)
	voice.play()


func pause_room(paused: bool) -> void:
	music.stream_paused = paused
	for voice in voices.values():
		voice.stream_paused = paused


func stop_all() -> void:
	music.stop()
	for voice in voices.values():
		voice.stop()
