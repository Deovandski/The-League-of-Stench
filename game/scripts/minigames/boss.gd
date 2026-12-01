extends Minigame
## The Mega Stink Combo, the boss fight (Claude's pitch from Deo's mother's story, approved by Deo). Capitão
## Fragrância fires lilac perfume bubbles from his cannons over the city; Doutor Sabonete helps. Deo's choices
## (issue #10): villains drawn from her descriptions; generous timing; a bubble that lands traps a hero for 3 s;
## and you can lose (three heroes trapped at once).
##
## The whole League stands along the bottom. One hero's icon lights up at a time: tap it within about half a
## second and that hero fires their power, filling the combo meter (a miss takes a little off). Tap bubbles to
## pop them before they land on a hero. Fill the meter and the League unleashes the Mega Stink Combo: his
## cannons overload and he slips on his own soap (her story). In a Stink Run, the run's points give the meter a
## head start (--param=head_start:0..0.35).
## Keys: 1-7 tap a hero's icon (Enter taps the lit one), Space pops the lowest bubble.

const BUBBLE := preload("res://art/fx/bubble.svg")
const SKYLINE := preload("res://art/fx/skyline.svg")

const WINDOW := 0.6
const GAP := 0.3
const GAIN := 0.055
const MISS := 0.02
const TRAP_SECONDS := 3.0
const LOSE_AT := 3
const ICON_R := 34.0
const POINTS_HIT := 100
const POINTS_STREAK := 20
const POINTS_POP := 30
const POINTS_PER_SECOND_LEFT := 50

var meter := 0.0
var streak := 0
var lit := -1
var heroes: Array[HeroPuppet] = []
var trapped: Array[float] = []
var bubbles: Array[Dictionary] = []

var _boss: HeroPuppet
var _sidekick: HeroPuppet
var _skyline: Sprite2D
var _overlay_draw: Node2D
var _lit_left := 0.0
var _gap_left := 0.6
var _until_bubble := 1.5
var _ending := false
var _bot_wait := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	if Router.params.has("seed"):
		_rng.seed = int(Router.params["seed"])
	else:
		_rng.randomize()
	meter = clampf(float(Router.params.get("head_start", "0")), 0.0, 0.35)
	_skyline = Sprite2D.new()
	_skyline.texture = SKYLINE
	_skyline.centered = false
	_skyline.modulate = Color(0.9, 0.8, 1.0)
	add_child(_skyline)
	_boss = HeroPuppet.new().setup("fragrancia")
	_boss.scale = Vector2.ONE * 0.42
	_boss.z_index = 3
	add_child(_boss)
	_sidekick = HeroPuppet.new().setup("sabonete")
	_sidekick.scale = Vector2.ONE * 0.36
	_sidekick.z_index = 3
	add_child(_sidekick)
	for h in GameData.heroes:
		var p := HeroPuppet.new().setup(str(h["id"]))
		p.scale = Vector2.ONE * 0.26
		p.z_index = 4
		add_child(p)
		heroes.append(p)
		trapped.append(0.0)
	_overlay_draw = Node2D.new()
	_overlay_draw.z_index = 9
	_overlay_draw.draw.connect(_draw_overlay)
	add_child(_overlay_draw)
	get_viewport().size_changed.connect(_layout)
	_layout()
	setup_minigame("boss")


func _layout() -> void:
	var sz := get_viewport_rect().size
	_skyline.scale = Vector2(maxf(1.0, sz.x / 1280.0), 1.0)
	_skyline.position = Vector2(0, sz.y - 300)
	_boss.position = Vector2(sz.x - 250, roof_y())
	_sidekick.position = Vector2(sz.x - 110, roof_y())
	for i in heroes.size():
		heroes[i].position = Vector2(80 + i * 118, sz.y - 18)
	queue_redraw()


func roof_y() -> float:
	return 360.0


func icon_center(i: int) -> Vector2:
	return heroes[i].position + Vector2(0, -230)


