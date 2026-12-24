extends RefCounted
## Analytic rolls and ballistic flights. Positions use XZ, altitude measures
## the gap between the bottom of the ball and the local turf.
const Track = preload("res://game/track.gd")
const TEE := Track.TEE
const RADIUS := .19
const CAPTURE := .39
const LIP_SPEED := 3.8
const DRAG := 3.6
const GRAVITY := 9.81
const MAX_SPEED := 19.
const MAX_LOFT := 60.
const MAX_SEGMENTS := 384
const SHELLS := 24
const BOOST_SPEED := 13.
const MASS := 9.1093837139e-31
const JOULES_PER_EV := 1.602176634e-19
const HBAR := 1.054571817e-34
const VELOCITY_SCALE := 60000.0
const EPS := 0.000001

# Spin directions are quarter-turns in a plane. Each stroke prepares a fresh state.
var spin := 0
var discharged := {}
var alternate_exit := false
var vertical_speed := 0.
var altitude := 0.
var airborne := false
var full_power := false
var origin := TEE
var _segments := 0
var position := TEE
var velocity := Vector2.ZERO
var sunk := false
var strokes := 0
var impacts: Array[Dictionary] = []
var contacts: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var _pending: Dictionary = {}
var _start := Vector2.ZERO
var _initial := Vector2.ZERO
var _elapsed := 0.0


static func energy(speed: float) -> float:
	return 0.5 * MASS * pow(speed * VELOCITY_SCALE, 2) / JOULES_PER_EV


## Equal potential on both sides of a rectangular barrier. Writing the
## coefficient in terms of sinh(x)/x avoids a singularity when E = V.
static func transmission(e: float, v: float, width_nm: float) -> float:
	if v <= 0 or width_nm <= 0:
		return 1.0
	if e <= 0:
		return 0.0
	var b := 2.0 * MASS * JOULES_PER_EV * pow(width_nm * 1e-9 / HBAR, 2)
	var x := sqrt(b * absf(v - e))
	if e < v and x > 350.0:
		return 0.0
	var ratio := 1.0
	if x > 1e-6:
		ratio = (sinh(x) if e < v else sin(x)) / x
	return 1.0 / (1.0 + v * v * b * ratio * ratio / (4.0 * e))


## For a symmetric barrier pair sum all coherent internal reflections.
## The phase is measured at the faces, so the free-flight phase uses the gap only.
static func gate_probability(e: float, g: Dictionary) -> float:
	var single := transmission(e, g.ev, g.nm)
	if not g.has("gap") or single <= 0. or single >= 1.:
		return single
	var k := sqrt(2. * MASS * JOULES_PER_EV) * 1e-9 / HBAR
	var arg: float = k * g.nm * sqrt(absf(e - g.ev))
	var c := cosh(arg) if e < g.ev else cos(arg)
	var f := 1. if arg < 1e-6 else (sinh(arg) if e < g.ev else sin(arg)) / arg
	var s: float = (2. * e - g.ev) * k * g.nm * f / (2. * sqrt(e))
	var phase: float = k * sqrt(e) * g.gap + atan2(s, c)
	return 1. / (1. + 4. * (1. - single) * pow(cos(phase) / single, 2))


static func scatter(hit: Dictionary, gate: int, normal_speed: float) -> void:
	var g: Dictionary = Track.gates[gate]
	hit.gate = gate
	hit.at.y = g.z
	hit.energy = energy(normal_speed)
	if g.has("path_nm"):
		# Balanced two-path interferometer. Phase = p * path difference / hbar.
		var phase: float = MASS * VELOCITY_SCALE * absf(normal_speed) * g.path_nm * 1e-9 / HBAR
		hit.left = pow(cos(.5 * phase), 2)
	elif g.has("quantum"):
		# A single transition exchanges one packet with the longitudinal mode.
		hit.exchange = g.quantum if hit.energy >= -g.quantum else 0.
	elif not g.has("spin"):
		hit.probability = gate_probability(hit.energy, g)


