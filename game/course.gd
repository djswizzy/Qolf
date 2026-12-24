extends Node3D

const Rules = preload("res://game/physics.gd")
const Track = preload("res://game/track.gd")
const DUSK = preload("res://shaders/dusk.gdshader")
const GATE = preload("res://shaders/gate.gdshader")
const HALO = preload("res://shaders/halo.gdshader")
const COLORS := [Color("a584ff"), Color("ff8366"), Color("58e4e7"), Color("ff93cc")]
const ICE := Color("83ffec")
var wells: Array[ShaderMaterial] = []
var waves: Array[MeshInstance3D] = []
var touchdown: MeshInstance3D
var burst_time := 1.
var launch_dir := Vector3.FORWARD
var burst_at := Vector3.ZERO
var charged := false
var loft := 0.
var aim_lift := 0.
var surge := 0.
const GOLD := Color("ffce54")
const LILAC := Color("b19aff")

var camera := Camera3D.new()
var sky := ShaderMaterial.new()
var gates: Array[ShaderMaterial] = []
var pulses := PackedFloat32Array()
var yaw := 0.
var pullback := 0.
var zoom := 1.
var wheels: Array[Node3D] = []
var scenery: Array[ShaderMaterial] = []
var electron := Node3D.new()
var orbit := Node3D.new()
var shadow := Node3D.new()
var landing: MeshInstance3D
var sparks: Array[MeshInstance3D] = []
var finish_time := 0.0
var flag := preload("res://game/pin_flag.gd").new()
enum Surface { MATTE, WOOD, METAL, RUBBER, ENAMEL, PENNANT, NEEDLES }

var dots: Array[MeshInstance3D] = []
var trail: Array[MeshInstance3D] = []
var history: Array[Vector3] = []
var rng := RandomNumberGenerator.new()
var cache := {}
var batch := SurfaceTool.new()
var cube := BoxMesh.new()
var shapes := {}
var clock := 0.0
var intro := 1.0
var top_view := false
var reduced := false


static func world(p: Vector2, y: float = 0) -> Vector3:
	return Vector3(p.x, y, p.y)


func _ready() -> void:
	rng.seed = 29411 + Track.index * 97
	pulses.resize(Track.gates.size())
	add_child(camera)
	camera.current = true
	var env := Environment.new()
	var bg := QuadMesh.new()
	bg.size = Vector2(2, 2)
	var backdrop := piece(camera, bg, Vector3(0, 0, -1), Color.WHITE, true)
	sky.shader = DUSK
	sky.set_shader_parameter("theme_id", Track.index)
	backdrop.material_override = sky
	backdrop.extra_cull_margin = 1024
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("dbe5ff")
	env.ambient_light_energy = 0.52
	# The full-screen artwork stays independent of the HDR reflection sky.
	var panorama := PanoramaSkyMaterial.new()
	panorama.panorama = preload("res://assets/materials/kloppenheim_06_1k.hdr")
	panorama.energy_multiplier = .78
	env.sky = Sky.new()
	env.sky.sky_material = panorama
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 24.
	env.fog_depth_end = 105.
	env.fog_light_color = [Color("d6a49c"), Color("6998b6"), Color("a886bf"), Color("e69469")][
		Track.index
	]
	env.fog_density = .84
	camera.environment = env
	var light := DirectionalLight3D.new()
	add_child(light)
	light.rotation_degrees = Vector3(-44, -145, 0)
	light.light_color = [Color("ffebd5"), Color("c1e9ff"), Color("ffdbfd"), Color("ffdfb2")][
		Track.index
	]
	light.light_energy = .88
	light.shadow_enabled = true
	light.directional_shadow_max_distance = 55
	light.shadow_bias = 0.17
	light.shadow_normal_bias = 0.8
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	build_fairway()
	finish_batch(false)
	batch = SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	batch.set_uv(Vector2.ZERO)
	build_island()
	build_course()
	build_distance()
	finish_batch(true)
	build_ball()
	build_fields()
	for i in 235:
		var dot := sphere(self, Vector3.ZERO, .043, Color.WHITE, true)
		dot.visible = false
		dots.append(dot)
	for i in 38:
		var dot := sphere(self, Vector3.ZERO, .088, ICE, true)
		dot.visible = false
		trail.append(dot)
	update_camera(0., Rules.new(), Vector2.UP)


func finish_batch(shadows: bool) -> void:
	var mesh := MeshInstance3D.new()
	mesh.mesh = batch.commit()
	if shadows:
		var scene_mat := ShaderMaterial.new()
		scene_mat.shader = preload("res://shaders/scenery.gdshader")
		scene_mat.set_shader_parameter(
			"wood", preload("res://assets/materials/wood_table_001_diff_1k.jpg")
		)
		scene_mat.set_shader_parameter(
			"grain", preload("res://assets/materials/wood_table_001_nor_gl_1k.jpg")
		)
		scene_mat.set_shader_parameter(
			"varnish", preload("res://assets/materials/wood_table_001_rough_1k.jpg")
		)
		mesh.material_override = scene_mat
		scenery.append(scene_mat)
	add_child(mesh)
	if not shadows:
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var grass := ShaderMaterial.new()
		grass.shader = preload("res://shaders/turf.gdshader")
		grass.set_shader_parameter(
			"grass", preload("res://assets/materials/grass_ground_diff_1k.jpg")
		)
		grass.set_shader_parameter(
			"tuft", preload("res://assets/materials/grass_ground_nor_gl_1k.jpg")
		)
		grass.set_shader_parameter(
			"finish", preload("res://assets/materials/grass_ground_rough_1k.jpg")
		)
		mesh.material_override = grass


