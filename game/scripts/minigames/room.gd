extends Minigame
## Room Clearer (Deo's mother's idea): "Clear a crowded room of villains before the timer runs out while dodging
## fans and air fresheners." Deo's choices (issue #6): side view, the hero stands still in the middle of a
## perfume shop; tap to puff; fans and air fresheners fight the clouds; five waves; Super Bufa and Super Chulé
## (home turf for both) each use their own move.
##
## Soap minions come in through the doors on both sides and wander the shop. Tap anywhere to puff a stink cloud
## there (three puffs, they recharge). A minion that stays in a cloud for a second faints and is carried out.
## Clear five waves; finishing early gives a time bonus. Fans blow clouds away and air fresheners shrink them:
## tap one to break it.
## Super Bufa jetpacks over the fan blasts, so fans can't blow his clouds. Super Chulé's stink rings roll
## along the floor: low, wide clouds that keep moving.
## Keys: Left/Right move the target, Space puffs, X breaks the nearest fan or freshener. Controller: stick, A, X.

const MINION := preload("res://art/fx/minion.svg")
const FAN := preload("res://art/fx/fan.svg")
const FRESHENER := preload("res://art/fx/freshener.svg")

const WAVES := 5
const MAX_PUFFS := 3
const PUFF_RECHARGE := 1.1
const FAINT_AFTER := 1.0
const CLOUD_LIFE := 4.0
const POINTS_FAINT := 200
const POINTS_BREAK := 25
const POINTS_WAVE := 200
const POINTS_PER_SECOND_LEFT := 50

var wave := 0
var puffs := float(MAX_PUFFS)
var minions: Array[Dictionary] = []
var clouds: Array[Dictionary] = []
var hazards: Array[Dictionary] = []
var fainted := 0

var _puppet: HeroPuppet
var _overlay_draw: Node2D
var _to_spawn := 0
var _until_spawn := 0.0
var _until_hazard := 6.0
var _between_waves := 0.0
var _target_x := 640.0
var _bot_wait := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	if Router.params.has("seed"):
		_rng.seed = int(Router.params["seed"])
	else:
		_rng.randomize()
	var id := str(Router.params.get("hero", GameData.chosen))
	_puppet = HeroPuppet.new().setup(id if not GameData.hero(id).is_empty() else "bufa")
	_puppet.scale = Vector2.ONE * 0.5
	_puppet.z_index = 4
	add_child(_puppet)
	_overlay_draw = Node2D.new()
	_overlay_draw.z_index = 9
	_overlay_draw.draw.connect(_draw_overlay)
	add_child(_overlay_draw)
	get_viewport().size_changed.connect(_layout)
	_layout()
	setup_minigame("room")


func _layout() -> void:
	var sz := get_viewport_rect().size
	_puppet.position = Vector2(sz.x / 2, floor_y())
	_target_x = sz.x / 2
	queue_redraw()


func floor_y() -> float:
	return get_viewport_rect().size.y - 30.0


func room_left() -> float:
	return 110.0


func room_right() -> float:
	return get_viewport_rect().size.x - 110.0


func _draw() -> void:
	# a fancy perfume shop: pink walls, shelves of perfume bottles, a door on each side, a wooden floor
	var sz := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, sz), Color("#f3d6e8"))
	var r := RandomNumberGenerator.new()
	r.seed = 21
	for shelf in 3:
		var y := 150.0 + shelf * 120.0
		draw_rect(Rect2(room_left() + 40, y, sz.x - 2 * room_left() - 80, 10), Color("#b98a5e"))
		draw_rect(Rect2(room_left() + 40, y, sz.x - 2 * room_left() - 80, 10), UiTheme.INK, false, 3.0)
		var x := room_left() + 60.0
		while x < sz.x - room_left() - 80:
			var w := r.randf_range(18, 30)
			var h := r.randf_range(30, 56)
			var c := Color.from_hsv(r.randf_range(0.7, 0.98), 0.35, 1.0)
			draw_rect(Rect2(x, y - h, w, h), c)
			draw_rect(Rect2(x, y - h, w, h), UiTheme.INK, false, 2.5)
			draw_rect(Rect2(x + w * 0.3, y - h - 8, w * 0.4, 8), Color("#e8c94a"))
			x += w + r.randf_range(10, 30)
	for side: float in [0.0, 1.0]:
		var dx: float = side * (sz.x - 100)
		draw_rect(Rect2(dx, floor_y() - 230, 100, 230), Color("#6b4a2b"))
		draw_rect(Rect2(dx, floor_y() - 230, 100, 230), UiTheme.INK, false, 4.0)
	draw_rect(Rect2(0, floor_y(), sz.x, sz.y - floor_y()), Color("#c99b62"))
	draw_line(Vector2(0, floor_y()), Vector2(sz.x, floor_y()), UiTheme.INK, 5.0)


