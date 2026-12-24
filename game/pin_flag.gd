extends MeshInstance3D
## A local cloth patch. The hoist stays stitched to the pole at x = 0.
const COLS := 19
const ROWS := 11
const STEP := 1. / 60.
const SPACING := .066
var points := PackedVector3Array()
var previous := PackedVector3Array()
var normals := PackedVector3Array()
var texcoords := PackedVector2Array()
var triangles := PackedInt32Array()
var links := PackedInt32Array()
var lengths := PackedFloat32Array()
var elapsed := 0.
var remainder := 0.


func _ready() -> void:
	for y in ROWS:
		for x in COLS:
			var i := y * COLS + x
			var uv := Vector2(x / float(COLS - 1), y / float(ROWS - 1))
			texcoords.append(uv)
			points.append(
				Vector3(
					.038 + SPACING * x,
					(.5 - uv.y) * SPACING * (ROWS - 1) - .083 * uv.x,
					.095 * uv.x * sin(8. * uv.x + uv.y)
				)
			)
			if x:
				link(i - 1, i, SPACING)
			if y:
				link(i - COLS, i, SPACING)
			if x > 1:
				link(i - 2, i, 2. * SPACING)
			if y > 1:
				link(i - 2 * COLS, i, 2. * SPACING)
			if x and y:
				link(i - COLS - 1, i, SPACING * sqrt(2.))
				link(i - COLS, i - 1, SPACING * sqrt(2.))
				triangles.append_array(
					PackedInt32Array([i - COLS - 1, i - COLS, i, i - COLS - 1, i, i - 1])
				)
	previous = points.duplicate()
	normals.resize(points.size())
	mesh = ArrayMesh.new()
	var cloth := ShaderMaterial.new()
	cloth.shader = preload("res://shaders/linen.gdshader")
	cloth.set_shader_parameter("dye", preload("res://assets/materials/rough_linen_diff_1k.jpg"))
	cloth.set_shader_parameter("weave", preload("res://assets/materials/rough_linen_nor_gl_1k.jpg"))
	cloth.set_shader_parameter("finish", preload("res://assets/materials/rough_linen_rough_1k.jpg"))
	material_override = cloth
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	rebuild()


func link(a: int, b: int, distance: float) -> void:
	links.append(a)
	links.append(b)
	lengths.append(distance)


func advance(dt: float) -> void:
	remainder += minf(.08, dt)
	if remainder < STEP:
		return
	while remainder >= STEP:
		remainder -= STEP
		elapsed += STEP
		step_cloth()
	rebuild()


func step_cloth() -> void:
	var gust := .78 + .27 * sin(elapsed * 2.1) + .15 * sin(elapsed * 4.3)
	for i in points.size():
		if i % COLS == 0:
			continue
		var p := points[i]
		var uv := texcoords[i]
		# A travelling gust and smaller eddies at the fly edge.
		var phase := 11. * elapsed - 9.8 * uv.x + .58 * uv.y
		var wave := sin(phase) + .34 * uv.x * sin(phase * 1.87 - uv.y * 4.)
		var force := Vector3(
			21. * gust, -4.2 + 2.5 * cos(phase * .62), 26. * wave * gust + 4. * sin(elapsed * 2.7)
		)
		points[i] = p + .969 * (p - previous[i]) + STEP * STEP * force
		previous[i] = p
	# Project warp, weft and shear constraints after each Verlet step.
	for iteration in 4:
		for j in lengths.size():
			var a := links[2 * j]
			var b := links[2 * j + 1]
			var delta := points[b] - points[a]
			var change := delta * (1. - lengths[j] / maxf(delta.length(), .00001))
			if lengths[j] > 1.9 * SPACING:
				change *= .17
			if a % COLS == 0:
				if b % COLS:
					points[b] -= change
			elif b % COLS == 0:
				points[a] += change
			else:
				points[a] += .5 * change
				points[b] -= .5 * change


func rebuild() -> void:
	for i in points.size():
		var right := points[i + int(i % COLS < COLS - 1)] - points[i - int(i % COLS > 0)]
		var down := (
			points[mini(i + COLS, (ROWS - 1) * COLS + i % COLS)] - points[maxi(i - COLS, i % COLS)]
		)
		normals[i] = down.cross(right).normalized()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = texcoords
	arrays[Mesh.ARRAY_INDEX] = triangles
	mesh.clear_surfaces()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
