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

## How each hero moves when they do their thing (radians and pixels on the canvas).
const MOVES := {
	"bufa": {"lean": 0.10, "hop": 18, "clouds": 7, "scale": 1.0},
	"chule": {"lean": -0.04, "hop": 40, "clouds": 6, "scale": 0.8},
	"suvaco": {"lean": 0.0, "hop": 14, "clouds": 4, "scale": 0.85, "arms": 0.32},
	"bafo": {"lean": -0.06, "head": -0.16, "hop": 10, "clouds": 7, "scale": 0.9},
	"arroto": {"lean": -0.05, "head": -0.22, "hop": 16, "clouds": 6, "scale": 0.85},
	"ramela": {"lean": 0.03, "hop": 20, "clouds": 5, "scale": 0.85, "flick": -0.7},
	"fifi": {"lean": 0.08, "hop": 34, "clouds": 6, "scale": 0.7, "tail": 0.35},
}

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
	for part in _rig.get("order", []):
		var pivot := ANCHOR
		if pivots.has(part):
			pivot = Vector2(pivots[part][0], pivots[part][1])
		var node := Node2D.new()
		node.name = part
		node.position = pivot - ANCHOR
		_root.add_child(node)
		_pivots[part] = node
		var s := _sprite("res://art/heroes/%s/%s.svg" % [id, part], pivot)
		node.add_child(s)
		if part == "head":
			_head_idle = s
			_head_action = _sprite("res://art/heroes/%s/head_action.svg" % id, pivot)
			_head_action.visible = false
			node.add_child(_head_action)
	_fx = Node2D.new()
	_fx.name = "fx"
	add_child(_fx)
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
	_root.position = Vector2(0, -_hop)
	_root.rotation = float(_moves.get("lean", 0.0)) * _act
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


## The hero's move: crouch, pop up with the action face, gas, sound, a word; then back to idle.
func do_action() -> void:
	if _tween and _tween.is_running():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "_squash", -1.0, 0.16).set_trans(Tween.TRANS_SINE)
	_tween.tween_callback(_burst)
	_tween.tween_property(self, "_squash", 1.0, 0.09)
	_tween.parallel().tween_property(self, "_act", 1.0, 0.12)
	_tween.parallel().tween_property(self, "_hop", float(_moves.get("hop", 16)), 0.14).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_tween.tween_property(self, "_hop", 0.0, 0.22).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_tween.parallel().tween_property(self, "_squash", 0.0, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(0.75)
	_tween.tween_property(self, "_act", 0.0, 0.25).set_trans(Tween.TRANS_SINE)
	_tween.tween_callback(func() -> void:
		_head_idle.visible = true
		_head_action.visible = false)


func _burst() -> void:
	_head_idle.visible = false
	_head_action.visible = true
	Audio.play(str(data.get("sound", "")), randf_range(0.93, 1.08))
	_puff(int(_moves.get("clouds", 6)), float(_moves.get("scale", 0.85)), true)
	var words: Array = data.get("words", [])
	if not words.is_empty():
		_word(str(words[randi() % words.size()]))
	acted.emit()


func _fx_point(key: String) -> Vector2:
	var fx: Dictionary = _rig.get("fx", {})
	var p: Array = fx.get(key, [200, 400])
	return Vector2(p[0], p[1]) - ANCHOR


func _puff(count: int, size: float, big: bool) -> void:
	var fx: Dictionary = _rig.get("fx", {})
	var d: Array = fx.get("dir", [1, 0])
	var dir := Vector2(d[0], d[1]).normalized()
	var sources := [[_fx_point("origin"), dir]]
	if fx.has("origin2"):
		sources.append([_fx_point("origin2"), Vector2(-dir.x, dir.y)])
	for src in sources:
		for i in count:
			var c := Sprite2D.new()
			c.texture = CLOUD
			var start: Vector2 = src[0] + Vector2(randf_range(-12, 12), randf_range(-12, 12))
			c.position = start
			c.scale = Vector2.ONE * 0.12 * size
			c.rotation = randf_range(-0.4, 0.4)
			c.z_index = -1 if hero_id == "bufa" and not big else 1
			_fx.add_child(c)
			var reach := randf_range(90, 200) if big else randf_range(40, 70)
			var spread := Vector2(-dir.y, dir.x) * randf_range(-50, 50)
			var end: Vector2 = start + (src[1] as Vector2) * reach + spread + Vector2(0, -randf_range(20, 90))
			var final := Vector2.ONE * randf_range(0.45, 0.85) * size * (1.0 if big else 0.6)
			var life := randf_range(0.9, 1.5)
			var tw := c.create_tween().set_parallel()
			tw.tween_property(c, "position", end, life).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC).set_delay(i * 0.03)
			tw.tween_property(c, "scale", final, life * 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK).set_delay(i * 0.03)
			tw.tween_property(c, "modulate:a", 0.0, life * 0.5).set_delay(life * 0.55)
			tw.chain().tween_callback(c.queue_free)


func _word(text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", UiTheme.FONT_BOLD)
	l.add_theme_font_size_override("font_size", 60)
	l.add_theme_color_override("font_color", UiTheme.TOXIC)
	l.add_theme_constant_override("outline_size", 16)
	l.add_theme_color_override("font_outline_color", UiTheme.INK)
	l.z_index = 5
	_fx.add_child(l)
	l.reset_size()
	l.pivot_offset = l.size / 2
	var fx: Dictionary = _rig.get("fx", {})
	var d: Array = fx.get("dir", [1, 0])
	var at := _fx_point("origin") + Vector2(d[0], d[1]).normalized() * 120 + Vector2(0, -90)
	at.x = clampf(at.x, -150, 150)
	at.y = minf(at.y, -200)
	l.position = at - l.size / 2
	# keep long words ("BUUUURP-KA-BOOM!") on screen when the hero stands near an edge
	var k := global_scale.x
	var vw := get_viewport_rect().size.x
	var left := global_position.x + l.position.x * k
	var right := left + l.size.x * k
	if left < 10:
		l.position.x += (10 - left) / k
	elif right > vw - 10:
		l.position.x -= (right - vw + 10) / k
	l.rotation = randf_range(-0.25, 0.25)
	l.scale = Vector2.ZERO
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2.ONE * 1.15, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "scale", Vector2.ONE, 0.1)
	tw.parallel().tween_property(l, "position:y", l.position.y - 30, 1.0)
	tw.tween_property(l, "modulate:a", 0.0, 0.3).set_delay(0.5)
	tw.tween_callback(l.queue_free)


func _draw() -> void:
	# a soft shadow under the feet, and a toxic ring when selected
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.22))
	if selected:
		draw_circle(Vector2.ZERO, 175, Color(UiTheme.TOXIC, 0.35))
		draw_arc(Vector2.ZERO, 175, 0, TAU, 64, UiTheme.LIME, 10, true)
	draw_circle(Vector2.ZERO, 120, Color(0, 0, 0, 0.35))
