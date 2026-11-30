extends Node
## Saved progress, on the player's device only. On the web, Godot keeps user:// in the browser's own storage
## for the site (IndexedDB), so it stays in that browser and is never sent anywhere. See PRIVACY.md.
##
## What's saved: the best score in each minigame, the best run, runs finished, whether the boss was beaten,
## the minigames unlocked for Practice, and the last hero picked. Change the shape? Bump VERSION and add a
## step to _migrate().

const VERSION := 1
const DEFAULT_PATH := "user://league_save.json"

var path := DEFAULT_PATH
## Tests turn this off so they never touch a real save.
var autosave := true
var data := {}


func _ready() -> void:
	load_save()


static func fresh() -> Dictionary:
	return {"version": VERSION, "best": {}, "best_run": 0, "runs": 0, "boss_beaten": false, "practice": [], "last_hero": ""}


func load_save() -> void:
	data = fresh()
	if not FileAccess.file_exists(path):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) == TYPE_DICTIONARY:
		data.merge(_migrate(parsed), true)


static func _migrate(d: Dictionary) -> Dictionary:
	# version 1 is the first: nothing to change yet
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


func reset() -> void:
	data = fresh()
	save()
