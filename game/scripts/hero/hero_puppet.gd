class_name HeroPuppet
extends Node2D
## One hero as a cut-out puppet, built from the parts tools/make_art.py draws (game/art/heroes/<id>/)
## and the pivots in data/rigs.json. The node's origin is between the hero's feet.
##
## Idle: breathing, a bobbing head, a swaying cape, and now and then a little puff of their stink.
## Action (do_action(), or every few seconds while `selected`): a squash, a hop, the action face, a burst
## of gas clouds, their sound and one of their words (data/heroes.json "words").

const CLOUD := preload("res://art/fx/cloud.svg")
const STINK := preload("res://art/fx/stink.svg")
## The feet on the 400 x 640 canvas: every part is drawn on that canvas.
const ANCHOR := Vector2(200, 620)
const ACTION_EVERY := 2.4
const WORD_GAP := 0.8

## How each hero moves when they do their thing (radians and pixels on the canvas). "style" is the effect,
## from Deo's mother's notes: Bufa's cloud doubles as a jetpack, Chulé sends stink waves out of his boots,
## Suvaco's flex fires armpit lasers, Bafo's breath is a freezing wave, Arroto gulps soda then burps,
## Ramela flicks eye-crust bombs that splat into goo, and Fifi does a handstand and fires a rainbow-green spray.
const MOVES := {
	"bufa": {"style": "jetpack", "lean": 0.06, "hop": 110, "clouds": 8, "scale": 0.9},
	"chule": {"style": "rings", "lean": -0.04, "hop": 22, "clouds": 3, "scale": 0.6},
	"suvaco": {"style": "beams", "lean": 0.0, "hop": 12, "clouds": 2, "scale": 0.6, "arms": 0.32},
	"bafo": {"style": "cone", "lean": -0.06, "head": -0.16, "hop": 8, "clouds": 3, "scale": 0.7},
	"arroto": {"style": "burp", "lean": -0.05, "head": -0.22, "hop": 16, "clouds": 6, "scale": 0.8},
	"ramela": {"style": "crust", "lean": 0.03, "hop": 14, "clouds": 2, "scale": 0.6, "flick": -0.7},
	"fifi": {"style": "spray", "lean": 0.0, "hop": 24, "clouds": 9, "scale": 0.65, "tail": 0.35, "center": 165},
	# the villains (the boss fight): a pose and a face, no stink
	"fragrancia": {"style": "none", "lean": -0.05, "head": -0.1, "hop": 10, "clouds": 0, "scale": 0.6},
	"sabonete": {"style": "none", "lean": 0.05, "hop": 12, "clouds": 0, "scale": 0.6},
}
const RING := preload("res://art/fx/ring.svg")
const BEAM := preload("res://art/fx/beam.svg")
const CONE := preload("res://art/fx/cone.svg")
const BOTTLE := preload("res://art/fx/bottle.svg")
const CRUST := preload("res://art/fx/crust.svg")
const SPLAT := preload("res://art/fx/splat.svg")

signal acted

var hero_id := ""
var data := {}
var selected := false: set = set_selected
## 0 = normal, 1 = pushed into the background (another hero is selected).
var dim := 0.0: set = set_dim

var _rig := {}
var _moves := {}
var _root: Node2D
var _fx: Node2D
var _pivots := {}
var _head_idle: Sprite2D
var _head_action: Sprite2D
var _stink_lines: Array[Sprite2D] = []
var _t := 0.0
var _phase := 0.0
var _squash := 0.0  # -1 crouch, +1 stretch
var _act := 0.0     # 0..1: how far into the action pose
var _hop := 0.0
var _rub := 0.0
var _spin := 0.0    # 0..1: Fifi's handstand (half a turn around her middle)
var _bottle: Sprite2D
var _effects := true
var _last_word := -10.0
var _handstand := false
var _until_action := 0.0
var _until_puff := 0.0
var _tween: Tween


