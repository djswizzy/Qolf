extends RefCounted
## A single course is active in the scene and solver at any time. Each row is (metres down-course, centre X, half-width, elevation).
## The same straight spans define the turf, rails, hills, map and simulation.
const FIRST_SECTIONS := [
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
const FIRST_GATES := [
	{"z": -10., "lo": -5., "hi": 1.5, "ev": 1.05, "nm": .21},
	{"z": -40., "lo": 11.8, "hi": 20., "ev": .90, "nm": .25, "gap": .52},
	{"z": -88., "lo": -3.5, "hi": 3.7, "ev": 1.20, "nm": .22},
	{"z": -122., "lo": -1.4, "hi": 5., "ev": .78, "nm": .28}
]
## Circular bumpers given as (X, Z, radius).
const FIRST_PEGS := [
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
const FIRST_WELLS := [
	{"center": Vector2(-1.4, -6.2), "radius": 2.30, "depth": .32},
	{"center": Vector2(16.5, -36.6), "radius": 2.45, "depth": .42},
	{"center": Vector2(-6.8, -100.2), "radius": 1.95, "depth": .28},
	{"center": Vector2(2.4, -132), "radius": 1.95, "depth": .25},
]
const GATE_TOP := 1.075
const RAIL_TOP := .35
const PEG_TOP := .765

const TEE := Vector2.ZERO
const HOLES := [
	{
		"name": "First Light",
		"key": "first_light_flight",
		"par": 9,
		"topic": "Tunneling",
		"hint": "Tune your power to slip through a barrier.",
		"accent": Color("82ffcf"),
		"sections": FIRST_SECTIONS,
		"gates": FIRST_GATES,
		"pegs": FIRST_PEGS,
		"wells": FIRST_WELLS,
		"bridge": Vector2(55, 74),
		"boost": Vector2(14, -57),
		"cup": Vector2(0, -134),
		"zones": [[21, "Pine Ridge"], [54, "The Dogleg"], [76, "Skybridge"], [113, "Switchback"]],
		"green": "Summit Green",
	},
	{
		"name": "Spin Drift",
		"key": "spin_drift",
		"par": 8,
		"topic": "Spin filters",
		"hint": "Press F to match the spin arrows before each shot.",
		"accent": Color("7df1ff"),
		"sections":
		[
			Vector4(-4, 0, 5, 0),
			Vector4(18, 0, 5, 0),
			Vector4(32, -12, 6, 2),
			Vector4(47, -12, 6, 2),
			Vector4(57, -5, 4, 2),
			Vector4(66, 4, 4, 2),
			Vector4(75, 4, 6, 0),
			Vector4(86, 4, 6, 0),
			Vector4(97, 13, 5, 1.8),
			Vector4(106, 13, 5, 1.8),
			Vector4(120, 0, 5, 0),
			Vector4(128, 0, 4, 0),
			Vector4(136, 0, 7, 0),
			Vector4(147, 0, 7, 0)
		],
		"gates":
		[
			{"z": -9., "lo": -5., "hi": 4., "spin": 1},
			{"z": -39., "lo": -15., "hi": -6., "spin": 2},
			{"z": -80., "lo": -2., "hi": 10., "spin": 3},
			{"z": -101., "lo": 8., "hi": 16., "spin": 3},
			{"z": -125., "lo": -4., "hi": 4., "spin": 0},
		],
		"pegs":
		[
			Vector3(2.8, -16, .95),
			Vector3(-5, -22, .84),
			Vector3(-14.6, -34, .92),
			Vector3(-9, -45, 1.1),
			Vector3(-8, -55, .86),
			Vector3(6.9, -72, .78),
			Vector3(1, -84, 1.1),
			Vector3(12, -94, .83),
			Vector3(10, -105, .9),
			Vector3(6.7, -116, 1.),
			Vector3(-2.4, -132, .96),
			Vector3(2.5, -135, .75)
		],
		"wells":
		[
			{"center": Vector2(-15, -44), "radius": 2.25, "depth": .34},
			{"center": Vector2(3.7, -140), "radius": 2.2, "depth": .32}
		],
		"bridge": Vector2(57, 66),
		"boost": Vector2(4, -76),
		"cup": Vector2(-1, -142),
		"zones":
		[
			[18, "Polar Gate"],
			[47, "Left Hook"],
			[75, "Ice Ribbon"],
			[106, "Crosswind"],
			[121, "The Slide"]
		],
		"green": "North Pole",
	},
	{
		"name": "Bright Fringe",
		"key": "bright_fringe",
		"par": 9,
		"topic": "Interference",
		"hint": "Adjust power to favor the left or right exit.",
		"accent": Color("ffade4"),
		"sections":
		[
			Vector4(-4, 0, 5, 0),
			Vector4(12, 0, 6, 0),
			Vector4(28, 8, 6, 0),
			Vector4(40, 8, 6, 0),
			Vector4(55, 0, 5, 3),
			Vector4(62, 0, 3, 3),
			Vector4(78, 0, 3, 5),
			Vector4(85, 0, 6, 5),
			Vector4(97, -7, 6, 2),
			Vector4(109, -7, 6, 2),
			Vector4(124, 3, 5, -1),
			Vector4(136, 3, 5, -1),
			Vector4(149, -4, 7, 0),
			Vector4(158, -4, 7, 0)
		],
		"gates":
		[
			{"z": -10., "lo": -5.8, "hi": 5.8, "path_nm": 2.35},
			{"z": -37., "lo": 2., "hi": 14., "path_nm": 2.05},
			{"z": -83., "lo": -5., "hi": 5., "path_nm": 1.8},
			{"z": -106., "lo": -13., "hi": -1., "path_nm": 2.35},
			{"z": -134., "lo": -2., "hi": 8., "path_nm": 1.42}
		],
		"pegs":
		[
			Vector3(-2.6, -17, .86),
			Vector3(3.5, -24, .9),
			Vector3(10.8, -34, .9),
			Vector3(11, -41, 1.),
			Vector3(1.5, -49, 1.),
			Vector3(-2.7, -56, .9),
			Vector3(2.8, -87, .95),
			Vector3(-10.7, -101, .85),
			Vector3(-5, -116, 1.),
			Vector3(.6, -130, .8),
			Vector3(2.3, -144, .85),
			Vector3(-6.6, -149, .85)
		],
		"wells":
		[
			{"center": Vector2(5, -32), "radius": 2.6, "depth": .34},
			{"center": Vector2(-4, -100), "radius": 2.4, "depth": .29}
		],
		"bridge": Vector2(62, 78),
		"boost": Vector2(0, -63),
		"cup": Vector2(-4, -153),
		"zones":
		[
			[28, "Beam Splitter"],
			[55, "Sky Lens"],
			[81, "Moonwalk"],
			[110, "Dark Fringe"],
			[136, "The Relay"]
		],
		"green": "Focus Point",
	},
	{
		"name": "Afterglow",
		"key": "afterglow",
		"par": 10,
		"topic": "Energy exchange",
		"hint": "Gain energy on the climb. Shed it near the cup.",
		"accent": Color("ffbc72"),
		"sections":
		[
			Vector4(-4, 0, 5, 0),
			Vector4(12, 0, 5, 0),
			Vector4(29, 0, 4, 5),
			Vector4(36, 0, 6, 5),
			Vector4(48, 11, 6, 5),
			Vector4(59, 11, 6, 5),
			Vector4(71, 2, 5, 2),
			Vector4(81, -8, 5, 0),
			Vector4(94, -8, 5, 0),
			Vector4(105, -8, 3, 3),
			Vector4(115, -8, 3, 5),
			Vector4(122, -8, 6, 5),
			Vector4(136, 5, 6, 1),
			Vector4(144, 5, 5, 1),
			Vector4(156, 0, 5, 0),
			Vector4(169, 0, 7, 0),
			Vector4(175, 0, 6, 0)
		],
		"gates":
		[
			{"z": -9., "lo": -3., "hi": 3., "quantum": 1.35},
			{"z": -55., "lo": 7., "hi": 17., "quantum": -.85},
			{"z": -89., "lo": -13., "hi": -3., "quantum": 1.65},
			{"z": -140., "lo": 0., "hi": 8., "quantum": -1.1},
			{"z": -164., "lo": -6., "hi": 6., "quantum": -.72}
		],
		"pegs":
		[
			Vector3(-2.5, -22, .9),
			Vector3(2.8, -32, 1.),
			Vector3(1, -41, .85),
			Vector3(14, -49, 1.2),
			Vector3(8, -64, .8),
			Vector3(-3, -73, 1.),
			Vector3(-11, -85, .85),
			Vector3(-6, -95, .85),
			Vector3(-11, -119, .95),
			Vector3(-3, -130, 1.),
			Vector3(8, -136, .85),
			Vector3(3, -145, .95),
			Vector3(-2.8, -158, .8),
			Vector3(3.8, -168, .95)
		],
		"wells":
		[
			{"center": Vector2(8, -51), "radius": 2.4, "depth": .44},
			{"center": Vector2(-5.4, -85), "radius": 2.05, "depth": .38}
		],
		"bridge": Vector2(94, 115),
		"boost": Vector2(-8, -103),
		"cup": Vector2(0, -170),
		"zones":
		[
			[36, "Ignition"],
			[59, "Sun Deck"],
			[81, "Free Fall"],
			[115, "The Reactor"],
			[144, "The Descent"]
		],
		"green": "Last Light",
	}
]
static var index := 0
static var current: Dictionary = HOLES[0]
static var sections: Array = current.sections
static var gates: Array = current.gates
static var pegs: Array = current.pegs
static var wells: Array = current.wells
static var cup: Vector2 = current.cup


static func select(i: int) -> void:
	index = i
	current = HOLES[i]
	sections = current.sections
	gates = current.gates
	pegs = current.pegs
	wells = current.wells
	cup = current.cup


static func bridge(x: float) -> bool:
	return x >= current.bridge.x and x < current.bridge.y


static func span(z: float, dz := -1.) -> int:
	for i in range(1, sections.size() - 1):
		if -z < sections[i].x - .00001 or (dz > 0 and -z < sections[i].x + .00001):
			return i - 1
	return sections.size() - 2


static func section(z: float) -> Vector4:
	var i := span(z)
	var a: Vector4 = sections[i]
	var b: Vector4 = sections[i + 1]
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
	for row in sections:
		if row.x > -p.y and row.x < -cup.y:
			dist += prev.distance_to(center(row))
			prev = center(row)
	return dist + prev.distance_to(cup)


static func facing(p: Vector2) -> Vector2:
	if p.y <= cup.y + 15.:
		return p.direction_to(cup)
	var next := section(p.y - 11.)
	return p.direction_to(center(next))


static func zone(z: float) -> String:
	for marker in current.zones:
		if -z < marker[0]:
			return marker[1]
	return current.green


static func on_course(p: Vector2, margin := 0.) -> bool:
	if -p.y < sections[0].x + margin or -p.y > sections[-1].x - margin:
		return false
	var row := section(p.y)
	var i := span(p.y)
	for j in range(maxi(0, i - 1), mini(sections.size() - 1, i + 2)):
		for side in [-1, 1]:
			var a := edge(sections[j], side)
			var b := edge(sections[j + 1], side)
			if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) < margin:
				return false
	return absf(p.x - row.y) <= row.z
