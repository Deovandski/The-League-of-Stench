extends Minigame
## Sleepy Flick Target Practice (Deo's mother's idea): "Aim and flick eye-crust bombs to glue running villains to
## the ground before Super Ramela falls asleep." Deo's choices (issue #5): slingshot; the round ends if he falls
## asleep; soap minions on three lanes; both alarm clocks and eye drops.
##
## Drag back anywhere and let go: the crust flies the other way, further the longer the drag, along the dotted
## guide. A minion hit is glued to the ground (a goggles/head hit scores double). The sleep meter drains all the
## time; every hit wakes the hero up a bit; if it runs out, they fall asleep and the round ends. Alarm clocks fly
## by: hit one for a big wake-up. Eye drops come down at the hero: hit them first, or the hero's eyes water and
## the aiming guide goes away for 3 s.
## Keys: Up/Down aim, Left/Right power, Space flicks. Controller: d-pad or stick, A.

const MINION := preload("res://art/fx/minion.svg")
const CRUST := preload("res://art/fx/crust.svg")
const SPLAT := preload("res://art/fx/splat.svg")
const ALARM := preload("res://art/fx/alarm.svg")
const EYEDROP := preload("res://art/fx/eyedrop.svg")

const GRAVITY := 900.0
const DRAG_TO_SPEED := 4.2
const MAX_DRAG := 260.0
const FLICK_COOLDOWN := 0.35
const DRAIN_PER_SECOND := 0.045
const WAKE_HIT := 0.16
const WAKE_HEAD := 0.24
const WAKE_ALARM := 0.5
const POINTS_BODY := 200
const POINTS_HEAD := 400
const POINTS_ALARM := 100
const POINTS_DROP := 100
const WATERY_SECONDS := 3.0
const LANES := 3

var awake := 1.0
var watery := 0.0
var minions: Array[Dictionary] = []
var crusts: Array[Dictionary] = []
var clocks: Array[Dictionary] = []
var drops: Array[Dictionary] = []
var glued := 0

var _puppet: HeroPuppet
var _guide: Node2D
var _dragging := false
var _drag_from := Vector2.ZERO
var _drag_to := Vector2.ZERO
var _kb_angle := -0.6
var _kb_power := 0.7
var _kb_used := false
var _cooldown := 0.0
var _until_minion := 0.6
var _until_clock := 6.0
var _until_drop := 9.0
var _bot_wait := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	if Router.params.has("seed"):
		_rng.seed = int(Router.params["seed"])
	else:
		_rng.randomize()
	var id := str(Router.params.get("hero", GameData.chosen))
	_puppet = HeroPuppet.new().setup(id if not GameData.hero(id).is_empty() else "ramela")
	_puppet.scale = Vector2.ONE * 0.5
	_puppet.z_index = 6
	add_child(_puppet)
	_guide = Node2D.new()
	_guide.z_index = 9
	_guide.draw.connect(_draw_guide)
	add_child(_guide)
	get_viewport().size_changed.connect(_layout)
	_layout()
	setup_minigame("flick")


func _layout() -> void:
	_puppet.position = Vector2(130, lane_y(0))
	queue_redraw()


## Where a lane's feet are: lane 0 is the front, lane 2 the back.
func lane_y(lane: int) -> float:
	return get_viewport_rect().size.y - 28.0 - lane * 88.0


func lane_scale(lane: int) -> float:
	return 0.78 - lane * 0.13


func left_edge() -> float:
	return 300.0


func _draw() -> void:
	var sz := get_viewport_rect().size
	# early morning: a peach sky (Ramela has just woken up) over three strips of park
	for i in 10:
		draw_rect(Rect2(0, sz.y * 0.62 * i / 10.0, sz.x, sz.y * 0.062 + 1), Color("#f6c58f").lerp(Color("#9fd0e8"), float(i) / 10.0))
	draw_circle(Vector2(sz.x * 0.7, sz.y * 0.5), 60, Color("#ffe9a8"))
	var top := lane_y(LANES - 1) - 70.0
	draw_rect(Rect2(0, top, sz.x, sz.y - top), Color("#4f8f2a"))
	for lane in LANES:
		var y := lane_y(lane)
		draw_rect(Rect2(0, y - 16, sz.x, 22), Color("#3f7a22") if lane % 2 == 0 else Color("#5aa032"))
	draw_line(Vector2(left_edge() - 20, top), Vector2(left_edge() - 20, sz.y), Color(UiTheme.INK, 0.25), 4.0)


