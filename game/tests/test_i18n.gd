extends TestSuite
## The game's translations (game/i18n/, tools/game_i18n.py) and the fonts for each script.


func test_every_language_loads() -> void:
	check_eq(str(Lang.languages[0]["code"]), "en", "English comes first")
	check_eq(Lang.languages.size(), 15, "English and the 14 translations")
	var was := Lang.code
	for l in Lang.languages:
		var c := str(l["code"])
		if c == "en":
			continue
		Lang.set_language(c, false)
		check(tr("PLAY") != "PLAY", "%s translates PLAY" % c)
		check(tr("Super Bufa") != "", "%s has the heroes' names" % c)
	Lang.set_language("ja", false)
	check_eq(tr("PLAY"), "プレイ", "Japanese works")
	check_eq(tr("Super Bufa"), "スーパー・ブーファ", "names are written by sound (the glossary)")
	Lang.set_language(was, false)


func test_placeholders_match() -> void:
	var re := RegEx.create_from_string("%[sd%]")
	for l in Lang.languages:
		var c := str(l["code"])
		for path in ["res://i18n/%s.json" % c, "res://i18n/site/%s.json" % c]:
			if not FileAccess.file_exists(path):
				continue
			var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
			for en in d:
				if str(en).begins_with("_"):
					continue
				var a: Array = re.search_all(str(en)).map(func(m: RegExMatch) -> String: return m.get_string())
				var b: Array = re.search_all(str(d[en])).map(func(m: RegExMatch) -> String: return m.get_string())
				a.sort()
				b.sort()
				check(a == b, "%s: placeholders match in %s" % [c, str(en).left(40)])


func test_fonts_for_every_script() -> void:
	for f in [Lang.ALWAYS_FONT] + Lang.SCRIPT_FONTS.values():
		for suffix in ["", "-Bold"]:
			check(ResourceLoader.exists(Lang.FONT_DIR + str(f) + suffix + ".ttf"), "font %s%s exists" % [f, suffix])


func test_language_is_saved_and_survives_clearing() -> void:
	var was_data := SaveManager.data.duplicate(true)
	var old := {"version": 2, "best": {}, "best_run": 0, "runs": 0, "boss_beaten": false, "practice": [], "last_hero": "", "sound": 0.4}
	var migrated := SaveManager._migrate(old.duplicate(true))
	check_eq(str(migrated["lang"]), "", "version 2 saves get no language (follow the website or the device)")
	check_eq(float(migrated["sound"]), 0.4, "and keep their sound setting")
	SaveManager.data = SaveManager.fresh()
	SaveManager.set_lang("pt")
	SaveManager.clear_progress()
	check_eq(SaveManager.lang(), "pt", "clearing the saves keeps the language")
	SaveManager.data = was_data
