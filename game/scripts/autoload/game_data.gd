extends Node
## Reads the game's data files once (game/data/*.json). Data, not code: heroes, their rigs, the League's world
## (team, hideout, villains, backup heroes) and the credits.

var heroes: Array = []
var team: Dictionary = {}
var rigs: Dictionary = {}
var lore: Dictionary = {}
var minigames: Dictionary = {}
var credits: Dictionary = {}
## The hero picked on the character select screen (an id from heroes.json).
var chosen := ""


func _ready() -> void:
	team = load_json("res://data/heroes.json")
	heroes = team.get("heroes", [])
	rigs = load_json("res://data/rigs.json")
	lore = load_json("res://data/lore.json")
	minigames = load_json("res://data/minigames.json")
	credits = load_json("res://data/credits.json")


static func load_json(path: String) -> Dictionary:
	var text := FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("GameData: can't read %s" % path)
		return {}
	return parsed


func hero(id: String) -> Dictionary:
	for h in heroes:
		if h["id"] == id:
			return h
	return {}


func hero_index(id: String) -> int:
	for i in heroes.size():
		if heroes[i]["id"] == id:
			return i
	return -1


func rig(id: String) -> Dictionary:
	return rigs.get("heroes", {}).get(id, {})


func minigame(id: String) -> Dictionary:
	for m in minigames.get("minigames", []):
		if m["id"] == id:
			return m
	return {}


## True when this hero gets the home-turf bonus in this minigame.
func home_turf(minigame_id: String, hero_id: String) -> bool:
	return (minigame(minigame_id).get("heroes", []) as Array).has(hero_id)
