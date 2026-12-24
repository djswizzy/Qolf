extends Node3D

const Rules = preload("res://game/physics.gd")
const DUSK = preload("res://shaders/dusk.gdshader")
const GATE = preload("res://shaders/gate.gdshader")
const HALO = preload("res://shaders/halo.gdshader")
const COLORS := [Color("a584ff"), Color("ff8366")]
const ICE := Color("83ffec")
var camera := Camera3D.new()
var sky := ShaderMaterial.new()
var gates: Array[ShaderMaterial] = []
var pulses := [0.0, 0.0]
var electron := Node3D.new()
var orbit := Node3D.new()
var shadow := Node3D.new()
var sparks: Array[MeshInstance3D] = []
var finish_time := 0.0
var flag := Node3D.new()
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
	rng.seed = 29411
	add_child(camera)
	camera.current = true
	var env := Environment.new()
	var bg := QuadMesh.new()
	bg.size = Vector2(2, 2)
	var backdrop := piece(camera, bg, Vector3(0, 0, -1), Color.WHITE, true)
	sky.shader = DUSK
	backdrop.material_override = sky
	backdrop.extra_cull_margin = 1024
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("dbe5ff")
	env.ambient_light_energy = 0.66
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	camera.environment = env
	var light := DirectionalLight3D.new()
	add_child(light)
	light.rotation_degrees = Vector3(-44, -145, 0)
	light.light_color = Color("ffebd5")
	light.light_energy = .78
	light.shadow_enabled = true
	light.directional_shadow_max_distance = 55
	light.shadow_bias = 0.17
	light.shadow_normal_bias = 0.8
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	build_fairway()
	finish_batch(false)
	batch = SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	build_island()
	build_course()
	build_distance()
	finish_batch(true)
	build_ball()
	for i in 95:
		var dot := sphere(self, Vector3.ZERO, .043, Color.WHITE, true)
		dot.visible = false
		dots.append(dot)
	for i in 26:
		var dot := sphere(self, Vector3.ZERO, .088, ICE, true)
		dot.visible = false
		trail.append(dot)
	update_camera()


func finish_batch(shadows: bool) -> void:
	var mesh := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1.0
	mesh.mesh = batch.commit()
	mesh.material_override = mat
	add_child(mesh)
	if not shadows:
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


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


func build_island() -> void:
	box(Vector3(0, -.58, 0), Vector3(8.75, 1, 18.6), Color("254558"))
	for side in [-1, 1]:
		for i in 22:
			var r := rng.randf_range(.79, 1.39)
			var p := Vector3(side * rng.randf_range(4.18, 4.65), 0, -9.05 + i * .86)
			var h := rng.randf_range(2.0, 4.8)
			column(
				p - Vector3.UP * (h * .5 + .26),
				r * .52,
				h,
				Color("273751").lightened(.085 * rng.randf()),
				1.9,
				6,
				rng.randf()
			)
			column(p - Vector3.UP * .29, r, .39, Color("268071"), .96, 7)
			if (i % 4 == 0 or rng.randf() < .26) and not (side == 1 and i > 7 and i < 19):
				pine(p + Vector3.RIGHT * side * .47, rng.randf_range(1.1, 3.4))
			for j in 6:
				var spot := (
					p + Vector3(side * rng.randf_range(.03, .72), 0, rng.randf_range(-.51, .51))
				)
				if j < 2:
					column(
						spot,
						.11 + rng.randf() * .25,
						.18 + rng.randf() * .3,
						Color("506273"),
						.58,
						5,
						rng.randf()
					)
				else:
					var col := Color("8fb956") if j % 2 else Color("48ad7b")
					column(spot, .13, .17 + rng.randf() * .48, col, 0., 4, rng.randf())
				if rng.randf() < .41:
					column(spot + Vector3.UP * .17, .07, .11, Color("ffb270"), .3, 6)
		for i in 9:
			var p := Vector3(i - 4, -1.6, side * 9.05)
			column(p, .64, 2.75, Color("323e5a"), 1.86, 6, rng.randf())
			column(p + Vector3.UP * 1.29, 1.16, .37, Color("277968"), .94, 8)
			if side == -1 and absf(p.x) > 1.6:
				pine(p + Vector3.UP * 1.45, rng.randf_range(1.4, 2.9))
			for j in 4:
				column(
					p + Vector3(rng.randf() * .6, 1.52, side * .56),
					.26,
					.38,
					Color("439d71"),
					.3,
					5,
					rng.randf()
				)
	for i in 48:
		var p := Vector3(rng.randf_range(-4.2, 4.2), -2.6, rng.randf_range(-8.8, 8.8))
		column(p, .67, rng.randf_range(1.8, 5.2), Color("23304d"), 2.35, 6, rng.randf())


