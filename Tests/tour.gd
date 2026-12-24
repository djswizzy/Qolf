extends SceneTree
## Verify a mouse-only tour using slider, loft, camera, spin and drag input.
const Rules = preload("res://game/physics.gd")
const Track = Rules.Track
# Speed in m/s, compass bearing in degrees, optional spin in quarter-turns.
const LINES := [
	[],
	[
		[11.4, 0, 1],
		[15.2, -19, 2],
		[12.2, 44, 2],
		[17.2, 17, 3],
		[13., -30, 3],
		[13.2, 28, 3],
		[15.2, -6, 0],
		[19., 7, 0]
	],
	[
		[19., 24],
		[11., 11],
		[16.4, -3],
		[16.8, 12],
		[16., -30],
		[9.6, 11],
		[8.8, 34],
		[9., -7],
		[15.2, 6]
	],
	[
		[14., 0],
		[11.4, 34],
		[9., 5],
		[12.8, 2],
		[15., 1],
		[18.2, -28],
		[11., 0],
		[9.8, 65],
		[16., 9],
		[13.8, -5.55]
	]
]
var app = preload("res://Qolf.tscn").instantiate()
var failures := 0


func _init() -> void:
	call_deferred("tour")


func check(ok: bool, title: String) -> void:
	if not ok:
		printerr("FAIL: ", title)
		failures += 1


func screen(id: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	if OS.get_cmdline_user_args().has("--capture"):
		root.get_texture().get_image().save_png("res://build/" + id + ".png")


func click(id: String) -> void:
	for b in app.hud.buttons:
		if b.id == id:
			mouse(b.rect.get_center(), true)
			mouse(b.rect.get_center(), false)
			return
	check(false, "missing button " + id)


func mouse(p: Vector2, down: bool, button := MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = down
	event.position = p
	root.push_input(event, true)


func move(p: Vector2, motion := Vector2.ZERO) -> void:
	var event := InputEventMouseMotion.new()
	event.position = p
	event.relative = motion
	root.push_input(event, true)


func controls() -> void:
	var slider: Rect2 = app.hud.power_rect
	mouse(slider.get_center(), true)
	var tip := slider.end - Vector2(.001, 1)
	move(tip)
	mouse(tip, false)
	check(app.speed > 18.99 and app.game.strokes == 0, "power slider without firing")
	click("higher")
	click("flat")
	check(app.loft == 0., "click loft to reset")
	var p := Vector2(640, 600)
	mouse(p, true)
	mouse(p, true, MOUSE_BUTTON_WHEEL_UP)
	check(app.loft == 5., "scroll during drag")
	mouse(p, true, MOUSE_BUTTON_RIGHT)
	mouse(p, false, MOUSE_BUTTON_RIGHT)
	mouse(p, false)
	check(app.loft == 0. and not app.dragging, "cancel drag restores loft")
	mouse(p, true, MOUSE_BUTTON_RIGHT)
	move(p + Vector2.RIGHT * 40., Vector2.RIGHT * 40.)
	mouse(p, false, MOUSE_BUTTON_RIGHT)
	check(app.direction.x > .1, "right drag")
	click("center")
	check(app.direction.is_equal_approx(Vector2.UP), "reset aim")
	click("view")
	click("details")
	await screen("detail5")
	check(app.course.top_view and app.hud.details, "open map and forecast")
	click("details")
	click("view")
	click("pause")
	await screen("controlpause")
	click("play")
	await screen("controls5")


func tour() -> void:
	app.testing = true
	app.options.sound = false
	root.add_child(app)
	await screen("main4")
	click("select")
	await screen("holes")
	click("hole_1")
	for i in range(1, 4):
		check(Track.index == i and app.best == 0, "fresh score")
		app.game.rng.seed = 123
		for j in 60:
			app._process(1. / 60.)
		if i == 1:
			await screen("spin5")
			await controls()
			click("spin")
			check(app.prepared == 1, "spin click")
		if i == 2:
			await screen("fringe5")
			var bar: Rect2 = app.hud.power_rect
			var pos := bar.position + Vector2(bar.size.x * inverse_lerp(.65, 19., 12.1), 14.)
			mouse(pos, true)
			mouse(pos, false)
		await screen("level%d" % i)
		var gates := {}
		for shot in LINES[i]:
			if i == 1:
				for j in posmod(shot[2] - app.prepared, 4):
					click("spin")
				check(app.prepared == shot[2], "spin selector")
			var angle: float = app.direction.angle_to(Vector2.UP.rotated(deg_to_rad(shot[1])))
			var offset := Vector2(angle / .004, -265. * shot[0] / Rules.MAX_SPEED)
			var from := Vector2(720, 640) - Vector2(offset.x * .5, 0.)
			mouse(from, true)
			move(from + offset)
			check(app.dragging and absf(app.speed - shot[0]) < .001, "drag calibrated")
			mouse(from + offset, false)
			for j in 600:
				app._process(1. / 60.)
				if app.game.velocity == Vector2.ZERO:
					break
			for hit in app.game.contacts:
				gates[hit.gate] = true
			check(app.game.velocity == Vector2.ZERO, "shot completed")
			await screen("hole%d_shot%d" % [i, app.game.strokes])
		print(
			Track.current.name,
			"   ",
			app.game.position,
			"   ",
			app.game.strokes,
			" strokes, gates ",
			gates
		)
		check(gates.size() == Track.gates.size(), "every new gate played")
		check(app.page == "won" and app.best == Track.current.par, "par and best")
		if app.page != "won":
			break
		click("next" if i < 3 else "select")
	await screen("scorecard")
	check(app.page == "select" and app.scores.size() == 3, "scorecard")
	click("hole_1")
	check(Track.index == 1 and app.best == 8 and app.game.strokes == 0, "revisit")
	await screen("revisit")
	click("pause")
	await screen("pause4")
	click("select")
	await screen("select4")
	click("back")
	check(app.page == "pause", "back to pause")
	print("Tour failures: ", failures)
	quit(1 if failures else 0)
