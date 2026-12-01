extends Screen
## The Stink Run's "Next up" card (Deo's choices on issue #9): which minigame is next (game n of 4, or the
## boss), the running total, and the hero (one hero for the whole run). GO plays it.
## Opened with no run on (the test bot: --scene=run_next --param=hero:<id> --param=autoplay:1), it starts one.

var _puppet: HeroPuppet


func _ready() -> void:
	back_to = "minigames"
	add_backdrop()
	var hero_id := str(Router.params.get("hero", GameData.chosen))
	if GameData.hero(hero_id).is_empty():
		hero_id = "bufa"
	if not GameData.in_run():
		GameData.start_run(hero_id, int(Router.params.get("seed", -1)))
	hero_id = str(GameData.run["hero"])
	var params := {"hero": hero_id}
	for k in ["autoplay", "seed", "quit", "lose"]:
		if Router.params.has(k):
			params[k] = Router.params[k]
	var next := GameData.run_next_id()
	var m := GameData.minigame(next)
	var index := int(GameData.run["index"])
	if next == "boss":
		params["head_start"] = str(minf(0.35, float(GameData.run["total"]) / 250000.0))

	add_back_button(tr("‹ Quit run")).pressed.connect(GameData.end_run)
	var title := UiTheme.title(tr("STINK RUN"), 60)
	title.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	title.grow_horizontal = Control.GROW_DIRECTION_BOTH
	title.position.y = 18
	add_child(title)

	_puppet = HeroPuppet.new().setup(hero_id)
	_puppet.scale = Vector2.ONE * 0.6
	add_child(_puppet)

	var panel := PanelContainer.new()
	add_child(panel)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(640, 0)
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var step := tr("Final: the boss fight!") if next == "boss" else tr("Game %d of %d") % [index + 1, GameData.RUN_LENGTH]
	v.add_child(UiTheme.label(step, 26, UiTheme.LIME_LIGHT, true))
	v.add_child(UiTheme.label(tr("Next up: %s") % tr(str(m.get("name", next))), 40, UiTheme.TOXIC, true, 8))
	var goal := UiTheme.label(tr(str(m.get("goal", ""))), 22, UiTheme.CREAM)
	goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(goal)
	v.add_child(UiTheme.label(tr("Run total so far: %d") % int(GameData.run["total"]), 28, UiTheme.CREAM, true, 6))
	if next == "boss":
		var head := UiTheme.label(tr("Your run gives the combo meter a %d%% head start.") % int(float(params["head_start"]) * 100.0), 22, UiTheme.LIME_LIGHT)
		v.add_child(head)
	var go := UiTheme.button(tr("GO!"), func() -> void: Router.go(str(m.get("scene", "")), params), 220, 76)
	go.add_theme_font_size_override("font_size", 38)
	var center := CenterContainer.new()
	center.add_child(go)
	v.add_child(center)

	var layout := func() -> void:
		var sz := get_viewport_rect().size
		_puppet.position = Vector2(clampf(sz.x * 0.17, 150, 260), sz.y - 40)
		panel.reset_size()
		panel.position = Vector2(_puppet.position.x + 170, (sz.y - panel.size.y) / 2 + 20)
	get_viewport().size_changed.connect(layout)
	layout.call()
	layout.call_deferred()
	go.grab_focus.call_deferred()
	if Router.params.get("autoplay", "") == "1":
		go.pressed.emit.call_deferred()