static func spin_probability(prepared: int, axis: int) -> float:
	# cos²(theta / 2) for the four cardinal states, with exact endpoints.
	return [1., .5, 0., .5][posmod(prepared - axis, 4)]


## Concentric steps approximate U(r) = -depth * (1 - r²/R²).
## Tangential momentum is conserved. Insufficient radial energy at an
## outward step sends the ball back into the well.
static func field_hit(hit: Dictionary, p: Vector2, d: Vector2) -> void:
	for i in Track.wells.size():
		var well: Dictionary = Track.wells[i]
		var rel: Vector2 = well.center - p
		var r: float = well.radius
		if rel.length() > hit.distance + r:
			continue
		var side := rel.cross(d)
		if absf(side) >= r:
			continue
		var along := rel.dot(d)
		for j in range(1, SHELLS + 1):
			var shell := r * j / SHELLS
			var disc := shell * shell - side * side
			if disc <= 0.:
				continue
			var chord := sqrt(disc)
			var entering := along - chord > .0001
			var t := along - chord if entering else along + chord
			if t <= .0001 or t >= hit.distance:
				continue
			hit.kind = "field"
			hit.distance = t
			hit.normal = (p + d * t - well.center).normalized()
			hit.delta_ev = (
				well.depth * (2. * j - 1.) / (SHELLS * SHELLS) * (1. if entering else -1.)
			)
			hit.well = i
			hit.edge = j == SHELLS


static func well_at(p: Vector2) -> int:
	for i in Track.wells.size():
		if p.distance_to(Track.wells[i].center) < Track.wells[i].radius:
			return i
	return -1


func shoot(initial: Vector2, loft_degrees := 0.) -> void:
	if velocity != Vector2.ZERO or sunk or initial.is_zero_approx():
		return
	var angle := deg_to_rad(clampf(loft_degrees, 0., MAX_LOFT))
	var launch := initial.limit_length(MAX_SPEED)
	velocity = launch * cos(angle)
	vertical_speed = launch.length() * sin(angle)
	airborne = angle > 0.
	altitude = 0.
	full_power = launch.length() >= MAX_SPEED - .01
	origin = position
	strokes += 1
	impacts.clear()
	contacts.clear()
	discharged.clear()
	_pending.clear()
	_segments = 0


## Swept disk vs. a circular bumper or the round join between two rails.
static func circle_hit(
	hit: Dictionary, p: Vector2, d: Vector2, center: Vector2, radius: float, kind: String
) -> void:
	var rel := center - p
	var along := rel.dot(d)
	if along <= 0 or along - radius >= hit.distance:
		return
	var lateral := rel.cross(d)
	var disc := radius * radius - lateral * lateral
	if disc <= 0:
		return
	var t := along - sqrt(disc)
	if t >= -.0001 and t < hit.distance:
		hit.distance = maxf(0, t)
		hit.kind = kind
		hit.normal = (p + d * t - center).normalized()


static func rail_hit(
	hit: Dictionary, p: Vector2, d: Vector2, a: Vector2, b: Vector2, inward: Vector2
) -> void:
	var approach := -d.dot(inward)
	if approach <= EPS:
		return
	var t := ((p - a).dot(inward) - RADIUS) / approach
	if t < -.0001 or t >= hit.distance:
		return
	var u := (p + d * t - a).dot(b - a)
	if u >= 0 and u <= (b - a).length_squared():
		hit.kind = "rail"
		hit.distance = maxf(0, t)
		hit.normal = inward


