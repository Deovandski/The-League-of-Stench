extends Screen
## The Story: where the League comes from (Deo and his mother), and the credits. Text from data/credits.json.

func _ready() -> void:
	back_to = "main_menu"
	add_backdrop()
	add_back_button()
	var c := GameData.credits

	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(panel)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(800, 0)
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)

	v.add_child(UiTheme.title("THE STORY", 58))
	var story := UiTheme.label("“%s”" % c.get("story", ""), 30, UiTheme.CREAM, true)
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(story)
	var sig := UiTheme.label("— %s" % c.get("signature", ""), 26, UiTheme.LIME_LIGHT, true)
	sig.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(sig)
	var orig := UiTheme.label("In Portuguese, the League is “%s”." % c.get("original_name", ""), 22, UiTheme.LIME_LIGHT)
	orig.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(orig)

	var rule := ColorRect.new()
	rule.color = Color(UiTheme.LIME, 0.5)
	rule.custom_minimum_size = Vector2(0, 3)
	v.add_child(rule)
	v.add_child(UiTheme.label("Credits", 30, UiTheme.TOXIC, true))
	for line in c.get("credits", []):
		var l := UiTheme.label("%s: %s" % [line["role"], line["who"]], 22)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)

	var bean := TextureRect.new()
	bean.texture = preload("res://art/fx/bean.svg")
	bean.custom_minimum_size = Vector2(90, 90)
	bean.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bean.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bean.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	bean.position += Vector2(-110, 20)
	add_child(bean)