func cannon_mouth(k: int) -> Vector2:
	return Vector2(get_viewport_rect().size.x - 380 + k * 40, roof_y() - 40 - k * 50)


func _draw() -> void:
	var sz := get_viewport_rect().size
	for i in 12:
		draw_rect(Rect2(0, sz.y * i / 12.0, sz.x, sz.y / 12.0 + 1), UiTheme.NIGHT.lerp(Color("#8f63b8"), float(i) / 12.0))
	# his rooftop, and his perfume cannons
	draw_rect(Rect2(sz.x - 420, roof_y(), 420, sz.y - roof_y()), Color("#2a1d3a"))
	draw_rect(Rect2(sz.x - 420, roof_y(), 420, 14), Color("#c9a3f5"))
	draw_rect(Rect2(sz.x - 420, roof_y(), 420, sz.y - roof_y()), UiTheme.INK, false, 5.0)
	for k in 2:
		var m := cannon_mouth(k)
		var shake := sin(Time.get_ticks_msec() / 30.0) * 4.0 if _ending else 0.0
		var base := m + Vector2(60, 50)
		draw_line(base, m + Vector2(shake, 0), UiTheme.INK, 40.0)
		draw_line(base, m + Vector2(shake, 0), Color("#c9a3f5"), 30.0)
		draw_circle(m + Vector2(shake, 0), 18.0, Color("#8e4fc6"))
		draw_circle(base, 26.0, Color("#e8c94a"))


# ------------------------------------------------------------------------------------------------ the round
func _tick(delta: float) -> void:
	if _ending:
		return
	for i in trapped.size():
		if trapped[i] > 0.0:
			trapped[i] = maxf(0.0, trapped[i] - delta)
			heroes[i].modulate = Color(0.85, 0.7, 1.0) if trapped[i] > 0.0 else Color.WHITE
	var progress := clampf(1.0 - time_left / float(info.get("seconds", 60)), 0.0, 1.0)
	if lit >= 0:
		_lit_left -= delta
		if _lit_left <= 0.0:
			_miss()
	else:
		_gap_left -= delta
		if _gap_left <= 0.0:
			_light_next(progress)
	_until_bubble -= delta
	if _until_bubble <= 0.0:
		_until_bubble = lerpf(2.4, 1.1, progress) * _rng.randf_range(0.8, 1.2)
		_fire_bubble()
	_move_bubbles(delta)
	_overlay_draw.queue_redraw()


func _light_next(progress: float) -> void:
	var free: Array[int] = []
	for i in heroes.size():
		if trapped[i] <= 0.0 and i != lit:
			free.append(i)
	if free.is_empty():
		_gap_left = 0.3
		return
	lit = free[_rng.randi() % free.size()]
	_lit_left = lerpf(WINDOW, WINDOW * 0.8, progress)


func tap_icon(i: int) -> void:
	if not running or _ending or i < 0 or i >= heroes.size() or trapped[i] > 0.0:
		return
	if i != lit:
		_miss()
		return
	streak += 1
	meter = minf(1.0, meter + GAIN * (1.5 if amplified() else 1.0))
	heroes[i].do_action()
	add_points(POINTS_HIT + POINTS_STREAK * mini(streak, 10), icon_center(i) + Vector2(0, -40))
	lit = -1
	_gap_left = GAP
	if meter >= 1.0:
		_mega_combo()


func _miss() -> void:
	streak = 0
	meter = maxf(0.0, meter - MISS)
	lit = -1
	_gap_left = GAP


# ------------------------------------------------------------------------------------------------ bubbles
func _fire_bubble() -> void:
	var free: Array[int] = []
	for i in heroes.size():
		if trapped[i] <= 0.0:
			free.append(i)
	if free.is_empty():
		return
	var target: int = free[_rng.randi() % free.size()]
	var from := cannon_mouth(_rng.randi() % 2)
	var s := Sprite2D.new()
	s.texture = BUBBLE
	s.modulate = Color(0.85, 0.7, 1.0, 0.9)
	s.scale = Vector2.ONE * 0.45
	s.position = from
	s.z_index = 7
	add_child(s)
	_boss.do_action(false)
	bubbles.append({"node": s, "from": from, "target": target, "t": 0.0, "time": _rng.randf_range(2.4, 3.2)})


