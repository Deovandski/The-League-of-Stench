class_name Minigame
extends Screen
## Everything the minigames share (docs/DESIGN.md): the intro card with the goal and how to play, a 3-2-1
## countdown, the timer and score bar, the home-turf bonus (1.5x points when the hero plays their own
## minigame), Fifi's power-up (tap her when she scurries past and the hero's power is amplified for a few
## seconds), the pause menu (the corner button, Escape or a controller's Start, and by itself when the game
## goes to the background), and the results card with the best score (saved by SaveManager).
##
## A minigame extends this, calls setup_minigame("<id>") at the end of its _ready(), and overrides:
##   _start()          once, when the countdown ends
##   _tick(delta)      every frame while the clock runs
##   _bot(delta)       every frame instead of the player when --param=autoplay:1 (tests)
## and calls add_points(base, where) and amplified() while it runs. --param=quit:1 prints the result and quits.

const FIFI_EVERY := Vector2(8.0, 13.0)
const FIFI_RUN_SECONDS := 3.2

var minigame_id := ""
var info := {}
var hero_id := ""
var score := 0
var time_left := 60.0
var running := false
var finished := false
var home_turf := false
var autoplay := false
## The results card's title (in English; translated when shown): a minigame that can end early sets its own
## with end_now("ROOM CLEARED!"). Empty means the clock ran out.
var end_title := ""
## Who runs by as the power-up: Fifi, except in her own minigame (Super Bufa, her best friend).
var helper_id := "fifi"
## The boss fight sets this when the League wins (the run records it).
var won := false

var _amplified_left := 0.0
var _hud: Control
var _timer_label: Label
var _score_label: Label
var _badges: Label
var _overlay: Control
var _corner: Button
var _counting := false
var _pause_menu: Dialog
var _fifi: HeroPuppet
var _fifi_button: Button
var _fifi_t := -1.0
var _fifi_wait := 0.0
var _fifi_from := 0.0
var _fifi_to := 0.0


func setup_minigame(id: String) -> void:
	minigame_id = id
	info = GameData.minigame(id)
	back_to = "minigames"
	hero_id = str(Router.params.get("hero", GameData.chosen))
	if GameData.hero(hero_id).is_empty():
		hero_id = str((info.get("heroes", ["bufa"]) as Array)[0])
	GameData.chosen = hero_id
	home_turf = GameData.home_turf(id, hero_id)
	time_left = float(info.get("seconds", 60))
	autoplay = Router.params.get("autoplay", "") == "1"
	_fifi_wait = randf_range(FIFI_EVERY.x * 0.5, FIFI_EVERY.y * 0.5)
	_build_hud()
	_build_fifi()
	if autoplay:
		_countdown()
	elif Router.params.get("open", "") == "pause":
		_countdown()
		pause.call_deferred()
	else:
		_show_intro()


## Points for the player, multiplied by the home-turf bonus and Fifi's power-up, with a pop-up where they scored.
func add_points(base: int, where: Vector2) -> void:
	var m := multiplier()
	var pts := int(round(base * m))
	score += pts
	_score_label.text = "%d" % score
	var l := UiTheme.label("+%d" % pts, 30 if m <= 1.0 else 36, UiTheme.TOXIC, true, 8)
	l.position = where - Vector2(30, 20)
	l.z_index = 20
	add_child(l)
	var tw := l.create_tween().set_parallel()
	tw.tween_property(l, "position:y", l.position.y - 60, 0.8)
	tw.tween_property(l, "modulate:a", 0.0, 0.4).set_delay(0.4)
	tw.chain().tween_callback(l.queue_free)


func multiplier() -> float:
	var m := 1.0
	if home_turf:
		m *= float(GameData.minigames.get("home_turf_multiplier", 1.5))
	if amplified():
		m *= float(GameData.minigames.get("amplified_multiplier", 2.0))
	return m


func amplified() -> bool:
	return _amplified_left > 0.0


