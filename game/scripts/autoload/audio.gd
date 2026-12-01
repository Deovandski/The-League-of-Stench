extends Node
## Plays sound effects: game/audio/sfx/<name>.wav (made by tools/make_audio.py). On the web, browsers only
## allow sound after the first tap or key press, which every screen here starts with anyway. The player's
## sound level (Off, Quiet, Loud: SaveManager) sets the master volume.

const SFX_DIR := "res://audio/sfx/"
const VOICES := 8

var muted := false
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _cache := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	set_level(SaveManager.sound())


## Sets the master volume: 0 is off, 1 is full.
func set_level(level: float) -> void:
	AudioServer.set_bus_mute(0, level <= 0.0)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(level, 0.001)))


func play(sfx_name: String, pitch := 1.0, volume_db := 0.0) -> void:
	if muted:
		return
	var path := SFX_DIR + sfx_name + ".wav"
	if not _cache.has(path):
		_cache[path] = load(path) if ResourceLoader.exists(path) else null
	var stream: AudioStream = _cache[path]
	if stream == null:
		return
	var p := _players[_next]
	_next = (_next + 1) % VOICES
	p.stream = stream
	p.pitch_scale = pitch
	p.volume_db = volume_db
	p.play()