func material(color: Color, glow: bool) -> StandardMaterial3D:
	var key := str(color) + str(glow)
	if not cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		if glow:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		cache[key] = m
	return cache[key]


func piece(
	parent: Node3D, shape: Mesh, pos: Vector3, color: Color, glow := false
) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = shape
	item.position = pos
	item.material_override = material(color, glow)
	if glow:
		item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(item)
	return item


func sphere(parent: Node3D, p: Vector3, r: float, c: Color, glow := false) -> MeshInstance3D:
	if not shapes.has("sphere"):
		var ball := SphereMesh.new()
		ball.radial_segments = 20
		ball.rings = 12
		shapes.sphere = ball
	var node := piece(parent, shapes.sphere, p, c, glow)
	node.scale = Vector3.ONE * (r * 2.0)
	return node


# Pack the stationary scenery into one vertex-coloured triangle mesh.
func stamp(shape: Mesh, p: Vector3, size: Vector3, c: Color, yaw := 0.0) -> void:
	var id := shape.get_instance_id()
	if not shapes.has(id):
		shapes[id] = shape.surface_get_arrays(0)
	var data: Array = shapes[id]
	var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	var basis := Basis(Vector3.UP, yaw).scaled_local(size)
	for i in range(0, indices.size(), 3):
		var a := basis * vertices[indices[i]] + p
		var b := basis * vertices[indices[i + 1]] + p
		var d := basis * vertices[indices[i + 2]] + p
		var n := (d - a).cross(b - a).normalized()
		batch.set_color(c)
		batch.set_normal(n)
		batch.add_vertex(a)
		batch.add_vertex(b)
		batch.add_vertex(d)


func box(p: Vector3, s: Vector3, c: Color, yaw := 0.0) -> void:
	stamp(cube, p, s, c, yaw)


func column(
	p: Vector3, radius: float, h: float, c: Color, top := 1.0, sides := 8, yaw := 0.0
) -> void:
	var id := str(sides) + "/" + str(top)
	if not shapes.has(id):
		var cyl := CylinderMesh.new()
		cyl.radial_segments = sides
		cyl.rings = 0
		cyl.top_radius = top
		cyl.bottom_radius = 1
		cyl.height = 1
		shapes[id] = cyl
	stamp(shapes[id], p, Vector3(radius, h, radius), c, yaw)


func pine(p: Vector3, h: float, distant := false) -> void:
	column(p + Vector3.UP * h * .19, .051 * h, .38 * h, Color("624447"), .72, 5)
	var color := Color("174656") if distant else Color("0d5356")
	color = color.lightened(rng.randf() * .06)
	if distant:
		for i in 3:
			column(
				p + Vector3.UP * h * (.42 + i * .2),
				h * (.235 - .037 * i),
				h * .51,
				color.lightened(i * .064),
				0.0,
				7,
				rng.randf() * TAU
			)
		return
	surface(Surface.NEEDLES)
	# Irregular overlapping boughs catch the rim light along each tier.
	for tier in 7:
		var f := tier / 7.
		var phase := rng.randf() * TAU
		var hub := p + Vector3.UP * h * (.23 + .71 * f)
		var tip := hub + Vector3.UP * h * (.35 - .16 * f)
		var radius := h * (.24 - .185 * f)
		var tint := color.lightened(.09 * f)
		if Track.index == 1:
			tint = tint.lerp(Color("afdce7"), .17 + .31 * f)
		var ring := PackedVector3Array()
		for j in 24:
			var angle := phase + TAU * j / 24.
			var r := radius * rng.randf_range(.85, 1.09) * (1. if j % 2 else .7)
			ring.append(
				hub + Vector3(cos(angle) * r, -r * rng.randf_range(.14, .34), sin(angle) * r)
			)
		for j in 24:
			var u := ring[j]
			var v := ring[(j + 1) % 24]
			batch.set_normal((v - tip).cross(u - tip).normalized())
			batch.set_color(tint.lightened(.06))
			batch.add_vertex(tip)
			batch.set_color(tint.darkened(.23))
			batch.add_vertex(u)
			batch.add_vertex(v)
	surface(Surface.MATTE)


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color, turf := false) -> void:
	batch.set_color(tint)
	batch.set_normal((c - a).cross(b - a).normalized())
	for p in [a, b, c, a, c, d]:
		if turf:
			batch.set_uv(Vector2(0. if p == a or p == b else 1., 1.))
		batch.add_vertex(p)
	if turf:
		batch.set_uv(Vector2.ZERO)


func beam(a: Vector3, b: Vector3, width: float, height: float, tint: Color) -> void:
	var axis := (b - a).normalized()
	var right := axis.cross(Vector3.UP).normalized() * width * .5
	var up := right.cross(axis).normalized() * height * .5
	var t := a + up
	var u := b + up
	var v := a - up
	var w := b - up
	quad(t - right, u - right, u + right, t + right, tint)
	quad(v + right, v - right, w - right, w + right, tint)
	quad(t + right, v + right, w + right, u + right, tint)
	quad(v - right, t - right, u - right, w - right, tint)
	quad(t - right, v - right, v + right, t + right, tint)
	quad(u + right, w + right, w - right, u - right, tint)