# ------------------------------------------------------------------------------------------------ waves
func _start() -> void:
	_next_wave()


func _next_wave() -> void:
	wave += 1
	_to_spawn = 3 + wave * 2
	_until_spawn = 0.3
	_banner(tr("WAVE %d!") % wave)


func _tick(delta: float) -> void:
	puffs = minf(float(MAX_PUFFS), puffs + delta / PUFF_RECHARGE)
	if _to_spawn > 0:
		_until_spawn -= delta
		if _until_spawn <= 0.0:
			_until_spawn = _rng.randf_range(0.25, 0.6)
			_to_spawn -= 1
			_spawn_minion()
	elif minions.is_empty() and _between_waves <= 0.0 and running:
		add_points(POINTS_WAVE, Vector2(get_viewport_rect().size.x / 2, 140))
		if wave >= WAVES:
			var bonus := int(ceil(time_left)) * POINTS_PER_SECOND_LEFT
			if bonus > 0:
				add_points(bonus, Vector2(get_viewport_rect().size.x / 2, 200))
			if Router.params.get("quit", "") == "1":
				print("ROOM cleared with %.1f s left" % time_left)
			end_now("ROOM CLEARED!")
			return
		_between_waves = 1.2
	if _between_waves > 0.0:
		_between_waves -= delta
		if _between_waves <= 0.0:
			_next_wave()
	_until_hazard -= delta
	if _until_hazard <= 0.0:
		_until_hazard = _rng.randf_range(5.0, 8.0)
		_spawn_hazard()
	_update_hazards(delta)
	_update_clouds(delta)
	_update_minions(delta)
	_overlay_draw.queue_redraw()


func _banner(text: String) -> void:
	var l := UiTheme.title(text, 60, UiTheme.TOXIC)
	l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	l.position.y = 110
	l.z_index = 20
	add_child(l)
	var tw := l.create_tween()
	tw.tween_interval(0.9)
	tw.tween_property(l, "modulate:a", 0.0, 0.3)
	tw.tween_callback(l.queue_free)


# ------------------------------------------------------------------------------------------------ minions
func _spawn_minion() -> void:
	var sz := get_viewport_rect().size
	var from_left := _rng.randf() < 0.5
	var s := Sprite2D.new()
	s.texture = MINION
	s.scale = Vector2.ONE * 0.6
	s.z_index = 3
	s.position = Vector2(50.0 if from_left else sz.x - 50.0, floor_y() - 42.0)
	add_child(s)
	minions.append({"node": s, "target": _rng.randf_range(room_left() + 40, room_right() - 40), "wait": 0.0,
		"speed": _rng.randf_range(60.0, 100.0) * (1.0 + wave * 0.08), "exposure": 0.0, "phase": _rng.randf() * TAU})


