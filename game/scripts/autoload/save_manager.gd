extends Node
## Saved progress, on the player's device only. On the web, Godot keeps user:// in the browser's own storage
## for the site (IndexedDB), so it stays in that browser and is never sent anywhere. See PRIVACY.md.
##
## What's saved: the best score in each minigame, the best run, runs finished, whether the boss was beaten,
## the minigames played, the last hero picked, the sound level and the language (settings, not progress:
## clearing the saves keeps them). Change the shape? Bump VERSION and add a step to _migrate().

const VERSION := 3
## The sound levels the game offers (Off, Quiet, Loud); a save holds one of them.
const SOUND_LEVELS := [0.0, 0.4, 1.0]
const DEFAULT_PATH := "user://league_save.json"

var path := DEFAULT_PATH
## Tests turn this off so they never touch a real save.
var autosave := true
var data := {}


func _ready() -> void:
	load_save()


static func fresh() -> Dictionary:
	return {"version": VERSION, "best": {}, "best_run": 0, "runs": 0, "boss_beaten": false, "practice": [], "last_hero": "", "sound": 1.0, "lang": ""}


func load_save() -> void:
	data = fresh()
	if not FileAccess.file_exists(path):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) == TYPE_DICTIONARY:
		data.merge(_migrate(parsed), true)


static func _migrate(d: Dictionary) -> Dictionary:
	var from := int(d.get("version", 1))
	if from < 2:
		# version 2 adds the sound setting
		d["sound"] = 1.0
	if from < 3:
		# version 3 adds the language ("" = not picked yet: follow the website page or the device)
		d["lang"] = ""
	d["version"] = VERSION
	return d


func save() -> void:
	if not autosave:
		return
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "  "))


func best(minigame_id: String) -> int:
	return int(data["best"].get(minigame_id, 0))


## Records a finished minigame; returns true for a new best score.
func record(minigame_id: String, score: int) -> bool:
	var is_best := score > best(minigame_id)
	if is_best:
		data["best"][minigame_id] = score
	if not (data["practice"] as Array).has(minigame_id):
		(data["practice"] as Array).append(minigame_id)
	save()
	return is_best


## Records a finished Stink Run; returns true for a new best run.
func record_run(total: int, boss_beaten: bool) -> bool:
	data["runs"] = int(data["runs"]) + 1
	var is_best := total > int(data["best_run"])
	if is_best:
		data["best_run"] = total
	if boss_beaten:
		data["boss_beaten"] = true
	save()
	return is_best


func set_last_hero(id: String) -> void:
	if data["last_hero"] != id:
		data["last_hero"] = id
		save()


func sound() -> float:
	return clampf(float(data.get("sound", 1.0)), 0.0, 1.0)


func set_sound(level: float) -> void:
	data["sound"] = clampf(level, 0.0, 1.0)
	save()


func lang() -> String:
	return str(data.get("lang", ""))


func set_lang(code: String) -> void:
	if data.get("lang", "") != code:
		data["lang"] = code
		save()


## "Clear my saves": every score, run and the last hero go; the settings (sound, language) stay.
func clear_progress() -> void:
	var keep_sound := sound()
	var keep_lang := lang()
	data = fresh()
	data["sound"] = keep_sound
	data["lang"] = keep_lang
	save()


func reset() -> void:
	data = fresh()
	save()