## The preview and the ball use this same event solver. A change of slope
## ends one integration segment, without losing speed or changing heading.
static func next_event(p: Vector2, d: Vector2, speed: float) -> Dictionary:
	var rows := Track.sections
	var i := Track.span(p.y, d.y)
	var a: Vector4 = rows[i]
	var b: Vector4 = rows[i + 1]
	var drag := DRAG - GRAVITY * d.y * (b.w - a.w) / (b.x - a.x)
	var hit := {"kind": "stop", "distance": speed * speed / (2. * drag), "drag": drag, "gate": -1}
	if absf(d.y) > EPS:
		var seam := a if d.y > 0 else b
		var t := (-seam.x - p.y) / d.y
		if t > EPS and t < hit.distance:
			hit.kind = "seam"
			hit.distance = t
		for j in Track.gates.size():
			var gate: Dictionary = Track.gates[j]
			if absf(gate.z - p.y) < EPS:
				continue
			t = (gate.z - p.y) / d.y
			var x := p.x + t * d.x
			if t > EPS and t < hit.distance and x >= gate.lo and x <= gate.hi:
				hit.kind = "gate"
				hit.gate = j
				hit.distance = t
		# The launch strip works only in the direction of the arrows.
		if d.y < -.5 and p.y > Track.current.boost.y + EPS:
			t = (Track.current.boost.y - p.y) / d.y
			if t < hit.distance and absf(p.x + t * d.x - Track.current.boost.x) <= 1.25:
				hit.kind = "boost"
				hit.distance = t

	banks(hit, p, d, i)
	field_hit(hit, p, d)
	for peg in Track.pegs:
		if absf(p.y - peg.y) <= hit.distance + peg.z + RADIUS:
			circle_hit(hit, p, d, Vector2(peg.x, peg.y), RADIUS + peg.z, "bumper")

	var along := (Track.cup - p).dot(d)
	var disc := CAPTURE * CAPTURE - pow((Track.cup - p).cross(d), 2)
	if disc >= 0:
		var slow_at := (speed * speed - LIP_SPEED * LIP_SPEED) / (2. * drag)
		var enter := maxf(maxf(0, along - sqrt(disc)), slow_at)
		if enter <= along + sqrt(disc) and enter <= hit.distance:
			hit.distance = enter
			hit.kind = "cup"
	var dist: float = hit.distance
	if hit.kind == "stop":
		for g in Track.gates:
			if absf(p.y + d.y * dist - g.z) < .00002:
				dist = maxf(0, dist - .0001)
	hit.at = p + d * dist
	hit.speed = 0. if hit.kind == "stop" else sqrt(maxf(0, speed * speed - 2. * drag * dist))
	hit.time = (speed - hit.speed) / drag
	if hit.kind == "gate":
		scatter(hit, hit.gate, hit.speed * d.y)
	return hit


static func banks(hit: Dictionary, p: Vector2, d: Vector2, i: int) -> void:
	var rows := Track.sections
	var a: Vector4 = rows[i]
	var b: Vector4 = rows[i + 1]
	# Adjacent spans are needed where a ball touches a corner before its
	# centre reaches the seam. Inward normals work for angled banks too.
	for j in range(maxi(0, i - 1), mini(i + 2, rows.size() - 1)):
		for side in [-1., 1.]:
			var start := Track.edge(rows[j], side)
			var end := Track.edge(rows[j + 1], side)
			var tangent := (end - start).normalized()
			var n := Vector2(tangent.y, -tangent.x) * float(side)
			rail_hit(hit, p, d, start, end, n)
			circle_hit(hit, p, d, start, RADIUS, "rail")
	if i == 0:
		rail_hit(hit, p, d, Track.edge(a, -1), Track.edge(a, 1), Vector2.UP)
	if i == rows.size() - 2:
		rail_hit(hit, p, d, Track.edge(b, -1), Track.edge(b, 1), Vector2.DOWN)


## Exact time when a descending parabola reaches a local plane.
static func fall_time(height: float, up: float) -> float:
	var disc := up * up + 2. * GRAVITY * height
	return (up + sqrt(disc)) / GRAVITY if disc >= 0. else -1.


static func clearance(hit: Dictionary, t: float) -> float:
	return hit.h0 + hit.relative_up * t - .5 * GRAVITY * t * t