func build_fairway() -> void:
	var tile := 0
	for i in Track.sections.size() - 1:
		var a: Vector4 = Track.sections[i]
		var b: Vector4 = Track.sections[i + 1]
		var count := maxi(1, roundi((b.x - a.x) / 1.65))
		for j in count:
			var row := a.lerp(b, float(j) / count)
			var end := a.lerp(b, float(j + 1) / count)
			var c: Color = [Color("3e9d79"), Color("337e85"), Color("456698"), Color("518869")][
				Track.index
			]
			if tile % 2:
				c = c.darkened(.065)
			if Track.bridge(a.x):
				c = Color("308e89") if tile % 2 == 0 else Color("287e81")
			var l := Track.ground(Track.edge(row, -1))
			var r := Track.ground(Track.edge(row, 1))
			var l2 := Track.ground(Track.edge(end, -1))
			var r2 := Track.ground(Track.edge(end, 1))
			quad(l, l2, r2, r, c, true)
			for side in [-1, 1]:
				var p := l if side < 0 else r
				var q := l2 if side < 0 else r2
				var inset: Vector3 = Vector3.LEFT * (side * .34)
				p.y += .004
				q.y += .004
				quad(p, q, q + inset, p + inset, Color("207564"))
				quad(p + inset, q + inset, q + inset * 1.14, p + inset * 1.14, Color("9ce2ab"))
			tile += 1
	for i in 4:
		chevron(Track.current.boost + Vector2.DOWN * (2. - i * .74), 0., .97, Color("fff19b"))
	if Track.index > 0:
		for i in range(1, Track.sections.size() - 1):
			var row: Vector4 = Track.sections[i]
			if absf(row.x + Track.current.boost.y) < 5. or row.x > -Track.cup.y - 8.:
				continue
			var point := Track.center(row)
			var angle := Vector2.UP.angle_to(
				point.direction_to(Track.center(Track.sections[i + 1]))
			)
			for j in 2:
				chevron(
					point + Vector2.UP.rotated(angle) * (.55 + .68 * j),
					angle,
					.58,
					Track.current.accent
				)
		return
	for mark in [
		Vector3(1, -16, .7),
		Vector3(13.6, -32, .05),
		Vector3(13, -50, .0),
		Vector3(13, -73, -.73),
		Vector3(-8, -97, -.14),
		Vector3(-9, -108, .7),
		Vector3(0, -118, 0)
	]:
		for i in 2:
			chevron(
				Vector2(mark.x, mark.y) + Vector2.UP.rotated(mark.z) * i * .72,
				mark.z,
				.58,
				Color("91d6a7")
			)


func chevron(p: Vector2, angle: float, width: float, color: Color) -> void:
	for side in [-1, 1]:
		var a := p + Vector2(0, -.38).rotated(angle)
		var b := p + Vector2(width * side, .14).rotated(angle)
		var delta := Vector2.DOWN.rotated(angle) * .23
		quad(
			Track.ground(a, .013),
			Track.ground(b, .013),
			Track.ground(b + delta, .013),
			Track.ground(a + delta, .013),
			color
		)


# Tag the batch vertices once per material. UV.x selects the finish.
func surface(kind: Surface) -> void:
	batch.set_uv(Vector2(float(kind), 0.))


func rail(a: Vector2, b: Vector2, bridge: bool) -> void:
	var start := Track.ground(a)
	var end := Track.ground(b)
	var n := (end - start).normalized().cross(Vector3.UP).normalized()
	var offset := n * .136
	var core := Color("18405a") if bridge else Color("254355")
	surface(Surface.WOOD)
	beam(start + offset, end + offset, .28, .59, core)
	surface(Surface.METAL)
	beam(
		start + offset + Vector3.UP * .303,
		end + offset + Vector3.UP * .303,
		.30,
		.055,
		Color("edb85f") if bridge else Color("d2dce3")
	)
	# Sloping cap and inset reveal catch the environment as the camera moves.
	for sign_ in [-1., 1.]:
		var shoulder: Vector3 = offset + n * sign_ * .15 + Vector3.UP * .328
		var lip: Vector3 = offset + n * sign_ * .115 + Vector3.UP * .351
		quad(start + shoulder, end + shoulder, end + lip, start + lip, Color("c7d6df"))
	beam(
		start + offset + Vector3.UP * .34,
		end + offset + Vector3.UP * .34,
		.23,
		.022,
		Color("aabac4")
	)
	surface(Surface.MATTE)
	beam(
		start + offset + Vector3.DOWN * .5,
		end + offset + Vector3.DOWN * .5,
		.42,
		.6,
		Color("183047")
	)
	var count := ceili(start.distance_to(end) / 2.)
	for i in count:
		var spot := start.lerp(end, float(i) / count) + offset
		surface(Surface.METAL)
		column(spot, .205, .712, Color("495d69"), 1., 16)
		column(
			spot + Vector3.UP * .36,
			.208,
			.052,
			Color("ffb665") if bridge else Color("e1b679"),
			1.,
			8
		)
		column(spot + Vector3.UP * .397, .074, .025, Color("566170"), 1., 6)
		surface(Surface.MATTE)
		if bridge:
			column(spot + Vector3.UP * .64, .068, .57, Color("24495a"))
			column(spot + Vector3.UP * .98, .099, .23, Color("ffe486"))
			beam(
				spot + Vector3.UP * .78,
				spot + Vector3.UP * .78 + (end - start) / count,
				.062,
				.074,
				Color("ec9153")
			)


