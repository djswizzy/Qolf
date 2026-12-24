extends RefCounted
## Fixed-height putting on the XZ plane. Distances are in course metres.
## Gates are thin interaction planes. Their physical width is in nm.
const TEE := Vector2(0, 7.1)
const CUP := Vector2(0.55, -7.15)
const LIMIT := Vector2(3.8, 8.8)
const RADIUS := 0.17
const CAPTURE := 0.32
const LIP_SPEED := 3.2
const DRAG := 3.6
const MAX_SPEED := 13.0
const PAR := 3
const GATES := [
	{"z": 2.65, "lo": -3.8, "hi": 1.45, "ev": 0.95, "nm": 0.23},
	{"z": -2.65, "lo": -1.4, "hi": 3.8, "ev": 0.65, "nm": 0.26}
]
const MASS := 9.1093837139e-31
const JOULES_PER_EV := 1.602176634e-19
const HBAR := 1.054571817e-34
const VELOCITY_SCALE := 60000.0
const EPS := 0.000001

var position := TEE
var velocity := Vector2.ZERO
var sunk := false
var strokes := 0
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
	contacts.clear()
	_pending.clear()


## Both prediction and live play solve the next collision along a ray.
## Skip zero-distance gate re-contacts after transmission or reflection.
static func next_event(p: Vector2, d: Vector2, speed: float) -> Dictionary:
	var dist := speed * speed / (2.0 * DRAG)
	var kind := "stop"
	var gate := -1
	var bound := LIMIT - Vector2.ONE * RADIUS
	for axis in 2:
		if absf(d[axis]) < EPS:
			continue
		var t: float = (signf(d[axis]) * bound[axis] - p[axis]) / d[axis]
		if t >= -EPS and t < dist:
			dist = maxf(0.0, t)
			kind = "side" if axis == 0 else "end"
	if absf(d.y) > EPS:
		for i in GATES.size():
			var g: Dictionary = GATES[i]
			if absf(g.z - p.y) < EPS:
				continue
			var t: float = (g.z - p.y) / d.y
			var x := p.x + t * d.x
			if t > EPS and t < dist and x >= g.lo and x <= g.hi:
				dist = t
				gate = i
				kind = "gate"
	# Capture only inside the cup and slow enough. Intersect the entire
	# swept segment so a fast frame cannot skip a legal putt.
	var along := (CUP - p).dot(d)
	var disc := CAPTURE * CAPTURE - (CUP - p).length_squared() + along * along
	if disc >= 0.0:
		var slow_at := (speed * speed - LIP_SPEED * LIP_SPEED) / (2.0 * DRAG)
		var t := maxf(maxf(0, along - sqrt(disc)), slow_at)
		if t <= along + sqrt(disc) and t <= dist:
			dist = t
			kind = "cup"
	# Keep a shot stopping exactly on a gate on the near side. This also
	# gives the next putt an unambiguous incidence direction.
	if kind == "stop":
		for g in GATES:
			if (
				p.x + d.x * dist >= g.lo
				and p.x + d.x * dist <= g.hi
				and absf(p.y + d.y * dist - g.z) < EPS * 2
			):
				dist = maxf(0, dist - 0.0001)
	var final_speed := 0. if kind == "stop" else sqrt(maxf(0, speed * speed - 2.0 * DRAG * dist))
	var hit := {
		"kind": kind,
		"at": p + d * dist,
		"speed": final_speed,
		"gate": gate,
		"time": (speed - final_speed) / DRAG
	}
	if kind == "gate":
		var g: Dictionary = GATES[gate]
		hit.energy = energy(final_speed * d.y)
		hit.probability = transmission(hit.energy, g.ev, g.nm)
	return hit


static func outgoing(hit: Dictionary, d: Vector2) -> Vector2:
	var v: Vector2 = d * hit.speed
	match hit.kind:
		"side":
			v.x = -v.x
			v *= 0.8
		"end":
			v.y = -v.y
			v *= 0.8
		"gate":
			if not hit.passed:
				v.y = -v.y
		_:
			return Vector2.ZERO
	return v


static func preview(start: Vector2, initial: Vector2) -> Array[Dictionary]:
	var route: Array[Dictionary] = []
	var p := start
	var v := initial.limit_length(MAX_SPEED)
	for bounce in 16:
		if v.length() < EPS:
			break
		var hit := next_event(p, v.normalized(), v.length())
		hit.passed = true  # conditional on passing earlier gates
		route.append(hit)
		p = hit.at
		v = outgoing(hit, v.normalized())
	return route


func advance(delta: float) -> void:
	while delta > 0.0 and velocity != Vector2.ZERO:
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
			position = _start + d * (speed - 0.5 * DRAG * _elapsed) * _elapsed
			velocity = d * maxf(0.0, speed - DRAG * _elapsed)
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
		velocity = outgoing(hit, d)