static func flight_event(p: Vector2, v: Vector2, h: float, up: float) -> Dictionary:
	var speed := v.length()
	var d := v.normalized()
	var i := Track.span(p.y, d.y)
	var a: Vector4 = Track.sections[i]
	var b: Vector4 = Track.sections[i + 1]
	var ground_rate := -v.y * (b.w - a.w) / (b.x - a.x)
	var rel := up - ground_rate
	var hit := {
		"kind": "land",
		"h0": h,
		"relative_up": rel,
		"time": maxf(0., fall_time(h, rel)),
		"speed": speed,
		"drag": 0.,
		"gate": -1,
		"air": true,
		"up": up
	}
	if absf(v.y) > EPS:
		var edge := a if v.y > 0 else b
		var t := (-edge.x - p.y) / v.y
		if t > EPS and t < hit.time:
			hit.time = t
			hit.kind = (
				"seam" if edge.x > Track.sections[0].x and edge.x < Track.sections[-1].x else "out"
			)
		for j in Track.gates.size():
			var g: Dictionary = Track.gates[j]
			t = (g.z - p.y) / v.y
			var x := p.x + v.x * t
			if t > EPS and t < hit.time and x >= g.lo and x <= g.hi:
				hit.time = t
				hit.gate = j
				hit.kind = "clear" if clearance(hit, t) > Track.GATE_TOP else "gate"

	# A low chip can still bank off a rail or a bumper. A high drive
	# may cross open space and rejoin the fairway before touchdown.
	var side_hit := {"distance": hit.time * speed}
	banks(side_hit, p, d, i)
	if side_hit.has("normal"):
		var t: float = side_hit.distance / speed
		if clearance(hit, t) < Track.RAIL_TOP:
			hit.kind = "rail"
			hit.normal = side_hit.normal
			hit.time = t
	for peg in Track.pegs:
		var center := Vector2(peg.x, peg.y)
		var radius: float = peg.z + RADIUS
		if center.distance_to(p) > speed * hit.time + radius:
			continue
		var wall := {"distance": hit.time * speed}
		circle_hit(wall, p, d, center, radius, "bumper")
		var top: float = Track.height(peg.y) + Track.PEG_TOP
		var dy: float = Track.height(p.y) + h - top
		if wall.has("normal"):
			var t: float = wall.distance / speed
			if dy + up * t - .5 * GRAVITY * t * t < 0.:
				hit.kind = "bumper"
				hit.normal = wall.normal
				hit.time = t
		var touch := fall_time(dy, up)
		if touch > EPS and touch < hit.time and center.distance_to(p + v * touch) < radius:
			hit.kind = "cap"
			hit.time = touch
	hit.at = p + v * hit.time
	hit.h1 = maxf(0., clearance(hit, hit.time))
	hit.vy = up - GRAVITY * hit.time
	if hit.kind == "gate":
		scatter(hit, hit.gate, v.y)
	elif hit.kind == "clear":
		hit.at.y = Track.gates[hit.gate].z
	elif hit.kind == "cap":
		hit.vy = maxf(2.4, absf(hit.vy) * .57)
	elif hit.kind == "land":
		hit.h1 = 0.
		if not Track.on_course(hit.at, RADIUS - .0001):
			hit.kind = "out"
		else:
			# Bounce on the local incline. The last small hop turns into roll.
			var rebound: float = (ground_rate - hit.vy) * .30
			hit.vy = ground_rate * .75 + rebound if rebound > 1.35 else 0.
			hit.settled = rebound <= 1.35
			if hit.settled and hit.at.distance_to(Track.cup) < CAPTURE and speed * .75 <= LIP_SPEED:
				hit.kind = "cup"
	return hit


