extends SceneTree
const Route = preload("res://Tests/route.gd")
## Run with a graphics display. Optional -- --capture stores the rendered screens.
const Rules = preload("res://game/physics.gd")
var app = preload("res://Qolf.tscn").instantiate()
var failures := 0


func _init() -> void:
	call_deferred("play")


func check(condition: bool, desc: String) -> void:
	if not condition:
		printerr("FAIL: ", desc)
		failures += 1


func screen(id: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	if OS.get_cmdline_user_args().has("--capture"):
		root.get_texture().get_image().save_png("res://build/" + id + ".png")


func click_at(pos: Vector2) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = pos
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)


func click(id: String) -> void:
	for button in app.hud.buttons:
		if button.id == id:
			click_at(button.rect.get_center())
			return
	check(false, "missing button " + id)


func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event, true)


func play() -> void:
	app.testing = true
	app.options.sound = false
	root.add_child(app)
	await screen("home")
	click("settings")
	await screen("settings")
	click("motion")
	check(not app.options.motion, "toggle motion")
	key(KEY_ESCAPE)
	await screen("back")
	click("guide_menu")
	await screen("guide_menu")
	click("back")
	await screen("home")
	click("play")
	await screen("playing")
	check(app.page == "playing", "play from menu")
	key(KEY_TAB)
	await screen("overhead")
	check(app.course.top_view, "overhead camera")
	key(KEY_TAB)
	key(KEY_SPACE)
	key(KEY_ESCAPE)
	var stopped: Vector2 = app.game.position
	await screen("pause")
	check(app.page == "pause" and stopped == app.game.position, "pause a shot")
	click("play")
	await screen("playing")
	check(app.game.strokes == 0, "restart")
	app.options.motion = true
	var start_camera: Vector3 = app.course.camera.position
	var origin := Vector2(720, 620)
	mouse(origin, true)
	mouse(origin + Vector2(50, -50), true, MOUSE_BUTTON_RIGHT)
	mouse(origin, false)
	check(not app.dragging and app.game.strokes == 0, "cancel putt")
	for i in Route.TARGETS.size():
		var impulse := Route.launch(app.game.position, i)
		var angle: float = app.direction.angle_to(impulse)
		var pixel := origin + Vector2(angle / .004, -265. * impulse.length() / Rules.MAX_SPEED)
		mouse(origin, true)
		var move := InputEventMouseMotion.new()
		move.position = pixel
		root.push_input(move, true)
		check(app.dragging and absf(app.speed - impulse.length()) < .001, "drag preview")
		mouse(pixel, false)
		check(app.game.velocity.length() > 0, "launched from drag")
		for j in 600:
			if app.game.velocity == Vector2.ZERO:
				break
			app._process(1. / 60.)
			var camera = app.course.camera
			var ball: Vector3 = app.course.electron.position
			var screen_point: Vector2 = camera.unproject_position(ball)
			if (
				camera.is_position_behind(ball)
				or not root.get_visible_rect().has_point(screen_point)
			):
				check(false, "ball in frame on shot %d" % i)
				break
			if j == 65 and i in [0, 3, 4, 7]:
				await screen("chase%d" % i)
		for j in 60:
			app._process(1. / 60.)
		await screen("shot" + str(app.game.strokes))
		if i == 0:
			check(
				start_camera.distance_to(app.course.camera.position) > 10.,
				"camera chased first putt"
			)
		check(app.game.contacts.is_empty(), "avoided gates")
	check(app.page == "won" and app.best == Rules.PAR, "finish and score")
	await screen("won")
	click("play")
	await screen("replay")
	check(
		app.page == "playing" and app.game.strokes == 0 and app.best == Rules.PAR,
		"replay preserves best"
	)
	print("Playthrough failures: ", failures)
	quit(1 if failures else 0)


func mouse(pos: Vector2, down: bool, button := MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.position = pos
	event.button_index = button
	event.pressed = down
	root.push_input(event, true)