func setup(id: String) -> HeroPuppet:
	hero_id = id
	data = GameData.hero(id)
	_rig = GameData.rig(id)
	_moves = MOVES.get(id, MOVES["bufa"])
	_phase = float(GameData.hero_index(id)) * 1.3
	_until_puff = randf_range(0.5, 3.0)
	_root = Node2D.new()
	add_child(_root)
	var pivots: Dictionary = _rig.get("pivots", {})
	var folder := str(_rig.get("folder", "heroes"))
	for part in _rig.get("order", []):
		var pivot := ANCHOR
		if pivots.has(part):
			pivot = Vector2(pivots[part][0], pivots[part][1])
		var node := Node2D.new()
		node.name = part
		node.position = pivot - ANCHOR
		_root.add_child(node)
		_pivots[part] = node
		var s := _sprite("res://art/%s/%s/%s.svg" % [folder, id, part], pivot)
		node.add_child(s)
		if part == "head":
			_head_idle = s
			_head_action = _sprite("res://art/%s/%s/head_action.svg" % [folder, id], pivot)
			_head_action.visible = false
			node.add_child(_head_action)
	_fx = Node2D.new()
	_fx.name = "fx"
	add_child(_fx)
	if id == "arroto":
		# her soda bottle, held at her hip until she takes a gulp
		_bottle = Sprite2D.new()
		_bottle.texture = BOTTLE
		_bottle.position = Vector2(46, -255)
		_bottle.visible = false
		_root.add_child(_bottle)
	if id == "chule":
		for x in [-30.0, 32.0]:
			var line := Sprite2D.new()
			line.texture = STINK
			line.scale = Vector2(0.5, 0.6)
			line.position = Vector2(x, -110)
			line.set_meta("x", x)
			_fx.add_child(line)
			_stink_lines.append(line)
	return self