func launch_point() -> Vector2:
	return _puppet.chest_point() + Vector2(30, -110)


# ------------------------------------------------------------------------------------------------ the round
func _tick(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	watery = maxf(0.0, watery - delta)
	awake = maxf(0.0, awake - DRAIN_PER_SECOND * delta)
	_puppet.rotation = lerpf(0.0, 0.18, clampf(1.0 - awake / 0.35, 0.0, 1.0))
	if awake <= 0.0:
		_fall_asleep()
		return
	var progress := clampf(1.0 - time_left / float(info.get("seconds", 60)), 0.0, 1.0)
	_until_minion -= delta
	if _until_minion <= 0.0:
		_until_minion = lerpf(1.4, 0.7, progress) * _rng.randf_range(0.7, 1.3)
		_spawn_minion(progress)
	_until_clock -= delta
	if _until_clock <= 0.0:
		_until_clock = _rng.randf_range(7.0, 10.0)
		_spawn_clock()
	_until_drop -= delta
	if _until_drop <= 0.0:
		_until_drop = _rng.randf_range(8.0, 12.0)
		_spawn_drop()
	_move_minions(delta)
	_move_crusts(delta)
	_move_clocks(delta)
	_move_drops(delta)
	_guide.queue_redraw()
	queue_redraw()


func _fall_asleep() -> void:
	_puppet.rotation = 0.3
	for i in 3:
		var z := UiTheme.label("Z", 40 + i * 12, UiTheme.CREAM, true, 8)
		z.position = launch_point() + Vector2(20 + i * 30, -40 - i * 40)
		z.z_index = 20
		add_child(z)
	end_now("ZZZ… FELL ASLEEP!")


# ------------------------------------------------------------------------------------------------ minions
func _spawn_minion(progress: float) -> void:
	var sz := get_viewport_rect().size
	var lane := _rng.randi_range(0, LANES - 1)
	var dir := -1 if _rng.randf() < 0.6 else 1
	var s := Sprite2D.new()
	s.texture = MINION
	var k := lane_scale(lane)
	s.scale = Vector2(k, k)
	s.z_index = 5 - lane
	s.position = Vector2(sz.x + 70 if dir < 0 else left_edge(), lane_y(lane) - 60.0 * k)
	if dir > 0:
		s.modulate.a = 0.0
	add_child(s)
	minions.append({"node": s, "lane": lane, "dir": dir, "speed": _rng.randf_range(90.0, 160.0) * (1.0 + progress * 0.6) * k, "phase": _rng.randf() * TAU, "glued": -1.0})


func _move_minions(delta: float) -> void:
	var sz := get_viewport_rect().size
	for m in minions.duplicate():
		var s: Sprite2D = m["node"]
		if float(m["glued"]) >= 0.0:
			m["glued"] = float(m["glued"]) + delta
			if float(m["glued"]) > 2.5:
				minions.erase(m)
				var tw := s.create_tween()
				tw.tween_property(s, "modulate:a", 0.0, 0.4)
				tw.tween_callback(s.queue_free)
			continue
		m["phase"] = float(m["phase"]) + delta * 10.0
		s.position.x += float(m["dir"]) * float(m["speed"]) * delta
		var k := lane_scale(int(m["lane"]))
		s.position.y = lane_y(int(m["lane"])) - 60.0 * k - absf(sin(float(m["phase"]))) * 6.0
		s.modulate.a = clampf((s.position.x - left_edge()) / 60.0, 0.0, 1.0)
		var gone := s.position.x > sz.x + 90 if int(m["dir"]) > 0 else s.position.x < left_edge() - 10
		if gone:
			minions.erase(m)
			s.queue_free()


func _glue(m: Dictionary, head: bool) -> void:
	m["glued"] = 0.0
	glued += 1
	var s: Sprite2D = m["node"]
	s.modulate = Color(0.9, 1.0, 0.6)
	var goo := Sprite2D.new()
	goo.texture = SPLAT
	var k := lane_scale(int(m["lane"]))
	goo.scale = Vector2(0.7, 0.35) * k / 0.78
	goo.position = Vector2(s.position.x, lane_y(int(m["lane"])) - 4)
	goo.z_index = s.z_index - 1
	add_child(goo)
	var tw := goo.create_tween()
	tw.tween_interval(2.6)
	tw.tween_property(goo, "modulate:a", 0.0, 0.4)
	tw.tween_callback(goo.queue_free)
	add_points(POINTS_HEAD if head else POINTS_BODY, s.position + Vector2(0, -70))
	_wake(WAKE_HEAD if head else WAKE_HIT)
	if head:
		_word(tr("GOGGLES!"), s.position + Vector2(-60, -110))


func _wake(amount: float) -> void:
	awake = minf(1.0, awake + amount)


# ------------------------------------------------------------------------------------------------ alarm clocks and eye drops
func _spawn_clock() -> void:
	var sz := get_viewport_rect().size
	var dir := -1 if _rng.randf() < 0.5 else 1
	var s := Sprite2D.new()
	s.texture = ALARM
	s.scale = Vector2.ONE * 0.6
	s.position = Vector2(sz.x + 60 if dir < 0 else left_edge() + 40, _rng.randf_range(110.0, 230.0))
	s.z_index = 7
	add_child(s)
	clocks.append({"node": s, "dir": dir, "phase": 0.0})


func _move_clocks(delta: float) -> void:
	var sz := get_viewport_rect().size
	for c in clocks.duplicate():
		var s: Sprite2D = c["node"]
		c["phase"] = float(c["phase"]) + delta
		s.position.x += float(c["dir"]) * 170.0 * delta
		s.rotation = sin(float(c["phase"]) * 30.0) * 0.12
		if s.position.x < left_edge() - 40 or s.position.x > sz.x + 80:
			clocks.erase(c)
			s.queue_free()


func _ring(c: Dictionary) -> void:
	clocks.erase(c)
	var s: Sprite2D = c["node"]
	add_points(POINTS_ALARM, s.position)
	_wake(WAKE_ALARM)
	_word("RIIING!", s.position + Vector2(-60, -70))
	_fling(s)


func _spawn_drop() -> void:
	var s := Sprite2D.new()
	s.texture = EYEDROP
	s.scale = Vector2.ONE * 0.6
	s.position = Vector2(launch_point().x + _rng.randf_range(60, 260), -60)
	s.z_index = 7
	add_child(s)
	drops.append({"node": s})


func _move_drops(delta: float) -> void:
	var target := launch_point()
	for d in drops.duplicate():
		var s: Sprite2D = d["node"]
		var to := target - s.position
		s.position += to.normalized() * 110.0 * delta
		if to.length() < 50.0:
			drops.erase(d)
			s.queue_free()
			watery = WATERY_SECONDS
			_word("SPLOSH!", target + Vector2(-50, -90), Color("#7fd3f0"))


func _pop_drop(d: Dictionary) -> void:
	drops.erase(d)
	add_points(POINTS_DROP, (d["node"] as Sprite2D).position)
	_fling(d["node"])


func _fling(s: Sprite2D) -> void:
	var tw := s.create_tween().set_parallel()
	tw.tween_property(s, "rotation", 7.0, 0.7)
	tw.tween_property(s, "position", s.position + Vector2(140, -260), 0.7)
	tw.tween_property(s, "modulate:a", 0.0, 0.3).set_delay(0.4)
	tw.chain().tween_callback(s.queue_free)


# ------------------------------------------------------------------------------------------------ flicking
func velocity_for(drag: Vector2) -> Vector2:
	return drag.limit_length(MAX_DRAG) * DRAG_TO_SPEED


func flick(velocity: Vector2) -> void:
	if not running or _cooldown > 0.0 or velocity.length() < 120.0:
		return
	_cooldown = FLICK_COOLDOWN
	_puppet.do_action(false)
	var s := Sprite2D.new()
	s.texture = CRUST
	s.position = launch_point()
	s.z_index = 8
	add_child(s)
	crusts.append({"node": s, "v": velocity})


func _move_crusts(delta: float) -> void:
	var sz := get_viewport_rect().size
	for c in crusts.duplicate():
		var s: Sprite2D = c["node"]
		var v: Vector2 = c["v"]
		v.y += GRAVITY * delta
		c["v"] = v
		s.position += v * delta
		s.rotation += delta * 10.0
		if _crust_hits(c):
			continue
		if s.position.y > sz.y - 20 or s.position.x > sz.x + 60 or s.position.x < -60:
			crusts.erase(c)
			_splat(s.position)
			s.queue_free()


func _crust_hits(c: Dictionary) -> bool:
	var s: Sprite2D = c["node"]
	var p := s.position
	for d in drops:
		if (d["node"] as Sprite2D).position.distance_to(p) < 45.0:
			_remove_crust(c)
			_pop_drop(d)
			return true
	for k in clocks:
		if (k["node"] as Sprite2D).position.distance_to(p) < 50.0:
			_remove_crust(c)
			_ring(k)
			return true
	for m in minions:
		if float(m["glued"]) >= 0.0:
			continue
		var node: Sprite2D = m["node"]
		var k := lane_scale(int(m["lane"])) / 0.78
		var body := node.position + Vector2(0, 10 * k)
		var head := node.position + Vector2(0, -12 * k)
		if p.distance_to(head) < 26.0 * k and p.y < node.position.y:
			_remove_crust(c)
			_glue(m, true)
			return true
		if p.distance_to(body) < 50.0 * k:
			_remove_crust(c)
			_glue(m, false)
			return true
	return false


func _remove_crust(c: Dictionary) -> void:
	crusts.erase(c)
	var s: Sprite2D = c["node"]
	_splat(s.position)
	s.queue_free()


func _splat(at: Vector2) -> void:
	var g := Sprite2D.new()
	g.texture = SPLAT
	g.position = at
	g.scale = Vector2.ZERO
	g.z_index = 8
	add_child(g)
	var tw := g.create_tween()
	tw.tween_property(g, "scale", Vector2(0.45, 0.35), 0.12)
	tw.tween_property(g, "modulate:a", 0.0, 0.4)
	tw.tween_callback(g.queue_free)


func _word(text: String, at: Vector2, color := UiTheme.TOXIC) -> void:
	var l := UiTheme.label(text, 34, color, true, 10)
	l.position = at
	l.z_index = 12
	add_child(l)
	var tw := l.create_tween().set_parallel()
	tw.tween_property(l, "position:y", at.y - 40, 0.7)
	tw.tween_property(l, "modulate:a", 0.0, 0.3).set_delay(0.45)
	tw.chain().tween_callback(l.queue_free)


## The aiming guide (gone while the eyes water) and the sleep meter.
func _draw_guide() -> void:
	if not running:
		return
	var aiming := _dragging or _kb_used
	if aiming and watery <= 0.0:
		var v := velocity_for(_drag_from - _drag_to) if _dragging else _kb_velocity()
		var p := launch_point()
		for i in 22:
			var t := i * 0.05
			var q := p + v * t + Vector2(0, 0.5 * GRAVITY * t * t)
			_guide.draw_circle(q, 5.0 - i * 0.15, Color(UiTheme.TOXIC, 0.9 - i * 0.03))
	if _dragging:
		_guide.draw_line(_drag_from, _drag_to, Color(UiTheme.CREAM, 0.5), 4.0)
	# the sleep meter, under the title
	var r := Rect2(200, 70, 260, 26)
	_guide.draw_rect(r, Color(0, 0, 0, 0.45))
	_guide.draw_rect(Rect2(r.position, Vector2(r.size.x * awake, r.size.y)), Color("#f6d03c") if awake > 0.3 else Color("#ff8a8a"))
	_guide.draw_rect(r, UiTheme.INK, false, 4.0)
	_guide.draw_string(UiTheme.FONT_BOLD, Vector2(r.end.x + 12, r.end.y - 4), "AWAKE" if awake > 0.3 else "Zzz…", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, UiTheme.CREAM)
	if watery > 0.0:
		_guide.draw_string(UiTheme.FONT_BOLD, launch_point() + Vector2(-60, -150), tr("Watery eyes!"), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("#7fd3f0"))


func _kb_velocity() -> Vector2:
	return Vector2.from_angle(_kb_angle) * lerpf(400.0, MAX_DRAG * DRAG_TO_SPEED, _kb_power)


func _input(event: InputEvent) -> void:
	if not running:
		return
	var pos = press_position(event)
	if pos != null:
		_dragging = true
		_kb_used = false
		_drag_from = pos
		_drag_to = pos
		return
	if not _dragging:
		return
	if event is InputEventScreenDrag or (event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION):
		_drag_to = event.position
	var released: bool = (event is InputEventScreenTouch and not event.pressed) or (event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION)
	if released:
		_dragging = false
		flick(velocity_for(_drag_from - _drag_to))


func _unhandled_input(event: InputEvent) -> void:
	super(event)
	if not running:
		return
	if event.is_action_pressed("ui_up", true):
		_kb_angle = maxf(-1.45, _kb_angle - 0.06)
		_kb_used = true
	elif event.is_action_pressed("ui_down", true):
		_kb_angle = minf(0.2, _kb_angle + 0.06)
		_kb_used = true
	elif event.is_action_pressed("ui_right", true):
		_kb_power = minf(1.0, _kb_power + 0.05)
		_kb_used = true
	elif event.is_action_pressed("ui_left", true):
		_kb_power = maxf(0.0, _kb_power - 0.05)
		_kb_used = true
	var key: bool = event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).physical_keycode == KEY_SPACE
	var pad: bool = event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_A
	if key or pad:
		_kb_used = true
		flick(_kb_velocity())
		get_viewport().set_input_as_handled()


