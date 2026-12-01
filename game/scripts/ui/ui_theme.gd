class_name UiTheme
## The League's look: "fart green". Comic Relief, chunky lime buttons with dark ink outlines, swampy panels.
## The website repeats these colours in src/styles/site.css (--swamp, --lime, …): CSS can't read GDScript,
## so change both.

const FONT := preload("res://fonts/ComicRelief-Regular.ttf")
const FONT_BOLD := preload("res://fonts/ComicRelief-Bold.ttf")

const NIGHT := Color("#14260a")   # deepest background (also the boot colour in project.godot)
const SWAMP := Color("#1f3b0e")   # background
const MOSS := Color("#2e5a12")    # panels
const LIME := Color("#9be22d")    # buttons, titles: the fart green
const LIME_LIGHT := Color("#c9f27a")
const TOXIC := Color("#e9ff6b")   # highlights, focus
const INK := Color("#1b2410")     # outlines and text on lime
const CREAM := Color("#f4ffd9")   # text on dark green

static var _theme: Theme


static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = FONT
	t.default_font_size = 26
	t.set_color("font_color", "Label", CREAM)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		t.set_stylebox(state, "Button", _button_box(state))
	t.set_font("font", "Button", FONT_BOLD)
	t.set_font_size("font_size", "Button", 30)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(c, "Button", INK)
	t.set_color("font_disabled_color", "Button", Color(0.3, 0.35, 0.25))
	t.set_stylebox("panel", "PanelContainer", panel_box())
	t.set_stylebox("panel", "Panel", panel_box())
	t.set_color("default_color", "RichTextLabel", CREAM)
	t.set_font("normal_font", "RichTextLabel", FONT)
	t.set_font("bold_font", "RichTextLabel", FONT_BOLD)
	t.set_font_size("normal_font_size", "RichTextLabel", 24)
	t.set_font_size("bold_font_size", "RichTextLabel", 24)
	_theme = t
	return t


static func _button_box(state: String) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = {
		"normal": LIME, "hover": LIME_LIGHT, "pressed": LIME.darkened(0.18),
		"disabled": Color(0.45, 0.5, 0.4), "focus": LIME_LIGHT}[state]
	b.set_corner_radius_all(22)
	b.set_border_width_all(5)
	b.border_color = INK
	if state == "focus":
		b.border_color = TOXIC
		b.set_border_width_all(6)
	b.content_margin_left = 26
	b.content_margin_right = 26
	b.content_margin_top = 8
	b.content_margin_bottom = 12
	b.shadow_color = Color(0, 0, 0, 0.4)
	b.shadow_size = 0 if state == "pressed" else 2
	b.shadow_offset = Vector2(0, 6) if state != "pressed" else Vector2(0, 1)
	b.anti_aliasing = true
	return b


## A swampy panel with a lime rim.
static func panel_box(alpha := 0.92) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(MOSS, alpha)
	s.set_corner_radius_all(26)
	s.set_border_width_all(5)
	s.border_color = INK
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 10
	s.set_content_margin_all(26)
	s.anti_aliasing = true
	return s


static func label(text: String, size := 26, color := CREAM, bold := false, outline := 0) -> Label:
	var l := Label.new()
	_left_to_right(l)
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if bold:
		l.add_theme_font_override("font", FONT_BOLD)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", INK)
	return l


## A comic title: fart green with a thick ink outline.
static func title(text: String, size := 72, color := LIME) -> Label:
	var l := label(text, size, color, true, maxi(8, size / 5))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", maxi(4, size / 14))
	return l


static func button(text: String, on_press: Callable, min_width := 260, height := 68) -> Button:
	var b := Button.new()
	_left_to_right(b)
	b.text = text
	b.custom_minimum_size = Vector2(min_width, height)
	b.pressed.connect(func() -> void:
		Audio.play("click")
		on_press.call())
	return b


## The screens are laid out by hand, left to right, in every language (project.godot sets the root layout
## direction to LTR, so Godot doesn't mirror them for Arabic). Each line of text still reads in its own
## direction: Arabic right to left. Call it right after .new().
static func _left_to_right(c: Control) -> void:
	if c is Label:
		(c as Label).text_direction = Control.TEXT_DIRECTION_AUTO
	elif c is Button:
		(c as Button).text_direction = Control.TEXT_DIRECTION_AUTO
