extends Screen
## Pick your stinker: the whole League stands in a row doing their idle animations. Tap (or arrow to) one and
## they step forward and do their move over and over while their info card appears. The card has two pages,
## Power and Story (from data/heroes.json, in Deo's mother's words). Play takes the chosen hero to the
## minigames (scenes/minigames.tscn).
## --param=hero:<id> opens with that hero picked, --param=page:story on the Story page (screenshots).

const SCALE_IDLE := 0.42
const SCALE_PICKED := 0.5
const BODY_SIZE := 20

var _puppets: Array[HeroPuppet] = []
var _slots: Array[Button] = []
var _picked := -1
var _card: PanelContainer
var _hint: Label
var _name: Label
var _identity: Label
var _power_page: VBoxContainer
var _story_page: VBoxContainer
var _power: Label
var _power_detail: Label
var _catchphrase: Label
var _meaning: Label
var _story_text: RichTextLabel
var _tab_power: Button
var _tab_story: Button
var _play: Button
var _title: Label


func _ready() -> void:
	back_to = "main_menu"
	add_backdrop()
	add_back_button()

	_title = UiTheme.title(tr("CHOOSE YOUR STINKER!"), 54)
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
		b.tooltip_text = tr(str(GameData.heroes[i]["name"]))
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
		if Router.params.get("page", "") == "story":
			_show_page(true)
	# Otherwise nothing is picked yet ("Tap a hero to meet them!"); arrows or a controller focus the first hero.


func _build_card() -> void:
	_hint = UiTheme.label(tr("Tap a hero to meet them!"), 34, UiTheme.LIME_LIGHT, true, 10)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_hint)

	_card = PanelContainer.new()
	var box := UiTheme.panel_box()
	box.content_margin_top = 14
	box.content_margin_bottom = 16
	box.content_margin_left = 24
	box.content_margin_right = 22
	_card.add_theme_stylebox_override("panel", box)
	add_child(_card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	_card.add_child(row)

	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 2)
	row.add_child(text)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	_name = UiTheme.title("", 44)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	head.add_child(_name)
	_identity = UiTheme.label("", 26, UiTheme.CREAM, true)
	_identity.size_flags_vertical = Control.SIZE_SHRINK_END
	head.add_child(_identity)
	text.add_child(head)

	# page 1: the power
	_power_page = VBoxContainer.new()
	_power_page.add_theme_constant_override("separation", 4)
	text.add_child(_power_page)
	_power = UiTheme.label("", 26, UiTheme.TOXIC, true)
	_power_page.add_child(_power)
	_power_detail = _wrapped(BODY_SIZE + 1, UiTheme.CREAM)
	_power_page.add_child(_power_detail)
	_catchphrase = _wrapped(BODY_SIZE + 1, UiTheme.LIME_LIGHT, true)
	_power_page.add_child(_catchphrase)
	_meaning = _wrapped(BODY_SIZE - 2, Color(UiTheme.LIME_LIGHT, 0.8))
	_power_page.add_child(_meaning)

	# page 2: who they are
	_story_page = VBoxContainer.new()
	text.add_child(_story_page)
	_story_text = RichTextLabel.new()
	_story_text.bbcode_enabled = true
	_story_text.text_direction = Control.TEXT_DIRECTION_AUTO
	_story_text.fit_content = true
	_story_text.scroll_active = false
	_story_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_story_text.add_theme_font_size_override("normal_font_size", BODY_SIZE)
	_story_text.add_theme_font_size_override("bold_font_size", BODY_SIZE)
	_story_text.add_theme_color_override("default_color", UiTheme.CREAM)
	_story_text.add_theme_constant_override("paragraph_separation", 6)
	_story_page.add_child(_story_text)

	var side := VBoxContainer.new()
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.add_theme_constant_override("separation", 14)
	row.add_child(side)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	_tab_power = _tab(tr("Power"), false)
	_tab_story = _tab(tr("Story"), true)
	tabs.add_child(_tab_power)
	tabs.add_child(_tab_story)
	side.add_child(tabs)
	_play = UiTheme.button(tr("PLAY ›"), _on_play, 216, 88)
	_play.add_theme_font_size_override("font_size", 40)
	side.add_child(_play)


