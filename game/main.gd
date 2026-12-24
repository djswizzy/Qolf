extends Node3D

const Track = preload("res://game/track.gd")
const Course = preload("res://game/course.gd")
const Rules = preload("res://game/physics.gd")
const Overlay = preload("res://game/interface.gd")
const SOUNDS := {
	"putt": preload("res://assets/audio/impactWood_light_000.ogg"),
	"pass": preload("res://assets/audio/phaseJump1.ogg"),
	"bounce": preload("res://assets/audio/phaserDown2.ogg"),
	"cup": preload("res://assets/audio/powerUp4.ogg")
}

var course := Course.new()
var game := Rules.new()
var hud := Overlay.new()
var page := "home"
var back_to := "home"
var scores := {}
var best: int:
	get:
		return scores.get(Track.current.key, 0)
	set(value):
		scores[Track.current.key] = value
var prepared := 0
var options := {"guide": true, "motion": true, "sound": true, "fullscreen": false}
var direction := Vector2.UP
var speed := 11.5
var loft := 0.
var drag_loft := 0.
var _preview_key := Vector4.INF
var _preview_loft := -1.
var sliding := false
var dragging := false
var orbiting := false
var drag_origin := Vector2.ZERO
var drag_pointer := Vector2.ZERO
var drag_direction := Vector2.UP
var drag_speed := 0.
var route: Array[Dictionary] = []
var alternate: Array[Dictionary] = []
var report := ""
var timer := 0.0
var new_best := false
var testing := false


func _ready() -> void:
	if not testing:
		var config := ConfigFile.new()
		if config.load("user://qolf.cfg") == OK:
			for hole in Track.HOLES:
				scores[hole.key] = config.get_value("score", hole.key, 0)
			for key in options:
				options[key] = config.get_value("options", key, options[key])
		get_window().min_size = Vector2i(880, 560)
		if options.fullscreen:
			get_window().mode = Window.MODE_FULLSCREEN
	add_child(course)
	hud.root = self
	add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func save() -> void:
	if testing:
		return
	var config := ConfigFile.new()
	config.load("user://qolf.cfg")
	config.set_value("score", Track.current.key, best)
	for key in options:
		config.set_value("options", key, options[key])
	config.save("user://qolf.cfg")


func goto(target: String) -> void:
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	cancel_drag()
	sliding = false
	orbiting = false
	page = target
	hud.focus = Track.index if page == "select" else 0
	hud.hover = -1
	hud.buttons.clear()
	hud.queue_redraw()


func start_hole(i: int) -> void:
	if i != Track.index:
		var old := course
		Track.select(i)
		course = Course.new()
		course.zoom = old.zoom
		remove_child(old)
		old.queue_free()
		add_child(course)
	hud.details = false
	game = Rules.new()
	prepared = 0
	_preview_key = Vector4.INF
	route.clear()
	alternate.clear()
	direction = Vector2.UP
	speed = 11.5
	loft = 0.
	course.burst_time = 1.
	course.surge = 0.
	course.aim_lift = 0.
	course.finish_time = 0.
	timer = 0.
	course.pulses.fill(0.)
	course.yaw = 0.
	course.pullback = 0.
	course.history.clear()
	course.top_view = false
	goto("playing")


func action(id: String) -> void:
	if id.begins_with("hole_"):
		start_hole(id.trim_prefix("hole_").to_int())
		return
	match id:
		"select":
			back_to = page
			goto("select")
		"next":
			start_hole(Track.index + 1)
		"spin":
			if Track.index == 1 and page == "playing" and game.velocity == Vector2.ZERO:
				prepared = (prepared + 1) % 4
				_preview_key = Vector4.INF
		"center":
			if game.velocity == Vector2.ZERO:
				cancel_drag()
				direction = Track.facing(game.position)
		"higher", "lower", "flat":
			if game.velocity == Vector2.ZERO and page == "playing":
				loft = (
					0.
					if id == "flat"
					else clampf(loft + (5. if id == "higher" else -5.), 0., Rules.MAX_LOFT)
				)
		"shoot":
			strike()
		"play":
			start_hole(Track.index)
		"guide_menu", "settings":
			back_to = page
			goto(id)
		"back":
			goto(back_to)
		"home", "pause", "playing":
			goto(id)
		"view":
			sliding = false
			course.top_view = not course.top_view
		"quit":
			get_tree().quit()
		_:
			if options.has(id):
				options[id] = not options[id]
				if id == "fullscreen":
					get_window().mode = (
						Window.MODE_FULLSCREEN if options[id] else Window.MODE_WINDOWED
					)
				save()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and page == "playing" and not testing:
		goto("pause")


