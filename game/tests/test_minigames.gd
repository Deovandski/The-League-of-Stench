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


func test_sound_setting_and_clearing_saves() -> void:
	var was_data := SaveManager.data.duplicate(true)
	# an old version-1 save gets the sound setting, and keeps its scores
	var old := {"version": 1, "best": {"soda": 700}, "best_run": 0, "runs": 2, "boss_beaten": false, "practice": ["soda"], "last_hero": "bafo"}
	var migrated := SaveManager._migrate(old.duplicate(true))
	check_eq(int(migrated["version"]), SaveManager.VERSION, "migrated to the current version")
	check_eq(float(migrated["sound"]), 1.0, "old saves start loud")
	check_eq(int((migrated["best"] as Dictionary)["soda"]), 700, "scores survive the migration")
	SaveManager.data = SaveManager.fresh()
	SaveManager.data.merge(migrated, true)
	SaveManager.set_sound(0.4)
	check_eq(SaveManager.sound(), 0.4, "sound level is kept")
	SaveManager.clear_progress()
	check_eq(SaveManager.best("soda"), 0, "clearing removes best scores")
	check_eq(int(SaveManager.data["runs"]), 0, "clearing removes runs")
	check_eq(str(SaveManager.data["last_hero"]), "", "clearing removes the last hero")
	check_eq(SaveManager.sound(), 0.4, "clearing keeps the sound setting")
	SaveManager.data = was_data


func test_pause_and_resume() -> void:
	var game: Minigame = load("res://scenes/minigames/soda.tscn").instantiate()
	tree.root.add_child(game)
	game.running = true
	game.pause()
	check(tree.paused, "pausing pauses the game")
	check(is_instance_valid(game._pause_menu), "the pause menu shows")
	check_eq(game._pause_menu.process_mode, Node.PROCESS_MODE_ALWAYS, "the pause menu works while paused")
	game.resume()
	check(not tree.paused, "resume unpauses")
	game.finished = true
	game.pause()
	check(not tree.paused, "a finished round can't be paused")
	game.free()