func _update_minions(delta: float) -> void:
	for m in minions.duplicate():
		var s: Sprite2D = m["node"]
		var inside := false
		for c in clouds:
			if _in_cloud(c, s.position):
				inside = true
				break
		m["exposure"] = float(m["exposure"]) + delta if inside else maxf(0.0, float(m["exposure"]) - delta * 0.5)
		s.modulate = Color.WHITE.lerp(Color(0.75, 1.0, 0.5), clampf(float(m["exposure"]) / FAINT_AFTER, 0.0, 1.0))
		if float(m["exposure"]) >= FAINT_AFTER:
			_faint(m)
			continue
		if float(m["wait"]) > 0.0:
			m["wait"] = float(m["wait"]) - delta
			continue
		var to := float(m["target"]) - s.position.x
		if absf(to) < 6.0:
			m["wait"] = _rng.randf_range(0.3, 1.2)
			m["target"] = _rng.randf_range(room_left() + 40, room_right() - 40)
			continue
		m["phase"] = float(m["phase"]) + delta * 10.0
		s.position.x += signf(to) * float(m["speed"]) * delta
		s.position.y = floor_y() - 42.0 - absf(sin(float(m["phase"]))) * 6.0
		s.scale.x = absf(s.scale.x) * (-1.0 if to < 0 else 1.0)


## A minion faints: it tips over, and is carried out through the nearest door.
func _faint(m: Dictionary) -> void:
	minions.erase(m)
	fainted += 1
	var s: Sprite2D = m["node"]
	add_points(POINTS_FAINT, s.position + Vector2(0, -60))
	var door := -80.0 if s.position.x < get_viewport_rect().size.x / 2 else get_viewport_rect().size.x + 80.0
	var tw := s.create_tween()
	tw.tween_property(s, "rotation", PI / 2 * signf(s.position.x - door), 0.25)
	tw.parallel().tween_property(s, "position:y", floor_y() - 26.0, 0.25)
	tw.tween_interval(0.3)
	tw.tween_property(s, "position:x", door, 0.9).set_ease(Tween.EASE_IN)
	tw.tween_callback(s.queue_free)


# ------------------------------------------------------------------------------------------------ clouds
func _style() -> String:
	return "rings" if _puppet.hero_id == "chule" else ("jetpack" if _puppet.hero_id == "bufa" else "cloud")


## Puff a stink cloud at x (the floor height decides y): Chulé's is a low, wide ring that rolls along the floor.
func puff_at(point: Vector2) -> void:
	if not running or puffs < 1.0:
		return
	puffs -= 1.0
	var x := clampf(point.x, room_left(), room_right())
	var y := clampf(point.y, floor_y() - 260.0, floor_y() - 60.0)
	_puppet.scale.x = absf(_puppet.scale.x) * (1.0 if x >= _puppet.position.x else -1.0)
	_puppet.do_action(false)
	var style := _style()
	var s := Sprite2D.new()
	s.texture = HeroPuppet.CLOUD
	s.z_index = 5
	s.modulate = Color(1, 1, 1, 0.8)
	var rx := 120.0
	var ry := 95.0
	if style == "rings":
		rx = 210.0
		ry = 60.0
		y = floor_y() - 50.0
	s.position = _puppet.chest_point()
	s.scale = Vector2(0.15, 0.15)
	add_child(s)
	var c := {"node": s, "pos": Vector2(x, y), "rx": rx, "ry": ry, "grow": 0.0, "life": CLOUD_LIFE, "style": style,
		"roll": signf(x - _puppet.position.x) * 60.0 if style == "rings" else 0.0}
	clouds.append(c)
	var tw := s.create_tween()
	tw.tween_property(s, "position", Vector2(x, y), 0.25).set_ease(Tween.EASE_OUT)


func _update_clouds(delta: float) -> void:
	var sz := get_viewport_rect().size
	for c in clouds.duplicate():
		var s: Sprite2D = c["node"]
		c["grow"] = minf(1.0, float(c["grow"]) + delta * 1.6)
		c["life"] = float(c["life"]) - delta
		var p: Vector2 = c["pos"]
		p.x += float(c["roll"]) * delta
		for h in hazards:
			if h["kind"] == "fan" and float(h["on"]) > 0.0 and c["style"] != "jetpack" and absf(p.y - float(h["y"])) < 170.0:
				p.x += float(h["dir"]) * 220.0 * delta
			if h["kind"] == "freshener" and float(h["spray"]) > 0.0 and p.distance_to((h["node"] as Sprite2D).position) < 260.0:
				c["life"] = float(c["life"]) - delta * 2.0
		c["pos"] = p
		var k := float(c["grow"]) * clampf(float(c["life"]) / 1.0, 0.0, 1.0)
		s.position = s.position.lerp(p, minf(1.0, delta * 10.0))
		s.scale = Vector2(float(c["rx"]) / 110.0, float(c["ry"]) / 90.0) * maxf(0.15, k)
		if float(c["life"]) <= 0.0 or p.x < -100 or p.x > sz.x + 100:
			clouds.erase(c)
			s.queue_free()


