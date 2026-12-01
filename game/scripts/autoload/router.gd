extends Node
## Changes screens, and picks the first screen. Adapted from Deovandski/gassy-donkey's router.gd.
##
## Developer options (after `--` on the command line, see docs/BUILDING.md):
##   --scene=<name>          open this screen first (a key of SCENES)
##   --screenshot=<file.png> save a picture of the screen after --frames=<n> frames (default 90), then quit
##   --param=<key>:<value>   pass a setting to the first screen (for example hero:bafo)
##   --param=open:<name>     open a pop-up for a screenshot: settings (main menu), help (Practice), pause (minigame)

const SCENES := {
	"main_menu": "res://scenes/main_menu.tscn",
	"character_select": "res://scenes/character_select.tscn",
	"minigames": "res://scenes/minigames.tscn",
	"minigame_soda": "res://scenes/minigames/soda.tscn",
	"minigame_freeze": "res://scenes/minigames/freeze.tscn",
	"minigame_flick": "res://scenes/minigames/flick.tscn",
	"minigame_room": "res://scenes/minigames/room.tscn",
	"minigame_laser": "res://scenes/minigames/laser.tscn",
	"minigame_snack": "res://scenes/minigames/snack.tscn",
	"minigame_boss": "res://scenes/minigames/boss.tscn",
	"run_next": "res://scenes/run_next.tscn",
	"story": "res://scenes/story.tscn",
	"tests": "res://tests/run_tests.tscn",  # developer only: not in exports
}

## Settings for the screen being opened.
var params := {}
var dev := {}
var _frames_left := -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg in OS.get_cmdline_user_args():
		var parts := arg.trim_prefix("--").split("=", true, 1)
		if parts.size() == 2:
			if parts[0] == "param":
				var kv := parts[1].split(":", true, 1)
				params[kv[0]] = kv[1] if kv.size() > 1 else ""
			else:
				dev[parts[0]] = parts[1]
	if dev.has("screenshot"):
		_frames_left = int(dev.get("frames", "90"))
	if dev.has("mute"):
		Audio.muted = true


## The screen to open first: from the command line, or the main menu.
func first_scene() -> String:
	return dev.get("scene", "main_menu")


func go(scene: String, new_params := {}) -> void:
	if not SCENES.has(scene):
		push_error("Router: no screen called %s" % scene)
		return
	params = new_params
	get_tree().paused = false
	get_tree().change_scene_to_file.call_deferred(SCENES[scene])


func _process(_delta: float) -> void:
	if _frames_left < 0:
		return
	_frames_left -= 1
	if _frames_left == 0:
		var path: String = dev["screenshot"]
		var img := get_viewport().get_texture().get_image()
		img.save_png(path)
		print("screenshot: ", path, " ", img.get_size())
		get_tree().quit()
