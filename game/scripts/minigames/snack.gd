extends Minigame
## Handstand Snack Guard (Claude's pitch, approved by Deo): Doutor Sabonete's soap minions sneak into Mount
## Trashmore to scrub the team's snack pile clean. Deo's choices (issue #8): drag to keep the handstand
## balanced; tap a minion to spray it; a snack meter (the round ends if the snacks are scrubbed clean) and
## dizzy spells; in Fifi's own game, Super Bufa runs by as the power-up.
##
## The hero holds a handstand and keeps tipping over: drag left and right to lean back to the middle. Tap a
## minion to spray it. Minions at the snack pile scrub bites off the snack meter. Lean too far and the hero gets
## dizzy for 3 s: the spray goes everywhere, snacks included (Fifi's funny moment), then they recover.
## Keys: hold Left / Right to lean, Space sprays the minion closest to the snacks. Controller: stick, A.

const MINION := preload("res://art/fx/minion.svg")
const SNACKS := preload("res://art/fx/snacks.svg")

const TIP := 1.6            # how fast a lean grows on its own
const WOBBLE := 0.55        # random nudges
const DRAG_PUSH := 0.012    # lean speed per pixel dragged
const KEY_PUSH := 2.6       # lean speed per second while a key is held
const DIZZY_AT := 0.62      # radians
const DIZZY_SECONDS := 3.0
const SCRUB_PER_SECOND := 0.035
const SPRAY_COOLDOWN := 0.25
const POINTS_SPRAY := 150

var lean := 0.0
var lean_speed := 0.0
var snacks := 1.0
var dizzy := 0.0
var minions: Array[Dictionary] = []

var _puppet: HeroPuppet
var _pile: Sprite2D
var _overlay_draw: Node2D
var _cooldown := 0.0
var _until_minion := 0.8
var _until_wild := 0.0
var _keys := 0.0
var _rng := RandomNumberGenerator.new()
var _bot_wait := 0.0


func _ready() -> void:
	if Router.params.has("seed"):
		_rng.seed = int(Router.params["seed"])
	else:
		_rng.randomize()
	var id := str(Router.params.get("hero", GameData.chosen))
	if GameData.hero(id).is_empty():
		id = "fifi"
	if id == "fifi":
		helper_id = "bufa"
	_pile = Sprite2D.new()
	_pile.texture = SNACKS
	_pile.z_index = 2
	add_child(_pile)
	_puppet = HeroPuppet.new().setup(id)
	_puppet.scale = Vector2.ONE * (0.6 if id == "fifi" else 0.42)
	_puppet.set_handstand(true)
	_puppet.z_index = 4
	add_child(_puppet)
	_overlay_draw = Node2D.new()
	_overlay_draw.z_index = 9
	_overlay_draw.draw.connect(_draw_overlay)
	add_child(_overlay_draw)
	get_viewport().size_changed.connect(_layout)
	_layout()
	setup_minigame("snack")


func _layout() -> void:
	var sz := get_viewport_rect().size
	_pile.position = Vector2(sz.x / 2 + 170, floor_y() - 70)
	_puppet.position = Vector2(sz.x / 2 - 90, floor_y())
	queue_redraw()


func floor_y() -> float:
	return get_viewport_rect().size.y - 34.0


func _draw() -> void:
	# inside Mount Trashmore: a crooked treehouse of planks, trash cans, an old mattress and a broken fan
	var sz := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, sz), Color("#5b4630"))
	var r := RandomNumberGenerator.new()
	r.seed = 8
	for i in 14:
		var y := i * sz.y / 14.0
		draw_rect(Rect2(0, y, sz.x, sz.y / 14.0 - 4), Color("#6b5238").lerp(Color("#7a5d40"), r.randf()))
	draw_rect(Rect2(60, floor_y() - 150, 220, 120), Color("#d9c7e8"))
	draw_rect(Rect2(60, floor_y() - 150, 220, 120), UiTheme.INK, false, 4.0)
	for k in 4:
		draw_line(Vector2(80 + k * 50, floor_y() - 140), Vector2(80 + k * 50, floor_y() - 40), Color(UiTheme.INK, 0.3), 3.0)
	for x in [sz.x - 200.0, sz.x - 110.0]:
		draw_rect(Rect2(x, floor_y() - 120, 70, 120), Color("#7f8c8d"))
		draw_rect(Rect2(x - 6, floor_y() - 132, 82, 16), Color("#95a5a6"))
		draw_rect(Rect2(x, floor_y() - 120, 70, 120), UiTheme.INK, false, 4.0)
	draw_rect(Rect2(0, floor_y(), sz.x, sz.y - floor_y()), Color("#3d2b1a"))
	draw_line(Vector2(0, floor_y()), Vector2(sz.x, floor_y()), UiTheme.INK, 5.0)


