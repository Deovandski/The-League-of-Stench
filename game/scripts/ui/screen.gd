class_name Screen
extends Control
## Base for every menu screen: full-window, the League's theme, the stinky comic backdrop behind,
## and Escape (or Android's back button) goes back. Adapted from Deovandski/gassy-donkey's screen.gd.

const Backdrop := preload("res://scripts/ui/stink_backdrop.gd")

## Where Escape / back goes; empty means nowhere.
var back_to := "main_menu"


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = UiTheme.theme()


func add_backdrop() -> Node2D:
	var layer := CanvasLayer.new()
	layer.layer = -1
	add_child(layer)
	var b := Node2D.new()
	b.set_script(Backdrop)
	layer.add_child(b)
	return b


## A back button in the top-left corner.
func add_back_button(text := "") -> Button:
	var b := UiTheme.button(text if text != "" else tr("‹ Back"), func() -> void: Router.go(back_to), 170, 60)
	b.add_theme_font_size_override("font_size", 24)
	b.position = Vector2(20, 18)
	add_child(b)
	return b


func _unhandled_input(event: InputEvent) -> void:
	if back_to != "" and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		Router.go(back_to)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and back_to != "":
		Router.go(back_to)