func build_distance() -> void:
	for point in [
		Vector3(11, -5, -14),
		Vector3(-15, -2, -6),
		Vector3(16, -9, 2),
		Vector3(-6, -6, -19),
		Vector3(-12, -11, 7),
		Vector3(24, -2, -9)
	]:
		var r := rng.randf_range(1.7, 3.8)
		column(point - Vector3.UP * r, .23 * r, 2 * r, Color("33455f"), 4.4, 7)
		column(point, r, .18 * r, Color("366270"), .97, 7)
		for i in 9:
			pine(
				(
					point
					+ Vector3(
						rng.randf_range(-r * .54, r * .54), 0, rng.randf_range(-r * .55, r * .55)
					)
				),
				rng.randf_range(1.4, 3.75),
				true
			)
		for i in 6:
			var p: Vector3 = (
				point
				+ Vector3(
					rng.randf_range(-r, r), -r * rng.randf_range(.5, 1.9), rng.randf_range(-r, r)
				)
			)
			column(p, .24, rng.randf_range(1.4, 3.5), Color("314561"), 2., 6)


func build_fairway() -> void:
	for i in 16:
		var c := Color("409c75") if i % 2 == 0 else Color("388e6f")
		box(Vector3(0, -.071, -8.25 + i * 1.1), Vector3(7.6, .14, 1.101), c)


func build_course() -> void:
	var lim := Rules.LIMIT
	for sign_side in [-1, 1]:
		for axis in [0, 2]:
			var pos := Vector3(0, .075, 0)
			var s := Vector3(8.04, .23, 18.04)
			pos[axis] = sign_side * ((lim.x if axis == 0 else lim.y) + .11)
			s[axis] = .22
			box(pos, s, Color("163c4d"))
			box(pos + Vector3.UP * .132, Vector3(s.x, .04, s.z), Color("afdcb2"))
			for i in range(-8 if axis == 0 else -3, 9 if axis == 0 else 4):
				var marker := pos + Vector3.UP * .165
				marker[2 - axis] = i
				box(marker, Vector3(.22, .02, .22), Color("538885"))
	var cup := world(Rules.CUP)
	column(cup, .92, .016, Color("77d7a0"), 1., 48)
	column(cup, .395, .035, Color("edffd4"), 1., 48)
	column(cup, .32, .042, Color("102637"), 1., 48)
	column(cup + Vector3.UP * 1.33, .033, 2.65, Color("fff9db"), 1., 10)
	sphere(self, cup + Vector3.UP * 2.68, .069, Color("ffcd5e"), true)
	add_child(flag)
	flag.position = cup + Vector3.UP * 2.31
	var cloth := piece(flag, cube, Vector3(.49, 0, 0), Color("ff593f"), true)
	cloth.scale = Vector3(.96, .56, .03)
	for i in 3:
		var stripe := piece(flag, cube, Vector3(.13 + .08 * i, 0, .018), Color("ffcf8c"), true)
		stripe.scale = Vector3(.032, .56, .01)
	for i in 2:
		var g: Dictionary = Rules.GATES[i]
		var qp := QuadMesh.new()
		qp.size = Vector2(g.hi - g.lo, 1.05)
		var wall := piece(self, qp, Vector3((g.hi + g.lo) * .5, .55, g.z), COLORS[i], true)
		var shader := ShaderMaterial.new()
		shader.shader = GATE
		shader.set_shader_parameter("tint", COLORS[i])
		wall.material_override = shader
		gates.append(shader)
		for x in [g.lo, g.hi]:
			var p := Vector3(x, 0, g.z)
			column(p + Vector3.UP * .12, .157, .24, Color("1b3751"))
			column(p + Vector3.UP * .59, .075, 1.1, Color("354369"))
			var bar := piece(self, cube, p + Vector3.UP * .68, COLORS[i], true)
			bar.scale = Vector3(.064, 1.01, .18)
			sphere(self, p + Vector3.UP * 1.2, .095, Color.WHITE, true)
			halo(self, p + Vector3.UP * 1.2, .91, COLORS[i])


func halo(parent: Node3D, p: Vector3, size: float, color: Color) -> void:
	var shape := QuadMesh.new()
	shape.size = Vector2.ONE * size
	var billboard := piece(parent, shape, p, color, true)
	var m := ShaderMaterial.new()
	m.shader = HALO
	m.set_shader_parameter("hue", color)
	billboard.material_override = m


