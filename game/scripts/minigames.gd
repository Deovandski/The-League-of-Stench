extends Screen
## Pick a minigame. The chosen hero stands on the left doing their idle; every minigame shows its home-turf
## heroes and your best score. Ones not built yet say "Coming soon". The Stink Run (four minigames and the
## Mega Stink Combo boss) comes once enough minigames exist (docs/DESIGN.md).
## Tap the hero to see their move.

var _puppet: HeroPuppet


func _ready() -> void:
	back_to = "character_select"
	add_backdrop()
	add_back_button("‹ Heroes")
	var id := str(Router.params.get("hero", GameData.chosen))
	if GameData.hero(id).is_empty():
		id = str(GameData.heroes[0]["id"])
	GameData.chosen = id
	SaveManager.set_last_hero(id)
	var h := GameData.hero(id)

	var title := UiTheme.title("MINIGAMES", 60)
	title.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	title.grow_horizontal = Control.GROW_DIRECTION_BOTH
	title.position.y = 16
	add_child(title)

	_puppet = HeroPuppet.new().setup(id)
	_puppet.scale = Vector2.ONE * 0.62
	add_child(_puppet)
	var name := UiTheme.label(str(h["name"]), 30, Color(str(h["color"])).lightened(0.2) if id != "fifi" else UiTheme.CREAM, true, 8)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.set_meta("hero_name", true)
	add_child(name)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 14)
	add_child(grid)
	var first: Button = null
	for m in GameData.minigames.get("minigames", []):
		var b := _card(m, id)
		grid.add_child(b)
		if first == null and not b.disabled:
			first = b
	var soon := UiTheme.label("Coming next: the Stink Run (four minigames in a row) and the Mega Stink Combo boss fight!", 20, UiTheme.LIME_LIGHT, true, 6)
	soon.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(soon)

	var layout := func() -> void:
		var sz := get_viewport_rect().size
		_puppet.position = Vector2(clampf(sz.x * 0.16, 150, 260), sz.y - 40)
		name.size = Vector2(320, 0)
		name.position = Vector2(_puppet.position.x - 160, 96)
		grid.position = Vector2(_puppet.position.x + 170, 100)
		soon.position = Vector2(grid.position.x, sz.y - 60)
		soon.size = Vector2(sz.x - grid.position.x - 30, 0)
	get_viewport().size_changed.connect(layout)
	layout.call()
	if first:
		first.grab_focus.call_deferred()


func _card(m: Dictionary, hero_id: String) -> Button:
	var built := str(m.get("scene", "")) != ""
	var heroes: Array[String] = []
	for hid in m.get("heroes", []):
		heroes.append(str(GameData.hero(str(hid)).get("name", hid)))
	var lines := [str(m["name"]), "Home turf: %s" % " / ".join(heroes)]
	if built:
		var best := SaveManager.best(str(m["id"]))
		lines.append("Best: %d" % best if best > 0 else "Not played yet")
	else:
		lines.append("Coming soon")
	var b := Button.new()
	b.text = "\n".join(lines)
	b.custom_minimum_size = Vector2(420, 104)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 21)
	b.disabled = not built
	if GameData.home_turf(str(m["id"]), hero_id):
		b.text = "★ " + b.text
	if built:
		b.pressed.connect(func() -> void:
			Audio.play("click")
			Router.go(str(m["scene"]), {"hero": hero_id}))
	return b


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var local: Vector2 = (event.position - _puppet.position) / _puppet.scale
		if absf(local.x) < 160 and local.y < 0 and local.y > -620:
			_puppet.do_action()
