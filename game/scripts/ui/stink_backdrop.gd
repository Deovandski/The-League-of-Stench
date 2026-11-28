extends Node2D
## The menus' backdrop: a swampy green glow, comic-book halftone dots (like the reference picture's
## corners) and gas clouds drifting slowly up the screen.

const CLOUD := preload("res://art/fx/cloud.svg")
const DOT_GAP := 26.0

var _clouds: Array[Sprite2D] = []
var _size := Vector2.ZERO


func _ready() -> void:
	z_index = -10
	get_viewport().size_changed.connect(_relayout)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 9:
		var s := Sprite2D.new()
		s.texture = CLOUD
		s.modulate = Color(1, 1, 1, rng.randf_range(0.07, 0.16))
		s.scale = Vector2.ONE * rng.randf_range(0.8, 2.2)
		s.set_meta("speed", rng.randf_range(10, 26))
		s.set_meta("sway", rng.randf_range(0, TAU))
		s.position = Vector2(rng.randf_range(0, 1280), rng.randf_range(0, 820))
		add_child(s)
		_clouds.append(s)
	_relayout()


func _relayout() -> void:
	_size = get_viewport_rect().size
	queue_redraw()


func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for s in _clouds:
		s.position.y -= float(s.get_meta("speed")) * delta
		s.position.x += sin(t * 0.4 + float(s.get_meta("sway"))) * 8 * delta
		if s.position.y < -160:
			s.position = Vector2(randf_range(0, _size.x), _size.y + 160)


func _draw() -> void:
	var sz := _size
	draw_rect(Rect2(Vector2.ZERO, sz), UiTheme.NIGHT)
	# a big soft glow in the middle, in rings
	var center := Vector2(sz.x * 0.5, sz.y * 0.55)
	for i in range(10, 0, -1):
		var r := maxf(sz.x, sz.y) * 0.075 * i
		draw_circle(center, r, Color(UiTheme.MOSS, 0.12 + 0.02 * (10 - i)))
	# halftone dots, bigger toward the top-left and bottom-right corners
	var y := 0.0
	var row := 0
	while y < sz.y + DOT_GAP:
		var x := (DOT_GAP * 0.5) if row % 2 else 0.0
		while x < sz.x + DOT_GAP:
			var corner := minf(Vector2(x, y).length(), Vector2(sz.x - x, sz.y - y).length())
			var r := clampf(4.2 - corner / 160.0, 0.0, 4.2)
			if r > 0.4:
				draw_circle(Vector2(x, y), r, Color(UiTheme.LIME, 0.22))
			x += DOT_GAP
		y += DOT_GAP * 0.87
		row += 1
