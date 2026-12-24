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
	await frames(45)
	app.action("play")
	await frames(40)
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