## Takes time off the clock (a minigame's penalty), with a red pop-up.
func lose_time(seconds: float, where: Vector2) -> void:
	time_left = maxf(0.0, time_left - seconds)
	var l := UiTheme.label("-%ds" % int(seconds), 30, Color("#ff8a8a"), true, 8)
	l.position = where
	l.z_index = 20
	add_child(l)
	var tw := l.create_tween().set_parallel()
	tw.tween_property(l, "position:y", l.position.y - 50, 0.8)
	tw.tween_property(l, "modulate:a", 0.0, 0.4).set_delay(0.4)
	tw.chain().tween_callback(l.queue_free)


## A screen press for the minigame: a real touch (any finger) or a real mouse click, never the copy Godot makes
## of a touch as a mouse click, and never a press on the corner button or on Fifi. Returns the position, or null.
func press_position(event: InputEvent) -> Variant:
	var pos: Vector2
	if event is InputEventScreenTouch and event.pressed:
		pos = event.position
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
		pos = event.position
	else:
		return null
	if _corner and _corner.visible and _corner.get_global_rect().has_point(pos):
		return null
	if _fifi_button.visible and _fifi_button.get_global_rect().has_point(pos):
		return null
	return pos


func _start() -> void:
	pass


func _tick(_delta: float) -> void:
	pass


func _bot(_delta: float) -> void:
	pass


func _process(delta: float) -> void:
	if not running:
		return
	time_left -= delta
	_amplified_left = maxf(0.0, _amplified_left - delta)
	_update_fifi(delta)
	if autoplay:
		_bot(delta)
		if _fifi_t >= 0.0 and _fifi_t > 0.4:
			_on_fifi()
	_tick(delta)
	_update_hud()
	if time_left <= 0.0:
		_finish()


# ------------------------------------------------------------------------------------------------ HUD
func _build_hud() -> void:
	_hud = Control.new()
	_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.z_index = 10
	add_child(_hud)
	var bar := HBoxContainer.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = 200
	bar.offset_right = -24
	bar.offset_top = 16
	bar.add_theme_constant_override("separation", 24)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(bar)
	var title := UiTheme.label(tr(str(info.get("name", ""))), 30, UiTheme.LIME, true, 8)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(title)
	_timer_label = UiTheme.label("", 40, UiTheme.CREAM, true, 9)
	bar.add_child(_timer_label)
	_score_label = UiTheme.label("0", 40, UiTheme.TOXIC, true, 9)
	_score_label.custom_minimum_size = Vector2(140, 0)
	_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bar.add_child(_score_label)
	_badges = UiTheme.label("", 22, UiTheme.LIME_LIGHT, true, 6)
	_badges.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hud.add_child(_badges)
	# "‹ Back" on the intro card, "II Pause" once the countdown starts, hidden on the results card
	_corner = UiTheme.button(tr("‹ Back"), _on_corner, 170, 60)
	_corner.add_theme_font_size_override("font_size", 24)
	_corner.position = Vector2(20, 18)
	_corner.focus_mode = Control.FOCUS_NONE
	add_child(_corner)
	_update_hud()


func _update_hud() -> void:
	var t := int(ceil(maxf(time_left, 0.0)))
	_timer_label.text = "%d:%02d" % [t / 60, t % 60]
	_timer_label.add_theme_color_override("font_color", Color("#ff8a8a") if time_left < 10.0 else UiTheme.CREAM)
	var parts: Array[String] = []
	if home_turf:
		parts.append(tr("HOME TURF ×%s") % str(GameData.minigames.get("home_turf_multiplier", 1.5)))
	if amplified():
		parts.append(tr("AMPLIFIED ×%s · %ds") % [str(GameData.minigames.get("amplified_multiplier", 2.0)), int(ceil(_amplified_left))])
	_badges.text = "   ".join(parts)
	_badges.reset_size()
	_badges.position = Vector2(get_viewport_rect().size.x - _badges.size.x - 24, 68)


