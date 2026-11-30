extends TestSuite
## Minigame data, the home-turf bonus and saved progress.


func test_six_minigames_and_her_four() -> void:
	var ids := []
	for m in GameData.minigames.get("minigames", []):
		ids.append(m["id"])
		for k in ["name", "heroes", "goal", "seconds"]:
			check(m.has(k), "%s has %s" % [m.get("id", "?"), k])
		for h in m.get("heroes", []):
			check(not GameData.hero(str(h)).is_empty(), "%s home-turf hero %s exists" % [m["id"], h])
		var scene := str(m.get("scene", ""))
		if scene != "":
			check(Router.SCENES.has(scene), "%s scene %s is a screen" % [m["id"], scene])
	check_eq(ids.size(), 7, "six minigames and the boss")
	check(ids.has("boss"), "the boss fight is listed")
	for id in ["soda", "freeze", "flick", "room"]:
		check(ids.has(id), "her minigame %s is there" % id)
	var heroes_with_one := {}
	for m in GameData.minigames.get("minigames", []):
		for h in m["heroes"]:
			heroes_with_one[h] = true
		check(str(m.get("scene", "")) != "", "%s is built" % m["id"])
	for h in GameData.heroes:
		check(heroes_with_one.has(h["id"]), "%s has a home-turf minigame" % h["id"])


func test_home_turf() -> void:
	check(GameData.home_turf("soda", "arroto"), "soda is Arroto's home turf")
	check(not GameData.home_turf("soda", "bafo"), "soda isn't Bafo's")
	check(GameData.home_turf("room", "bufa") and GameData.home_turf("room", "chule"), "Room Clearer is home turf for Bufa and Chulé")


func test_saves() -> void:
	var was_path := SaveManager.path
	var was_data := SaveManager.data.duplicate(true)
	SaveManager.path = "user://test_save.json"
	SaveManager.autosave = true
	SaveManager.reset()
	check(SaveManager.record("soda", 500), "first score is a best")
	check(not SaveManager.record("soda", 300), "lower score isn't")
	check(SaveManager.record("soda", 900), "higher score is")
	SaveManager.load_save()
	check_eq(SaveManager.best("soda"), 900, "best survives a reload")
	check((SaveManager.data["practice"] as Array).has("soda"), "played minigames unlock in Practice")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_save.json"))
	SaveManager.path = was_path
	SaveManager.data = was_data
	SaveManager.autosave = false


func test_run_picks_four_different_minigames() -> void:
	GameData.start_run("bafo", 7)
	var q: Array = GameData.run["queue"]
	check_eq(q.size(), 4, "four minigames in a run")
	var seen := {}
	for id in q:
		check(not seen.has(id), "no repeats (%s)" % id)
		seen[id] = true
		check(id != "boss", "the boss isn't in the queue")
	for i in 4:
		GameData.run_add(100)
	check_eq(GameData.run_next_id(), "boss", "the boss comes after four")
	check_eq(int(GameData.run["total"]), 400, "run total adds up")
	GameData.end_run()
	check(not GameData.in_run(), "the run ends")


func test_villains_have_rigs() -> void:
	for v in ["fragrancia", "sabonete"]:
		check(not GameData.rig(v).is_empty(), "%s has a rig" % v)
		var p := HeroPuppet.new().setup(v)
		check(p.get_child(0).get_child_count() >= 2, "%s builds" % v)
		p.free()