func build_island() -> void:
	var rows := Track.sections
	for i in rows.size() - 1:
		var a: Vector4 = rows[i]
		var b: Vector4 = rows[i + 1]
		var bridge := Track.bridge(a.x)
		for side in [-1, 1]:
			var left := Track.edge(a, side)
			var right := Track.edge(b, side)
			if side > 0:
				rail(left, right, bridge)
			else:
				rail(right, left, bridge)
			var count := ceili(left.distance_to(right) / 1.45)
			if bridge:
				var l := Track.ground(left, -.68)
				var r := Track.ground(right, -.68)
				for j in count:
					beam(
						l.lerp(r, float(j) / count),
						l.lerp(r, (j + .5) / count) + Vector3.DOWN * 1.8,
						.17,
						.26,
						Color("b76c40")
					)
					beam(
						l.lerp(r, (j + .5) / count) + Vector3.DOWN * 1.8,
						l.lerp(r, float(j + 1) / count),
						.17,
						.26,
						Color("b76c40")
					)
				continue
			for j in count:
				var edge := left.lerp(right, float(j) / count)
				var p: Vector3 = Track.ground(edge) + Vector3.RIGHT * side * 1.48
				var sloped := not is_equal_approx(a.w, b.w)
				if sloped:
					p.y -= .68
				var depth := rng.randf_range(4., 8.6)
				var r := rng.randf_range(1.45, 2.1)
				column(
					p - Vector3.UP * (depth * .5 + .37),
					r * .55,
					depth,
					Color("253650").lightened(.08 * rng.randf()),
					1.9,
					6,
					rng.randf()
				)
				column(p - Vector3.UP * .33, r, .4, Color("267364"), .93, 7)
				if rng.randf() < .39:
					pine(p + Vector3.RIGHT * side * .52, rng.randf_range(1.85, 4.9))
				for k in 7:
					var spot := (
						p + Vector3(rng.randf_range(-.54, .46), 0, rng.randf_range(-.78, .78))
					)
					if sloped:
						continue
					if k < 3:
						column(
							spot,
							.19 + rng.randf() * .29,
							.1 + rng.randf() * .46,
							Color("506273"),
							.58,
							5,
							rng.randf()
						)
					else:
						column(
							spot, .15, .15 + rng.randf() * .52, Color("71b96d"), 0., 4, rng.randf()
						)
						if rng.randf() < .43:
							column(spot + Vector3.UP * .21, .086, .16, Color("ffae63"), .55, 6)
		if not bridge:
			var point := Track.ground(Track.center(a.lerp(b, .5)), -3.2)
			column(point - Vector3.UP * 1.4, 3.4, 5.2, Color("253951"), 1.6, 7)
	rail(Track.edge(rows[0], 1), Track.edge(rows[0], -1), false)
	rail(Track.edge(rows[-1], -1), Track.edge(rows[-1], 1), false)


func build_distance() -> void:
	for i in 38:
		var z := -rng.randf_range(-18., -Track.cup.y + 28.)
		var x := (-1 if i % 2 else 1) * rng.randf_range(19., 44.) + Track.section(z).y
		var point := Vector3(x, rng.randf_range(-14., 2.), z)
		var r := rng.randf_range(2.2, 6.5)
		column(point - Vector3.UP * r, .23 * r, 2 * r, Color("33455f"), 4.4, 7)
		column(point, r, .18 * r, Color("366270"), .97, 7)
		for j in 8:
			pine(
				(
					point
					+ Vector3(
						rng.randf_range(-r * .54, r * .54), 0, rng.randf_range(-r * .55, r * .55)
					)
				),
				rng.randf_range(2.5, 6.),
				true
			)
	if Track.index > 0:
		for j in 3:
			var z: float = -44. - j * 48.
			var side := -1. if j % 2 == 0 else 1.
			monument(Vector3(Track.section(z).y + side * 17., Track.height(z), z))
		return
	for p in [
		Vector3(-11, 0, -24),
		Vector3(27, 0, -46),
		Vector3(1, 0, -66),
		Vector3(-22, -2, -105),
		Vector3(12, -1, -138)
	]:
		windmill(p)
	for p in [Vector2(14, -59), Vector2(14, -72)]:
		var base := Track.ground(p)
		for side in [-1, 1]:
			var post: Vector3 = base + Vector3.RIGHT * side * 3.22
			column(post + Vector3.UP * 2.5, .195, 5., Color("c65939"), .86)
			column(post + Vector3.UP * 5, .32, .34, Color("ffb040"))
			column(post + Vector3.UP * 5.53, .5, .8, Color("13314b"), 0., 6)
			beam(
				post + Vector3.UP * 3.1,
				post + Vector3.UP * 4.7 + Vector3.LEFT * side * 1.55,
				.2,
				.22,
				Color("e67f46")
			)
		box(base + Vector3.UP * 4.7, Vector3(7, .31, .34), Color("e66b3b"))
		box(base + Vector3.UP * 4.88, Vector3(7.5, .12, .5), Color("ffc45a"))
	for p in [Vector2(0, -6), Vector2(14, -37), Vector2(-9, -101), Vector2(0, -125)]:
		bunting(p)


func monument(base: Vector3) -> void:
	# Each island repeats the shape of its local experiment.
	var tint: Color = Track.current.accent.darkened(.2)
	column(base + Vector3.DOWN * 5., 1.35, 10., Color("273951"), 2.5, 6)
	column(base, 3.7, .55, Color("37506b"), .91, 12)
	column(base + Vector3.UP * .4, 3.15, .18, tint, 1., 12)
	var pivot := Node3D.new()
	add_child(pivot)
	pivot.position = base + Vector3.UP * 5.6
	pivot.scale = Vector3.ONE * .88
	wheels.append(pivot)
	var ring := TorusMesh.new()
	ring.inner_radius = 3.85
	ring.outer_radius = 4.09
	ring.rings = 64
	ring.ring_segments = 8
	for i in 2:
		var band := piece(pivot, ring, Vector3.ZERO, tint, true)
		band.rotation.x = 1.57 if i == 0 else .46
		band.rotation.y = -.45
		band.scale *= 1. - .22 * i
	if Track.index == 1:
		var shaft := piece(pivot, cube, Vector3.ZERO, Color.WHITE, true)
		shaft.scale = Vector3(.31, 5., .31)
		var tip := CylinderMesh.new()
		tip.top_radius = 0.
		tip.bottom_radius = .86
		tip.height = 1.65
		piece(pivot, tip, Vector3.UP * 2.1, tint, true)
	elif Track.index == 2:
		for i in [-1, 1]:
			sphere(pivot, Vector3.RIGHT * i * 1.9, .92, Color.WHITE, true)
			halo(pivot, Vector3.RIGHT * i * 1.9, 6., tint)
	else:
		for i in [-1, 1]:
			var gem := CylinderMesh.new()
			gem.radial_segments = 6
			gem.bottom_radius = 1.65
			gem.top_radius = 0.
			gem.height = 2.9
			var part := piece(pivot, gem, Vector3.UP * i * 1.45, Color("ff9741"))
			part.rotation.x = PI if i == -1 else 0.
		halo(pivot, Vector3.ZERO, 9., tint)