func _move_bubbles(delta: float) -> void:
	for b in bubbles.duplicate():
		var s: Sprite2D = b["node"]
		b["t"] = float(b["t"]) + delta / float(b["time"])
		var t := float(b["t"])
		var to := heroes[int(b["target"])].position + Vector2(0, -70)
		s.position = (b["from"] as Vector2).lerp(to, t) + Vector2(0, -160.0 * 4.0 * t * (1.0 - t))
		s.rotation = sin(t * 12.0) * 0.1
		if t >= 1.0:
			bubbles.erase(b)
			s.queue_free()
			_trap(int(b["target"]))


func pop(b: Dictionary) -> void:
	bubbles.erase(b)
	var s: Sprite2D = b["node"]
	add_points(POINTS_POP, s.position)
	var tw := s.create_tween().set_parallel()
	tw.tween_property(s, "scale", s.scale * 1.5, 0.12)
	tw.tween_property(s, "modulate:a", 0.0, 0.15)
	tw.chain().tween_callback(s.queue_free)


func _trap(i: int) -> void:
	trapped[i] = TRAP_SECONDS
	if lit == i:
		lit = -1
		_gap_left = GAP
	streak = 0
	var count := 0
	for t in trapped:
		if t > 0.0:
			count += 1
	if count >= LOSE_AT:
		_lose()


# ------------------------------------------------------------------------------------------------ the ending
func _mega_combo() -> void:
	_ending = true
	won = true
	lit = -1
	for b in bubbles:
		(b["node"] as Sprite2D).queue_free()
	bubbles.clear()
	var banner := UiTheme.title(tr("MEGA STINK COMBO!"), 72, UiTheme.TOXIC)
	banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	banner.position.y = 120
	banner.z_index = 20
	add_child(banner)
	for i in heroes.size():
		get_tree().create_timer(i * 0.12, false).timeout.connect(heroes[i].do_action)
	# his cannons overload, and he slips on his own soap
	get_tree().create_timer(0.9, false).timeout.connect(func() -> void:
		_boss.do_action(false)
		_sidekick.do_action(false)
		var tw := _boss.create_tween().set_parallel()
		tw.tween_property(_boss, "rotation", -1.4, 0.5).set_trans(Tween.TRANS_BACK)
		tw.tween_property(_boss, "position", _boss.position + Vector2(-60, 40), 0.5)
		var word := UiTheme.label("SLIP!", 56, UiTheme.TOXIC, true, 12)
		word.position = _boss.position + Vector2(-120, -260)
		word.z_index = 20
		add_child(word))
	get_tree().create_timer(2.4, false).timeout.connect(func() -> void:
		banner.queue_free()
		var bonus := int(ceil(time_left)) * POINTS_PER_SECOND_LEFT
		if bonus > 0:
			add_points(bonus, Vector2(get_viewport_rect().size.x / 2, 220))
		end_now("MEGA STINK COMBO!"))


func _lose() -> void:
	_ending = true
	lit = -1
	_boss.do_action(false)
	var word := UiTheme.label(tr("Ha! Smell the lilacs!"), 36, Color("#d9b8ff"), true, 10)
	word.position = _boss.position + Vector2(-300, -300)
	word.z_index = 20
	add_child(word)
	get_tree().create_timer(1.6, false).timeout.connect(func() -> void: end_now("CAPITÃO FRAGRÂNCIA WINS!"))