static func _wrapped(size: int, color: Color, bold := false) -> Label:
	var l := UiTheme.label("", size, color, bold)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _tab(text: String, story: bool) -> Button:
	var b := UiTheme.button(text, func() -> void: _show_page(story), 104, 48)
	b.toggle_mode = true
	b.add_theme_font_size_override("font_size", 22)
	return b


func _show_page(story: bool) -> void:
	_power_page.visible = not story
	_story_page.visible = story
	_tab_power.set_pressed_no_signal(not story)
	_tab_story.set_pressed_no_signal(story)
	_card.reset_size()


func _layout() -> void:
	var sz := get_viewport_rect().size
	_title.size = Vector2(sz.x, 0)
	var n := _puppets.size()
	var gap := minf((sz.x - 40) / n, 230.0)
	var x0 := sz.x / 2 - gap * (n - 1) / 2.0
	var ground := sz.y - 22
	for i in n:
		_puppets[i].position = Vector2(x0 + gap * i, ground)
		_slots[i].position = Vector2(x0 + gap * i - gap / 2, ground - 300)
		_slots[i].size = Vector2(gap, 310)
	var card_w := minf(sz.x - 40, 1180.0)
	# below the title (taller in scripts like Arabic or Japanese)
	_card.position = Vector2((sz.x - card_w) / 2, maxf(86.0, _title.position.y + _title.get_combined_minimum_size().y - 6.0))
	_card.custom_minimum_size = Vector2(card_w, 0)
	_card.size = Vector2(card_w, 0)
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
	_show_page(false)
	_show_card(true)


func _fill_card(h: Dictionary) -> void:
	_name.text = tr(str(h["name"]))
	_name.add_theme_color_override("font_color", Color(str(h.get("color", "#9be22d"))).lightened(0.15) if h["id"] != "fifi" else UiTheme.CREAM)
	_identity.text = tr("(%s)") % tr(str(h["identity"]))
	_power.text = tr("Power: %s") % tr(str(h["power"]))
	_power_detail.text = tr(str(h.get("power_detail", "")))
	_catchphrase.visible = h.has("catchphrase")
	_catchphrase.text = tr("“%s”") % tr(str(h.get("catchphrase", "")))
	_meaning.text = tr(str(h.get("meaning", "")))
	_story_text.text = story_bbcode(h)


## The Story page: personality, day job (or how Fifi joined), likes and hates, a funny moment.
static func story_bbcode(h: Dictionary) -> String:
	var lines: Array[String] = []
	lines.append(Lang.t(str(h.get("personality", ""))))
	if h.has("day_job"):
		lines.append("[b]%s[/b] %s" % [Lang.t("When not saving the day:"), Lang.t(str(h["day_job"]))])
	if h.has("joined"):
		lines.append("[b]%s[/b] %s" % [Lang.t("How Fifi joined:"), Lang.t(str(h["joined"]))])
	if h.has("laughs_hates"):
		lines.append(Lang.t(str(h["laughs_hates"])))
	if h.has("funny"):
		lines.append("[b]%s[/b] %s" % [Lang.t("Funniest moment:"), Lang.t(str(h["funny"]))])
	return "\n".join(lines)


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


func _process(_delta: float) -> void:
	# Keep the card hugging its text: the Story page's rich text reports a huge height until it has a width,
	# and a card that grew once doesn't shrink by itself.
	if _card.visible:
		_card.size = Vector2(_card.custom_minimum_size.x, 0)


func _on_play() -> void:
	if _picked < 0:
		return
	Router.go("minigames", {"hero": GameData.chosen})


func _unhandled_input(event: InputEvent) -> void:
	super(event)
	var focus := get_viewport().gui_get_focus_owner()
	if _picked < 0 and focus == null:
		for a in ["ui_left", "ui_right", "ui_up", "ui_down", "ui_accept", "ui_focus_next"]:
			if event.is_action_pressed(a):
				get_viewport().set_input_as_handled()
				_slots[0].grab_focus()
				return
	# Enter on a focused hero plays; on a focused button (tabs, Play, Back) the button handles it
	if _picked >= 0 and event.is_action_pressed("ui_accept") and (focus == null or _slots.has(focus)):
		get_viewport().set_input_as_handled()
		_on_play()
