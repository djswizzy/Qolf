extends SceneTree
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
	for target in [Vector2(2.5, 1.4), Vector2(-2.75, -3.8), Rules.CUP]:
		var pixel: Vector2 = app.course.camera.unproject_position(Vector3(target.x, 0, target.y))
		click_at(pixel)
		check(app.game.velocity.length() > 0, "launched from pointer")
		for i in 420:
			if app.game.velocity == Vector2.ZERO:
				break
			app._process(1. / 60.)
		check(app.game.position.distance_to(target) < .005, "mouse target " + str(target))
		await screen("shot" + str(app.game.strokes))
	check(app.page == "won" and app.best == 3, "finish and score")
	app._process(.35)
	await screen("won")
	click("play")
	await screen("replay")
	check(
		app.page == "playing" and app.game.strokes == 0 and app.best == 3, "replay preserves best"
	)
	print("Playthrough failures: ", failures)
	quit(1 if failures else 0)