## The combo meter, the hero icons (lit, trapped), and a hint.
func _draw_overlay() -> void:
	if not running and not _ending:
		return
	var sz := get_viewport_rect().size
	var r := Rect2(sz.x / 2 - 260, 70, 520, 30)
	_overlay_draw.draw_rect(r, Color(0, 0, 0, 0.5))
	_overlay_draw.draw_rect(Rect2(r.position, Vector2(r.size.x * meter, r.size.y)), UiTheme.LIME)
	_overlay_draw.draw_rect(r, UiTheme.INK, false, 5.0)
	_overlay_draw.draw_string(UiTheme.FONT_BOLD, r.position + Vector2(10, 23), "MEGA STINK COMBO", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, UiTheme.INK if meter > 0.45 else UiTheme.CREAM)
	if streak >= 3:
		_overlay_draw.draw_string(UiTheme.FONT_BOLD, r.end + Vector2(14, -6), tr("×%d streak!") % streak, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, UiTheme.TOXIC)
	for i in heroes.size():
		var c := icon_center(i)
		var h: Dictionary = GameData.heroes[i]
		var on := i == lit
		var col := Color(str(h["color"])) if h["id"] != "fifi" else Color("#55545c")
		if trapped[i] > 0.0:
			col = Color(0.5, 0.45, 0.6)
		var rad := ICON_R * (1.25 if on else 1.0)
		if on:
			_overlay_draw.draw_circle(c, rad + 10, Color(UiTheme.TOXIC, 0.6))
		_overlay_draw.draw_circle(c, rad, col)
		_overlay_draw.draw_arc(c, rad, 0, TAU, 32, UiTheme.INK, 4.0, true)
		_overlay_draw.draw_string(UiTheme.FONT_BOLD, c + Vector2(-8, 9), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, UiTheme.CREAM)
		if on:
			_overlay_draw.draw_arc(c, rad + 6, -PI / 2, -PI / 2 + TAU * (_lit_left / WINDOW), 32, UiTheme.TOXIC, 5.0, true)
		if trapped[i] > 0.0:
			_overlay_draw.draw_circle(heroes[i].position + Vector2(0, -80), 80, Color(0.85, 0.7, 1.0, 0.35))
			_overlay_draw.draw_arc(heroes[i].position + Vector2(0, -80), 80, 0, TAU, 32, Color(1, 1, 1, 0.7), 3.0, true)


func _input(event: InputEvent) -> void:
	if not running or _ending:
		return
	var pos = press_position(event)
	if pos == null:
		return
	for b in bubbles:
		if (b["node"] as Sprite2D).position.distance_to(pos) < 55.0:
			pop(b)
			return
	for i in heroes.size():
		if icon_center(i).distance_to(pos) < ICON_R + 12.0:
			tap_icon(i)
			return


func _unhandled_input(event: InputEvent) -> void:
	super(event)
	if not running or _ending:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var code := (event as InputEventKey).physical_keycode
		if code >= KEY_1 and code <= KEY_7:
			tap_icon(code - KEY_1)
		elif code == KEY_ENTER or code == KEY_KP_ENTER:
			tap_icon(lit)
		elif code == KEY_SPACE and not bubbles.is_empty():
			var lowest: Dictionary = bubbles[0]
			for b in bubbles:
				if float(b["t"]) > float(lowest["t"]):
					lowest = b
			pop(lowest)
	elif event is InputEventJoypadButton and event.pressed:
		if event.button_index == JOY_BUTTON_A:
			tap_icon(lit)
		elif event.button_index == JOY_BUTTON_X and not bubbles.is_empty():
			pop(bubbles[0])


## The test bot: taps the lit icon a moment after it lights up, and pops bubbles that are getting close.
## With --param=lose:1 it does nothing, so the bubbles land and Capitão Fragrância wins (CI tests that ending).
func _bot(delta: float) -> void:
	if Router.params.get("lose", "") == "1":
		return
	_bot_wait -= delta
	if _bot_wait > 0.0:
		return
	for b in bubbles:
		if float(b["t"]) > 0.55:
			pop(b)
			_bot_wait = 0.12
			return
	if lit >= 0 and _lit_left < WINDOW - 0.2:
		tap_icon(lit)
		_bot_wait = 0.1