func _in_cloud(c: Dictionary, p: Vector2) -> bool:
	var k := float(c["grow"]) * clampf(float(c["life"]) / 1.0, 0.0, 1.0)
	if k < 0.3:
		return false
	var d := p - (c["pos"] as Vector2)
	var rx := float(c["rx"]) * k
	var ry := float(c["ry"]) * k + 40.0
	return (d.x * d.x) / (rx * rx) + (d.y * d.y) / (ry * ry) <= 1.0


# ------------------------------------------------------------------------------------------------ fans and air fresheners
func _spawn_hazard() -> void:
	var sz := get_viewport_rect().size
	var fan := _rng.randf() < 0.5
	var s := Sprite2D.new()
	s.z_index = 6
	if fan:
		var left := _rng.randf() < 0.5
		s.texture = FAN
		s.scale = Vector2(0.65 if left else -0.65, 0.65)
		s.position = Vector2(room_left() + 10.0 if left else room_right() - 10.0, floor_y() - 70.0)
		hazards.append({"node": s, "kind": "fan", "dir": 1.0 if left else -1.0, "y": floor_y() - 110.0, "on": 0.0, "life": 8.0, "spin": 0.0})
	else:
		s.texture = FRESHENER
		s.scale = Vector2.ONE * 0.55
		s.position = Vector2(_rng.randf_range(room_left() + 60, room_right() - 60), floor_y() - 44.0)
		hazards.append({"node": s, "kind": "freshener", "spray": 0.0, "until": 0.8, "life": 8.0})
	s.modulate.a = 0.0
	add_child(s)
	s.create_tween().tween_property(s, "modulate:a", 1.0, 0.3)


func _update_hazards(delta: float) -> void:
	for h in hazards.duplicate():
		var s: Sprite2D = h["node"]
		h["life"] = float(h["life"]) - delta
		if h["kind"] == "fan":
			h["on"] = 1.0 if float(h["life"]) < 7.2 else 0.0
			s.rotation = sin(Time.get_ticks_msec() / 40.0) * 0.03 * float(h["on"])
		else:
			h["until"] = float(h["until"]) - delta
			h["spray"] = maxf(0.0, float(h["spray"]) - delta)
			if float(h["until"]) <= 0.0:
				h["until"] = 1.5
				h["spray"] = 0.6
				_word("PSSST!", s.position + Vector2(-40, -110), Color("#d9b8ff"))
		if float(h["life"]) <= 0.0:
			hazards.erase(h)
			s.queue_free()


func break_hazard(h: Dictionary) -> void:
	hazards.erase(h)
	var s: Sprite2D = h["node"]
	add_points(POINTS_BREAK, s.position + Vector2(0, -80))
	_word("BONK!", s.position + Vector2(-40, -120))
	var tw := s.create_tween().set_parallel()
	tw.tween_property(s, "rotation", 2.5, 0.5)
	tw.tween_property(s, "position:y", s.position.y + 40, 0.5)
	tw.tween_property(s, "modulate:a", 0.0, 0.3).set_delay(0.3)
	tw.chain().tween_callback(s.queue_free)


func _hazard_at(p: Vector2) -> Dictionary:
	for h in hazards:
		var s: Sprite2D = h["node"]
		if s.position.distance_to(p) < 90.0:
			return h
	return {}


