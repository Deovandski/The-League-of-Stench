extends Minigame
## Flex Laser Gallery (Claude's pitch, approved by Deo): Capitão Fragrância's perfume drones and Doutor Sabonete's
## soap bubbles drift through a hall of mirrors; flexing fires armpit lasers. Deo's choices (issue #7): fixed
## angles; mirrors that bounce a beam once (a hit after a bounce scores double); a double flex that uses the
## pump meter; deodorant sticks and shower heads.
##
## Tap the left side to flex the left arm (a laser up and to the left), the right side for the right arm. Tap
## both sides together for a double flex: both lasers, extra wide, if the pump meter is full enough. The side
## walls are mirrors. Deodorant sticks are thrown at the hero: a laser knocks them away; if one hits, the hero
## is "fresh" and can't fire for 3 s. Now and then a shower head comes down: flexing under the shower also
## makes the hero fresh.
## Keys: Left / Right flex, Up or Space double flex. Controller: d-pad, A double.

const DRONE := preload("res://art/fx/drone.svg")
const BUBBLE := preload("res://art/fx/bubble.svg")
const DEODORANT := preload("res://art/fx/deodorant.svg")
const SHOWER := preload("res://art/fx/shower.svg")

const ANGLE := 0.44  # radians above the horizon, shallow enough to reach the mirrors
const CEILING := 70.0
const WALL := 80.0
const SIDE_COOLDOWN := 0.22
const DOUBLE_WINDOW := 0.15
const DOUBLE_COST := 0.6
const PUMP_REFILL := 0.2
const FRESH_SECONDS := 3.0
const POINTS_DRONE := 150
const POINTS_BUBBLE := 100
const POINTS_STICK := 50

var pump := 1.0
var fresh := 0.0
var targets: Array[Dictionary] = []
var sticks: Array[Dictionary] = []
var beams: Array[Dictionary] = []
var shower_state := ""  # "", "warn", "spray"

var _puppet: HeroPuppet
var _overlay_draw: Node2D
var _shower: Sprite2D
var _shower_t := 0.0
var _until_target := 0.5
var _until_stick := 4.0
var _until_shower := 10.0
var _cool := {-1: 0.0, 1: 0.0}
var _last_press := {-1: -10.0, 1: -10.0}
var _clock := 0.0
var _bot_wait := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	if Router.params.has("seed"):
		_rng.seed = int(Router.params["seed"])
	else:
		_rng.randomize()
	var id := str(Router.params.get("hero", GameData.chosen))
	_puppet = HeroPuppet.new().setup(id if not GameData.hero(id).is_empty() else "suvaco")
	_puppet.scale = Vector2.ONE * 0.55
	_puppet.z_index = 4
	add_child(_puppet)
	_shower = Sprite2D.new()
	_shower.texture = SHOWER
	_shower.visible = false
	_shower.z_index = 6
	add_child(_shower)
	_overlay_draw = Node2D.new()
	_overlay_draw.z_index = 8
	_overlay_draw.draw.connect(_draw_overlay)
	add_child(_overlay_draw)
	get_viewport().size_changed.connect(_layout)
	_layout()
	setup_minigame("laser")


func _layout() -> void:
	var sz := get_viewport_rect().size
	_puppet.position = Vector2(sz.x / 2, sz.y - 20)
	queue_redraw()


func wall_x(side: int) -> float:
	return WALL if side < 0 else get_viewport_rect().size.x - WALL


func _draw() -> void:
	# a purple gym hall of mirrors
	var sz := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, sz), Color("#3a1f5c"))
	for i in 8:
		draw_rect(Rect2(0, sz.y * i / 8.0, sz.x, 2), Color(1, 1, 1, 0.05))
	draw_rect(Rect2(0, sz.y - 40, sz.x, 40), Color("#2a1440"))
	for side in [-1, 1]:
		var x := wall_x(side)
		var panel := Rect2(x - WALL if side < 0 else x, 0, WALL, sz.y)
		draw_rect(panel, Color("#b9d8f0"))
		for k in 5:
			var y := 40.0 + k * (sz.y - 80) / 5.0
			draw_line(Vector2(panel.position.x + 14, y + 20), Vector2(panel.end.x - 14, y + 70), Color(1, 1, 1, 0.8), 6.0)
		draw_rect(panel, UiTheme.INK, false, 5.0)


func armpit(side: int) -> Vector2:
	return _puppet.chest_point() + Vector2(side * 55.0, -40.0)