func windmill(base: Vector3) -> void:
	column(base + Vector3.DOWN * 4, 1.3, 8., Color("33455f"), 3., 7)
	column(base, 4, .54, Color("386b69"))
	column(base + Vector3.UP * 3.5, 2.15, 7, Color("f4d4a0"), .65, 10)
	column(base + Vector3.UP * 7.95, 2.04, 2.5, Color("e36043"), .0, 10)
	for y in [1., 5.4, 6.7]:
		column(base + Vector3.UP * y, 2.23 - y * .105, .25, Color("5c4043"), 1., 10)
	var wheel := Node3D.new()
	add_child(wheel)
	wheel.position = base + Vector3(0, 5.8, 2.)
	wheels.append(wheel)
	sphere(wheel, Vector3.ZERO, .5, Color("e55d39"))
	for j in 4:
		var arm := Node3D.new()
		wheel.add_child(arm)
		arm.rotation.z = j * PI * .5
		var bar := piece(arm, cube, Vector3(0, 2.25, 0), Color("854638"))
		bar.scale = Vector3(.19, 4.5, .18)
		var sail := piece(arm, cube, Vector3(.46, 3., 0), Color("fff6ce"))
		sail.scale = Vector3(.81, 3., .115)
		var tip := piece(arm, cube, Vector3(.46, 4.35, .01), Color("fa7240"))
		tip.scale = Vector3(.84, .29, .134)


func bunting(p: Vector2) -> void:
	var width := Track.section(p.y).z + .6
	var base := Track.ground(p)
	for side in [-1, 1]:
		column(base + Vector3(width * side, 2.75, 0), .095, 5.5, Color("784339"))
		column(base + Vector3(width * side, 5.56, 0), .14, .19, Color("ffc45a"))
	for i in 19:
		var t := i / 19.
		var s := (i + 1.) / 19.
		var a := base + Vector3((2. * t - 1.) * width, 5.48 - 1.14 * sin(t * PI), 0)
		var b := base + Vector3((2. * s - 1.) * width, 5.48 - 1.14 * sin(s * PI), 0)
		beam(a, b, .026, .03, Color("683941"))
		var mid := (a + b) * .5 + Vector3.DOWN * .57
		var dye: Color = [Color("ff6135"), Color("ffca40"), Color("46dbce"), Color("fff1cd")][i % 4]
		var left := a.lerp(b, .1)
		var right := a.lerp(b, .9)
		# Tessellate the pennant so the free edge can flutter separately.
		for j in 6:
			var lo := float(j) / 6.
			var hi := float(j + 1) / 6.
			batch.set_normal(Vector3.BACK)
			batch.set_color(dye)
			for uv in [
				Vector2(0, lo),
				Vector2(1, lo),
				Vector2(1, hi),
				Vector2(0, lo),
				Vector2(1, hi),
				Vector2(0, hi)
			]:
				batch.set_uv(Vector2(Surface.PENNANT, uv.y))
				batch.add_vertex(left.lerp(right, uv.x).lerp(mid, uv.y))
		surface(Surface.MATTE)


static func gate_color(i: int) -> Color:
	var g: Dictionary = Track.gates[i]
	if g.has("spin"):
		return [Color("56ffc1"), Color("6cecff"), Color("ffa760"), Color("ffa1da")][g.spin]
	if g.has("path_nm"):
		return Color("ffa1e6")
	if g.has("quantum"):
		return Color("ffb936") if g.quantum > 0. else Color("69cbff")
	return COLORS[i]


