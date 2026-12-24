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
	click("select")
	await screen("select")
	click("hole_0")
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
	click("higher")
	check(app.loft == 5., "loft button")
	key(KEY_0)
	check(app.loft == 0., "reset loft")
	for i in 12:
		key(KEY_E)
	key(KEY_Q)
	check(app.loft == 55., "loft keyboard")
	key(KEY_0)
	# Exercise the same three player inputs used by the flight review.
	app.game.rng.seed = 427
	for shot in [[7., 0., 0.], [19., 60., .414], [10.921, 0., -.225]]:
		for i in int(shot[1] / 5.):
			key(KEY_E)
		var target := Vector2.UP.rotated(shot[2])
		var pixels := Vector2(
			app.direction.angle_to(target) / .004, -265. * shot[0] / Rules.MAX_SPEED
		)
		mouse(origin, true)
		mouse(origin + pixels, false)
		for j in 650:
			if app.game.velocity == Vector2.ZERO:
				break
			app._process(1. / 60.)
			var ball: Vector3 = app.course.electron.position
			var camera = app.course.camera
			check(
				(
					not camera.is_position_behind(ball)
					and root.get_visible_rect().has_point(camera.unproject_position(ball))
				),
				"flight framing"
			)
		if app.game.strokes == 1:
			check(Rules.well_at(app.game.position) == 0, "well captured the first shot")
		elif app.game.strokes == 2:
			check(
				app.game.full_power and app.game.position.y < -29. and app.loft == 0.,
				"max loft escape and reset"
			)
		else:
			check(
				(
					app.game.contacts.size() == 1
					and app.game.contacts[0].gate == 1
					and app.game.contacts[0].probability > .99
				),
				"resonance by drag"
			)
	app.action("play")
	await screen("fresh")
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
	check(app.page == "won" and app.best == Rules.Track.current.par, "finish and score")
	var cloth = app.course.flag
	var initial: PackedVector3Array = cloth.points.duplicate()
	var travel := 0.
	var framed := true
	for frame in 240:
		app._process(1. / 60.)
		travel = maxf(travel, initial[-1].distance_to(cloth.points[-1]))
		if frame < 90:
			continue
		for p in cloth.points:
			var pixel = app.course.camera.unproject_position(cloth.to_global(p))
			if not root.get_visible_rect().has_point(pixel):
				framed = false
		if frame == 160:
			await screen("won")
	check(framed, "cloth in the closing frame")
	check(travel > .1, "wind moves the fly edge")
	for row in cloth.ROWS:
		var index: int = row * cloth.COLS
		check(cloth.points[index] == initial[index], "hoist stays attached")
	app.options.motion = false
	initial = cloth.points.duplicate()
	app._process(.08)
	check(cloth.points == initial, "reduced motion stops cloth")
	app.options.motion = true
	click("play")
	await screen("replay")
	check(
		app.page == "playing" and app.game.strokes == 0 and app.best == Rules.Track.current.par,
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