func build_ball() -> void:
	add_child(electron)
	add_child(shadow)
	var spot := CylinderMesh.new()
	spot.height = .006
	spot.top_radius = .216
	spot.bottom_radius = .216
	piece(shadow, spot, Vector3.ZERO, Color("1e7568"), true)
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
	sphere(electron, Vector3.ZERO, Rules.RADIUS, Color("f3fffe"), true)
	halo(electron, Vector3.ZERO, 1.68, Color("25d2f8"))
	electron.add_child(orbit)
	for i in 2:
		var ring := TorusMesh.new()
		ring.inner_radius = .303
		ring.outer_radius = .34
		ring.rings = 32
		ring.ring_segments = 5
		var o := piece(orbit, ring, Vector3.ZERO, Color("b5fcff"), true)
		o.rotation.z = -.64 if i == 0 else .64
		sphere(o, Vector3(.33, 0, 0), .044, Color.WHITE, true)


func update_camera() -> void:
	var size := get_viewport().get_visible_rect().size
	var ratio := size.x / size.y
	var angle := lerpf(.95 if not top_view else 0., .70, intro)
	var pitch := lerpf(.77 if not top_view else 1.49, .44, intro)
	var dist := lerpf(28.0 if not top_view else 34.0, 24.2, intro) * maxf(1., 1.53 / ratio)
	var right := Vector3(cos(angle), 0, -sin(angle))
	var target := -right * (3.9 * intro) + Vector3.UP * (.92 * intro) + Vector3(0, 0, .65)
	camera.fov = 39
	camera.position = (
		target + Vector3(sin(angle) * cos(pitch), sin(pitch), cos(angle) * cos(pitch)) * dist
	)
	camera.look_at(target)
	sky.set_shader_parameter("aspect", ratio)
	sky.set_shader_parameter("sun", Vector2(.757, .211).lerp(Vector2(.76, .133), 1. - intro))
	sky.set_shader_parameter("parallax", (1. - intro) * .029)
	flag.rotation.y = angle


func update_scene(dt: float, game, menu: bool, route: Array) -> void:
	intro = move_toward(intro, 1. if menu else 0., 1. if reduced else dt * 1.8)
	update_camera()
	if not reduced:
		clock += dt
	orbit.rotation.y = clock * 1.4
	for i in 2:
		gates[i].set_shader_parameter("clock", clock)
		gates[i].set_shader_parameter("pulse", pulses[i])
		pulses[i] = maxf(0, pulses[i] - dt * 1.75)
	electron.position = world(Rules.TEE if menu else game.position, Rules.RADIUS + .03)
	electron.visible = menu or not game.sunk
	electron.scale = Vector3.ONE * (1. + intro * .36)
	shadow.visible = electron.visible
	shadow.position = world(Rules.TEE if menu else game.position, .009)
	shadow.scale = electron.scale
	finish_time = finish_time + dt if game.sunk and not menu else 0.
	for i in sparks.size():
		var t := finish_time
		var s := sparks[i]
		s.visible = not reduced and t > 0 and t < 1.75
		if s.visible:
			var radius := t * (.75 + fmod(i * 3.27, 2.))
			var y := (5. + fmod(i * 1.77, 4.)) * t - 5. * t * t
			s.visible = y > 0
			s.position = world(Rules.CUP + Vector2.RIGHT.rotated(i * 2.4) * radius, y)
			s.rotation = Vector3(i * 1.34, t * 5., i + t * 3.)

	var active: bool = not menu and not reduced and game.velocity != Vector2.ZERO
	if active:
		history.push_front(electron.position)
	if history.size() > trail.size() or (not active and not history.is_empty()):
		history.pop_back()
	for i in trail.size():
		trail[i].visible = i < history.size() and active
		if trail[i].visible:
			trail[i].position = history[i]
			trail[i].scale = Vector3.ONE * .19 * (1. - float(i) / trail.size())
	var idx := 0
	var from: Vector2 = game.position
	for event in route:
		var to: Vector2 = event.at
		var n := ceili(from.distance_to(to) / .29)
		for j in range(1, n + 1):
			if idx >= dots.size():
				break
			dots[idx].position = world(from.lerp(to, float(j) / n), .055)
			dots[idx].scale = Vector3.ONE * (.14 if j == n else .079)
			dots[idx].visible = true
			idx += 1
		from = to
	for i in range(idx, dots.size()):
		dots[i].visible = false