# ------------------------------------------------------------------------------------------------ Fifi's power-up
func _build_fifi() -> void:
	_fifi = HeroPuppet.new().setup(helper_id)
	_fifi.scale = Vector2.ONE * _helper_scale()
	_fifi.visible = false
	_fifi.z_index = 8
	add_child(_fifi)
	_fifi_button = Button.new()
	_fifi_button.flat = true
	_fifi_button.focus_mode = Control.FOCUS_NONE
	var empty := StyleBoxEmpty.new()
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		_fifi_button.add_theme_stylebox_override(st, empty)
	_fifi_button.size = Vector2(130, 120)
	_fifi_button.visible = false
	_fifi_button.z_index = 9
	_fifi_button.pressed.connect(_on_fifi)
	add_child(_fifi_button)


func _helper_scale() -> float:
	return 0.32 if helper_id == "fifi" else 0.2


func _update_fifi(delta: float) -> void:
	if _fifi_t < 0.0:
		_fifi_wait -= delta
		if _fifi_wait <= 0.0 and not amplified():
			var w := get_viewport_rect().size.x
			var left_to_right := randf() < 0.5
			_fifi_from = -80.0 if left_to_right else w + 80.0
			_fifi_to = w + 80.0 if left_to_right else -80.0
			_fifi.scale = Vector2(_helper_scale() * (1.0 if left_to_right else -1.0), _helper_scale())
			_fifi_t = 0.0
			_fifi.visible = true
			_fifi_button.visible = true
		return
	_fifi_t += delta / FIFI_RUN_SECONDS
	var ground := get_viewport_rect().size.y - 8
	var x := lerpf(_fifi_from, _fifi_to, _fifi_t)
	_fifi.position = Vector2(x, ground - absf(sin(_fifi_t * 40.0)) * 10.0)
	_fifi_button.position = Vector2(x - 65, ground - 120)
	if _fifi_t >= 1.0:
		_hide_fifi()


func _hide_fifi() -> void:
	_fifi_t = -1.0
	_fifi.visible = false
	_fifi_button.visible = false
	_fifi_wait = randf_range(FIFI_EVERY.x, FIFI_EVERY.y)


## Fifi's spray amplifies everyone else's powers (Deo's mother's notes); in her own minigame, Super Bufa's cloud.
func _on_fifi() -> void:
	if _fifi_t < 0.0 or not running:
		return
	var at := _fifi.position
	_fifi.do_action()
	_amplified_left = float(GameData.minigames.get("amplified_seconds", 6))
	var banner := UiTheme.title(tr("AMPLIFIED!"), 64, UiTheme.TOXIC)
	banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	banner.z_index = 20
	add_child(banner)
	banner.pivot_offset = banner.size / 2
	banner.scale = Vector2.ZERO
	var tw := banner.create_tween()
	tw.tween_property(banner, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.6)
	tw.tween_property(banner, "modulate:a", 0.0, 0.3)
	tw.tween_callback(banner.queue_free)
	# she stays a moment to finish her handstand, then scurries off
	_fifi_t = -1.0
	_fifi_button.visible = false
	get_tree().create_timer(1.3, false).timeout.connect(func() -> void:
		if is_instance_valid(_fifi):
			_fifi.visible = false
			_fifi.position = at)
	_fifi_wait = randf_range(FIFI_EVERY.x, FIFI_EVERY.y)


func _unhandled_input(event: InputEvent) -> void:
	if finished:
		super(event)
		return
	var start_pad: bool = event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_START
	if event.is_action_pressed("ui_cancel") or start_pad:
		get_viewport().set_input_as_handled()
		_on_corner()
		return
	var fifi_key: bool = event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).physical_keycode == KEY_F
	var fifi_pad: bool = event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_Y
	if fifi_key or fifi_pad:
		_on_fifi()
		get_viewport().set_input_as_handled()


