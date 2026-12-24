extends SceneTree
## Record a real-time demonstration with Godot Movie Maker at 30 fps.
const Route = preload("res://Tests/route.gd")
var app = preload("res://Qolf.tscn").instantiate()


func _init() -> void:
	call_deferred("record")


func frames(n: int) -> void:
	for i in n:
		await process_frame


func record() -> void:
	app.testing = true
	root.add_child(app)
	app.set_process_input(false)
	if "--finish" in OS.get_cmdline_user_args():
		app.action("play")
		for i in range(Route.TARGETS.size() - 1):
			app.game.shoot(Route.launch(app.game.position, i))
			app.game.advance(20.)
		var shot := Route.launch(app.game.position, 8)
		app.direction = shot.normalized()
		app.speed = shot.length()
		app.course.yaw = Vector2.UP.angle_to(app.direction)
		app.course.intro = 0.
		await frames(54)
		app.hud.clicked(
			app.hud.buttons.filter(func(b): return b.id == "shoot")[0].rect.get_center()
		)
		await frames(315)
		print("Finish demo: ", app.game.sunk)
		quit(0 if app.game.sunk else 1)
		return
	await frames(45)
	app.action("play")
	await frames(40)
	if "--flight" in OS.get_cmdline_user_args():
		await flight()
		quit()
		return
	for i in Route.TARGETS.size():
		await frames(17)
		var launch := Route.launch(app.game.position, i)
		var delta := Vector2(
			app.direction.angle_to(launch) / .004, -265. * launch.length() / Route.R.MAX_SPEED
		)
		var anchor := Vector2(680, 725)
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = anchor
		click.pressed = true
		app._input(click)
		for j in 23:
			app.target(anchor + delta * smoothstep(0., 1., float(j + 1) / 23.))
			await process_frame
		await frames(9)
		click.position = anchor + delta
		click.pressed = false
		app._input(click)
		while app.game.velocity != Vector2.ZERO:
			await process_frame
	await frames(61)
	print("Review finished at ", app.game.strokes, " strokes. Sunk = ", app.game.sunk)
	quit(0 if app.game.sunk else 1)


## A continuous three-shot demonstration. The seed makes re-recordings repeatable.
func flight() -> void:
	app.game.rng.seed = 427
	for shot in [[7., 0., 0.], [19., 60., .414], [10.921, 0., -.225]]:
		await frames(39)
		var start: float = app.direction.angle()
		var end := Vector2.UP.rotated(shot[2]).angle()
		for j in 39:
			var f := smoothstep(0., 1., float(j + 1) / 39.)
			app.direction = Vector2.RIGHT.rotated(lerp_angle(start, end, f))
			app.loft = 5. * roundf(f * shot[1] / 5.)
			await process_frame
		var initial: float = app.speed
		for j in 42:
			app.speed = lerpf(initial, shot[0], smoothstep(0., 1., float(j + 1) / 42.))
			await process_frame
		await frames(41)
		app.strike()
		while app.game.velocity != Vector2.ZERO:
			await process_frame
		print("Shot ", app.game.strokes, " at ", app.game.position, " gates ", app.game.contacts)
	await frames(30)
