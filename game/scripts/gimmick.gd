extends Screen
## Placeholder for the gimmick games (to be designed with Deo): the chosen hero warms up on stage. Tap
## anywhere and they do their move. --param=hero:<id> picks the hero (screenshots).

var _puppet: HeroPuppet
var _count := 0
var _counter: Label


func _ready() -> void:
	back_to = "character_select"
	add_backdrop()
	add_back_button("‹ Heroes")
	var id := str(Router.params.get("hero", GameData.chosen))
	if GameData.hero(id).is_empty():
		id = str(GameData.heroes[0]["id"])
	GameData.chosen = id
	var h := GameData.hero(id)

	var title := UiTheme.title("GIMMICK GAMES", 64)
	title.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	title.position.y = 30
	title.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(title)

	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.position.x -= 50
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.custom_minimum_size = Vector2(520, 0)
	panel.add_child(v)
	v.add_child(UiTheme.label("Coming soon!", 46, UiTheme.TOXIC, true, 10))
	var text := UiTheme.label("%s is warming up for the gimmick games. They're still being built: check back soon!" % h["name"], 26)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(text)
	var tip := UiTheme.label("Tap anywhere to practice.", 24, UiTheme.LIME_LIGHT)
	v.add_child(tip)
	_counter = UiTheme.label("", 30, UiTheme.CREAM, true, 6)
	v.add_child(_counter)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	var other := UiTheme.button("Pick another", func() -> void: Router.go("character_select"), 230, 64)
	other.add_theme_font_size_override("font_size", 24)
	row.add_child(other)
	var menu := UiTheme.button("Main menu", func() -> void: Router.go("main_menu"), 200, 64)
	menu.add_theme_font_size_override("font_size", 24)
	row.add_child(menu)
	v.add_child(row)

	_puppet = HeroPuppet.new().setup(id)
	_puppet.scale = Vector2.ONE * 0.8
	_puppet.acted.connect(func() -> void:
		_count += 1
		_counter.text = "Stink-o-meter: %d" % _count)
	add_child(_puppet)
	get_viewport().size_changed.connect(_layout)
	_layout()
	other.grab_focus.call_deferred()
	get_tree().create_timer(0.5).timeout.connect(_puppet.do_action)


func _layout() -> void:
	var sz := get_viewport_rect().size
	_puppet.position = Vector2(clampf(sz.x * 0.25, 200, 420), sz.y - 30)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_puppet.do_action()