## A laser's path from the armpit: up and out until a mirror (bounce once) or the ceiling.
func beam_path(side: int) -> PackedVector2Array:
	var p0 := armpit(side)
	var d := Vector2(side * cos(ANGLE), -sin(ANGLE))
	var pts := PackedVector2Array([p0])
	var bounced := false
	for i in 2:
		var w := wall_x(int(signf(d.x)))
		var t_wall := (w - p0.x) / d.x
		var t_ceil := (CEILING - p0.y) / d.y
		if t_wall < t_ceil and not bounced:
			p0 = p0 + d * t_wall
			pts.append(p0)
			d.x = -d.x
			bounced = true
		else:
			pts.append(p0 + d * minf(t_ceil, t_wall))
			break
	return pts


func can_flex() -> bool:
	return running and fresh <= 0.0


func _tick(delta: float) -> void:
	_clock += delta
	pump = minf(1.0, pump + PUMP_REFILL * delta)
	for s in [-1, 1]:
		_cool[s] = maxf(0.0, float(_cool[s]) - delta)
	if fresh > 0.0:
		fresh = maxf(0.0, fresh - delta)
		_puppet.modulate = Color(0.8, 0.92, 1.0) if fresh > 0.0 else Color.WHITE
	var progress := clampf(1.0 - time_left / float(info.get("seconds", 60)), 0.0, 1.0)
	_until_target -= delta
	if _until_target <= 0.0:
		_until_target = lerpf(1.1, 0.55, progress) * _rng.randf_range(0.7, 1.3)
		_spawn_target(progress)
	_until_stick -= delta
	if _until_stick <= 0.0:
		_until_stick = _rng.randf_range(3.5, 6.0)
		_throw_stick()
	_update_shower(delta)
	_move_targets(delta)
	_move_sticks(delta)
	for b in beams.duplicate():
		b["life"] = float(b["life"]) - delta
		if float(b["life"]) <= 0.0:
			beams.erase(b)
	_overlay_draw.queue_redraw()


# ------------------------------------------------------------------------------------------------ targets
func _spawn_target(progress: float) -> void:
	var sz := get_viewport_rect().size
	var drone := _rng.randf() < 0.45
	var dir := -1 if _rng.randf() < 0.5 else 1
	var s := Sprite2D.new()
	s.texture = DRONE if drone else BUBBLE
	s.scale = Vector2(-dir * 0.5, 0.5) if drone else Vector2.ONE * _rng.randf_range(0.55, 0.75)
	if not drone:
		s.modulate = Color(1, 1, 1, 0.9)
	var y := _rng.randf_range(110.0, sz.y - 330.0)
	s.position = Vector2(-60.0 if dir > 0 else sz.x + 60.0, y)
	s.z_index = 3
	add_child(s)
	targets.append({"node": s, "drone": drone, "dir": dir, "y": y, "phase": _rng.randf() * TAU,
		"speed": _rng.randf_range(80.0, 130.0) * (1.0 + progress * 0.6), "r": 45.0 if drone else 40.0 * s.scale.x / 0.65})


func _move_targets(delta: float) -> void:
	var sz := get_viewport_rect().size
	for t in targets.duplicate():
		var s: Sprite2D = t["node"]
		t["phase"] = float(t["phase"]) + delta * 2.0
		s.position.x += float(t["dir"]) * float(t["speed"]) * delta
		s.position.y = float(t["y"]) + sin(float(t["phase"])) * 20.0
		if s.position.x < -90 or s.position.x > sz.x + 90:
			targets.erase(t)
			s.queue_free()


# ------------------------------------------------------------------------------------------------ deodorant and showers
func _throw_stick() -> void:
	var sz := get_viewport_rect().size
	var side := -1 if _rng.randf() < 0.5 else 1
	var s := Sprite2D.new()
	s.texture = DEODORANT
	s.scale = Vector2.ONE * 0.55
	s.z_index = 5
	var from := Vector2(sz.x / 2 + side * (sz.x / 2 - WALL - 30), sz.y - 60)
	s.position = from
	add_child(s)
	sticks.append({"node": s, "from": from, "t": 0.0, "time": _rng.randf_range(1.6, 2.2)})


func _move_sticks(delta: float) -> void:
	var head := _puppet.chest_point() + Vector2(0, -90)
	for k in sticks.duplicate():
		var s: Sprite2D = k["node"]
		k["t"] = float(k["t"]) + delta / float(k["time"])
		var t := float(k["t"])
		s.position = (k["from"] as Vector2).lerp(head, t) + Vector2(0, -320.0 * 4.0 * t * (1.0 - t))
		s.rotation += delta * 8.0
		if t >= 1.0:
			sticks.erase(k)
			s.queue_free()
			_go_fresh(tr("FRESH!"))