# ------------------------------------------------------------------------------------------------ intro, countdown, results
func _show_intro() -> void:
	_overlay = PanelContainer.new()
	_overlay.z_index = 30
	add_child(_overlay)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(760, 0)
	v.add_theme_constant_override("separation", 10)
	_overlay.add_child(v)
	HowToPlay.fill(v, info)
	var h := GameData.hero(hero_id)
	var who := tr("Playing as %s.") % tr(str(h.get("name", "")))
	if home_turf:
		who += " " + tr("Home turf: ×%s points!") % str(GameData.minigames.get("home_turf_multiplier", 1.5))
	v.add_child(UiTheme.label(who, 22, UiTheme.TOXIC, true))
	var helper := tr("Tap Fifi when she runs by to amplify your power!") if helper_id == "fifi" else tr("Tap %s when he runs by to amplify your power!") % tr(str(GameData.hero(helper_id).get("name", "")))
	v.add_child(UiTheme.label(helper, 20, UiTheme.CREAM))
	var go := UiTheme.button(tr("GO!"), _countdown, 220, 76)
	go.add_theme_font_size_override("font_size", 38)
	var center := CenterContainer.new()
	center.add_child(go)
	v.add_child(center)
	_overlay.reset_size()
	_center(_overlay)
	go.grab_focus.call_deferred()


func _center(c: Control) -> void:
	# wrapped text only knows its height once it has a width, so measure again on the next frame
	c.reset_size()
	c.position = (get_viewport_rect().size - c.size) / 2
	await get_tree().process_frame
	if is_instance_valid(c):
		c.reset_size()
		c.position = (get_viewport_rect().size - c.size) / 2


func _countdown() -> void:
	if is_instance_valid(_overlay):
		_overlay.queue_free()
	_counting = true
	_corner.text = tr("II Pause")
	if autoplay:
		_counting = false
		running = true
		_start()
		return
	var l := UiTheme.title("3", 140, UiTheme.TOXIC)
	l.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	l.grow_vertical = Control.GROW_DIRECTION_BOTH
	l.z_index = 30
	add_child(l)
	var tw := create_tween()
	for word in ["3", "2", "1", tr("GO!")]:
		tw.tween_callback(func() -> void:
			l.text = word
			l.pivot_offset = l.size / 2
			l.scale = Vector2(1.4, 1.4)
			Audio.play("click"))
		tw.tween_property(l, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.2)
	tw.tween_callback(func() -> void:
		l.queue_free()
		_counting = false
		running = true
		_start())


## Ends the round now (a minigame that can end early calls this).
func end_now(title: String) -> void:
	end_title = title
	_finish()


func _finish() -> void:
	if finished:
		return
	finished = true
	running = false
	_corner.visible = false
	if is_instance_valid(_pause_menu):
		_pause_menu.queue_free()
		get_tree().paused = false
	time_left = maxf(time_left, 0.0)
	_update_hud()
	_hide_fifi()
	# the test bot never touches the player's save
	var is_best := false if autoplay else SaveManager.record(minigame_id, score)
	var in_run := GameData.in_run()
	var run_best := false
	if in_run:
		GameData.run_add(score)
		if minigame_id == "boss":
			run_best = false if autoplay else SaveManager.record_run(int(GameData.run["total"]), won)
	if autoplay and in_run:
		print("RUN %s hero=%s score=%d total=%d%s" % [minigame_id, hero_id, score, int(GameData.run["total"]), " boss=%s" % ("win" if won else "lose") if minigame_id == "boss" else ""])
		if minigame_id != "boss":
			Router.go("run_next", run_params())
			return
		GameData.end_run()
		if Router.params.get("quit", "") == "1":
			get_tree().quit()
			return
	elif Router.params.get("quit", "") == "1":
		print("MINIGAME %s hero=%s score=%d%s" % [minigame_id, hero_id, score, " boss=%s" % ("win" if won else "lose") if minigame_id == "boss" else ""])
		get_tree().quit()
		return
	_show_results(is_best, in_run, run_best)


## Router params for the next screen of a run (the hero, and the test bot's settings).
func run_params() -> Dictionary:
	var p := {"hero": hero_id}
	for k in ["autoplay", "seed", "quit", "lose"]:
		if Router.params.has(k):
			p[k] = Router.params[k]
	return p