func build_course() -> void:
	for peg in Track.pegs:
		var p := Track.ground(Vector2(peg.x, peg.y))
		for row in [
			Vector3(.04, 1., .7),
			Vector3(.42, .92, .15),
			Vector3(.58, 1., .17),
			Vector3(.69, .77, .08),
			Vector3(.74, .37, .05)
		]:
			var color := Color("163b50")
			if is_equal_approx(row.x, .42) or row.x > .73:
				color = Color("ffe184")
			elif row.x > .5:
				color = Color("ed6246")
			surface(
				(
					Surface.RUBBER
					if row.x < .1
					else (Surface.ENAMEL if color == Color("ed6246") else Surface.METAL)
				)
			)
			column(p + Vector3.UP * row.x, row.y * peg.z, row.z, color, 1., 48)
		surface(Surface.METAL)
		column(p + Vector3.UP * .657, peg.z, .033, Color("dfbd79"), .959, 48)
		column(p + Vector3.UP * .345, peg.z, .05, Color("aebac0"), .98, 48)
		surface(Surface.MATTE)

	var cup := Track.ground(Track.cup)
	surface(Surface.METAL)
	column(cup, .48, .035, Color("edffd4"), 1., 48)
	surface(Surface.RUBBER)
	column(cup, Rules.CAPTURE, .042, Color("102637"), 1., 48)
	surface(Surface.METAL)
	column(cup + Vector3.UP * 1.33, .033, 2.65, Color("fff9db"), 1., 10)
	for h in [.08, .16, 1.98, 2.31, 2.64]:
		column(cup + Vector3.UP * h, .048, .045, Color("e5af63"), 1., 20)
	var finial := sphere(self, cup + Vector3.UP * 2.71, .064, Color("f6be62"))
	finial.material_override.metallic = .78
	finial.material_override.roughness = .21
	add_child(flag)
	flag.position = cup + Vector3.UP * 2.31
	for i in Track.gates.size():
		var g: Dictionary = Track.gates[i]
		var qp := QuadMesh.new()
		qp.size = Vector2(g.hi - g.lo, 1.05)
		var wall := piece(
			self, qp, Track.ground(Vector2((g.hi + g.lo) * .5, g.z), .55), gate_color(i), true
		)
		var shader := ShaderMaterial.new()
		shader.shader = GATE
		shader.set_shader_parameter("tint", gate_color(i))
		if g.has("spin"):
			shader.set_shader_parameter("symbol", 1)
			shader.set_shader_parameter("axis", g.spin)
		elif g.has("path_nm"):
			shader.set_shader_parameter("symbol", 2)
		elif g.has("quantum"):
			shader.set_shader_parameter("symbol", 3 if g.quantum > 0. else 4)
		shader.set_shader_parameter("copies", int(round((g.hi - g.lo) / 1.45)))
		wall.material_override = shader
		gates.append(shader)
		if g.has("gap"):
			var twin := piece(self, qp, wall.position + Vector3.FORWARD * .48, gate_color(i), true)
			twin.material_override = shader
			for x in [g.lo, g.hi]:
				var post := Track.ground(Vector2(x, g.z - .48))
				column(post + Vector3.UP * .59, .075, 1.1, Color("354369"))
				sphere(self, post + Vector3.UP * 1.2, .095, Color.WHITE, true)
				beam(
					post + Vector3.UP * 1.13,
					post + Vector3.UP * 1.13 + Vector3.BACK * .48,
					.08,
					.08,
					gate_color(i)
				)
		for x in [g.lo, g.hi]:
			var p := Track.ground(Vector2(x, g.z))
			column(p + Vector3.UP * .12, .157, .24, Color("1b3751"))
			column(p + Vector3.UP * .59, .075, 1.1, Color("354369"))
			var bar := piece(self, cube, p + Vector3.UP * .68, gate_color(i), true)
			bar.scale = Vector3(.064, 1.01, .18)
			sphere(self, p + Vector3.UP * 1.2, .095, Color.WHITE, true)
			halo(self, p + Vector3.UP * 1.2, .91, gate_color(i))

	surface(Surface.MATTE)


func halo(parent: Node3D, p: Vector3, size: float, color: Color) -> void:
	var shape := QuadMesh.new()
	shape.size = Vector2.ONE * size
	var billboard := piece(parent, shape, p, color, true)
	var m := ShaderMaterial.new()
	m.shader = HALO
	m.set_shader_parameter("ball", parent == electron)
	m.set_shader_parameter("hue", color)
	billboard.material_override = m


func build_ball() -> void:
	add_child(electron)
	var marker := TorusMesh.new()
	marker.inner_radius = .32
	marker.outer_radius = .4
	marker.rings = 36
	marker.ring_segments = 6
	landing = piece(self, marker, Vector3.ZERO, Color.WHITE, true)
	landing.visible = false
	add_child(shadow)
	var spot := QuadMesh.new()
	spot.size = Vector2(.89, .66)
	var contact := piece(shadow, spot, Vector3.ZERO, Color.WHITE, true)
	contact.rotation.x = -PI / 2.
	var falloff := ShaderMaterial.new()
	falloff.shader = preload("res://shaders/contact.gdshader")
	contact.material_override = falloff
	for i in 40:
		var s := piece(
			self,
			cube,
			Vector3.ZERO,
			[ICE, Color("ffbb41"), Color("ff7867"), Color.WHITE][i % 4],
			true
		)
		s.scale = Vector3(.085, .18, .035)
		s.visible = false
		sparks.append(s)
	var pearl := sphere(electron, Vector3.ZERO, Rules.RADIUS, Color("c3fbff"))
	var lacquer := StandardMaterial3D.new()
	lacquer.albedo_color = Color("aaebf4")
	lacquer.roughness = .13
	lacquer.metallic = .52
	lacquer.emission_enabled = true
	lacquer.emission = Color("28556b")
	pearl.material_override = lacquer
	halo(electron, Vector3.ZERO, 1.68, Color("25d2f8"))
	electron.add_child(orbit)
	for i in 2:
		var ring := TorusMesh.new()
		ring.inner_radius = .313
		ring.outer_radius = .334
		ring.rings = 32
		ring.ring_segments = 5
		var o := piece(orbit, ring, Vector3.ZERO, Color("b5fcff"), true)
		o.rotation.z = -.64 if i == 0 else .64
		sphere(o, Vector3(.33, 0, 0), .044, Color.WHITE, true)