func _input(event: InputEvent) -> void:
	if (
		event is InputEventKey
		and event.pressed
		and page == "playing"
		and event.keycode in [KEY_E, KEY_Q, KEY_0]
	):
		action({KEY_E: "higher", KEY_Q: "lower", KEY_0: "flat"}[event.keycode])
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			match page:
				"playing":
					if dragging:
						cancel_drag()
					else:
						goto("pause")
				"pause":
					goto("playing")
				"settings", "guide_menu", "select":
					goto(back_to)
				"won":
					goto("home")
			return
		if page != "playing":
			hud.keyboard(event.keycode)
		elif event.keycode == KEY_F:
			action("spin")
		elif event.keycode == KEY_TAB:
			cancel_drag()
			action("view")
		elif event.keycode == KEY_SPACE and not dragging and not sliding:
			strike()
		elif event.keycode == KEY_R and game.velocity == Vector2.ZERO:
			action("center")
	if event is InputEventMouseMotion:
		hud.pointer(event.position)
		if sliding:
			hud.set_power(event.position.x)
		elif dragging:
			target(event.position)
		elif orbiting and game.velocity == Vector2.ZERO:
			direction = direction.rotated(event.relative.x * .005).normalized()
	if not event is InputEventMouseButton:
		return
	if sliding:
		if event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			hud.set_power(event.position.x)
			sliding = false
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			sliding = false
			speed = drag_speed
		return
	if event.button_index == MOUSE_BUTTON_LEFT and event.pressed and hud.clicked(event.position):
		return
	if page != "playing":
		return
	match event.button_index:
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
			if event.pressed:
				if dragging:
					action("higher" if event.button_index == MOUSE_BUTTON_WHEEL_UP else "lower")
					return
				course.zoom = clampf(
					course.zoom + (-.1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else .1),
					.68,
					1.72
				)
		MOUSE_BUTTON_RIGHT:
			if dragging:
				cancel_drag()
			else:
				orbiting = event.pressed
		MOUSE_BUTTON_LEFT:
			if (
				event.pressed
				and not orbiting
				and game.velocity == Vector2.ZERO
				and course.intro < .02
			):
				dragging = true
				drag_origin = event.position
				drag_pointer = event.position
				drag_direction = direction
				drag_speed = speed
				drag_loft = loft
				speed = 0.
			elif not event.pressed and dragging:
				target(event.position)
				if speed < .65:
					cancel_drag()
				else:
					dragging = false
					strike()


func cancel_drag() -> void:
	if dragging:
		direction = drag_direction
		speed = drag_speed
		loft = drag_loft
		dragging = false


func target(pixel: Vector2) -> void:
	# Positions use the stretched viewport's coordinates, independent of DPI.
	drag_pointer = pixel
	var delta := pixel - drag_origin
	direction = drag_direction.rotated(delta.x * .004).normalized()
	speed = Rules.MAX_SPEED * clampf(-delta.y / 265., 0., 1.)


func strike() -> void:
	if game.velocity.is_zero_approx() and speed > .6 and not game.sunk:
		game.spin = prepared
		game.shoot(direction * speed, loft)
		course.launch(game)
		timer = 0.
		effect("putt", .72 if game.full_power else 1.)
		if game.full_power:
			effect("pass", .66)
			report = "Full power"
			timer = .72


func effect(id: String, pitch := 1.) -> void:
	if not options.sound:
		return
	var player := AudioStreamPlayer.new()
	add_child(player)
	player.stream = SOUNDS[id]
	player.pitch_scale = pitch
	player.volume_db = -12. if id != "putt" else -5.
	player.finished.connect(player.queue_free)
	player.play()


