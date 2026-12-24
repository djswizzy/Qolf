extends SceneTree

const R = preload("res://game/physics.gd")
var failures := 0


func check(condition: bool, msg: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", msg)


func launch(p: Vector2, target: Vector2) -> Vector2:
	return p.direction_to(target) * sqrt(2. * R.DRAG * p.distance_to(target))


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
	var direct := launch(R.TEE, R.CUP)
	var route := R.preview(R.TEE, direct)
	check(route.size() == 3 and route.back().kind == "cup", "direct preview reaches the cup")
	check(
		route[0].energy > route[1].energy and route[0].energy < R.energy(direct.length()),
		"energy loss"
	)
	var normal := R.next_event(Vector2(0, 3), Vector2.UP, 8.)
	var oblique := R.next_event(Vector2(0, 3), Vector2(.6, -.8), 8.)
	check(normal.probability > oblique.probability, "oblique incidence")
	var made := 0
	var first := 0
	var sample := R.new()
	sample.rng.seed = 1289
	const TRIALS := 12000
	for i in TRIALS:
		sample.position = R.TEE
		sample.sunk = false
		sample.shoot(direct)
		sample.advance(8.)
		if sample.contacts[0].passed:
			first += 1
		if sample.sunk:
			made += 1
	var expected: float = route[0].probability * route[1].probability
	check(absf(float(first) / TRIALS - route[0].probability) < .015, "single gate frequency")
	check(absf(float(made) / TRIALS - expected) < .015, "two-gate frequency")
	print("Direct putt: %d/%d sunk, predicted %.3f%%" % [made, TRIALS, 100 * expected])
	for hz in [30., 60., 144.]:
		var round_ := R.new()
		for target in [Vector2(2.5, 1.4), Vector2(-2.75, -3.8), R.CUP]:
			round_.shoot(launch(round_.position, target))
			for frame in 800:
				round_.advance(1. / hz)
				if round_.velocity == Vector2.ZERO:
					break
			check(round_.contacts.is_empty(), "safe route clears both ends")
			check(round_.position.distance_to(target) < .001, "targeting at %s fps" % hz)
		check(round_.sunk and round_.strokes == 3, "safe par at %s fps" % hz)
	var fast := R.new()
	fast.position = R.CUP + Vector2.DOWN
	fast.shoot(Vector2.UP * 11.)
	fast.advance(.13)
	check(not fast.sunk and fast.position.y < R.CUP.y, "fast ball rolls over cup")
	for i in 300:
		var a := R.new()
		var b := R.new()
		a.rng.seed = i
		b.rng.seed = i
		var vel := Vector2.UP.rotated(i * .133) * (.7 + fmod(i * .727, 12.3))
		a.shoot(vel)
		b.shoot(vel)
		a.advance(8.)
		for frame in 300:
			b.advance(.017)
			if b.velocity == Vector2.ZERO:
				break
		check(
			a.position.distance_to(b.position) < .002 and a.contacts.size() == b.contacts.size(),
			"frame independence at shot %d" % i
		)
		check(
			(
				absf(a.position.x) <= R.LIMIT.x - R.RADIUS + .001
				and absf(a.position.y) <= R.LIMIT.y - R.RADIUS + .001
			),
			"rail containment"
		)
	print("Physics failures: ", failures)
	quit(1 if failures else 0)