func _update_shower(delta: float) -> void:
	_until_shower -= delta
	if shower_state == "" and _until_shower <= 0.0:
		shower_state = "warn"
		_shower_t = 0.9
		_shower.visible = true
		_shower.position = Vector2(_puppet.position.x, -20)
		_shower.create_tween().tween_property(_shower, "position:y", 60.0, 0.4)
	elif shower_state != "":
		_shower_t -= delta
		if _shower_t <= 0.0:
			if shower_state == "warn":
				shower_state = "spray"
				_shower_t = 2.2
			else:
				shower_state = ""
				_until_shower = _rng.randf_range(9.0, 13.0)
				var tw := _shower.create_tween()
				tw.tween_property(_shower, "position:y", -60.0, 0.4)
				tw.tween_callback(func() -> void: _shower.visible = false)


func _go_fresh(word: String) -> void:
	if fresh > 0.0:
		return
	fresh = FRESH_SECONDS
	_word(word, _puppet.chest_point() + Vector2(-60, -200), Color("#bfe8f5"))


# ------------------------------------------------------------------------------------------------ flexing
func flex(side: int) -> void:
	if not running:
		return
	if shower_state == "spray":
		_go_fresh("SPLASH! " + tr("FRESH!"))
		return
	if not can_flex() or float(_cool[side]) > 0.0:
		return
	var double := _clock - float(_last_press[-side]) < DOUBLE_WINDOW and pump >= DOUBLE_COST
	_last_press[side] = _clock
	if double:
		double_flex()
		return
	_cool[side] = SIDE_COOLDOWN
	_puppet.do_action(false)
	_fire(side, false)


func double_flex() -> void:
	if not can_flex() or pump < DOUBLE_COST:
		return
	if shower_state == "spray":
		_go_fresh("SPLASH! " + tr("FRESH!"))
		return
	pump -= DOUBLE_COST
	_puppet.do_action(false)
	_cool[-1] = SIDE_COOLDOWN
	_cool[1] = SIDE_COOLDOWN
	_fire(-1, true)
	_fire(1, true)
	_word(tr("DOUBLE FLEX!"), _puppet.chest_point() + Vector2(-100, -230))


func _fire(side: int, wide: bool) -> void:
	var path := beam_path(side)
	var width := (22.0 if wide else 8.0) * (1.6 if amplified() else 1.0)
	beams.append({"path": path, "width": width, "life": 0.25})
	for i in path.size() - 1:
		var a := path[i]
		var b := path[i + 1]
		var bounced := i > 0
		for t in targets.duplicate():
			var p: Vector2 = (t["node"] as Sprite2D).position
			if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) < float(t["r"]) + width:
				_hit(t, bounced)
		for k in sticks.duplicate():
			var p: Vector2 = (k["node"] as Sprite2D).position
			if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) < 40.0 + width:
				_knock(k)


func _hit(t: Dictionary, bounced: bool) -> void:
	targets.erase(t)
	var s: Sprite2D = t["node"]
	var pts := POINTS_DRONE if t["drone"] else POINTS_BUBBLE
	add_points(pts * (2 if bounced else 1), s.position)
	if bounced:
		_word(tr("MIRROR SHOT!"), s.position + Vector2(-80, -70))
	var tw := s.create_tween().set_parallel()
	if t["drone"]:
		tw.tween_property(s, "rotation", 6.0, 0.7)
		tw.tween_property(s, "position:y", s.position.y + 400, 0.7).set_ease(Tween.EASE_IN)
	else:
		tw.tween_property(s, "scale", s.scale * 1.4, 0.12)
	tw.tween_property(s, "modulate:a", 0.0, 0.25).set_delay(0.1)
	tw.chain().tween_callback(s.queue_free)


func _knock(k: Dictionary) -> void:
	sticks.erase(k)
	var s: Sprite2D = k["node"]
	add_points(POINTS_STICK, s.position)
	var tw := s.create_tween().set_parallel()
	tw.tween_property(s, "position", s.position + Vector2(signf(s.position.x - _puppet.position.x) * 300, -200), 0.5)
	tw.tween_property(s, "modulate:a", 0.0, 0.3).set_delay(0.2)
	tw.chain().tween_callback(s.queue_free)


