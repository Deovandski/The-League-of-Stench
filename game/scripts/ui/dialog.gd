class_name Dialog
extends CanvasLayer
## A pop-up over any screen: dims what's behind and shows a swampy panel in the middle. It sits on its own
## canvas layer, so it draws and takes taps above everything, and Escape (or a controller's B or Start) closes it.
##
##   var d := Dialog.open(self)
##   d.box.add_child(UiTheme.title("HELLO", 50))
##   d.add_buttons([["OK", d.close]])
##
## The pause menu sets process_mode to ALWAYS so it still works while the game is paused.

signal closed

## The column the content goes in.
var box: VBoxContainer
var panel: PanelContainer
## Escape closes it; set false for a pop-up that must be answered with its buttons.
var closable := true
var _root: Control


static func open(parent: Node, width := 640.0) -> Dialog:
	var d := Dialog.new()
	d.layer = 20
	d._root = Control.new()
	d._root.theme = UiTheme.theme()
	d._root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	d._root.mouse_filter = Control.MOUSE_FILTER_STOP
	d.add_child(d._root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d._root.add_child(dim)
	d.panel = PanelContainer.new()
	d._root.add_child(d.panel)
	d.box = VBoxContainer.new()
	d.box.custom_minimum_size = Vector2(width, 0)
	d.box.add_theme_constant_override("separation", 12)
	d.panel.add_child(d.box)
	parent.add_child(d)
	d.fit.call_deferred()
	d.get_viewport().size_changed.connect(d.fit)
	return d


## A row of buttons along the bottom, each [text, callable]; the first gets the focus. Returns the buttons.
func add_buttons(list: Array, width := 220) -> Array[Button]:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	var made: Array[Button] = []
	for item in list:
		var b := UiTheme.button(str(item[0]), item[1], width, 64)
		row.add_child(b)
		made.append(b)
	box.add_child(row)
	if not made.is_empty():
		made[0].grab_focus.call_deferred()
	fit.call_deferred()
	return made


## A wrapped paragraph in the panel.
func add_text(text: String, size := 22, color := UiTheme.CREAM, bold := false) -> Label:
	var l := UiTheme.label(text, size, color, bold)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(l)
	fit.call_deferred()
	return l


## Sizes the panel to its content and centres it (wrapped text only knows its height a frame later).
func fit() -> void:
	if not is_instance_valid(panel):
		return
	panel.reset_size()
	panel.position = ((_root.get_viewport_rect().size - panel.size) / 2).floor()
	await get_tree().process_frame
	if is_instance_valid(panel):
		panel.reset_size()
		panel.position = ((_root.get_viewport_rect().size - panel.size) / 2).floor()


func close() -> void:
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if not closable:
		return
	var pad_back: bool = event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index in [JOY_BUTTON_B, JOY_BUTTON_START]
	if event.is_action_pressed("ui_cancel") or pad_back:
		get_viewport().set_input_as_handled()
		close()
