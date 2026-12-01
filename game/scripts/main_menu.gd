extends Screen
## The title screen: the League's name, Play, The Story, Settings (the sound level and "clear my saves"), and the
## whole League standing in a line along the bottom like the reference picture (tap one and they do their thing).

const PUPPET_SCALE := 0.36

var _title: Label
var _lineup: Array[HeroPuppet] = []
var _box: VBoxContainer
var _settings: Button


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

	_settings = UiTheme.button("Settings", _open_settings, 170, 60)
	_settings.add_theme_font_size_override("font_size", 24)
	add_child(_settings)

	for h in GameData.heroes:
		var p := HeroPuppet.new().setup(str(h["id"]))
		p.scale = Vector2.ONE * PUPPET_SCALE
		add_child(p)
		_lineup.append(p)

	get_viewport().size_changed.connect(_layout)
	_layout()
	play.grab_focus.call_deferred()
	if Router.params.get("open", "") == "settings":
		_open_settings.call_deferred()


func _layout() -> void:
	var sz := get_viewport_rect().size
	_settings.position = Vector2(sz.x - _settings.size.x - 20, 18)
	_box.position = Vector2(0, 26)
	_box.size = Vector2(sz.x, 0)
	var n := _lineup.size()
	var gap := minf(sz.x / n, 190.0)
	var x0 := sz.x / 2 - gap * (n - 1) / 2.0
	for i in n:
		_lineup[i].position = Vector2(x0 + gap * i, sz.y - 22)


func _open_settings() -> void:
	var d := Dialog.open(self, 620)
	d.box.add_child(UiTheme.title("SETTINGS", 60))
	d.box.add_child(SoundSetting.new())
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	d.box.add_child(gap)
	var note := d.add_text(_saves_line(), 20, UiTheme.LIME_LIGHT)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var buttons := d.add_buttons([["Done", d.close], ["Clear my saves", func() -> void: _confirm_clear(note)]], 240)
	d.closed.connect(func() -> void: _settings.grab_focus())
	buttons[0].grab_focus.call_deferred()


## What's saved right now, in one line.
func _saves_line() -> String:
	var played := (SaveManager.data["practice"] as Array).size()
	if played == 0 and int(SaveManager.data["runs"]) == 0:
		return "Nothing saved yet."
	var runs := int(SaveManager.data["runs"])
	return "Saved on this device: %d minigame%s played · %d run%s · best run %d" % [played, "" if played == 1 else "s", runs, "" if runs == 1 else "s", int(SaveManager.data["best_run"])]


func _confirm_clear(note: Label) -> void:
	var c := Dialog.open(self, 560)
	c.layer = 21
	c.box.add_child(UiTheme.title("CLEAR SAVES?", 52))
	c.add_text("Every best score, run and the last hero picked will be gone from this device. The sound setting stays. This can't be undone.")
	c.add_buttons([["Keep them", c.close], ["Clear", func() -> void:
		SaveManager.clear_progress()
		note.text = "Saves cleared."
		c.close()]])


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
