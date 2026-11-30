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


## A hero's or villain's puppet rig (data/rigs.json, made by tools/make_art.py).
func rig(id: String) -> Dictionary:
	var r: Dictionary = rigs.get("heroes", {}).get(id, {})
	return r if not r.is_empty() else rigs.get("villains", {}).get(id, {})


# ------------------------------------------------------------------------------------------------ the Stink Run
## The run in progress (Deo's choices on issue #9): one hero, four of the six minigames at random with no
## repeats, then the Mega Stink Combo boss. Empty when no run is on.
var run := {}
const RUN_LENGTH := 4


func start_run(hero_id: String, rng_seed := -1) -> void:
	var ids: Array = []
	for m in minigames.get("minigames", []):
		if str(m.get("scene", "")) != "" and not m.get("boss", false):
			ids.append(m["id"])
	var rng := RandomNumberGenerator.new()
	if rng_seed >= 0:
		rng.seed = rng_seed
	else:
		rng.randomize()
	for i in range(ids.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = ids[i]
		ids[i] = ids[j]
		ids[j] = t
	run = {"hero": hero_id, "queue": ids.slice(0, RUN_LENGTH), "index": 0, "total": 0, "scores": []}


func in_run() -> bool:
	return not run.is_empty()


## The minigame id the run plays next, or "boss" after the four.
func run_next_id() -> String:
	var q: Array = run.get("queue", [])
	var i := int(run.get("index", 0))
	return str(q[i]) if i < q.size() else "boss"


func run_add(score: int) -> void:
	run["total"] = int(run["total"]) + score
	(run["scores"] as Array).append(score)
	run["index"] = int(run["index"]) + 1


func end_run() -> void:
	run = {}


func minigame(id: String) -> Dictionary:
	for m in minigames.get("minigames", []):
		if m["id"] == id:
			return m
	return {}


## True when this hero gets the home-turf bonus in this minigame.
func home_turf(minigame_id: String, hero_id: String) -> bool:
	return (minigame(minigame_id).get("heroes", []) as Array).has(hero_id)