func update_camera(dt: float, game, aim: Vector2) -> void:
	var size := get_viewport().get_visible_rect().size
	var ratio := size.x / size.y
	var speed: float = game.velocity.length()
	var heading := aim
	if speed > 0.05 and not reduced:
		heading = game.velocity.normalized()
	var desired := Vector2.UP.angle_to(heading)
	var turning := wrapf(desired - yaw, -PI, PI)
	# A reversal at a wall should sweep around, never cut through the ball.
	if reduced or intro >= .999:
		yaw = desired
	else:
		var response := 5.5 if speed > 0 else 14.
		yaw += clampf(turning * (1. - exp(-response * dt)), -dt * 4.2, dt * 4.2)
	var forward := Vector2.UP.rotated(yaw)
	var speed_ratio := minf(speed / Rules.MAX_SPEED, 1.)
	pullback = lerpf(pullback, speed_ratio if not reduced else 0., 1. - exp(-dt * 4.))
	var lift_target := clampf(loft / 48., 0., 1.) if speed == 0. and not game.sunk else 0.
	if game.airborne:
		lift_target = clampf(loft / 48., 0., 1.) * .43
	aim_lift = lerpf(aim_lift, lift_target, 1. - exp(-dt * 9.)) if not reduced else lift_target
	var height: float = game.altitude
	var kick := pow(1. - burst_time, 3.) if not reduced else 0.
	var dist := 5.15 * zoom + 1.3 * pullback + surge * 1.05 + aim_lift * 2.1 + height * .23
	var p: Vector2 = game.position
	var base := Track.ground(p, .21 + height)
	var above := dist * .56 + height * .21
	var from := p - forward * dist
	var climb := Track.height(from.y) - Track.height(p.y)
	above += maxf(-.38, climb * .65)
	# Move to a three-quarter view so a high arc has a visible peak.
	var side := Vector3(-forward.y, 0, forward.x)
	var offset := dist * .71 * aim_lift
	var chase := base - world(forward) * dist + Vector3.UP * above + side * offset
	var pitch := (
		atan2(above, sqrt(dist * dist + offset * offset))
		- .212
		- .062 * aim_lift
		+ minf(.23, height * .05)
	)
	var gaze := (
		(world(forward) - side * .34 * aim_lift).normalized() * cos(pitch)
		+ Vector3.DOWN * sin(pitch)
	)
	camera.fov = lerpf(56. + pullback * 5. + surge * 5. + aim_lift * 16. + kick * 10., 41., intro)
	camera.position = chase
	camera.look_at(chase + gaze)
	if top_view and intro <= 0:
		# A north-up survey of the next stretch. The minimap shows the whole hole.
		camera.fov = 49.
		var mid := Track.ground(p + Vector2.UP * 7)
		camera.position = mid + Vector3(0, 41, 1)
		camera.look_at(mid)
	elif intro > 0.:
		var target := Vector3(-4.4, 2.55, -6.)
		var overview := target + Vector3(11., 9.8, 19.6)
		var amount := smoothstep(0., 1., intro)
		camera.position = chase.lerp(overview, amount)
		camera.look_at(camera.position + gaze.slerp((target - overview).normalized(), amount))
	if game.sunk and not reduced and intro == 0.:
		var t := smoothstep(.35, 2.3, finish_time)
		var anchor := Track.ground(Track.cup, 2.21)
		var close := anchor + Vector3(.18, .12, 3.56 * maxf(1., 1.62 / ratio))
		var focus := anchor + Vector3(-.22, -.075, 0.)
		var target_rotation := Transform3D(Basis.IDENTITY, close).looking_at(focus).basis
		camera.position = camera.position.lerp(close, t)
		camera.basis = camera.basis.slerp(target_rotation, t)
		camera.fov = lerpf(camera.fov, 37., t)
	sky.set_shader_parameter("aspect", ratio)
	sky.set_shader_parameter("sun", Vector2(.745 + sin(yaw) * .14 * (1. - intro), .18))
	sky.set_shader_parameter("parallax", sin(yaw) * .095 * (1. - intro))
	if not reduced and dt > 0. and flag.position.distance_squared_to(camera.position) < 2500.:
		flag.advance(dt)
	for wheel in wheels:
		wheel.rotation.z = clock * (.48 if Track.index == 0 else .22)
	for mat in scenery:
		mat.set_shader_parameter("clock", clock)
		mat.set_shader_parameter("ball", base)
		mat.set_shader_parameter("cutaway", intro < .35 and not top_view)


func update_scene(dt: float, game, menu: bool, route: Array, aim: Vector2) -> void:
	intro = move_toward(intro, 1. if menu else 0., 1. if reduced else dt * 1.8)
	power_fx(dt, game, menu)
	update_camera(dt, game, aim)
	if not reduced:
		clock += dt
	orbit.rotation.y = clock * 1.4 + burst_time * TAU * 2.
	for i in gates.size():
		var z: float = Track.gates[i].z
		var behind: bool = (camera.position.z - z) * (game.position.y - z) < 0.
		gates[i].set_shader_parameter("opacity", .16 if behind and not menu else 1.)
		gates[i].set_shader_parameter("clock", clock)
		gates[i].set_shader_parameter("pulse", pulses[i])
		pulses[i] = maxf(0, pulses[i] - dt * 1.75)
	electron.position = Track.ground(
		Rules.TEE if menu else game.position, Rules.RADIUS + .03 + (0. if menu else game.altitude)
	)
	electron.visible = menu or not game.sunk
	electron.scale = Vector3.ONE * (1. + intro * .36)
	shadow.visible = electron.visible and (menu or Track.on_course(game.position))
	shadow.rotation.x = (
		atan((Track.height(game.position.y - .1) - Track.height(game.position.y + .1)) / .2)
		if not menu
		else 0.
	)
	shadow.position = Track.ground(Rules.TEE if menu else game.position, .009)
	shadow.scale = electron.scale * (1. + minf(.65, game.altitude * .1))
	finish_time = finish_time + dt if game.sunk and not menu else 0.
	for i in sparks.size():
		var t := finish_time
		var s := sparks[i]
		s.visible = not reduced and t > 0 and t < 1.75
		if s.visible:
			var radius := t * (.75 + fmod(i * 3.27, 2.))
			var y := (5. + fmod(i * 1.77, 4.)) * t - 5. * t * t
			s.visible = y > 0
			s.position = world(Track.cup + Vector2.RIGHT.rotated(i * 2.4) * radius, y)
			s.rotation = Vector3(i * 1.34, t * 5., i + t * 3.)

	var active: bool = not menu and not reduced and game.velocity != Vector2.ZERO
	if active and dt > 0:
		if history.is_empty():
			history.push_front(electron.position)
		else:
			var previous: Vector3 = history.front()
			var n := clampi(ceili(previous.distance_to(electron.position) / .14), 1, 16)
			for step in range(1, n + 1):
				history.push_front(previous.lerp(electron.position, float(step) / n))
	if not active:
		history.clear()
	elif history.size() > trail.size():
		history.resize(trail.size())
	for i in trail.size():
		trail[i].visible = i < history.size() and active
		if trail[i].visible:
			trail[i].position = history[i]
			trail[i].scale = Vector3.ONE * (.19 + .12 * surge) * (1. - float(i) / trail.size())
	draw_route(route, game.position)


