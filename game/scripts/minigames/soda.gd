extends Minigame
## Soda Shake & Burp (Deo's mother's idea): "Rapidly tap to shake Super Arroto's soda bottle, then time the
## release to blast Capitão Fragrância's perfume drones out of the sky."
## Tap the left side (Space, Z, controller A) to shake: the fizz meter fills and slowly goes flat. Tap the
## right side (Enter, X, controller B) to burp along the swinging arrow: more fizz, a longer and wider blast.
## Every drone caught scores; catching several in one burp scores more for each. A drone that gets past
## sprays the hero with perfume and costs 2 seconds. Any hero can play; it's Super Arroto's home turf.

const DRONE := preload("res://art/fx/drone.svg")
const BOTTLE := preload("res://art/fx/bottle.svg")
const CONE := preload("res://art/fx/cone.svg")
const SKYLINE := preload("res://art/fx/skyline.svg")
const AIM_LOW := -0.08
const AIM_HIGH := -1.2
const SHAKE_STEP := 0.075
const FLAT_PER_SECOND := 0.07
const MIN_FIZZ := 0.15
const POINTS := 100

var fizz := 0.0
var aim := -0.6
var drones: Array[Dictionary] = []
var popped := 0

var _puppet: HeroPuppet
var _bottle: Sprite2D
var _aim_layer: Node2D
var _skyline: Sprite2D
var _t := 0.0
var _until_drone := 1.0
var _bot_wait := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	if Router.params.has("seed"):
		_rng.seed = int(Router.params["seed"])
	else:
		_rng.randomize()
	_skyline = Sprite2D.new()
	_skyline.texture = SKYLINE
	_skyline.centered = false
	add_child(_skyline)
	_puppet = HeroPuppet.new().setup(str(Router.params.get("hero", GameData.chosen)) if not GameData.hero(str(Router.params.get("hero", GameData.chosen))).is_empty() else "arroto")
	_puppet.scale = Vector2.ONE * 0.6
	_puppet.z_index = 3
	add_child(_puppet)
	_bottle = Sprite2D.new()
	_bottle.texture = BOTTLE
	_bottle.z_index = 4
	add_child(_bottle)
	_aim_layer = Node2D.new()
	_aim_layer.z_index = 5
	_aim_layer.draw.connect(_draw_aim)
	add_child(_aim_layer)
	get_viewport().size_changed.connect(_layout)
	_layout()
	setup_minigame("soda")


func _layout() -> void:
	var sz := get_viewport_rect().size
	_skyline.scale = Vector2(maxf(1.0, sz.x / 1280.0), 1.0)
	_skyline.position = Vector2(0, sz.y - 300)
	_puppet.position = Vector2(200, sz.y - 16)
	_bottle.position = Vector2(64, sz.y - 360)
	queue_redraw()


func _draw() -> void:
	var sz := get_viewport_rect().size
	# night sky in bands, a moon and a few stars
	var bands := 12
	for i in bands:
		var c := UiTheme.NIGHT.lerp(Color("#2e4d6b"), float(i) / bands)
		draw_rect(Rect2(0, sz.y * i / bands, sz.x, sz.y / bands + 1), c)
	draw_circle(Vector2(sz.x - 170, 150), 52, Color("#f4ffd9"))
	draw_circle(Vector2(sz.x - 150, 140), 46, Color("#2e4d6b").lerp(UiTheme.NIGHT, 0.6))
	var r := RandomNumberGenerator.new()
	r.seed = 3
	for i in 40:
		draw_circle(Vector2(r.randf() * sz.x, r.randf() * sz.y * 0.6), r.randf_range(1.0, 2.6), Color(1, 1, 0.85, 0.7))


func launch_point() -> Vector2:
	return _puppet.chest_point() + Vector2(20, -40)


func blast_range() -> float:
	return lerpf(380.0, 1050.0, fizz) * (1.3 if amplified() else 1.0)


func blast_half_width() -> float:
	return deg_to_rad(lerpf(9.0, 20.0, fizz)) * (1.8 if amplified() else 1.0)


func _start() -> void:
	_until_drone = 0.6