func _process(dt: float) -> void:
	course.reduced = not options.motion
	var menu := (
		page == "home" or (page in ["settings", "guide_menu", "select"] and back_to == "home")
	)
	if page != "playing" or game.velocity != Vector2.ZERO:
		route.clear()
		alternate.clear()
		_preview_key = Vector4.INF
	if page == "playing":
		timer = maxf(timer - dt, 0.)
		if game.velocity == Vector2.ZERO:
			if not dragging and not sliding:
				var step := dt * (.19 if Input.is_key_pressed(KEY_SHIFT) else 1.)
				var turn := (
					int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))
					- int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
				)
				var power := (
					int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
					- int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))
				)
				if direction.is_zero_approx():
					direction = Vector2.UP
				direction = direction.rotated(step * turn * 1.35).normalized()
				speed = clampf(speed + power * step * 4.2, .65, Rules.MAX_SPEED)
			var initial := direction * speed
			var key := Vector4(game.position.x, game.position.y, initial.x, initial.y)
			if key != _preview_key or loft != _preview_loft:
				route = Rules.preview(game.position, initial, loft, prepared)
				alternate.clear()
				if route.any(func(h): return h.has("left") and h.left > .001 and h.left < .999):
					alternate = Rules.preview(game.position, initial, loft, prepared, true)
				_preview_key = key
				_preview_loft = loft
		else:
			var prev := game.contacts.size()
			var collisions := game.impacts.size()
			game.advance(dt)
			for i in range(collisions, game.impacts.size()):
				var hit: Dictionary = game.impacts[i]
				if hit.kind == "out":
					report = "Out of bounds   /   Shot reset"
					timer = 2.
					effect("bounce", .72)
				elif hit.kind == "field":
					report = (
						"Attractive well"
						if hit.delta_ev > 0
						else ("Bound" if hit.get("reflected", false) else "Well escaped")
					)
					timer = .88
				elif hit.kind == "clear":
					report = "Cleared gate %d" % (hit.gate + 1)
					timer = .95
				elif hit.kind in ["land", "cap"]:
					if absf(hit.up) > 2.:
						effect("putt", .85)
				elif hit.kind == "boost":
					report = "Launch strip"
					timer = 1.4
					effect("pass")
				elif hit.speed > 2.:
					effect("putt" if hit.kind == "rail" else "bounce")
			for i in range(prev, game.contacts.size()):
				var hit: Dictionary = game.contacts[i]
				course.pulses[hit.gate] = 1.
				var g: Dictionary = Track.gates[hit.gate]
				effect("pass" if hit.get("passed", true) else "bounce")
				timer = 1.65
				if g.has("path_nm"):
					report = "Left exit" if hit.to_left else "Right exit"
				elif g.has("quantum"):
					report = (
						"Below threshold"
						if hit.exchange == 0
						else "%+.2f eV transferred" % hit.exchange
					)
					if hit.get("spent", false):
						report = "Gate discharged"
				else:
					var outcome := "Reflected"
					if g.has("spin"):
						outcome = "Spin aligned" if hit.passed else "Spin rejected"
					elif hit.passed:
						outcome = "Tunneled" if hit.energy < g.ev else "Transmitted"
						if g.has("gap") and hit.probability > .98:
							outcome = "Resonance"
					report = "%s   /   %.0f%% pass chance" % [outcome, hit.probability * 100.]
			if game.sunk:
				effect("cup")
				new_best = best == 0 or game.strokes < best
				if new_best:
					best = game.strokes
					save()
				goto("won")
			elif game.velocity == Vector2.ZERO:
				loft = 0.
				if Rules.well_at(game.position) >= 0:
					report = "In a well   /   Loft to escape"
					timer = 2.
				direction = Track.facing(game.position)
				var distance := game.position.distance_to(Track.cup)
				speed = minf(11.5, sqrt(2. * Rules.DRAG * distance) * .94)
	var frozen := (
		page == "pause" or (page in ["settings", "guide_menu", "select"] and back_to == "pause")
	)
	course.charged = page == "playing" and speed >= Rules.MAX_SPEED - .01
	course.loft = loft if not menu else 0.
	course.update_scene(0. if frozen else dt, game, menu, route if options.guide else [], direction)
	hud.queue_redraw()
