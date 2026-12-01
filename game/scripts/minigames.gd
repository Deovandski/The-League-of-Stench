extends Screen
## Run or Practice (Deo's choices on issue #9): a big STINK RUN button (four minigames at random, then the
## Mega Stink Combo boss) above the Practice list, where every minigame (and the boss) can be played on its
## own. The chosen hero stands on the left; every card shows its home-turf heroes and your best score, and its
## "?" shows how to play it. Tap the hero to see their move.

var _puppet: HeroPuppet


func _ready() -> void:
	back_to = "character_select"
	add_backdrop()
	add_back_button(tr("‹ Heroes"))
	var id := str(Router.params.get("hero", GameData.chosen))
	if GameData.hero(id).is_empty():
		id = str(GameData.heroes[0]["id"])
	GameData.chosen = id
	GameData.end_run()
	SaveManager.set_last_hero(id)
	var h := GameData.hero(id)

	var title := UiTheme.title(tr("MINIGAMES"), 60)
	title.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	title.grow_horizontal = Control.GROW_DIRECTION_BOTH
	title.position.y = 16
	add_child(title)

	_puppet = HeroPuppet.new().setup(id)
	_puppet.scale = Vector2.ONE * 0.62
	add_child(_puppet)
	var name := UiTheme.label(tr(str(h["name"])), 30, Color(str(h["color"])).lightened(0.2) if id != "fifi" else UiTheme.CREAM, true, 8)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.set_meta("hero_name", true)
	add_child(name)

	var run_box := HBoxContainer.new()
	run_box.add_theme_constant_override("separation", 16)
	add_child(run_box)
	var run := UiTheme.button(tr("STINK RUN ›"), func() -> void:
		GameData.start_run(id)
		Router.go("run_next", {"hero": id}), 340, 72)
	run.add_theme_font_size_override("font_size", 34)
	run_box.add_child(run)
	var run_info := UiTheme.label(tr("Four minigames, then the boss!") + "\n" + tr("Best run: %d · Runs: %d") % [int(SaveManager.data["best_run"]), int(SaveManager.data["runs"])]
		+ (" · " + tr("Boss beaten!") if SaveManager.data["boss_beaten"] else ""), 20, UiTheme.LIME_LIGHT, true, 6)
	run_box.add_child(run_info)
	var practice := UiTheme.label(tr("Practice"), 26, UiTheme.TOXIC, true, 6)
	add_child(practice)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 14)
	# the list scrolls if it still doesn't fit (tall scripts like Arabic); the margin leaves room for the "?" badges
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	add_child(scroll)
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_top", 16)
	pad.add_theme_constant_override("margin_right", 16)
	scroll.add_child(pad)
	pad.add_child(grid)
	var first: Button = null
	for m in GameData.minigames.get("minigames", []):
		var b := _card(m, id)
		grid.add_child(b)
		if first == null and not b.disabled:
			first = b

	var layout := func() -> void:
		var sz := get_viewport_rect().size
		_puppet.position = Vector2(clampf(sz.x * 0.16, 150, 260), sz.y - 40)
		name.size = Vector2(320, 0)
		name.position = Vector2(_puppet.position.x - 160, 96)
		# each row starts below the one above (taller in scripts like Arabic or Japanese)
		run_box.position = Vector2(_puppet.position.x + 170, maxf(92.0, title.position.y + title.get_combined_minimum_size().y - 4.0))
		practice.position = Vector2(run_box.position.x, run_box.position.y + maxf(84.0, run_box.get_combined_minimum_size().y + 8.0))
		scroll.position = Vector2(run_box.position.x, practice.position.y + practice.get_combined_minimum_size().y + 4.0 - 16.0)
		# taller scripts make taller cards: shrink the card text a little, then scroll
		for font_size in [19, 17, 15]:
			for card in grid.get_children():
				(card as Button).add_theme_font_size_override("font_size", font_size)
				(card as Button).custom_minimum_size.y = 96.0 if font_size == 19 else 80.0
			grid.add_theme_constant_override("v_separation", 14 if font_size == 19 else 10)
			if scroll.position.y + 16.0 + grid.get_combined_minimum_size().y <= sz.y - 6.0:
				break
		scroll.size = Vector2(grid.get_combined_minimum_size().x + 30.0, sz.y - 6.0 - scroll.position.y)
	get_viewport().size_changed.connect(layout)
	layout.call()
	run.grab_focus.call_deferred()
	if Router.params.get("open", "") == "help":
		_how_to_play.call_deferred(GameData.minigame("soda"), id)


func _card(m: Dictionary, hero_id: String) -> Button:
	var built := str(m.get("scene", "")) != ""
	var heroes: Array[String] = []
	for hid in m.get("heroes", []):
		heroes.append(tr(str(GameData.hero(str(hid)).get("name", hid))))
	var lines := [tr(str(m["name"])), tr("Home turf: %s") % " / ".join(heroes) if not heroes.is_empty() else tr("The whole League vs Capitão Fragrância")]
	if built:
		var best := SaveManager.best(str(m["id"]))
		lines.append(tr("Best: %d") % best if best > 0 else tr("Not played yet"))
	else:
		lines.append(tr("Coming soon"))
	var b := Button.new()
	UiTheme._left_to_right(b)
	b.text = "\n".join(lines)
	b.custom_minimum_size = Vector2(420, 96)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 19)
	b.disabled = not built
	if GameData.home_turf(str(m["id"]), hero_id):
		b.text = "★ " + b.text
	if built:
		b.pressed.connect(func() -> void:
			Audio.play("click")
			Router.go(str(m["scene"]), {"hero": hero_id}))
		# a "?" badge on the card's top-right corner, clear of its text: how to play it
		var help := UiTheme.button("?", func() -> void: _how_to_play(m, hero_id), 42, 42)
		help.add_theme_font_size_override("font_size", 22)
		var tight := UiTheme._button_box("normal")
		tight.content_margin_left = 4
		tight.content_margin_right = 4
		tight.content_margin_top = 0
		tight.content_margin_bottom = 4
		tight.set_corner_radius_all(21)
		tight.set_border_width_all(4)
		help.add_theme_stylebox_override("normal", tight)
		help.tooltip_text = tr("How to play")
		help.position = Vector2(420 - 30, -14)
		b.add_child(help)
	return b


func _how_to_play(m: Dictionary, hero_id: String) -> void:
	var d := Dialog.open(self, 760)
	HowToPlay.fill(d.box, m)
	d.add_buttons([[tr("Play ›"), func() -> void: Router.go(str(m["scene"]), {"hero": hero_id})], [tr("Close"), d.close]])


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var local: Vector2 = (event.position - _puppet.position) / _puppet.scale
		if absf(local.x) < 160 and local.y < 0 and local.y > -620:
			_puppet.do_action()