func _show_results(is_best: bool, in_run: bool, run_best: bool) -> void:
	_overlay = PanelContainer.new()
	_overlay.z_index = 30
	add_child(_overlay)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(560, 0)
	v.add_theme_constant_override("separation", 12)
	_overlay.add_child(v)
	v.add_child(UiTheme.title(tr(end_title) if end_title != "" else tr("TIME'S UP!"), 58))
	var s := UiTheme.label(tr("Score: %d") % score, 40, UiTheme.TOXIC, true, 8)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(s)
	var b := UiTheme.label(tr("NEW BEST!") if is_best else tr("Best: %d") % SaveManager.best(minigame_id), 28, UiTheme.LIME_LIGHT, true, 6)
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(b)
	if in_run:
		var total := UiTheme.label(tr("Run total: %d") % int(GameData.run.get("total", 0)), 30, UiTheme.CREAM, true, 6)
		total.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(total)
		if minigame_id == "boss" and run_best:
			var rb := UiTheme.label(tr("NEW BEST RUN!"), 28, UiTheme.TOXIC, true, 6)
			rb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(rb)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	var again: Button
	if in_run and minigame_id != "boss":
		var label := tr("Boss fight ›") if GameData.run_next_id() == "boss" else tr("Next ›")
		again = UiTheme.button(label, func() -> void: Router.go("run_next", run_params()), 240, 64)
		row.add_child(again)
		row.add_child(UiTheme.button(tr("Quit run"), func() -> void:
			GameData.end_run()
			Router.go("minigames"), 200, 64))
	elif in_run:
		GameData.end_run()
		again = UiTheme.button(tr("New run"), func() -> void:
			GameData.start_run(hero_id)
			Router.go("run_next", {"hero": hero_id}), 220, 64)
		row.add_child(again)
		row.add_child(UiTheme.button(tr("Minigames"), func() -> void: Router.go("minigames"), 200, 64))
	else:
		again = UiTheme.button(tr("Play again"), func() -> void: Router.go(str(info.get("scene", "")), {"hero": hero_id}), 220, 64)
		row.add_child(again)
		row.add_child(UiTheme.button(tr("Minigames"), func() -> void: Router.go("minigames"), 200, 64))
	v.add_child(row)
	_center(_overlay)
	again.grab_focus.call_deferred()
	var h := GameData.hero(hero_id)
	var words: Array = h.get("words", [])
	if not words.is_empty():
		Audio.play(str(h.get("sound", "")))


# ------------------------------------------------------------------------------------------------ pause
func _on_corner() -> void:
	if finished:
		return
	if running or _counting:
		pause()
	else:
		Router.go(back_to)


## Pauses the round and shows the pause menu: Resume, the sound setting, how to play, and Quit.
func pause() -> void:
	if finished or autoplay or is_instance_valid(_pause_menu) or not (running or _counting):
		return
	get_tree().paused = true
	_pause_menu = Dialog.open(self, 720)
	_pause_menu.process_mode = Node.PROCESS_MODE_ALWAYS
	# Escape, B or Start closes it, which resumes
	_pause_menu.closed.connect(resume)
	_pause_menu.box.add_child(UiTheme.title(tr("PAUSED"), 64))
	HowToPlay.fill(_pause_menu.box, info, false)
	_pause_menu.box.add_child(SoundSetting.new())
	var quit_text := tr("Quit run") if GameData.in_run() else tr("Quit")
	_pause_menu.add_buttons([[tr("Resume"), resume], [quit_text, func() -> void:
		GameData.end_run()
		Router.go(back_to)]])


func resume() -> void:
	if is_instance_valid(_pause_menu):
		_pause_menu.queue_free()
	get_tree().paused = false


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			if finished:
				Router.go(back_to)
			elif is_instance_valid(_pause_menu):
				resume()
			else:
				_on_corner()
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED:
			# a call, a notification or another tab: don't lose the round
			pause()