func _word(text: String, at: Vector2, color := UiTheme.TOXIC) -> void:
	var l := UiTheme.label(text, 32, color, true, 10)
	l.position = at
	l.z_index = 12
	add_child(l)
	var tw := l.create_tween().set_parallel()
	tw.tween_property(l, "position:y", at.y - 40, 0.7)
	tw.tween_property(l, "modulate:a", 0.0, 0.3).set_delay(0.45)
	tw.chain().tween_callback(l.queue_free)


## Lasers, the shower's water, the pump meter and the "fresh" warning.
func _draw_overlay() -> void:
	for b in beams:
		var path: PackedVector2Array = b["path"]
		var a := clampf(float(b["life"]) / 0.25, 0.0, 1.0)
		_overlay_draw.draw_polyline(path, Color(UiTheme.INK, 0.6 * a), float(b["width"]) * 2.0 + 8.0, true)
		_overlay_draw.draw_polyline(path, Color(UiTheme.LIME, a), float(b["width"]) * 2.0, true)
		_overlay_draw.draw_polyline(path, Color(1, 1, 0.85, a), float(b["width"]) * 0.7, true)
	if not running:
		return
	if shower_state == "spray":
		for i in 9:
			var x := _shower.position.x - 40 + i * 10
			var y0 := 90.0 + fmod(Time.get_ticks_msec() / 2.0 + i * 37, 60)
			_overlay_draw.draw_line(Vector2(x, y0), Vector2(x + 2, y0 + 400), Color("#7fd3f0", 0.7), 3.0)
		_overlay_draw.draw_string(UiTheme.FONT_BOLD, Vector2(_shower.position.x + 80, 120), tr("DON'T FLEX!"), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("#7fd3f0"))
	elif shower_state == "warn":
		_overlay_draw.draw_string(UiTheme.FONT_BOLD, Vector2(_shower.position.x + 80, 120), tr("Shower!"), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("#7fd3f0"))
	var r := Rect2(200, 70, 220, 24)
	_overlay_draw.draw_rect(r, Color(0, 0, 0, 0.45))
	_overlay_draw.draw_rect(Rect2(r.position, Vector2(r.size.x * pump, r.size.y)), UiTheme.LIME if pump >= DOUBLE_COST else Color("#8e4fc6"))
	_overlay_draw.draw_line(Vector2(r.position.x + r.size.x * DOUBLE_COST, r.position.y - 4), Vector2(r.position.x + r.size.x * DOUBLE_COST, r.end.y + 4), UiTheme.TOXIC, 3.0)
	_overlay_draw.draw_rect(r, UiTheme.INK, false, 4.0)
	_overlay_draw.draw_string(UiTheme.FONT_BOLD, Vector2(r.end.x + 12, r.end.y - 3), "PUMP", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, UiTheme.CREAM)


func _input(event: InputEvent) -> void:
	if not running:
		return
	var pos = press_position(event)
	if pos != null:
		flex(-1 if (pos as Vector2).x < get_viewport_rect().size.x / 2 else 1)


func _unhandled_input(event: InputEvent) -> void:
	super(event)
	if not running:
		return
	if event.is_action_pressed("ui_left"):
		flex(-1)
	elif event.is_action_pressed("ui_right"):
		flex(1)
	elif event.is_action_pressed("ui_up"):
		double_flex()
	var key: bool = event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).physical_keycode == KEY_SPACE
	var pad: bool = event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_A
	if key or pad:
		double_flex()
		get_viewport().set_input_as_handled()


## The test bot: fires a side when its laser would hit something; both sides with a full pump; never under the
## shower.
func _bot(delta: float) -> void:
	_bot_wait -= delta
	if _bot_wait > 0.0 or not can_flex() or shower_state == "spray":
		return
	var hits := {-1: 0, 1: 0}
	for side in [-1, 1]:
		var path := beam_path(side)
		for i in path.size() - 1:
			for t in targets:
				var p: Vector2 = (t["node"] as Sprite2D).position
				if Geometry2D.get_closest_point_to_segment(p, path[i], path[i + 1]).distance_to(p) < float(t["r"]) + 4.0:
					hits[side] += 1
			for k in sticks:
				var p: Vector2 = (k["node"] as Sprite2D).position
				if Geometry2D.get_closest_point_to_segment(p, path[i], path[i + 1]).distance_to(p) < 40.0:
					hits[side] += 2
	if int(hits[-1]) > 0 and int(hits[1]) > 0 and pump >= DOUBLE_COST:
		double_flex()
		_bot_wait = 0.2
	elif int(hits[-1]) > 0 or int(hits[1]) > 0:
		flex(-1 if int(hits[-1]) >= int(hits[1]) else 1)
		_bot_wait = 0.15