## A ring at the launch point and a second, faster ring travelling
## along the drive. Both share the electron's colour at full power.
func build_fields() -> void:
	for w in Track.wells:
		var plane := QuadMesh.new()
		plane.size = Vector2.ONE * 2. * w.radius
		var disc := piece(self, plane, Track.ground(w.center, .016), Color.WHITE, true)
		disc.rotation.x = -PI * .5
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/well.gdshader")
		disc.material_override = m
		wells.append(m)
	for i in 3:
		var ring := TorusMesh.new()
		ring.inner_radius = .96
		ring.outer_radius = 1.
		ring.rings = 56
		ring.ring_segments = 6
		var wave := piece(self, ring, Vector3.ZERO, GOLD if i != 1 else Color.WHITE, true)
		wave.visible = false
		waves.append(wave)
	touchdown = piece(self, landing.mesh, Vector3.ZERO, GOLD, true)
	touchdown.visible = false


func launch(game) -> void:
	burst_at = Track.ground(game.position, .18)
	launch_dir = world(game.velocity, game.vertical_speed).normalized()
	burst_time = 0. if game.full_power and not reduced else 1.


func power_fx(dt: float, game, menu: bool) -> void:
	var moving: bool = game.velocity != Vector2.ZERO
	var blazing: bool = not menu and (game.full_power if moving else charged)
	var tint := GOLD if blazing else ICE
	var hot := 1. if blazing and moving and not reduced else 0.
	surge = lerpf(surge, hot, 1. - exp(-dt * 7.))
	burst_time = minf(1., burst_time + dt)
	for i in waves.size():
		var t := burst_time * 1.9 - i * .18
		var wave := waves[i]
		wave.visible = not reduced and not menu and t > 0 and t < 1.
		if wave.visible:
			wave.position = burst_at + launch_dir * t * (3. + i)
			wave.basis = Basis(Quaternion(Vector3.UP, launch_dir))
			wave.scale = Vector3.ONE * (.3 + 2.1 * t)
			wave.scale.y *= maxf(.035, 1. - t)
	for m in wells:
		m.set_shader_parameter("clock", clock)
	for o in orbit.get_children():
		o.material_override = material(tint, true)
	for i in trail.size():
		trail[i].material_override = material(tint.lerp(Color.WHITE, .5 if i < 6 else 0.), true)
	orbit.scale = Vector3.ONE * (1. + (.19 + .085 * sin(15. * clock) if blazing else 0.))


func draw_route(route: Array, start: Vector2) -> void:
	touchdown.visible = false
	landing.visible = not route.is_empty()
	if landing.visible:
		var last: Dictionary = route.back()
		var goal: bool = last.kind == "cup"
		var stop: Vector2 = Track.cup if goal else last.at
		landing.position = Track.ground(stop, .074 + last.get("h1", 0.))
		landing.rotation.x = atan((Track.height(stop.y - .1) - Track.height(stop.y + .1)) / .2)
		landing.scale = Vector3.ONE * (1.85 if goal else 1.)
		var tint := GOLD if goal else Color.WHITE
		if last.kind == "out":
			tint = Color("ff6047")
		landing.material_override = material(tint, true)
	var idx := 0
	var from := start
	var remainder := 0.
	for event in route:
		var to: Vector2 = event.at
		var length := from.distance_to(to)
		var air: bool = event.get("air", false)
		var count := ceili((length - remainder) / .38)
		for j in maxi(0, count):
			if idx >= dots.size() or length < .00001:
				break
			var f := clampf((remainder + j * .38) / length, 0., 1.)
			var height := .085
			if air:
				height = Rules.RADIUS + Rules.clearance(event, event.time * f)
			dots[idx].position = Track.ground(from.lerp(to, f), height)
			dots[idx].material_override = material(GOLD if air else Color.WHITE, true)
			dots[idx].scale = Vector3.ONE * (.108 if air else .082)
			dots[idx].visible = true
			idx += 1
		remainder += maxi(0, count) * .38 - length
		if event.kind == "land" and not touchdown.visible:
			touchdown.visible = true
			touchdown.position = Track.ground(to, .07)
			touchdown.rotation.x = atan((Track.height(to.y - .1) - Track.height(to.y + .1)) / .2)
			touchdown.scale = Vector3.ONE * 1.38
		from = to
	for i in range(idx, dots.size()):
		dots[i].visible = false
