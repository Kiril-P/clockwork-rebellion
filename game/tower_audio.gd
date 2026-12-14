class_name TowerAudio
extends Node

const GAINS := {
	"tick": -11.0, "tock": -11.0, "jump": -15.0, "land": -14.0, "step": -20.0,
	"low": -10.0, "high": -11.0, "release": -16.0, "open": -13.0,
	"close": -13.0, "lift": -14.0, "fall": -13.0, "clear": -7.0,
	"spring": -17.0, "keep": -9.0, "rewind": -13.0,
}

var music := AudioStreamPlayer.new()
var voices: Dictionary = {}
var quiet_clock := false


func _ready() -> void:
	music.stream = preload("res://assets/audio/belfry.ogg")
	music.volume_db = -13
	add_child(music)
	for key in GAINS:
		var voice := AudioStreamPlayer.new()
		voice.stream = load("res://assets/audio/%s.wav" % key)
		voice.volume_db = GAINS[key]
		add_child(voice)
		voices[key] = voice


func play(key: String) -> void:
	if not music.playing and key != "clear":
		music.play()
	var voice: AudioStreamPlayer = voices[key]
	var soft := quiet_clock and key in ["tick", "tock", "spring"]
	voice.volume_db = GAINS[key] - (13.0 if soft else 0.0)
	voice.play()


func pause_room(paused: bool) -> void:
	music.volume_db = -25 if paused else -13
	for voice in voices.values():
		voice.stream_paused = paused
