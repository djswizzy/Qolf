extends RefCounted
## Piecewise straight rolls on a contoured green. Positions use horizontal XZ.
const Track = preload("res://game/track.gd")
const TEE := Track.TEE
const CUP := Track.CUP
const PAR := Track.PAR
const GATES := Track.GATES
const RADIUS := .19
const CAPTURE := .39
const LIP_SPEED := 3.8
const DRAG := 3.6
const GRAVITY := 9.81
const MAX_SPEED := 13.5
const BOOST_SPEED := 13.
const MASS := 9.1093837139e-31
const JOULES_PER_EV := 1.602176634e-19
const HBAR := 1.054571817e-34
const VELOCITY_SCALE := 60000.0
const EPS := 0.000001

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


func shoot(initial: Vector2) -> void:
	if velocity != Vector2.ZERO or sunk or initial.is_zero_approx():
		return
	velocity = initial.limit_length(MAX_SPEED)
	strokes += 1
	impacts.clear()
	contacts.clear()
	_pending.clear()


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
	var rows := Track.SECTIONS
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
		for j in GATES.size():
			var gate: Dictionary = GATES[j]
			if absf(gate.z - p.y) < EPS:
				continue
			t = (gate.z - p.y) / d.y
			var x := p.x + t * d.x
			if t > EPS and t < hit.distance and x >= gate.lo and x <= gate.hi:
				hit.kind = "gate"
				hit.gate = j
				hit.distance = t
		# The launch strip works only in the direction of the arrows.
		if d.y < -.5 and p.y > Track.BOOST_Z + EPS:
			t = (Track.BOOST_Z - p.y) / d.y
			if t < hit.distance and absf(p.x + t * d.x - Track.BOOST_X) <= Track.BOOST_HALF:
				hit.kind = "boost"
				hit.distance = t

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
	for peg in Track.PEGS:
		if absf(p.y - peg.y) <= hit.distance + peg.z + RADIUS:
			circle_hit(hit, p, d, Vector2(peg.x, peg.y), RADIUS + peg.z, "bumper")

	var along := (CUP - p).dot(d)
	var disc := CAPTURE * CAPTURE - pow((CUP - p).cross(d), 2)
	if disc >= 0:
		var slow_at := (speed * speed - LIP_SPEED * LIP_SPEED) / (2. * drag)
		var enter := maxf(maxf(0, along - sqrt(disc)), slow_at)
		if enter <= along + sqrt(disc) and enter <= hit.distance:
			hit.distance = enter
			hit.kind = "cup"
	var dist: float = hit.distance
	if hit.kind == "stop":
		for g in GATES:
			if absf(p.y + d.y * dist - g.z) < .00002:
				dist = maxf(0, dist - .0001)
	hit.at = p + d * dist
	hit.speed = 0. if hit.kind == "stop" else sqrt(maxf(0, speed * speed - 2. * drag * dist))
	hit.time = (speed - hit.speed) / drag
	if hit.kind == "gate":
		var g: Dictionary = GATES[hit.gate]
		hit.at.y = g.z
		hit.energy = energy(hit.speed * d.y)
		hit.probability = transmission(hit.energy, g.ev, g.nm)
	return hit


static func outgoing(hit: Dictionary, d: Vector2) -> Vector2:
	var v: Vector2 = d * hit.speed
	match hit.kind:
		"rail", "bumper":
			v = v.bounce(hit.normal) * (.91 if hit.kind == "bumper" else .82)
		"boost":
			v = d * maxf(hit.speed, BOOST_SPEED)
		"gate":
			if not hit.passed:
				v.y = -v.y
		"seam":
			pass
		_:
			return Vector2.ZERO
	return v


static func preview(start: Vector2, initial: Vector2) -> Array[Dictionary]:
	var route: Array[Dictionary] = []
	var p := start
	var v := initial.limit_length(MAX_SPEED)
	for bounce in 48:
		if v.length() < EPS:
			break
		var hit := next_event(p, v.normalized(), v.length())
		hit.passed = true  # conditional on passing earlier gates
		route.append(hit)
		p = hit.at
		v = outgoing(hit, v.normalized())
	return route


func advance(delta: float) -> void:
	var events := 0
	while delta > 0.0 and velocity != Vector2.ZERO:
		events += 1
		if events > 64:
			velocity = Vector2.ZERO
			break
		# Integrate each segment from its original state to avoid accumulating
		# float error or skipping a contact near a frame boundary.
		if _pending.is_empty():
			_initial = velocity
			_start = position
			_elapsed = 0.0
			_pending = next_event(position, velocity.normalized(), velocity.length())
		var d := _initial.normalized()
		var speed := _initial.length()
		var hit := _pending
		_elapsed += delta
		if _elapsed < hit.time:
			position = _start + d * (speed - 0.5 * hit.drag * _elapsed) * _elapsed
			velocity = d * maxf(0.0, speed - hit.drag * _elapsed)
			break
		delta = _elapsed - hit.time
		_pending = {}
		position = hit.at
		if hit.kind == "cup":
			sunk = true
			position = CUP
		if hit.kind == "gate":
			hit.passed = rng.randf() < hit.probability
			contacts.append(hit)
		if hit.kind in ["rail", "bumper", "boost"]:
			impacts.append(hit)
		velocity = outgoing(hit, d)
