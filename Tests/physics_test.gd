extends SceneTree
const Route = preload("res://Tests/route.gd")

const R = preload("res://game/physics.gd")
var failures := 0


func check(condition: bool, msg: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", msg)


func _init() -> void:
	check(is_equal_approx(R.energy(8), 4. * R.energy(4)), "quadratic kinetic energy")
	for pair in [[.5, .6159662973], [1., .7920990187], [2., .9163581481]]:
		check(
			absf(R.transmission(pair[0], 1., .2) - pair[1]) < 1e-8,
			"reference T for E=" + str(pair[0])
		)
	check(
		R.transmission(0, 1, .2) == 0 and R.transmission(.5, 0, .2) == 1,
		"zero-energy and free cases"
	)
	check(R.transmission(.5, 1, 1000) == 0, "opaque limit")
	check(R.transmission(.5, 1, .25) < R.transmission(.5, 1, .15), "width dependence")
	for e in [.9999999999, 1.0000000001]:
		check(absf(R.transmission(e, 1., .2) - .7920990187) < 1e-8, "threshold continuity")
	check(R.Track.to_pin(R.TEE) > 150., "long route")
	var normal := R.next_event(Vector2(0, -9), Vector2.UP, 9.)
	var oblique := R.next_event(Vector2(0, -9), Vector2(.6, -.8), 9.)
	check(normal.probability > oblique.probability, "oblique incidence")
	var first := R.preview(R.TEE, Vector2.UP * 11.5)[0]
	check(first.kind == "gate" and first.energy < R.energy(11.5), "drag before gate")
	var sample := R.new()
	sample.rng.seed = 1289
	const TRIALS := 12000
	var made := 0
	for i in TRIALS:
		sample.position = R.TEE
		sample.shoot(Vector2.UP * 11.5)
		sample.advance(10.)
		if sample.contacts[0].passed:
			made += 1
	check(absf(float(made) / TRIALS - first.probability) < .015, "gate frequency")
	print("Tee gate passes: %d/%d, predicted %.3f%%" % [made, TRIALS, 100 * first.probability])
	for hz in [30., 60., 144.]:
		var round_ := R.new()
		for i in Route.TARGETS.size():
			var velocity := Route.launch(round_.position, i)
			var path := R.preview(round_.position, velocity)
			round_.shoot(velocity)
			for frame in 1400:
				round_.advance(1. / hz)
				if round_.velocity == Vector2.ZERO:
					break
			check(round_.contacts.is_empty(), "safe shot %d clears barriers" % i)
			if i == 3:
				check(
					(
						round_.impacts.size() == 2
						and round_.impacts[0].kind == "boost"
						and round_.impacts[1].kind == "rail"
					),
					"bridge boost and bank"
				)
			if not round_.sunk:
				check(round_.position.distance_to(path.back().at) < .002, "predicted landing")
		check(round_.sunk and round_.strokes == R.PAR, "safe par at %s fps" % hz)
	var hill := R.next_event(Vector2(14, -60), Vector2.UP, 10.)
	check(hill.drag > R.DRAG, "uphill deceleration")
	check(R.next_event(Vector2(14, -65), Vector2.DOWN, 10.).drag < R.DRAG, "downhill")
	var peg := R.preview(Vector2(-2.3, -16), Vector2.UP * 5.)
	check(peg[0].kind == "bumper" and peg[1].at.y > peg[0].at.y, "bumper rebounds")
	var fast := R.new()
	fast.position = R.CUP + Vector2.DOWN
	fast.shoot(Vector2.UP * 11.)
	fast.advance(.13)
	check(not fast.sunk and fast.position.y < R.CUP.y, "fast ball rolls over cup")
	var rng := RandomNumberGenerator.new()
	rng.seed = 2273
	var a := R.new()
	var b := R.new()
	for i in 5000:
		if a.sunk or i % 30 == 0:
			a = R.new()
			b = R.new()
			a.rng.seed = 2087 + i
			b.rng.seed = 2087 + i
		var v := (
			R.Track.facing(a.position).rotated(rng.randf_range(-1.25, 1.25))
			* rng.randf_range(4., 13.5)
		)
		a.shoot(v)
		b.shoot(v)
		a.advance(20.)
		for j in 600:
			b.advance(.017)
			if b.velocity == Vector2.ZERO:
				break
		check(
			(
				a.velocity == Vector2.ZERO
				and a.position.distance_to(b.position) < .002
				and a.contacts.size() == b.contacts.size()
			),
			"frame independence at shot %d" % i
		)
		var row := R.Track.section(a.position.y)
		check(
			(
				a.position.y <= 3.811
				and a.position.y >= -138.811
				and absf(a.position.x - row.y) <= row.z - .188
				and a.impacts.size() < 20
			),
			"rail containment at shot %d" % i
		)
	print("Physics failures: ", failures)
	quit(1 if failures else 0)
