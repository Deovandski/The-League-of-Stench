extends Screen
## The title screen: the League's name, Play, The Story, and the whole League standing in a line along the
## bottom like the reference picture (tap one and they do their thing).

const PUPPET_SCALE := 0.36

var _title: Label
var _lineup: Array[HeroPuppet] = []
var _box: VBoxContainer


func _ready() -> void:
	back_to = ""
	add_backdrop()
	var credits := GameData.credits

	_box = VBoxContainer.new()
	_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_box.add_theme_constant_override("separation", 14)
	add_child(_box)

	_title = UiTheme.title(str(credits.get("name", "The League of Stench")).to_upper(), 84)
	_box.add_child(_title)
	var sub := UiTheme.label(str(credits.get("original_name", "")), 30, UiTheme.LIME_LIGHT, true, 8)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(sub)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 14)
	_box.add_child(gap)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 26)
	var play := UiTheme.button("PLAY", func() -> void: Router.go("character_select"), 300, 84)
	play.add_theme_font_size_override("font_size", 44)
	row.add_child(play)
	var story := UiTheme.button("The Story", func() -> void: Router.go("story"), 240, 84)
	row.add_child(story)
	_box.add_child(row)

	var note := UiTheme.label("A goofball story my mother and I made up as a kid, brought to life.", 22, UiTheme.CREAM, false, 6)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(note)

	for h in GameData.heroes:
		var p := HeroPuppet.new().setup(str(h["id"]))
		p.scale = Vector2.ONE * PUPPET_SCALE
		add_child(p)
		_lineup.append(p)

	get_viewport().size_changed.connect(_layout)
	_layout()
	play.grab_focus.call_deferred()


func _layout() -> void:
	var sz := get_viewport_rect().size
	_box.position = Vector2(0, 26)
	_box.size = Vector2(sz.x, 0)
	var n := _lineup.size()
	var gap := minf(sz.x / n, 190.0)
	var x0 := sz.x / 2 - gap * (n - 1) / 2.0
	for i in n:
		_lineup[i].position = Vector2(x0 + gap * i, sz.y - 22)


func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	_title.pivot_offset = _title.size / 2
	_title.rotation = 0.015 * sin(t * 1.3)
	_title.scale = Vector2.ONE * (1.0 + 0.012 * sin(t * 2.1))


func _gui_input(event: InputEvent) -> void:
	# tap a hero in the line-up and they show off
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for p in _lineup:
			var local: Vector2 = (event.position - p.position) / p.scale
			if absf(local.x) < 140 and local.y < 0 and local.y > -600:
				p.do_action()
				return
