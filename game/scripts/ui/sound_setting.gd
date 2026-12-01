class_name SoundSetting
extends HBoxContainer
## The sound setting: "Sound" and three buttons, Off / Quiet / Loud. Saved on the device (SaveManager) and
## applied at once (Audio). Used in Settings on the main menu and in the pause menu.


func _init() -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 12)
	add_child(UiTheme.label(Lang.t("Sound"), 28, UiTheme.LIME_LIGHT, true, 6))
	var group := ButtonGroup.new()
	var names := [Lang.t("Off"), Lang.t("Quiet"), Lang.t("Loud")]
	var now := SaveManager.sound()
	for i in names.size():
		var level: float = SaveManager.SOUND_LEVELS[i]
		var b := Button.new()
		b.text = names[i]
		b.toggle_mode = true
		b.button_group = group
		b.custom_minimum_size = Vector2(130, 60)
		b.add_theme_font_size_override("font_size", 24)
		# the chosen level lights up bright yellow
		var on := UiTheme._button_box("pressed")
		on.bg_color = UiTheme.TOXIC
		b.add_theme_stylebox_override("pressed", on)
		b.add_theme_stylebox_override("hover_pressed", on)
		b.button_pressed = absf(now - level) < 0.05
		b.pressed.connect(func() -> void:
			SaveManager.set_sound(level)
			Audio.set_level(level)
			Audio.play("click"))
		add_child(b)