func _word(text: String, at: Vector2, color := UiTheme.TOXIC) -> void:
	var l := UiTheme.label(text, 32, color, true, 10)
	l.position = at
	l.z_index = 12
	add_child(l)
	var tw := l.create_tween().set_parallel()
	tw.tween_property(l, "position:y", at.y - 40, 0.7)
	tw.tween_property(l, "modulate:a", 0.0, 0.3).set_delay(0.45)
	tw.chain().tween_callback(l.queue_free)


## Puffs left, the wave, fan blasts and the keyboard target.
func _draw_overlay() -> void:
	if not running:
		return
	for i in MAX_PUFFS:
		var full := puffs >= i + 1
		var c := Vector2(230 + i * 46, 86)
		_overlay_draw.draw_circle(c, 18, UiTheme.LIME if full else Color(0, 0, 0, 0.35))
		_overlay_draw.draw_arc(c, 18, 0, TAU, 24, UiTheme.INK, 3.0, true)
	_overlay_draw.draw_string(UiTheme.FONT_BOLD, Vector2(370, 95), tr("Wave %d / %d") % [mini(wave, WAVES), WAVES], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, UiTheme.INK)
	for h in hazards:
		if h["kind"] == "fan" and float(h["on"]) > 0.0:
			var x0: float = (h["node"] as Sprite2D).position.x
			for i in 4:
				var y := float(h["y"]) - 60 + i * 40
				var x := x0 + float(h["dir"]) * (80 + fmod(Time.get_ticks_msec() / 3.0 + i * 70, 400))
				_overlay_draw.draw_line(Vector2(x, y), Vector2(x + float(h["dir"]) * 60, y), Color(1, 1, 1, 0.7), 4.0)
	_overlay_draw.draw_line(Vector2(_target_x, floor_y() - 20), Vector2(_target_x, floor_y() + 6), Color(UiTheme.INK, 0.5), 5.0)


func _input(event: InputEvent) -> void:
	if not running:
		return
	var pos = press_position(event)
	if pos == null:
		return
	var h := _hazard_at(pos)
	if not h.is_empty():
		break_hazard(h)
	else:
		_target_x = (pos as Vector2).x
		puff_at(pos)


func _unhandled_input(event: InputEvent) -> void:
	super(event)
	if not running:
		return
	if event.is_action_pressed("ui_left", true):
		_target_x = maxf(room_left(), _target_x - 40)
	elif event.is_action_pressed("ui_right", true):
		_target_x = minf(room_right(), _target_x + 40)
	var puff_key: bool = event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).physical_keycode == KEY_SPACE
	var puff_pad: bool = event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_A
	if puff_key or puff_pad:
		puff_at(Vector2(_target_x, floor_y() - 100))
		get_viewport().set_input_as_handled()
	var break_key: bool = event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).physical_keycode == KEY_X
	var break_pad: bool = event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_X
	if (break_key or break_pad) and not hazards.is_empty():
		var nearest: Dictionary = hazards[0]
		for h in hazards:
			if absf((h["node"] as Sprite2D).position.x - _target_x) < absf((nearest["node"] as Sprite2D).position.x - _target_x):
				nearest = h
		break_hazard(nearest)
		get_viewport().set_input_as_handled()


## The test bot: breaks fans and fresheners, then puffs where the most minions not yet in a cloud are.
func _bot(delta: float) -> void:
	_bot_wait -= delta
	if _bot_wait > 0.0:
		return
	if not hazards.is_empty():
		break_hazard(hazards[0])
		_bot_wait = 0.3
		return
	if puffs < 1.0 or minions.is_empty():
		return
	var best_x := 0.0
	var best_n := 0
	for m in minions:
		var x: float = (m["node"] as Sprite2D).position.x
		var n := 0
		for o in minions:
			var ox: float = (o["node"] as Sprite2D).position.x
			if absf(ox - x) < 110.0 and float(o["exposure"]) < 0.3:
				n += 1
		var covered := false
		for c in clouds:
			if _in_cloud(c, Vector2(x, floor_y() - 42.0)):
				covered = true
		if n > best_n and not covered:
			best_n = n
			best_x = x
	if best_n > 0:
		puff_at(Vector2(best_x, floor_y() - 90.0))
		_bot_wait = 0.25