# ------------------------------------------------------------------------------------------------ balance
func _tick(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	if dizzy > 0.0:
		dizzy = maxf(0.0, dizzy - delta)
		lean = sin(dizzy * 14.0) * 0.4
		_until_wild -= delta
		if _until_wild <= 0.0:
			_until_wild = 0.45
			_wild_spray()
		if dizzy <= 0.0:
			lean = 0.0
			lean_speed = 0.0
	else:
		lean_speed += (lean * TIP + _rng.randf_range(-1.0, 1.0) * WOBBLE) * delta
		lean_speed += _keys * KEY_PUSH * delta
		lean_speed *= 0.985
		lean += lean_speed * delta
		if absf(lean) > DIZZY_AT:
			_go_dizzy()
	_puppet.rotation = lean
	var progress := clampf(1.0 - time_left / float(info.get("seconds", 60)), 0.0, 1.0)
	_until_minion -= delta
	if _until_minion <= 0.0:
		_until_minion = lerpf(1.4, 0.65, progress) * _rng.randf_range(0.7, 1.3)
		_spawn_minion(progress)
	_move_minions(delta)
	if snacks <= 0.0:
		end_now("SNACKS SCRUBBED CLEAN!")
		return
	_overlay_draw.queue_redraw()


## Leans the hero back toward the middle (drag, keys, the bot).
func push(amount: float) -> void:
	if dizzy <= 0.0:
		lean_speed += amount


func _go_dizzy() -> void:
	dizzy = DIZZY_SECONDS
	_until_wild = 0.1
	_word(tr("DIZZY!"), _puppet.position + Vector2(-60, -230), Color("#ff8a8a"))


## While dizzy, the spray goes everywhere, snacks included.
func _wild_spray() -> void:
	var hit_snacks := _rng.randf() < 0.5
	var to := _pile.position if hit_snacks else Vector2(_rng.randf_range(100, get_viewport_rect().size.x - 100), _rng.randf_range(150, floor_y() - 100))
	_spray_trail(to)
	if hit_snacks:
		snacks = maxf(0.0, snacks - 0.04)
		_word(tr("NOT THE SNACKS!"), _pile.position + Vector2(-110, -120), Color("#ff8a8a"))


# ------------------------------------------------------------------------------------------------ minions
func _spawn_minion(progress: float) -> void:
	var sz := get_viewport_rect().size
	var from_left := _rng.randf() < 0.45
	var s := Sprite2D.new()
	s.texture = MINION
	s.scale = Vector2.ONE * 0.55
	s.z_index = 3
	s.position = Vector2(-60.0 if from_left else sz.x + 60.0, floor_y() - 38.0)
	add_child(s)
	minions.append({"node": s, "speed": _rng.randf_range(70.0, 110.0) * (1.0 + progress * 0.6), "phase": _rng.randf() * TAU,
		"stop": _pile.position.x + _rng.randf_range(-100.0, 100.0), "scrubbing": false})


func _move_minions(delta: float) -> void:
	for m in minions:
		var s: Sprite2D = m["node"]
		m["phase"] = float(m["phase"]) + delta * 10.0
		var to := float(m["stop"]) - s.position.x
		if absf(to) > 6.0:
			s.position.x += signf(to) * float(m["speed"]) * delta
			s.position.y = floor_y() - 38.0 - absf(sin(float(m["phase"]))) * 6.0
			s.scale.x = absf(s.scale.x) * signf(to)
		else:
			m["scrubbing"] = true
			s.rotation = sin(float(m["phase"]) * 1.5) * 0.15
			snacks = maxf(0.0, snacks - SCRUB_PER_SECOND * delta)


func spray(m: Dictionary) -> void:
	if not running or _cooldown > 0.0:
		return
	_cooldown = SPRAY_COOLDOWN
	if dizzy > 0.0:
		_wild_spray()
		return
	var s: Sprite2D = m["node"]
	_puppet.do_action(false)
	_spray_trail(s.position)
	minions.erase(m)
	add_points(POINTS_SPRAY, s.position + Vector2(0, -60))
	var away := -1.0 if s.position.x < get_viewport_rect().size.x / 2 else 1.0
	var tw := s.create_tween().set_parallel()
	tw.tween_property(s, "position", s.position + Vector2(away * 700, -120), 1.0).set_ease(Tween.EASE_IN)
	tw.tween_property(s, "rotation", away * 6.0, 1.0)
	tw.tween_property(s, "modulate", Color(0.8, 1.0, 0.6, 0.0), 1.0)
	tw.chain().tween_callback(s.queue_free)


## Rainbow-green clouds from the hero's tail (or stink spot) to a point.
func _spray_trail(to: Vector2) -> void:
	var from := _puppet.stink_point()
	for i in 6:
		var c := Sprite2D.new()
		c.texture = HeroPuppet.CLOUD
		c.modulate = Color.from_hsv(float(i) / 6.0, 0.5, 1.0, 0.9)
		c.position = from
		c.scale = Vector2.ONE * 0.12
		c.z_index = 6
		add_child(c)
		var tw := c.create_tween().set_parallel()
		tw.tween_property(c, "position", from.lerp(to, float(i + 1) / 6.0) + Vector2(0, -20), 0.25).set_delay(i * 0.02)
		tw.tween_property(c, "scale", Vector2.ONE * 0.35, 0.25).set_delay(i * 0.02)
		tw.tween_property(c, "modulate:a", 0.0, 0.4).set_delay(0.3 + i * 0.02)
		tw.chain().tween_callback(c.queue_free)


func _minion_at(p: Vector2) -> Dictionary:
	var best := {}
	var best_d := 80.0
	for m in minions:
		var d := (m["node"] as Sprite2D).position.distance_to(p)
		if d < best_d:
			best_d = d
			best = m
	return best


func _most_urgent() -> Dictionary:
	var best := {}
	var best_d := INF
	for m in minions:
		var d := absf((m["node"] as Sprite2D).position.x - _pile.position.x) - (500.0 if m["scrubbing"] else 0.0)
		if d < best_d:
			best_d = d
			best = m
	return best


func _word(text: String, at: Vector2, color := UiTheme.TOXIC) -> void:
	var l := UiTheme.label(text, 30, color, true, 10)
	l.position = at
	l.z_index = 12
	add_child(l)
	var tw := l.create_tween().set_parallel()
	tw.tween_property(l, "position:y", at.y - 40, 0.7)
	tw.tween_property(l, "modulate:a", 0.0, 0.3).set_delay(0.45)
	tw.chain().tween_callback(l.queue_free)


## The balance meter and the snack meter.
func _draw_overlay() -> void:
	if not running:
		return
	var c := Vector2(_puppet.position.x, 120)
	_overlay_draw.draw_arc(c, 60, PI + 0.3, TAU - 0.3, 24, Color(0, 0, 0, 0.4), 12.0)
	var danger := absf(lean) / DIZZY_AT
	var tick := c + Vector2.from_angle(-PI / 2 + lean / DIZZY_AT * (PI / 2 - 0.3)) * 60
	_overlay_draw.draw_line(c, tick, Color("#ff8a8a") if danger > 0.7 else UiTheme.TOXIC, 6.0)
	_overlay_draw.draw_string(UiTheme.FONT_BOLD, c + Vector2(-44, 30), tr("DIZZY!") if dizzy > 0.0 else tr("BALANCE"), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UiTheme.CREAM)
	var r := Rect2(_pile.position.x - 100, _pile.position.y - 130, 200, 22)
	_overlay_draw.draw_rect(r, Color(0, 0, 0, 0.45))
	_overlay_draw.draw_rect(Rect2(r.position, Vector2(r.size.x * snacks, r.size.y)), UiTheme.LIME if snacks > 0.3 else Color("#ff8a8a"))
	_overlay_draw.draw_rect(r, UiTheme.INK, false, 4.0)
	_overlay_draw.draw_string(UiTheme.FONT_BOLD, r.position + Vector2(0, -8), "SNACKS", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UiTheme.CREAM)


var _drag_finger := -2


func _input(event: InputEvent) -> void:
	if not running:
		return
	var pos = press_position(event)
	if pos != null:
		var m := _minion_at(pos)
		if not m.is_empty():
			spray(m)
		else:
			_drag_finger = event.index if event is InputEventScreenTouch else -1
		return
	if event is InputEventScreenDrag and event.index == _drag_finger:
		push(-event.relative.x * DRAG_PUSH)
	elif event is InputEventMouseMotion and _drag_finger == -1 and event.device != InputEvent.DEVICE_ID_EMULATION and (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
		push(-event.relative.x * DRAG_PUSH)
	var released: bool = (event is InputEventScreenTouch and not event.pressed and event.index == _drag_finger) or (event is InputEventMouseButton and not event.pressed and _drag_finger == -1 and event.device != InputEvent.DEVICE_ID_EMULATION)
	if released:
		_drag_finger = -2


func _unhandled_input(event: InputEvent) -> void:
	super(event)
	if not running:
		return
	_keys = Input.get_axis("ui_right", "ui_left")
	var key: bool = event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).physical_keycode == KEY_SPACE
	var pad: bool = event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_A
	if (key or pad) and not minions.is_empty():
		spray(_most_urgent())
		get_viewport().set_input_as_handled()


## The test bot: leans back toward the middle like a steady hand, and sprays the minion closest to the snacks.
func _bot(delta: float) -> void:
	push((-lean * 6.0 - lean_speed * 2.0) * delta)
	_bot_wait -= delta
	if _bot_wait <= 0.0 and not minions.is_empty():
		var m := _most_urgent()
		if absf((m["node"] as Sprite2D).position.x - _pile.position.x) < 420.0:
			spray(m)
			_bot_wait = 0.35
