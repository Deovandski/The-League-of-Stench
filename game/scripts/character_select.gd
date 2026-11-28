extends Screen
## Pick your stinker: the whole League stands in a row doing their idle animations. Tap (or arrow to) one and
## they step forward and do their move over and over while their info card appears. Play takes the chosen
## hero to the gimmick games (still to be built: scenes/gimmick.tscn is a placeholder for now).
## --param=hero:<id> opens with that hero already picked (screenshots).

const SCALE_IDLE := 0.42
const SCALE_PICKED := 0.5

var _puppets: Array[HeroPuppet] = []
var _slots: Array[Button] = []
var _picked := -1
var _card: PanelContainer
var _hint: Label
var _name: Label
var _identity: Label
var _power: Label
var _meaning: Label
var _info: Label
var _play: Button
var _title: Label


func _ready() -> void:
	back_to = "main_menu"
	add_backdrop()
	add_back_button()

	_title = UiTheme.title("CHOOSE YOUR STINKER!", 54)
	_title.position = Vector2(0, 18)
	add_child(_title)

	_build_card()

	for i in GameData.heroes.size():
		var id := str(GameData.heroes[i]["id"])
		var p := HeroPuppet.new().setup(id)
		p.scale = Vector2.ONE * SCALE_IDLE
		add_child(p)
		_puppets.append(p)
		# an invisible button over each hero: tap, click, or keyboard/controller focus and Enter
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_ALL
		var empty := StyleBoxEmpty.new()
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			b.add_theme_stylebox_override(st, empty)
		b.tooltip_text = str(GameData.heroes[i]["name"])
		b.pressed.connect(_pick.bind(i))
		b.focus_entered.connect(_pick.bind(i, false))
		add_child(b)
		_slots.append(b)

	get_viewport().size_changed.connect(_layout)
	_layout()
	_show_card(false)
	var start := GameData.hero_index(str(Router.params.get("hero", GameData.chosen)))
	if start >= 0:
		_pick(start, false)
		_slots[start].grab_focus.call_deferred()
	# Otherwise nothing is picked yet ("Tap a hero to meet them!"); arrows or a controller focus the first hero.


func _build_card() -> void:
	_hint = UiTheme.label("Tap a hero to meet them!", 34, UiTheme.LIME_LIGHT, true, 10)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_hint)

	_card = PanelContainer.new()
	add_child(_card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	_card.add_child(row)

	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 4)
	row.add_child(text)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	_name = UiTheme.title("", 50)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	head.add_child(_name)
	_identity = UiTheme.label("", 28, UiTheme.CREAM, true)
	_identity.size_flags_vertical = Control.SIZE_SHRINK_END
	head.add_child(_identity)
	text.add_child(head)
	_power = UiTheme.label("", 28, UiTheme.TOXIC, true)
	text.add_child(_power)
	_meaning = UiTheme.label("", 22, UiTheme.LIME_LIGHT)
	_meaning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(_meaning)
	_info = UiTheme.label("", 24, UiTheme.CREAM)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(_info)

	var side := VBoxContainer.new()
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(side)
	_play = UiTheme.button("PLAY ›", _on_play, 220, 92)
	_play.add_theme_font_size_override("font_size", 42)
	side.add_child(_play)


func _layout() -> void:
	var sz := get_viewport_rect().size
	_title.size = Vector2(sz.x, 0)
	var n := _puppets.size()
	var gap := minf((sz.x - 40) / n, 230.0)
	var x0 := sz.x / 2 - gap * (n - 1) / 2.0
	var ground := sz.y - 26
	for i in n:
		_puppets[i].position = Vector2(x0 + gap * i, ground)
		_slots[i].position = Vector2(x0 + gap * i - gap / 2, ground - 300)
		_slots[i].size = Vector2(gap, 310)
	var card_w := minf(sz.x - 60, 1000.0)
	_card.position = Vector2((sz.x - card_w) / 2, 96)
	_card.size = Vector2(card_w, 0)
	_card.custom_minimum_size = Vector2(card_w, 0)
	_hint.position = Vector2(0, 190)
	_hint.size = Vector2(sz.x, 0)


func _pick(i: int, act_now := true) -> void:
	if i == _picked:
		if act_now:
			_puppets[i].do_action()
		return
	_picked = i
	GameData.chosen = str(GameData.heroes[i]["id"])
	Audio.play("select")
	for j in _puppets.size():
		var p := _puppets[j]
		var on := j == i
		p.selected = on
		p.z_index = 2 if on else 0
		var tw := p.create_tween().set_parallel()
		tw.tween_property(p, "scale", Vector2.ONE * (SCALE_PICKED if on else SCALE_IDLE), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(p, "dim", 0.0 if on else 1.0, 0.25)
	_fill_card(GameData.heroes[i])
	_show_card(true)


func _fill_card(h: Dictionary) -> void:
	_name.text = str(h["name"])
	_name.add_theme_color_override("font_color", Color(str(h.get("color", "#9be22d"))).lightened(0.15) if h["id"] != "fifi" else UiTheme.CREAM)
	_identity.text = "(%s)" % h["identity"]
	_power.text = "Power: %s" % h["power"]
	_meaning.text = str(h["meaning"])
	_info.text = str(h["info"])
	_play.text = "PLAY ›"


func _show_card(on: bool) -> void:
	_hint.visible = not on
	if on:
		if not _card.visible:
			_card.visible = true
			_card.modulate.a = 0.0
			_card.pivot_offset = Vector2(_card.size.x / 2, 0)
			_card.scale = Vector2(0.92, 0.92)
			var tw := _card.create_tween().set_parallel()
			tw.tween_property(_card, "modulate:a", 1.0, 0.2)
			tw.tween_property(_card, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_card.visible = false


func _on_play() -> void:
	if _picked < 0:
		return
	Router.go("gimmick", {"hero": GameData.chosen})


func _unhandled_input(event: InputEvent) -> void:
	super(event)
	if _picked < 0 and get_viewport().gui_get_focus_owner() == null:
		for a in ["ui_left", "ui_right", "ui_up", "ui_down", "ui_accept", "ui_focus_next"]:
			if event.is_action_pressed(a):
				get_viewport().set_input_as_handled()
				_slots[0].grab_focus()
				return
	if _picked >= 0 and event.is_action_pressed("ui_accept") and not _play.has_focus():
		get_viewport().set_input_as_handled()
		_on_play()
