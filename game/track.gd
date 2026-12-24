extends RefCounted
## First Light. Each row is (metres down-course, centre X, half-width, elevation).
## The same straight spans define the turf, rails, hills, map and simulation.
const SECTIONS := [
	Vector4(-4, 0, 5, 0),
	Vector4(16, 0, 5, 0),
	Vector4(21, 2, 6, 0),
	Vector4(32, 13, 6, 2.4),
	Vector4(37, 14, 6, 2.4),
	Vector4(49, 14, 6, 2.4),
	Vector4(55, 14, 3, 2.4),
	Vector4(59, 14, 3, 2.4),
	Vector4(68, 14, 3, 4.8),
	Vector4(74, 14, 3, 4.8),
	Vector4(80, 12, 6, 3.3),
	Vector4(96, -7, 6, -0.7),
	Vector4(100, -9, 6, -0.7),
	Vector4(108, -9, 6, -0.7),
	Vector4(118, 0, 5, 0),
	Vector4(126, 0, 5, 0),
	Vector4(130, 0, 7, 0),
	Vector4(137, 0, 7, 0),
	Vector4(139, 0, 5, 0)
]
const GATES := [
	{"z": -10., "lo": -5., "hi": 1.5, "ev": 1.05, "nm": .21},
	{"z": -40., "lo": 11.8, "hi": 20., "ev": .90, "nm": .25, "gap": .52},
	{"z": -88., "lo": -3.5, "hi": 3.7, "ev": 1.20, "nm": .22},
	{"z": -122., "lo": -1.4, "hi": 5., "ev": .78, "nm": .28}
]
## Circular bumpers given as (X, Z, radius).
const PEGS := [
	Vector3(-2.3, -18, .87),
	Vector3(7.5, -28, 1.13),
	Vector3(11.1, -35, .7),
	Vector3(15.9, -45, 1.1),
	Vector3(12.3, -48, .85),
	Vector3(14.2, -79, 1.0),
	Vector3(2.3, -84, .78),
	Vector3(-5.5, -96, 1.22),
	Vector3(-11.7, -100, .90),
	Vector3(-7.4, -104, 1.06),
	Vector3(-12, -107, .78),
	Vector3(-2.4, -116, .76),
	Vector3(2.5, -128, .95),
	Vector3(-3.6, -131, .84)
]
# Attractive surface potentials. Depth is in eV and radius in course metres.
const WELLS := [
	{"center": Vector2(-1.4, -6.2), "radius": 2.30, "depth": .32},
	{"center": Vector2(16.5, -36.6), "radius": 2.45, "depth": .42},
	{"center": Vector2(-6.8, -100.2), "radius": 1.95, "depth": .28},
	{"center": Vector2(2.4, -132), "radius": 1.95, "depth": .25},
]
const GATE_TOP := 1.075
const RAIL_TOP := .35
const PEG_TOP := .765

const BOOST_Z := -57.
const BOOST_X := 14.
const BOOST_HALF := 1.25
const TEE := Vector2(0, 0)
const CUP := Vector2(0, -134)
const PAR := 9


static func span(z: float, dz := -1.) -> int:
	for i in range(1, SECTIONS.size() - 1):
		if -z < SECTIONS[i].x - .00001 or (dz > 0 and -z < SECTIONS[i].x + .00001):
			return i - 1
	return SECTIONS.size() - 2


static func section(z: float) -> Vector4:
	var i := span(z)
	var a: Vector4 = SECTIONS[i]
	var b: Vector4 = SECTIONS[i + 1]
	return a.lerp(b, clampf((-z - a.x) / (b.x - a.x), 0., 1.))


static func height(z: float) -> float:
	return section(z).w


static func ground(p: Vector2, up := 0.) -> Vector3:
	return Vector3(p.x, height(p.y) + up, p.y)


static func edge(row: Vector4, side: float) -> Vector2:
	return Vector2(row.y + side * row.z, -row.x)


static func center(row: Vector4) -> Vector2:
	return Vector2(row.y, -row.x)


static func to_pin(p: Vector2) -> float:
	# Distance along the remaining bends, including the approach to the flag.
	var dist := 0.
	var prev := p
	for row in SECTIONS:
		if row.x > -p.y and row.x < -CUP.y:
			dist += prev.distance_to(center(row))
			prev = center(row)
	return dist + prev.distance_to(CUP)


static func facing(p: Vector2) -> Vector2:
	if p.y <= -117.:
		return p.direction_to(CUP)
	var next := section(p.y - 11.)
	return p.direction_to(center(next))


static func zone(z: float) -> String:
	if z > -21:
		return "Pine Ridge"
	if z > -54:
		return "The Dogleg"
	if z > -76:
		return "Skybridge"
	if z > -113:
		return "Switchback"
	return "Summit Green"


static func on_course(p: Vector2, margin := 0.) -> bool:
	if -p.y < SECTIONS[0].x + margin or -p.y > SECTIONS[-1].x - margin:
		return false
	var row := section(p.y)
	var i := span(p.y)
	for j in range(maxi(0, i - 1), mini(SECTIONS.size() - 1, i + 2)):
		for side in [-1, 1]:
			var a := edge(SECTIONS[j], side)
			var b := edge(SECTIONS[j + 1], side)
			if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) < margin:
				return false
	return absf(p.x - row.y) <= row.z
