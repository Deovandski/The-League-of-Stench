extends Minigame
## Breath Freeze Tag (Deo's mother's idea): "Use Super Bafo's breath cone to freeze villains in place while
## avoiding giant flying toothbrushes." Deo's choices (issue #4): both soap minions and perfume drones; tap
## where to breathe; tag rules; tap a toothbrush to swat it.
##
## Villains come from both sides at the hero. Tap anywhere and the hero breathes a cone that way: every villain
## in it freezes for 4 s. So the game is keeping them all frozen.
## Topping up ice that's about to melt (under 2 s left) scores more. An unfrozen villain that reaches the hero stuns them for 2 s. Toothbrushes fly in at head height: tap one to
## swat it; if it hits, the hero panics for 2 s. Either way, no breathing until it wears off.
## Keys: Left / Right breathe at the nearest villain on that side; Space swats. Controller: d-pad / stick, X.

const MINION := preload("res://art/fx/minion.svg")
const DRONE := preload("res://art/fx/drone.svg")
const ICE := preload("res://art/fx/ice.svg")
const BRUSH := preload("res://art/fx/toothbrush.svg")
const CONE := preload("res://art/fx/cone.svg")
const SKYLINE := preload("res://art/fx/skyline.svg")

const FREEZE_SECONDS := 4.0
const STUN_SECONDS := 2.0
const REACH := 520.0
const HALF_WIDTH := 0.42  # radians, about 24 degrees
const BREATH_COOLDOWN := 0.3
const POINTS_FREEZE := 50
const POINTS_REFREEZE := 75
const REFREEZE_WINDOW := 2.0
const POINTS_SWAT := 25
const MAX_VILLAINS := 10

var villains: Array[Dictionary] = []
var brushes: Array[Dictionary] = []
var stunned := 0.0
var frozen_count := 0

var _puppet: HeroPuppet
var _skyline: Sprite2D
var _cooldown := 0.0
var _until_villain := 0.8
var _until_brush := 5.0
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
	_skyline.modulate = Color(0.85, 0.75, 1.0)
	add_child(_skyline)
	var id := str(Router.params.get("hero", GameData.chosen))
	_puppet = HeroPuppet.new().setup(id if not GameData.hero(id).is_empty() else "bafo")
	_puppet.scale = Vector2.ONE * 0.55
	_puppet.z_index = 3
	add_child(_puppet)
	get_viewport().size_changed.connect(_layout)
	_layout()
	setup_minigame("freeze")


func _layout() -> void:
	var sz := get_viewport_rect().size
	_skyline.scale = Vector2(maxf(1.0, sz.x / 1280.0), 1.0)
	_skyline.position = Vector2(0, sz.y - 330)
	_puppet.position = Vector2(sz.x / 2, ground_y())
	queue_redraw()


func ground_y() -> float:
	return get_viewport_rect().size.y - 24.0


func _draw() -> void:
	var sz := get_viewport_rect().size
	# a dusky sky hazy with lilac perfume, and a pavement
	for i in 12:
		draw_rect(Rect2(0, sz.y * i / 12.0, sz.x, sz.y / 12.0 + 1), Color("#2e4d6b").lerp(Color("#a978c8"), float(i) / 12.0))
	draw_rect(Rect2(0, sz.y - 40, sz.x, 40), Color("#5d6b4a"))
	draw_line(Vector2(0, sz.y - 40), Vector2(sz.x, sz.y - 40), UiTheme.INK, 5.0)


func mouth() -> Vector2:
	return _puppet.chest_point() + Vector2(0, -70)


func reach() -> float:
	return REACH * (1.3 if amplified() else 1.0)


func half_width() -> float:
	return HALF_WIDTH * (1.4 if amplified() else 1.0)


func can_breathe() -> bool:
	return running and stunned <= 0.0 and _cooldown <= 0.0