static func outgoing(hit: Dictionary, d: Vector2) -> Vector2:
	var v: Vector2 = d * hit.speed
	match hit.kind:
		"rail", "bumper":
			v = v.bounce(hit.normal) * (.91 if hit.kind == "bumper" else .82)
		"boost":
			v = d * maxf(hit.speed, BOOST_SPEED)
		"gate":
			if hit.has("left"):
				# The two ports steer to opposite sides of the incoming line.
				var angle := atan2(d.x, absf(d.y)) * .35 + (-.47 if hit.to_left else .47)
				v = hit.speed * Vector2(sin(angle), signf(d.y) * cos(angle))
			elif hit.has("exchange"):
				v.y = signf(d.y) * sqrt(maxf(0., (hit.energy + hit.exchange) / energy(1.)))
			elif not hit.passed:
				v.y = -v.y
		"field":
			var n: Vector2 = hit.normal
			var normal := v.dot(n)
			var square: float = normal * normal + hit.delta_ev / energy(1.)
			if square <= 0:
				hit.reflected = true
				return v.bounce(n)
			v += n * (signf(normal) * sqrt(square) - normal)
		"land":
			v *= .75
		"cap":
			v *= .91
		"seam", "clear":
			pass
		_:
			return Vector2.ZERO
	return v


func segment() -> Dictionary:
	if airborne:
		return flight_event(position, velocity, altitude, vertical_speed)
	return next_event(position, velocity.normalized(), velocity.length())


func resolve(hit: Dictionary, predicting: bool) -> void:
	position = hit.at
	if hit.kind == "gate":
		var g: Dictionary = Track.gates[hit.gate]
		if g.has("spin"):
			hit.probability = spin_probability(spin, g.spin)
			hit.passed = sample(hit.probability, predicting)
			spin = g.spin if hit.passed else (g.spin + 2) % 4
		elif g.has("path_nm"):
			hit.to_left = sample(hit.left, predicting)
			if predicting and alternate_exit:
				hit.to_left = not hit.to_left
				alternate_exit = false
		elif g.has("quantum"):
			if g.quantum > 0.:
				hit.spent = discharged.has(hit.gate)
				if hit.spent:
					hit.exchange = 0.
				discharged[hit.gate] = true
		else:
			hit.passed = predicting or sample(hit.probability, false)
		contacts.append(hit)
	velocity = outgoing(hit, _initial.normalized())
	if airborne:
		altitude = hit.h1
		vertical_speed = hit.vy
		if hit.get("settled", false) or velocity == Vector2.ZERO:
			airborne = false
			altitude = 0.
			vertical_speed = 0.
	if hit.kind == "out":
		position = origin
	if hit.kind == "cup":
		sunk = true
		position = Track.cup
	if (
		hit.kind not in ["stop", "seam", "cup", "gate", "field"]
		or (hit.kind == "field" and hit.edge)
	):
		impacts.append(hit)
	_segments += 1
	if _segments >= MAX_SEGMENTS or velocity.length() < EPS:
		velocity = Vector2.ZERO


func sample(chance: float, predicting: bool) -> bool:
	if predicting:
		return chance >= .5
	return chance >= 1. or (chance > 0. and rng.randf() < chance)


static func preview(
	start: Vector2, initial: Vector2, loft_degrees := 0., prepared := 0, alternate := false
) -> Array[Dictionary]:
	var route: Array[Dictionary] = []
	var sim := new()
	sim.position = start
	sim.spin = prepared
	sim.alternate_exit = alternate
	sim.shoot(initial, loft_degrees)
	while sim.velocity != Vector2.ZERO:
		sim._initial = sim.velocity
		var hit: Dictionary = sim.segment()
		sim.resolve(hit, true)
		route.append(hit)
	return route


func advance(delta: float) -> void:
	while delta > 0. and velocity != Vector2.ZERO:
		if _pending.is_empty():
			_initial = velocity
			_start = position
			_elapsed = 0.
			_pending = segment()
		var hit := _pending
		_elapsed += delta
		if _elapsed < hit.time:
			var d := _initial.normalized()
			position = _start + d * (_initial.length() - .5 * hit.drag * _elapsed) * _elapsed
			velocity = d * maxf(0., _initial.length() - hit.drag * _elapsed)
			if airborne:
				altitude = maxf(0., clearance(hit, _elapsed))
				vertical_speed = hit.up - GRAVITY * _elapsed
			break
		delta = _elapsed - hit.time
		_pending = {}
		resolve(hit, false)