## The test bot: tries a grid of throws in its head and picks one that meets a target where it will be
## (eye drops first, then alarm clocks when sleepy, then the nearest minion).
func _bot(delta: float) -> void:
	_bot_wait -= delta
	if _bot_wait > 0.0 or _cooldown > 0.0:
		return
	_bot_wait = 0.25
	var targets: Array = []
	for d in drops:
		targets.append([d["node"], Vector2(0, 0), 45.0])
	if awake < 0.6:
		for c in clocks:
			targets.append([c["node"], Vector2(170.0 * float(c["dir"]), 0), 45.0])
	for m in minions:
		if float(m["glued"]) < 0.0 and (m["node"] as Sprite2D).position.x > left_edge() + 20:
			targets.append([m["node"], Vector2(float(m["dir"]) * float(m["speed"]), 0), 40.0 * lane_scale(int(m["lane"])) / 0.78])
	var from := launch_point()
	for t in targets:
		var node: Node2D = t[0]
		var best := Vector2.ZERO
		var best_miss := INF
		for a in range(-70, 5, 5):
			for pw: float in [0.35, 0.5, 0.65, 0.8, 0.95]:
				var v: Vector2 = Vector2.from_angle(deg_to_rad(a)) * pw * MAX_DRAG * DRAG_TO_SPEED
				for step in range(1, 70):
					var tt := step / 60.0
					var p: Vector2 = from + v * tt + Vector2(0, 0.5 * GRAVITY * tt * tt)
					var q: Vector2 = node.position + (t[1] as Vector2) * tt
					var miss: float = p.distance_to(q)
					if miss < best_miss:
						best_miss = miss
						best = v
		if best_miss < float(t[2]) * 0.6:
			flick(best)
			return
