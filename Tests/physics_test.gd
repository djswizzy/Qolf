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
		check(round_.sunk and round_.strokes == R.Track.current.par, "safe par at %s fps" % hz)
	var hill := R.next_event(Vector2(14, -60), Vector2.UP, 10.)
	check(hill.drag > R.DRAG, "uphill deceleration")
	check(R.next_event(Vector2(14, -65), Vector2.DOWN, 10.).drag < R.DRAG, "downhill")
	var peg := R.preview(Vector2(-2.3, -16), Vector2.UP * 5.)
	check(peg[0].kind == "bumper" and peg[1].at.y > peg[0].at.y, "bumper rebounds")
	var fast := R.new()
	fast.position = R.Track.cup + Vector2.DOWN
	fast.shoot(Vector2.UP * 11.)
	fast.advance(.13)
	check(not fast.sunk and fast.position.y < R.Track.cup.y, "fast ball rolls over cup")
	var well: Dictionary = R.Track.wells[0]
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
	var peak := R.gate_probability(.391, R.Track.gates[1])
	check(peak > .9999 and R.gate_probability(.6, R.Track.gates[1]) < .65, "sub-barrier resonance")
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
	for index in range(1, 4):
		R.Track.select(index)
		test_hole(index)
	R.Track.select(0)
	print("Physics failures: ", failures)
	quit(1 if failures else 0)


func test_hole(index: int) -> void:
	var tee := R.TEE
	var drive := Vector2.UP * 11.5
	var sim := R.new()
	sim.rng.seed = 5917
	var path := R.preview(tee, drive)
	var hit: Dictionary = path[0]
	check(hit.kind == "gate", "new tee reaches a gate")
	check(R.Track.on_course(R.Track.cup, R.CAPTURE), "cup in bounds")
	check(R.Track.to_pin(tee) > 155., "long course")
	for row in R.Track.sections:
		check(R.Track.on_course(R.Track.center(row)), "centre stays inside")
	match index:
		1:
			check(hit.probability == .5, "perpendicular spin")
			var matched := R.preview(tee, drive, 0., 1)
			var opposite := R.preview(tee, drive, 0., 3)
			check(matched[0].probability == 1. and matched.back().at.y < -9., "matched spin")
			check(opposite[0].probability == 0. and opposite.back().at.y > -9., "opposite spin")
			sim.shoot(drive)
			sim.advance(10.)
			check(sim.spin == (1 if sim.contacts[0].passed else 3), "post-measurement state")
		2:
			var other := R.preview(tee, drive, 0., 0, true)
			check(hit.left < .001 and hit.to_left != other[0].to_left, "opposite output ports")
			check(path.back().at.x > 0. and other.back().at.x < 0., "distinct exits")
			var tuned := R.preview(tee, Vector2.UP * 12.1)
			check(absf(tuned[0].left - .26) < .01, "power tunes interference")
			var left := 0
			for trial in 2000:
				sim.position = tee
				sim.shoot(Vector2.UP * 12.1)
				sim.advance(10.)
				if sim.contacts[0].to_left:
					left += 1
			check(absf(left / 2000. - tuned[0].left) < .035, "port frequency")
		3:
			check(hit.exchange == 1.35, "energy packet")
			var v := R.outgoing(hit, Vector2.UP)
			check(absf(R.energy(v.y) - hit.energy - 1.35) < .0001, "fixed energy gained")
			var approach := Vector2(0., -160.)
			var low := R.preview(approach, Vector2.UP * 8.)[0]
			var high := R.preview(approach, Vector2.UP * 12.)[0]
			check(low.exchange == 0. and high.exchange == -.72, "braking threshold")
			check(
				absf(R.energy(R.outgoing(high, Vector2.UP).y) - high.energy + .72) < .0001,
				"fixed loss"
			)
			var bank := R.preview(
				Vector2(-8.070289, -85.82194), Vector2.UP.rotated(deg_to_rad(20.)) * 15.6
			)
			var gains := bank.filter(func(h): return h.get("exchange", 0.) > 0.)
			check(
				gains.size() == 1 and bank.any(func(h): return h.get("spent", false)),
				"no repeated gain"
			)
	var rng := RandomNumberGenerator.new()
	rng.seed = 987
	for i in 500:
		var row := R.Track.section(-rng.randf_range(0., -R.Track.cup.y))
		var start := R.Track.center(row)
		var shot := Vector2.UP.rotated(rng.randf_range(-1.4, 1.4)) * rng.randf_range(1., 19.)
		var loft := rng.randf_range(5., 60.) if i % 2 else 0.
		var a := R.new()
		var b := R.new()
		for model in [a, b]:
			model.position = start
			model.rng.seed = i
			model.spin = i % 4
			model.shoot(shot, loft)
		a.advance(20.)
		for frame in 900:
			b.advance(1. / 60.)
			if b.velocity == Vector2.ZERO:
				break
		check(
			a.velocity == Vector2.ZERO and a.position.distance_to(b.position) < .002,
			"new hole frame rate"
		)
		check(
			a._segments < R.MAX_SEGMENTS and R.Track.on_course(a.position),
			"new hole bounds %d/%d" % [index, i]
		)
