extends SceneTree
## Check all three new holes through the running scene and their actual controls.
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
			app.hud.clicked(b.rect.get_center())
			return
	check(false, "missing button " + id)


func press(key: Key) -> void:
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = key
	app._input(event)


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
			press(KEY_F)
			check(app.prepared == 1, "spin hotkey")
		if i == 2:
			app.speed = 12.1
		await screen("level%d" % i)
		var gates := {}
		for shot in LINES[i]:
			if i == 1:
				for j in posmod(shot[2] - app.prepared, 4):
					click("spin")
				check(app.prepared == shot[2], "spin selector")
			app.speed = shot[0]
			app.direction = Vector2.UP.rotated(deg_to_rad(shot[1]))
			app._process(1. / 60.)
			press(KEY_SPACE)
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
	press(KEY_ESCAPE)
	await screen("pause4")
	click("select")
	await screen("select4")
	press(KEY_ESCAPE)
	check(app.page == "pause", "back to pause")
	print("Tour failures: ", failures)
	quit(1 if failures else 0)