func _tick(delta: float) -> void:
	_t += delta
	aim = lerpf(AIM_LOW, AIM_HIGH, 0.5 + 0.5 * sin(_t * 2.5))
	fizz = maxf(0.0, fizz - FLAT_PER_SECOND * delta)
	_bottle.rotation = sin(_t * 40.0) * 0.25 * fizz
	_bottle.scale = Vector2.ONE * (1.0 + 0.15 * fizz)
	var total := float(info.get("seconds", 60))
	var progress := clampf(1.0 - time_left / total, 0.0, 1.0)
	_until_drone -= delta
	if _until_drone <= 0.0:
		_until_drone = lerpf(1.7, 0.7, progress) * _rng.randf_range(0.7, 1.3)
		_spawn_drone(progress)
	var escape_x := launch_point().x - 30.0
	for d in drones.duplicate():
		var s: Sprite2D = d["node"]
		d["phase"] = float(d["phase"]) + delta * 3.0
		s.position.x -= float(d["speed"]) * delta
		s.position.y = float(d["y"]) + sin(float(d["phase"])) * 18.0
		s.rotation = sin(float(d["phase"]) * 0.7) * 0.12
		if s.position.x < escape_x:
			_escape(d)
	_aim_layer.queue_redraw()


func _spawn_drone(progress: float) -> void:
	var sz := get_viewport_rect().size
	var s := Sprite2D.new()
	s.texture = DRONE
	s.scale = Vector2.ONE * _rng.randf_range(0.5, 0.65)
	var y := _rng.randf_range(110.0, sz.y - 360.0)
	s.position = Vector2(sz.x + 80, y)
	s.z_index = 2
	add_child(s)
	drones.append({"node": s, "y": y, "speed": _rng.randf_range(90.0, 150.0) * (1.0 + progress * 0.7), "phase": _rng.randf() * TAU})


## A drone got past: it sprays the hero with lilac perfume, and that costs time.
func _escape(d: Dictionary) -> void:
	drones.erase(d)
	var s: Sprite2D = d["node"]
	var at := s.position
	var tw := s.create_tween().set_parallel()
	tw.tween_property(s, "position", at + Vector2(-140, -60), 0.5)
	tw.tween_property(s, "modulate:a", 0.0, 0.5)
	tw.chain().tween_callback(s.queue_free)
	_lilac(launch_point())
	lose_time(2.0, launch_point() + Vector2(-40, -120))


func _lilac(at: Vector2) -> void:
	for i in 4:
		var c := Sprite2D.new()
		c.texture = HeroPuppet.CLOUD
		c.modulate = Color("#d9b8ff")
		c.position = at + Vector2(randf_range(-30, 30), randf_range(-30, 30))
		c.scale = Vector2.ONE * 0.1
		c.z_index = 6
		add_child(c)
		var tw := c.create_tween().set_parallel()
		tw.tween_property(c, "scale", Vector2.ONE * 0.45, 0.4)
		tw.tween_property(c, "position", c.position + Vector2(randf_range(-80, 80), -randf_range(40, 100)), 0.9)
		tw.tween_property(c, "modulate:a", 0.0, 0.5).set_delay(0.4)
		tw.chain().tween_callback(c.queue_free)


func shake() -> void:
	if not running:
		return
	fizz = minf(1.0, fizz + SHAKE_STEP)
	if randf() < 0.4:
		Audio.play("click", randf_range(1.4, 1.9), -8.0)


func release() -> void:
	if not running:
		return
	var launch := launch_point()
	if fizz < MIN_FIZZ:
		_small_word("urp…", launch)
		fizz = 0.0
		return
	var reach := blast_range()
	var half := blast_half_width()
	_puppet.do_action()
	var k := Sprite2D.new()
	k.texture = CONE
	k.centered = false
	k.offset = Vector2(-4, -110)
	k.position = launch
	k.rotation = aim
	k.scale = Vector2(0.1, 0.2)
	k.modulate = Color(0.86, 0.76, 1.0, 0.55)
	k.z_index = 4
	add_child(k)
	var target := Vector2(reach / 316.0, maxf(0.3, tan(half) * reach * 2.0 / 220.0))
	var tw := k.create_tween()
	tw.tween_property(k, "scale", target, 0.18).set_ease(Tween.EASE_OUT)
	tw.tween_property(k, "modulate:a", 0.0, 0.3)
	tw.tween_callback(k.queue_free)
	var hits: Array[Dictionary] = []
	for d in drones:
		var v: Vector2 = (d["node"] as Sprite2D).position - launch
		if v.length() < reach and absf(angle_difference(v.angle(), aim)) < half + 0.06:
			hits.append(d)
	for d in hits:
		_pop(d, hits.size())
	if hits.size() >= 2:
		_small_word(tr("COMBO ×%d!") % hits.size(), launch + Vector2(200, -160), 48)
	fizz = 0.0