static func _sprite(path: String, pivot: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(path)
	s.centered = false
	s.offset = -pivot
	return s


## Holds the hero upside down on their hands (Handstand Snack Guard): a half turn around their middle.
func set_handstand(on: bool) -> void:
	_handstand = on


## Where the stink comes out right now, in screen coordinates (Fifi's tail, in a handstand too).
func stink_point() -> Vector2:
	return to_global(_fx_point("origin"))


func set_selected(value: bool) -> void:
	if value and not selected:
		_until_action = 0.05
	selected = value
	queue_redraw()


func set_dim(value: float) -> void:
	dim = value
	var v := 1.0 - 0.45 * dim
	modulate = Color(v, v, v * 0.95, 1.0)


func _process(delta: float) -> void:
	_t += delta
	var t := _t + _phase
	var breath := sin(t * 2.2)
	var sx := 1.0 - 0.012 * breath - 0.09 * _squash
	var sy := 1.0 + 0.018 * breath + 0.09 * _squash
	_root.scale = Vector2(sx, sy)
	# a half turn around the middle for Fifi's handstand: position = c - c.rotated(angle) keeps the middle still
	var angle := PI * (1.0 if _handstand else _spin)
	var c := Vector2(0, -float(_moves.get("center", 290)))
	_root.position = Vector2(0, -_hop) + c - c.rotated(angle)
	_root.rotation = float(_moves.get("lean", 0.0)) * _act + angle
	if _pivots.has("head"):
		_pivots["head"].rotation = 0.035 * sin(t * 1.5) + float(_moves.get("head", 0.0)) * _act
	if _pivots.has("cape"):
		_pivots["cape"].rotation = 0.035 * sin(t * 1.9) + 0.06 * _act
		_pivots["cape"].scale.x = 1.0 + 0.04 * sin(t * 2.3)
	if _pivots.has("tail"):
		_pivots["tail"].rotation = 0.12 * sin(t * 2.4) + float(_moves.get("tail", 0.0)) * _act
	if hero_id == "suvaco":
		# the flex: both arms pump in time with his breathing, harder during the action
		var pump := 0.05 * sin(t * 3.0) + float(_moves.get("arms", 0.0)) * _act
		_pivots["arm_l"].rotation = pump
		_pivots["arm_r"].rotation = -pump
	if hero_id == "ramela":
		# rubbing the crust out of his eye, now and then; a flick during the action
		var rubbing := sin(t * 0.7) > 0.55
		_rub = move_toward(_rub, 1.0 if rubbing else 0.0, delta * 3)
		_pivots["arm_r"].rotation = 0.06 * sin(t * 14) * _rub + float(_moves.get("flick", 0.0)) * _act
	for line in _stink_lines:
		var k := fmod(_t * 0.6 + float(line.get_meta("x")) * 0.01, 1.0)
		line.position.y = -90 - 70 * k
		line.position.x = float(line.get_meta("x")) + 6 * sin(_t * 3 + k * 6)
		line.modulate.a = sin(k * PI) * 0.85
	if selected:
		_until_action -= delta
		if _until_action <= 0:
			_until_action = ACTION_EVERY
			do_action()
	_until_puff -= delta
	if _until_puff <= 0:
		_until_puff = randf_range(2.5, 4.5)
		if _act < 0.1:
			_puff(1, 0.35, false)


## The hero's move: crouch, pop up with the action face and their effect, sound, a word; then back to idle.
## Arroto takes a gulp of soda first; Fifi flips into a handstand while crouching.
## effects = false keeps the pose, face, sound and word but not the clouds and beams: a minigame that draws its own
## blast (aimed somewhere else) uses that.
func do_action(effects := true) -> void:
	_effects = effects
	if _tween and _tween.is_running():
		_tween.kill()
	_spin = 0.0
	_tween = create_tween()
	var style := str(_moves.get("style", ""))
	if style == "burp":
		_bottle.visible = true
		_bottle.position = Vector2(46, -255)
		_bottle.rotation = 0.0
		_tween.tween_property(_bottle, "position", Vector2(40, -440), 0.22).set_trans(Tween.TRANS_SINE)
		_tween.parallel().tween_property(_bottle, "rotation", -2.2, 0.22)
		_tween.tween_interval(0.28)
		_tween.tween_callback(func() -> void: _bottle.visible = false)
	var hop := float(_moves.get("hop", 16))
	_tween.tween_property(self, "_squash", -1.0, 0.16).set_trans(Tween.TRANS_SINE)
	if style == "spray" and not _handstand:
		_tween.parallel().tween_property(self, "_spin", 1.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(_burst)
	_tween.tween_property(self, "_squash", 1.0, 0.09)
	_tween.parallel().tween_property(self, "_act", 1.0, 0.12)
	var up := 0.3 if style == "jetpack" else 0.14
	var down := 0.5 if style == "jetpack" else 0.22
	_tween.parallel().tween_property(self, "_hop", hop, up).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_tween.tween_property(self, "_hop", 0.0, down).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_tween.parallel().tween_property(self, "_squash", 0.0, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(0.75 if style != "jetpack" else 0.4)
	_tween.tween_property(self, "_act", 0.0, 0.25).set_trans(Tween.TRANS_SINE)
	if style == "spray" and not _handstand:
		_tween.parallel().tween_property(self, "_spin", 0.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(func() -> void:
		_head_idle.visible = true
		_head_action.visible = false)


func _burst() -> void:
	_head_idle.visible = false
	_head_action.visible = true
	Audio.play(str(data.get("sound", "")), randf_range(0.93, 1.08))
	var count := int(_moves.get("clouds", 6))
	var size := float(_moves.get("scale", 0.85))
	var style := str(_moves.get("style", "")) if _effects else "none"
	match style:
		"none":
			pass
		"jetpack":
			_jetpack(count, size)
		"rings":
			_rings()
			_puff(count, size, true)
		"beams":
			_beams()
			_puff(count, size, true)
		"cone":
			_cone(Color.WHITE)
			_puff(count, size, true)
		"burp":
			_cone(Color(0.86, 0.76, 1.0))
			_puff(count, size, true, true)
		"crust":
			_crust()
		"spray":
			_puff(count, size, true, false, true)
		_:
			_puff(count, size, true)
	var words: Array = data.get("words", [])
	if not words.is_empty():
		_word(str(words[randi() % words.size()]))
	acted.emit()


## A point on the 400 x 640 canvas (or a named stink origin from rigs.json), where it is right now: it follows
## the hero's hop, squash and Fifi's handstand.
func _canvas_point(p: Vector2) -> Vector2:
	return _root.transform * (p - ANCHOR)


## Where the hero's chest is right now, in screen coordinates (minigames aim their powers from here).
func chest_point() -> Vector2:
	return to_global(_canvas_point(Vector2(200, 330)))


func _fx_point(key: String) -> Vector2:
	var fx: Dictionary = _rig.get("fx", {})
	var p: Array = fx.get(key, [200, 400])
	return _canvas_point(Vector2(p[0], p[1]))


func _fx_dir() -> Vector2:
	var d: Array = _rig.get("fx", {}).get("dir", [1, 0])
	return Vector2(d[0], d[1]).normalized().rotated(_root.rotation)


func _cloud(start: Vector2, end: Vector2, size: float, life: float, delay := 0.0, tint := Color.WHITE) -> void:
	var c := Sprite2D.new()
	c.texture = CLOUD
	c.position = start
	c.scale = Vector2.ONE * 0.12 * size
	c.rotation = randf_range(-0.4, 0.4)
	c.modulate = tint
	c.z_index = 1
	_fx.add_child(c)
	var tw := c.create_tween().set_parallel()
	tw.tween_property(c, "position", end, life).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC).set_delay(delay)
	tw.tween_property(c, "scale", Vector2.ONE * size * randf_range(0.55, 0.9), life * 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK).set_delay(delay)
	tw.tween_property(c, "modulate:a", 0.0, life * 0.5).set_delay(delay + life * 0.55)
	tw.chain().tween_callback(c.queue_free)


## Super Bufa: the cloud blasts down under him and lifts him like a jetpack.
func _jetpack(count: int, size: float) -> void:
	var feet := _canvas_point(Vector2(200, 600))
	for i in count:
		var side := randf_range(-1, 1)
		_cloud(feet + Vector2(side * 30, 0), feet + Vector2(side * 170, randf_range(10, 60)), size, randf_range(0.9, 1.4), i * 0.03)


## Super Chulé: stink waves ring out of his boots.
func _rings() -> void:
	var boots := _canvas_point(Vector2(200, 580))
	for i in 3:
		var r := Sprite2D.new()
		r.texture = RING
		r.position = boots
		r.scale = Vector2(0.4, 0.4)
		r.z_index = 1
		_fx.add_child(r)
		var tw := r.create_tween().set_parallel()
		var d := i * 0.18
		tw.tween_property(r, "scale", Vector2(2.6, 1.8), 0.9).set_delay(d).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.tween_property(r, "position", boots + Vector2(0, -90 - 40 * i), 0.9).set_delay(d)
		tw.tween_property(r, "modulate:a", 0.0, 0.45).set_delay(d + 0.5)
		tw.chain().tween_callback(r.queue_free)


## Super Suvaco: every flex fires an armpit laser from each side.
func _beams() -> void:
	for side in [["origin", PI + 0.5], ["origin2", -0.5]]:
		var b := Sprite2D.new()
		b.texture = BEAM
		b.centered = false
		b.offset = Vector2(0, -30)
		b.position = _fx_point(side[0])
		b.rotation = float(side[1])
		b.scale = Vector2(0.05, 0.7)
		b.z_index = 1
		_fx.add_child(b)
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2(1.25, 1.1), 0.18).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.35)
		tw.tween_property(b, "modulate:a", 0.0, 0.35)
		tw.tween_callback(b.queue_free)


## Super Bafo's freezing breath wave (and, tinted grape, Super Arroto's soda-mist burp).
func _cone(tint: Color) -> void:
	var k := Sprite2D.new()
	k.texture = CONE
	k.centered = false
	k.offset = Vector2(-4, -110)
	k.position = _fx_point("origin")
	k.rotation = _fx_dir().angle()
	k.scale = Vector2(0.15, 0.25)
	k.modulate = tint
	k.z_index = 1
	_fx.add_child(k)
	var tw := k.create_tween()
	tw.tween_property(k, "scale", Vector2(1.05, 1.0), 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_interval(0.45)
	tw.tween_property(k, "modulate:a", 0.0, 0.4)
	tw.tween_callback(k.queue_free)


## Super Ramela: flicks an eye-crust bomb in an arc; it splats into sticky goo where it lands.
func _crust() -> void:
	var from := _fx_point("origin")
	var to := Vector2(240, -12)
	var c := Sprite2D.new()
	c.texture = CRUST
	c.position = from
	c.z_index = 2
	_fx.add_child(c)
	var tw := c.create_tween()
	tw.tween_method(func(t: float) -> void:
		c.position = from.lerp(to, t) + Vector2(0, -160 * 4 * t * (1 - t))
		c.rotation = t * 8.0, 0.0, 1.0, 0.55)
	tw.tween_callback(func() -> void:
		c.queue_free()
		var s := Sprite2D.new()
		s.texture = SPLAT
		s.position = to + Vector2(0, -20)
		s.scale = Vector2.ZERO
		s.z_index = 1
		_fx.add_child(s)
		var tw2 := s.create_tween()
		tw2.tween_property(s, "scale", Vector2(0.9, 0.7), 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw2.tween_interval(0.6)
		tw2.tween_property(s, "modulate:a", 0.0, 0.4)
		tw2.tween_callback(s.queue_free)
		for i in 2:
			_cloud(to, to + Vector2(randf_range(-60, 60), -randf_range(60, 120)), 0.45, 1.0, i * 0.05))


## Gas clouds from the hero's stink origin(s). swirl: a burp's hurricane; rainbow: Fifi's rainbow-green spray.
func _puff(count: int, size: float, big: bool, swirl := false, rainbow := false) -> void:
	var fx: Dictionary = _rig.get("fx", {})
	var dir := _fx_dir()
	var sources := [[_fx_point("origin"), dir]]
	if fx.has("origin2"):
		sources.append([_fx_point("origin2"), Vector2(-dir.x, dir.y)])
	for src in sources:
		for i in count:
			var start: Vector2 = src[0] + Vector2(randf_range(-12, 12), randf_range(-12, 12))
			var reach := randf_range(90, 220) if big else randf_range(40, 70)
			var side := Vector2(-(src[1] as Vector2).y, (src[1] as Vector2).x)
			var spread := side * (sin(i * 1.7) * 90.0 if swirl else randf_range(-50, 50))
			var end: Vector2 = start + (src[1] as Vector2) * reach + spread + Vector2(0, -randf_range(20, 90))
			var tint := Color.from_hsv(float(i) / count, 0.6, 1.0) if rainbow else Color.WHITE
			var s := size * (1.0 if big else 0.6)
			if not big:
				s *= 0.6
			_cloud(start, end, s, randf_range(0.9, 1.5), i * 0.03, tint)


## A comic word pops up near the stink. Words live on their own (top_level), in screen space: they don't flip
## when the hero turns around, and they stay on screen near the edges. At most one every WORD_GAP seconds.
func _word(text: String) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_word < WORD_GAP:
		return
	_last_word = now
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", UiTheme.FONT_BOLD)
	l.add_theme_font_size_override("font_size", 60)
	l.add_theme_color_override("font_color", UiTheme.TOXIC)
	l.add_theme_constant_override("outline_size", 16)
	l.add_theme_color_override("font_outline_color", UiTheme.INK)
	l.top_level = true
	l.z_index = 5
	_fx.add_child(l)
	l.reset_size()
	var k := absf(_fx.get_global_transform().x.x)
	var fx: Dictionary = _rig.get("fx", {})
	var d: Array = fx.get("dir", [1, 0])
	var at := _fx_point("origin") + Vector2(d[0], d[1]).normalized() * 120 + Vector2(0, -90)
	at.x = clampf(at.x, -150, 150)
	at.y = minf(at.y, -200)
	var center := _fx.to_global(at)
	var half := l.size * k / 2.0
	var vw := get_viewport_rect().size.x
	center.x = clampf(center.x, half.x + 10.0, vw - half.x - 10.0)
	l.pivot_offset = l.size / 2
	l.position = center - l.size / 2
	l.rotation = randf_range(-0.25, 0.25)
	l.scale = Vector2.ZERO
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2.ONE * k * 1.15, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "scale", Vector2.ONE * k, 0.1)
	tw.parallel().tween_property(l, "position:y", l.position.y - 30 * k, 1.0)
	tw.tween_property(l, "modulate:a", 0.0, 0.3).set_delay(0.5)
	tw.tween_callback(l.queue_free)


func _draw() -> void:
	# a soft shadow under the feet, and a toxic ring when selected
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.22))
	if selected:
		draw_circle(Vector2.ZERO, 175, Color(UiTheme.TOXIC, 0.35))
		draw_arc(Vector2.ZERO, 175, 0, TAU, 64, UiTheme.LIME, 10, true)
	draw_circle(Vector2.ZERO, 120, Color(0, 0, 0, 0.35))
