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
	var first: Dictionary = R.preview(R.TEE, Vector2.UP * 11.5).filter(func(h): return h.kind == "gate")[0]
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
	var well: Dictionary = R.Track.WELLS[0]
	var soft := R.preview(R.TEE, Vector2.UP * 7.)
	check(R.well_at(soft.back().at) == 0, "soft shot captured")
	var escape := R.preview(well.center, Vector2.RIGHT * 10.)
	check(R.well_at(escape.back().at) < 0, "well escape")
	var bending := R.preview(R.TEE, Vector2.UP * 11.5)
	check(bending.any(func(h): return h.kind == "field" and h.at.x < -.3), "well bends putt")
	# Collapsing the gap must recover a single twice-as-wide barrier.
	for e in [.05, .4, .9, 1.1, 2.5]:
		var joined := R.gate_probability(e, {"ev": .9, "nm": .25, "gap": 0.})
		check(absf(joined - R.transmission(e, .9, .5)) < .000001, "zero-gap limit")
	var peak := R.gate_probability(.391, R.GATES[1])
	check(peak > .9999 and R.gate_probability(.6, R.GATES[1]) < .65, "sub-barrier resonance")
	var chip := R.new()
	chip.shoot(Vector2.UP * 10., 30.)
	chip.advance(.4)
	check(
		chip.airborne and absf(chip.altitude - (5. * .4 - .5 * R.GRAVITY * .16)) < .0001,
		"ballistic height"
	)
	check(absf(chip.position.y + sqrt(75.) * .4) < .0001, "horizontal launch component")
	chip.advance(10.)
	check(chip.impacts.any(func(h): return h.kind == "land") and not chip.airborne, "touchdown")
	var low := R.preview(R.TEE, Vector2.UP * R.MAX_SPEED, 10.)
	var high := R.preview(R.TEE, Vector2.UP * R.MAX_SPEED, 15.)
	check(low[0].kind == "gate" and low[0].energy < R.energy(R.MAX_SPEED), "low shot sees gate")
	check(high[0].kind == "clear" and high[0].h1 > R.Track.GATE_TOP, "high shot clears gate")
	var miss := R.new()
	miss.shoot(Vector2.RIGHT * 19., 45.)
	miss.advance(12.)
	check(
		miss.position == R.TEE and miss.strokes == 1 and miss.impacts.back().kind == "out",
		"miss resets"
	)
	var drive := R.new()
	drive.shoot(Vector2.UP.rotated(.39) * R.MAX_SPEED, 45.)
	drive.advance(1.38)
	check(drive.full_power and drive.altitude > 9., "full-power drive")
	drive.advance(12.)
	check(drive.position.y < -35. and not drive.airborne, "cuts across dogleg")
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
			* rng.randf_range(2., R.MAX_SPEED)
		)
		var loft: float = 0. if i % 2 == 0 else rng.randf_range(1., 60.)
		a.shoot(v, loft)
		b.shoot(v, loft)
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
				and a.impacts.size() < 30
				and not a.airborne
				and a._segments < R.MAX_SEGMENTS
			),
			"rail containment at shot %d" % i
		)
	print("Physics failures: ", failures)
	quit(1 if failures else 0)
