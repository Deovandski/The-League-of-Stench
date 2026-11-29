extends Screen
## The Story: where the League comes from (Deo and his mother), the team, Mount Trashmore, the villains, the
## backup heroes and the credits. A scrolling page: drag, mouse wheel, or the arrow keys.
## Text from data/credits.json and data/lore.json (Deo's mother's words).

const BODY := 22

var _scroll: ScrollContainer


func _ready() -> void:
	back_to = "main_menu"
	add_backdrop()
	add_back_button()
	var c := GameData.credits
	var lore := GameData.lore
	var team: Dictionary = lore.get("team", {})
	var hideout: Dictionary = lore.get("hideout", {})

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 210
	panel.offset_right = -210
	panel.offset_top = 18
	panel.offset_bottom = -18
	add_child(panel)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(_scroll)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	_scroll.add_child(v)

	v.add_child(UiTheme.title("THE STORY", 56))
	var story := _text("“%s”" % c.get("story", ""), 28, UiTheme.CREAM, true)
	story.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(story)
	var sig := UiTheme.label("— %s" % c.get("signature", ""), 24, UiTheme.LIME_LIGHT, true)
	sig.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(sig)
	var orig := _text("In Portuguese, the League is “%s”." % c.get("original_name", ""), 20, UiTheme.LIME_LIGHT)
	orig.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(orig)

	_section(v, "How the League got together")
	v.add_child(_text(str(team.get("origin", ""))))
	v.add_child(_text(str(team.get("clumsy", ""))))
	_section(v, "Who's in charge?")
	v.add_child(_text(str(team.get("leader", ""))))
	_section(v, "The hideout: %s" % hideout.get("name", ""))
	v.add_child(_text(str(hideout.get("about", ""))))
	_section(v, "The villains")
	for bad in lore.get("villains", []):
		v.add_child(_entry(bad))
	_section(v, str(team.get("story_title", "")))
	v.add_child(_text(str(team.get("story", ""))))
	_section(v, "Backup heroes")
	for hero in lore.get("backup_heroes", []):
		v.add_child(_entry(hero))

	_section(v, "Credits")
	for line in c.get("credits", []):
		v.add_child(_text("%s: %s" % [line["role"], line["who"]], 20))

	var bean := TextureRect.new()
	bean.texture = preload("res://art/fx/bean.svg")
	bean.custom_minimum_size = Vector2(90, 90)
	bean.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bean.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bean.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	bean.position += Vector2(-110, 20)
	add_child(bean)
	var hint := UiTheme.label("Scroll for more ↓", 20, UiTheme.LIME_LIGHT, true, 6)
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	hint.position += Vector2(-200, -50)
	add_child(hint)
	_scroll.get_v_scroll_bar().value_changed.connect(func(value: float) -> void: hint.visible = value < 40)
	if Router.params.has("scroll"):
		_scroll.set_deferred("scroll_vertical", int(Router.params["scroll"]))


static func _text(t: String, size := BODY, color := UiTheme.CREAM, bold := false) -> Label:
	var l := UiTheme.label(t, size, color, bold)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


static func _section(v: VBoxContainer, title: String) -> void:
	var rule := ColorRect.new()
	rule.color = Color(UiTheme.LIME, 0.45)
	rule.custom_minimum_size = Vector2(0, 3)
	v.add_child(rule)
	v.add_child(UiTheme.label(title, 30, UiTheme.TOXIC, true, 6))


## A villain or backup hero: "Capitão Fragrância (Captain Fragrance), arch-nemesis: …"
static func _entry(e: Dictionary) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_theme_font_size_override("normal_font_size", BODY)
	r.add_theme_font_size_override("bold_font_size", BODY)
	r.add_theme_color_override("default_color", UiTheme.CREAM)
	var role := (", %s" % str(e["role"]).to_lower()) if e.has("role") else ""
	r.text = "[b]%s[/b] (%s)%s: %s" % [e["name"], e.get("english", ""), role, e.get("about", "")]
	return r


func _unhandled_input(event: InputEvent) -> void:
	super(event)
	var bar := _scroll.get_v_scroll_bar()
	if event.is_action_pressed("ui_down", true):
		bar.value += 60
	elif event.is_action_pressed("ui_up", true):
		bar.value -= 60
