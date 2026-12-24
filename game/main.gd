extends Node3D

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
var best := 0
var options := {"guide": true, "motion": true, "sound": true, "fullscreen": false}
var direction := Vector2.UP
var speed := 9.6
var dragging := false
var route: Array[Dictionary] = []
var report := ""
var timer := 0.0
var new_best := false
var testing := false


func _ready() -> void:
	if not testing:
		var config := ConfigFile.new()
		if config.load("user://qolf.cfg") == OK:
			best = config.get_value("score", "best", 0)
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
	config.set_value("score", "best", best)
	for key in options:
		config.set_value("options", key, options[key])
	config.save("user://qolf.cfg")


func goto(target: String) -> void:
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	dragging = false
	page = target
	hud.focus = 0
	hud.hover = -1
	hud.buttons.clear()
	hud.queue_redraw()


func action(id: String) -> void:
	match id:
		"shoot":
			strike()
		"play":
			game = Rules.new()
			direction = Vector2.UP
			speed = 9.6
			timer = 0.
			course.pulses = [0., 0.]
			course.history.clear()
			course.top_view = false
			goto("playing")
		"guide_menu", "settings":
			back_to = page
			goto(id)
		"back":
			goto(back_to)
		"home", "pause", "playing":
			goto(id)
		"view":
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
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			match page:
				"playing":
					if dragging:
						dragging = false
					else:
						goto("pause")
				"pause":
					goto("playing")
				"settings", "guide_menu":
					goto(back_to)
				"won":
					goto("home")
			return
		if page != "playing":
			hud.keyboard(event.keycode)
		elif event.keycode == KEY_TAB:
			dragging = false
			action("view")
		elif event.keycode == KEY_SPACE and not dragging:
			strike()
	if event is InputEventMouseMotion:
		hud.pointer(event.position)
		if dragging:
			target(event.position)
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			dragging = false
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				if hud.clicked(event.position):
					return
				if page == "playing" and game.velocity == Vector2.ZERO and course.intro < .02:
					dragging = true
					target(event.position)
			elif dragging:
				target(event.position)
				dragging = false
				strike()


func target(pixel: Vector2) -> void:
	var cam := course.camera
	var point = Plane(Vector3.UP, 0).intersects_ray(
		cam.project_ray_origin(pixel), cam.project_ray_normal(pixel)
	)
	if point != null:
		var delta := Vector2(point.x, point.z) - game.position
		direction = delta.normalized()
		speed = minf(sqrt(2. * Rules.DRAG * delta.length()), Rules.MAX_SPEED)


func strike() -> void:
	if game.velocity.is_zero_approx() and speed > .6 and not game.sunk:
		game.shoot(direction * speed)
		timer = 0.
		effect("putt")


func effect(id: String) -> void:
	if not options.sound or testing:
		return
	var player := AudioStreamPlayer.new()
	add_child(player)
	player.stream = SOUNDS[id]
	player.volume_db = -12. if id != "putt" else -5.
	player.finished.connect(player.queue_free)
	player.play()


func _process(dt: float) -> void:
	course.reduced = not options.motion
	var menu := page == "home" or (page in ["settings", "guide_menu"] and back_to == "home")
	route.clear()
	if page == "playing":
		timer = maxf(timer - dt, 0.)
		if game.velocity == Vector2.ZERO:
			if not dragging:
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
			route = Rules.preview(game.position, direction * speed)
		else:
			var prev := game.contacts.size()
			game.advance(dt)
			for i in range(prev, game.contacts.size()):
				var hit: Dictionary = game.contacts[i]
				course.pulses[hit.gate] = 1.
				effect("pass" if hit.passed else "bounce")
				timer = 1.65
				var outcome := "Reflected"
				if hit.passed:
					outcome = "Tunneled" if hit.energy < Rules.GATES[hit.gate].ev else "Transmitted"
				report = "%s   /   %.0f%% pass chance" % [outcome, hit.probability * 100.]
			if game.sunk:
				effect("cup")
				new_best = best == 0 or game.strokes < best
				if new_best:
					best = game.strokes
					save()
				goto("won")
			elif game.velocity == Vector2.ZERO:
				direction = (Rules.CUP - game.position).normalized()
				speed = minf(
					Rules.MAX_SPEED,
					sqrt(2. * Rules.DRAG * game.position.distance_to(Rules.CUP)) * .92
				)
	var frozen := page == "pause" or (page in ["settings", "guide_menu"] and back_to == "pause")
	course.update_scene(0. if frozen else dt, game, menu, route if options.guide else [])
	hud.queue_redraw()