func _pop(d: Dictionary, combo: int) -> void:
	drones.erase(d)
	popped += 1
	var s: Sprite2D = d["node"]
	add_points(POINTS * combo, s.position)
	_small_word("POP!", s.position + Vector2(-30, -60))
	_lilac(s.position)
	var tw := s.create_tween().set_parallel()
	tw.tween_property(s, "rotation", 6.0, 0.8)
	tw.tween_property(s, "position", s.position + Vector2(80, 500), 0.8).set_ease(Tween.EASE_IN)
	tw.tween_property(s, "modulate:a", 0.0, 0.3).set_delay(0.5)
	tw.chain().tween_callback(s.queue_free)


func _small_word(text: String, at: Vector2, size := 34) -> void:
	var l := UiTheme.label(text, size, UiTheme.TOXIC, true, 10)
	l.position = at
	l.z_index = 12
	l.rotation = randf_range(-0.2, 0.2)
	add_child(l)
	var tw := l.create_tween().set_parallel()
	tw.tween_property(l, "position:y", at.y - 40, 0.7)
	tw.tween_property(l, "modulate:a", 0.0, 0.3).set_delay(0.45)
	tw.chain().tween_callback(l.queue_free)


func _draw_aim() -> void:
	if not running:
		return
	var from := launch_point()
	var dir := Vector2.from_angle(aim)
	var reach := blast_range()
	# the edges of where the burp will reach, and a dotted arrow down the middle
	var half := blast_half_width()
	for side in [-1.0, 1.0]:
		_aim_layer.draw_line(from, from + Vector2.from_angle(aim + side * half) * reach, Color(UiTheme.LIME_LIGHT, 0.35), 3.0, true)
	var step := 26.0
	var dist := 30.0
	while dist < reach:
		_aim_layer.draw_circle(from + dir * dist, 4.5, Color(UiTheme.TOXIC, 0.85))
		dist += step
	var tip := from + dir * reach
	_aim_layer.draw_colored_polygon(PackedVector2Array([tip + dir * 18, tip + dir.orthogonal() * 12, tip - dir.orthogonal() * 12]), UiTheme.TOXIC)
	# the fizz meter, beside the bottle
	var sz := get_viewport_rect().size
	var r := Rect2(40, sz.y - 300, 48, 230)
	_aim_layer.draw_rect(r, Color(0, 0, 0, 0.45))
	var fill := Rect2(r.position.x, r.end.y - r.size.y * fizz, r.size.x, r.size.y * fizz)
	_aim_layer.draw_rect(fill, Color("#c79bf0") if fizz >= MIN_FIZZ else Color("#8e4fc6"))
	_aim_layer.draw_rect(r, UiTheme.INK, false, 5.0)
	_aim_layer.draw_line(Vector2(r.position.x - 6, r.end.y - r.size.y * MIN_FIZZ), Vector2(r.end.x + 6, r.end.y - r.size.y * MIN_FIZZ), UiTheme.TOXIC, 3.0)


func _input(event: InputEvent) -> void:
	if not running:
		return
	var pos = press_position(event)
	if pos != null:
		if (pos as Vector2).x < get_viewport_rect().size.x * 0.5:
			shake()
		else:
			release()


func _unhandled_input(event: InputEvent) -> void:
	super(event)
	if not running:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match (event as InputEventKey).physical_keycode:
			KEY_SPACE, KEY_Z:
				shake()
			KEY_ENTER, KEY_KP_ENTER, KEY_X:
				release()
	elif event is InputEventJoypadButton and event.pressed:
		if event.button_index == JOY_BUTTON_A:
			shake()
		elif event.button_index == JOY_BUTTON_B:
			release()


## The test bot: shake up to a good fizz, then burp when a drone sits inside the swinging arrow's reach.
func _bot(delta: float) -> void:
	_bot_wait -= delta
	if _bot_wait > 0.0:
		return
	if fizz < 0.6:
		shake()
		_bot_wait = 0.07
		return
	var launch := launch_point()
	for d in drones:
		var v: Vector2 = (d["node"] as Sprite2D).position - launch
		if v.length() < blast_range() and absf(angle_difference(v.angle(), aim)) < blast_half_width():
			release()
			_bot_wait = 0.2
			return