func _tick(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	if stunned > 0.0:
		stunned = maxf(0.0, stunned - delta)
		_puppet.modulate = Color(1, 1, 1) if fmod(stunned, 0.3) < 0.15 else Color(1.0, 0.7, 0.7)
		if stunned <= 0.0:
			_puppet.modulate = Color.WHITE
	var progress := clampf(1.0 - time_left / float(info.get("seconds", 60)), 0.0, 1.0)
	_until_villain -= delta
	if _until_villain <= 0.0:
		_until_villain = lerpf(1.5, 0.7, progress) * _rng.randf_range(0.7, 1.3)
		if villains.size() < MAX_VILLAINS:
			_spawn_villain(progress)
	_until_brush -= delta
	if _until_brush <= 0.0:
		_until_brush = _rng.randf_range(4.5, 7.5) * lerpf(1.0, 0.7, progress)
		_spawn_brush()
	_move_villains(delta)
	_move_brushes(delta)


# ------------------------------------------------------------------------------------------------ villains
func _spawn_villain(progress: float) -> void:
	var sz := get_viewport_rect().size
	var side := -1 if _rng.randf() < 0.5 else 1
	var drone := _rng.randf() < 0.4
	var node := Node2D.new()
	node.z_index = 2
	var body := Sprite2D.new()
	body.texture = DRONE if drone else MINION
	body.scale = Vector2(-side * 0.55, 0.55) if drone else Vector2(0.75, 0.75)
	node.add_child(body)
	var ice := Sprite2D.new()
	ice.texture = ICE
	ice.scale = Vector2(0.62, 0.62) if drone else Vector2(0.72, 0.72)
	ice.visible = false
	node.add_child(ice)
	var y := _rng.randf_range(130.0, sz.y * 0.45) if drone else ground_y() - 50.0
	node.position = Vector2(sz.x / 2 + side * (sz.x / 2 + 80), y)
	add_child(node)
	villains.append({"node": node, "body": body, "ice": ice, "drone": drone, "side": side, "frozen": 0.0,
		"speed": _rng.randf_range(70.0, 110.0) * (1.0 + progress * 0.6) * (1.2 if drone else 1.0), "phase": _rng.randf() * TAU})


func _move_villains(delta: float) -> void:
	var target := mouth()
	for v in villains.duplicate():
		var node: Node2D = v["node"]
		if float(v["frozen"]) > 0.0:
			v["frozen"] = float(v["frozen"]) - delta
			var left := float(v["frozen"])
			# the ice flickers in its last second
			(v["ice"] as Sprite2D).visible = left > 1.0 or fmod(left, 0.2) < 0.12
			if left <= 0.0:
				_thaw(v)
			continue
		v["phase"] = float(v["phase"]) + delta * 6.0
		if v["drone"]:
			var to: Vector2 = target - node.position
			node.position += to.normalized() * float(v["speed"]) * delta
			node.position.y += sin(float(v["phase"])) * 30.0 * delta
			node.rotation = sin(float(v["phase"]) * 0.5) * 0.15
		else:
			node.position.x -= float(v["side"]) * float(v["speed"]) * delta
			node.position.y = ground_y() - 50.0 - absf(sin(float(v["phase"]))) * 8.0
		var reached := absf(node.position.x - _puppet.position.x) < 70.0 if not v["drone"] else node.position.distance_to(target) < 80.0
		if reached:
			_bonk(v)


## Freezes a villain. A fresh freeze scores; topping up one whose ice is about to melt (under REFREEZE_WINDOW
## seconds left) scores more; topping up fresh ice scores nothing (no points for breathing on the same block).
func _freeze(v: Dictionary) -> void:
	var left := float(v["frozen"])
	var points := POINTS_FREEZE if left <= 0.0 else (POINTS_REFREEZE if left < REFREEZE_WINDOW else 0)
	if left <= 0.0:
		frozen_count += 1
	v["frozen"] = FREEZE_SECONDS
	(v["ice"] as Sprite2D).visible = true
	(v["body"] as Sprite2D).modulate = Color(0.7, 0.9, 1.0)
	(v["node"] as Node2D).rotation = 0.0
	if points > 0:
		add_points(points, (v["node"] as Node2D).position + Vector2(0, -60))


func _thaw(v: Dictionary) -> void:
	v["frozen"] = 0.0
	(v["ice"] as Sprite2D).visible = false
	(v["body"] as Sprite2D).modulate = Color.WHITE


## An unfrozen villain reached the hero: stunned, and the villain bounces back.
func _bonk(v: Dictionary) -> void:
	var node: Node2D = v["node"]
	var back := Vector2(float(v["side"]) * 280.0, -40.0 if v["drone"] else 0.0)
	var tw := node.create_tween()
	tw.tween_property(node, "position", node.position + back, 0.35).set_ease(Tween.EASE_OUT)
	_stun("BONK!")


func _stun(word: String) -> void:
	if stunned > 0.0:
		return
	stunned = STUN_SECONDS
	_word(word, mouth() + Vector2(-60, -120), Color("#ff8a8a"))


# ------------------------------------------------------------------------------------------------ toothbrushes
func _spawn_brush() -> void:
	var sz := get_viewport_rect().size
	var side := -1 if _rng.randf() < 0.5 else 1
	var s := Sprite2D.new()
	s.texture = BRUSH
	s.scale = Vector2(side * 0.75, 0.75)
	s.position = Vector2(sz.x / 2 + side * (sz.x / 2 + 140), mouth().y + _rng.randf_range(-40, 40))
	s.z_index = 4
	add_child(s)
	brushes.append({"node": s, "side": side, "speed": _rng.randf_range(210.0, 270.0), "phase": 0.0})


func _move_brushes(delta: float) -> void:
	var target := mouth()
	for b in brushes.duplicate():
		var s: Sprite2D = b["node"]
		b["phase"] = float(b["phase"]) + delta * 5.0
		s.position.x -= float(b["side"]) * float(b["speed"]) * delta
		s.position.y = lerpf(s.position.y, target.y, delta * 0.8) + sin(float(b["phase"])) * 40.0 * delta
		s.rotation = sin(float(b["phase"])) * 0.12
		if s.position.distance_to(target) < 80.0:
			brushes.erase(b)
			s.queue_free()
			_stun("AAAH!")


func swat(b: Dictionary) -> void:
	brushes.erase(b)
	var s: Sprite2D = b["node"]
	add_points(POINTS_SWAT, s.position)
	_word("SWAT!", s.position + Vector2(-40, -70))
	var tw := s.create_tween().set_parallel()
	tw.tween_property(s, "rotation", float(b["side"]) * 8.0, 0.7)
	tw.tween_property(s, "position", s.position + Vector2(float(b["side"]) * 300.0, -400.0), 0.7)
	tw.tween_property(s, "modulate:a", 0.0, 0.3).set_delay(0.4)
	tw.chain().tween_callback(s.queue_free)


func _brush_at(pos: Vector2) -> Dictionary:
	for b in brushes:
		if (b["node"] as Sprite2D).position.distance_to(pos) < 90.0:
			return b
	return {}


# ------------------------------------------------------------------------------------------------ breathing
## Breathe a cone toward a point: every villain inside freezes (or stays frozen longer).
func breathe_at(point: Vector2) -> void:
	if not can_breathe():
		if running and stunned > 0.0:
			_word("…", mouth() + Vector2(-10, -90), UiTheme.CREAM)
		return
	_cooldown = BREATH_COOLDOWN
	var from := mouth()
	var dir := (point - from).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2.RIGHT
	_puppet.scale.x = absf(_puppet.scale.x) * (1.0 if dir.x >= 0.0 else -1.0)
	_puppet.do_action(false)
	var k := Sprite2D.new()
	k.texture = CONE
	k.centered = false
	k.offset = Vector2(-4, -110)
	k.position = from
	k.rotation = dir.angle()
	k.scale = Vector2(0.1, 0.2)
	k.modulate = Color(0.8, 1.0, 1.0, 0.42)
	k.z_index = 5
	add_child(k)
	var target_scale := Vector2(reach() / 316.0, tan(half_width()) * reach() * 2.0 / 220.0)
	var tw := k.create_tween()
	tw.tween_property(k, "scale", target_scale, 0.16).set_ease(Tween.EASE_OUT)
	tw.tween_property(k, "modulate:a", 0.0, 0.3)
	tw.tween_callback(k.queue_free)
	for v in villains:
		var to: Vector2 = (v["node"] as Node2D).position - from
		if to.length() < reach() and absf(angle_difference(to.angle(), dir.angle())) < half_width() + 0.08:
			_freeze(v)


## The villain a keyboard or controller breath goes for on one side: an unfrozen one first, then the one
## closest to thawing.
func target_on_side(side: int) -> Dictionary:
	var best := {}
	var best_cost := INF
	for v in villains:
		var node: Node2D = v["node"]
		if signf(node.position.x - _puppet.position.x) != float(side):
			continue
		var cost := node.position.distance_to(mouth()) + (float(v["frozen"]) * 400.0)
		if cost < best_cost:
			best_cost = cost
			best = v
	return best


func _word(text: String, at: Vector2, color := UiTheme.TOXIC) -> void:
	var l := UiTheme.label(text, 36, color, true, 10)
	l.position = at
	l.z_index = 12
	l.rotation = randf_range(-0.2, 0.2)
	add_child(l)
	var tw := l.create_tween().set_parallel()
	tw.tween_property(l, "position:y", at.y - 40, 0.7)
	tw.tween_property(l, "modulate:a", 0.0, 0.3).set_delay(0.45)
	tw.chain().tween_callback(l.queue_free)


func _input(event: InputEvent) -> void:
	if not running:
		return
	var pos = press_position(event)
	if pos == null:
		return
	var b := _brush_at(pos)
	if not b.is_empty():
		swat(b)
	else:
		breathe_at(pos)


func _unhandled_input(event: InputEvent) -> void:
	super(event)
	if not running:
		return
	for side in [-1, 1]:
		if event.is_action_pressed("ui_left" if side < 0 else "ui_right"):
			var v := target_on_side(side)
			breathe_at((v["node"] as Node2D).position if not v.is_empty() else mouth() + Vector2(side * 300, 0))
			get_viewport().set_input_as_handled()
			return
	var swat_key: bool = event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).physical_keycode == KEY_SPACE
	var swat_pad: bool = event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_X
	if (swat_key or swat_pad) and not brushes.is_empty():
		var nearest: Dictionary = brushes[0]
		for b in brushes:
			if (b["node"] as Sprite2D).position.distance_to(mouth()) < (nearest["node"] as Sprite2D).position.distance_to(mouth()):
				nearest = b
		swat(nearest)
		get_viewport().set_input_as_handled()


## The test bot: swat close toothbrushes, then breathe at the most urgent villain (unfrozen and close first,
## frozen ones about to thaw next).
func _bot(delta: float) -> void:
	_bot_wait -= delta
	if _bot_wait > 0.0:
		return
	for b in brushes:
		if (b["node"] as Sprite2D).position.distance_to(mouth()) < 420.0:
			swat(b)
			_bot_wait = 0.15
			return
	if not can_breathe():
		return
	var best := {}
	var best_cost := INF
	for v in villains:
		var d := (v["node"] as Node2D).position.distance_to(mouth())
		if d > reach():
			continue
		var cost := d if float(v["frozen"]) <= 0.0 else 600.0 + float(v["frozen"]) * 300.0
		if cost < best_cost:
			best_cost = cost
			best = v
	if not best.is_empty() and (float(best["frozen"]) <= 0.0 or float(best["frozen"]) < 1.2):
		breathe_at((best["node"] as Node2D).position)
		_bot_wait = 0.2
