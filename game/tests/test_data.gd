extends TestSuite
## The data files agree with each other and with the art on disk.

const FIELDS := ["id", "name", "identity", "power", "meaning", "power_detail", "personality", "funny", "words", "sound", "color"]


func test_seven_heroes_in_picture_order() -> void:
	var ids := []
	for h in GameData.heroes:
		ids.append(h["id"])
	check_eq(ids, ["bufa", "chule", "suvaco", "bafo", "arroto", "ramela", "fifi"], "hero order")


func test_every_hero_has_every_field() -> void:
	for h in GameData.heroes:
		for k in FIELDS:
			check(h.has(k) and str(h[k]) != "", "%s has %s" % [h.get("id", "?"), k])
		check(not (h["words"] as Array).is_empty(), "%s has words" % h["id"])


func test_every_hero_has_a_rig_art_and_sound() -> void:
	for h in GameData.heroes:
		var id: String = h["id"]
		var rig := GameData.rig(id)
		check(not rig.is_empty(), "%s has a rig" % id)
		for part in rig.get("order", []):
			check(ResourceLoader.exists("res://art/heroes/%s/%s.svg" % [id, part]), "%s/%s.svg exists" % [id, part])
		check(ResourceLoader.exists("res://art/heroes/%s/head_action.svg" % id), "%s has an action face" % id)
		check((rig.get("order", []) as Array).has("head"), "%s has a head" % id)
		check(rig.get("fx", {}).has("origin"), "%s has a stink origin" % id)
		check(ResourceLoader.exists("res://audio/sfx/%s.wav" % h["sound"]), "%s sound exists" % id)


func test_every_hero_has_a_story_page() -> void:
	# a day job (or, for Fifi, how she joined), from Deo's mother's notes
	for h in GameData.heroes:
		check(h.has("day_job") or h.has("joined"), "%s has a day job or a joining story" % h["id"])
		var bb := preload("res://scripts/character_select.gd").story_bbcode(h)
		check(bb.contains(str(h["personality"])), "%s story page shows the personality" % h["id"])


func test_no_placeholder_words_left() -> void:
	for h in GameData.heroes:
		for w in ["FLEX!", "HNNGH!", "WHIFF!", "PEE-YEW!", "FSSSS!"]:
			check(not (h["words"] as Array).has(w), "%s still has the placeholder %s" % [h["id"], w])


func test_lore() -> void:
	var lore := GameData.lore
	check(str(lore.get("team", {}).get("origin", "")).contains("burrito"), "team origin")
	check_eq(lore.get("hideout", {}).get("name"), "Mount Trashmore", "hideout")
	var villains := []
	for v in lore.get("villains", []):
		villains.append(v["name"])
	check(villains.has("Capitão Fragrância"), "the arch-nemesis is there")
	check_eq((lore.get("backup_heroes", []) as Array).size(), 2, "two backup heroes")


func test_credits_tell_the_story() -> void:
	var c := GameData.credits
	check_eq(c.get("name"), "The League of Stench", "name")
	check(str(c.get("story", "")).contains("my mother"), "the story mentions his mother")
	check(not (c.get("credits", []) as Array).is_empty(), "credits listed")


func test_landscape_only() -> void:
	# 4 = sensor landscape: either way up, never portrait
	check_eq(ProjectSettings.get_setting("display/window/handheld/orientation"), 4, "handheld orientation")
	var w: int = ProjectSettings.get_setting("display/window/size/viewport_width")
	var h: int = ProjectSettings.get_setting("display/window/size/viewport_height")
	check(w > h, "viewport is wider than tall")


func test_every_screen_exists() -> void:
	for scene in Router.SCENES.values():
		check(ResourceLoader.exists(scene), "%s exists" % scene)
