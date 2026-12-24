extends Control

const Rules = preload("res://game/physics.gd")
const Course = preload("res://game/course.gd")
const FACE = preload("res://assets/Outfit.ttf")
const PAPER := Color("fffdf2")
const MINT := Color("82ffcf")
const INK := Color("062135")
const SOFT := Color("c4d6e2")
const PANEL := Color("061c30ef")
var root
var fonts := {}
var buttons: Array[Dictionary] = []
var hover := -1
var focus := 0
var shade := GradientTexture2D.new()
var wide_shade := GradientTexture2D.new()


func _ready() -> void:
	for g in [shade, wide_shade]:
		g.width = 512
		g.height = 2
		g.gradient = Gradient.new()
		g.gradient.offsets = PackedFloat32Array([0., .24, .55, 1.])
		g.gradient.colors = PackedColorArray(
			[Color("031528fd"), Color("051a30ed"), Color("061b3383"), Color("061b3300")]
		)
	wide_shade.gradient.offsets = PackedFloat32Array([0., .56, .7, 1.])


func font(weight: int, slant := false) -> FontVariation:
	var key := weight + int(slant)
	if not fonts.has(key):
		var f := FontVariation.new()
		f.base_font = FACE
		f.variation_opentype = {
			TextServerManager.get_primary_interface().name_to_tag("weight"): weight
		}
		if slant:
			f.variation_transform = Transform2D(Vector2(1, .125), Vector2(0, 1), Vector2.ZERO)
		fonts[key] = f
	return fonts[key]


func label(
	s: String,
	x: float,
	y: float,
	px: int,
	color := PAPER,
	weight := 500,
	center := false,
	italic := false
) -> void:
	var f := font(weight, italic)
	if center:
		x -= f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x / 2
	draw_string(f, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


func panel(rect: Rect2, color: Color, radius := 14) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	draw_style_box(style, rect)


func icon(id: String, p: Vector2, c: Color) -> void:
	draw_set_transform(p)
	match id:
		"play", "playing":
			draw_colored_polygon(
				PackedVector2Array([Vector2(-7, -11), Vector2(11, 0), Vector2(-7, 11)]), c
			)
		"guide_menu":
			draw_arc(Vector2.ZERO, 11, 0, TAU, 36, c, 2, true)
			label("?", -4.5, 6, 18, c, 700)
		"settings":
			for j in 3:
				var y := j * 8 - 8
				var x := 5 if j == 1 else -5
				draw_line(Vector2(-11, y), Vector2(x - 3, y), c, 2, true)
				draw_arc(Vector2(x, y), 3, 0, TAU, 16, c, 2, true)
				draw_line(Vector2(x + 3, y), Vector2(11, y), c, 2, true)
		"quit":
			draw_arc(Vector2.ZERO, 10.6, -1.14, 4.28, 36, c, 2, true)
			draw_line(Vector2(0, -12), Vector2(0, 0), c, 2, true)
		"back", "home":
			draw_polyline(
				PackedVector2Array([Vector2(3, -9), Vector2(-6, 0), Vector2(3, 9)]), c, 2.5, true
			)
		"flag":
			draw_line(Vector2(-6, -12), Vector2(-6, 12), c, 2, true)
			draw_colored_polygon(
				PackedVector2Array([Vector2(-5, -12), Vector2(12, -6), Vector2(-5, 0)]), c
			)
		"pause":
			for i in [-1, 1]:
				draw_line(Vector2(5 * i, -10), Vector2(5 * i, 10), c, 5, true)
		"view":
			draw_polyline(
				PackedVector2Array(
					[
						Vector2(-13, 0),
						Vector2(0, -8),
						Vector2(13, 0),
						Vector2(0, 8),
						Vector2(-13, 0)
					]
				),
				c,
				2,
				true
			)
			draw_circle(Vector2.ZERO, 3, c)
	draw_set_transform(Vector2.ZERO)


func pointer(p: Vector2) -> void:
	hover = hit_test(p)
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hover >= 0 else Input.CURSOR_ARROW)


func hit_test(p: Vector2) -> int:
	for i in buttons.size():
		if buttons[i].rect.has_point(p):
			return i
	return -1


func clicked(p: Vector2) -> bool:
	var idx := hit_test(p)
	if idx < 0:
		return false
	root.action(buttons[idx].id)
	return true


func keyboard(key: Key) -> void:
	if buttons.is_empty():
		return
	hover = -1
	match key:
		KEY_DOWN, KEY_TAB, KEY_S:
			focus = (focus + 1) % buttons.size()
		KEY_UP, KEY_W:
			focus = posmod(focus - 1, buttons.size())
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			root.action(buttons[focus].id)


func register(rect: Rect2, id: String) -> bool:
	buttons.append({"id": id, "rect": rect})
	return (hover if hover >= 0 or root.page == "playing" else focus) == buttons.size() - 1


func button(id: String, title: String, x: float, y: float, primary := false, w := 326.) -> void:
	var rect := Rect2(x, y, w, 64)
	var on := register(rect, id)
	var c := INK if primary else (MINT if on else PAPER)
	if primary:
		panel(rect, MINT if on else Color("5edcb7"), 14)
	elif on:
		panel(rect, Color("b1ffee1c"))
	icon(id, Vector2(x + 35, y + 32), c if primary or on else SOFT)
	label(title, x + 65, y + 40, 24, c, 700 if primary else 550)
	if primary or on:
		var end := Vector2(x + w - 30, y + 32)
		draw_line(end - Vector2(18, 0), end, c, 2, true)
		draw_polyline(
			PackedVector2Array([end - Vector2(8, 8), end, end + Vector2(-8, 8)]), c, 2, true
		)


func _draw() -> void:
	buttons.clear()
	var w := size.x
	var h := size.y
	var x := maxf(64, w * .079)
	var y := h * .5
	if root.page == "playing":
		play_hud(w, h)
		return
	if root.page == "home":
		draw_texture_rect(shade, Rect2(0, 0, w * .60, h), false)
		title(x, y)
		icon("flag", Vector2(w - 314, h - 55), MINT)
		label("01   /   First Light", w - 290, h - 48, 21, PAPER, 600)
		label("PAR 3", w - 120, h - 48, 17, MINT, 700)
		if root.best:
			label("BEST    %d   STROKES" % root.best, x, h - 48, 15, SOFT, 650)
		return
	draw_texture_rect(wide_shade, Rect2(0, 0, w * .79, h), false)
	match root.page:
		"guide_menu":
			label("F I E L D   G U I D E", x, y - 301, 16, MINT, 700)
			label("How to play", x, y - 228, 60, PAPER, 750)
			note(
				x,
				y - 159,
				"01    Aim & putt",
				"Hold the left mouse button over your target. Drag to",
				"adjust, then release to putt. Right-click to cancel."
			)
			note(
				x,
				y - 48,
				"02    Read the waves",
				"Dots assume a pass. Compare impact energy with",
				"barrier height in eV. Even a weaker shot can tunnel."
			)
			note(
				x,
				y + 63,
				"03    Find the cup",
				"Go around a gate or risk a reflection. The ball must",
				"be moving at 3.2 m/s or slower to drop into the cup."
			)
			label(
				"A / D   Aim      W / S   Power      Shift   Fine control",
				x,
				y + 182,
				19,
				MINT,
				550
			)
			label("Space   Putt      Tab   Camera      Esc   Pause", x, y + 211, 19, MINT, 550)
			button("back", "Back", x, y + 258)
		"settings":
			label("P R E F E R E N C E S", x, y - 233, 16, MINT, 700)
			label("Settings", x, y - 155, 64, PAPER, 750)
			var names := {
				"guide": "Aim dots",
				"motion": "Motion effects",
				"sound": "Sound effects",
				"fullscreen": "Fullscreen"
			}
			var top := y - 95
			for key in names:
				var rect := Rect2(x, top, 400, 68)
				if register(rect, key):
					panel(rect, Color("b1ffee1c"))
				label(names[key], x + 20, top + 42, 23)
				var enabled: bool = root.options[key]
				panel(Rect2(x + 317, top + 18, 59, 32), MINT if enabled else Color("486779"), 16)
				draw_circle(
					Vector2(x + 334 + (26 if enabled else 0), top + 34),
					11,
					INK if enabled else PAPER,
					true,
					-1,
					true
				)
				top += 78
			button("back", "Back", x, y + 247)
		"pause":
			label("01   /   FIRST LIGHT", x, y - 230, 18, MINT, 700)
			label("Paused", x, y - 154, 68, PAPER, 750)
			button("playing", "Resume", x, y - 94, true)
			button("play", "Restart hole", x, y - 15)
			button("guide_menu", "How to play", x, y + 52)
			button("settings", "Settings", x, y + 119)
			button("home", "Main menu", x, y + 186)
		"won":
			label("01   /   FIRST LIGHT     •     PAR 3", x, y - 205, 18, MINT, 650)
			var score: int = root.game.strokes
			var result: String = {1: "Hole in one!", 2: "Birdie!", 3: "Par!", 4: "Bogey"}.get(
				score, "Hole complete"
			)
			label(result, x, y - 107, 67, PAPER, 750)
			label("%d stroke%s" % [score, "" if score == 1 else "s"], x, y - 41, 38, PAPER, 600)
			label(
				"New personal best" if root.new_best else "Personal best    %d" % root.best,
				x,
				y + 3,
				22,
				MINT,
				550
			)
			button("play", "Play again", x, y + 72, true)
			button("home", "Main menu", x, y + 153)


func note(x: float, y: float, head: String, l1: String, l2: String) -> void:
	label(head, x, y, 23, PAPER, 650)
	label(l1, x, y + 33, 20, SOFT)
	label(l2, x, y + 60, 20, SOFT)


func title(x: float, y: float) -> void:
	label("QOLF", x - 16, y - 96, 155, PAPER, 900, false, true)
	var center := Vector2(x + 57, y - 151)
	var line := PackedVector2Array()
	for i in 100:
		var t := (i / 99.) * TAU
		line.append(center + Vector2(96 * cos(t), 20 * sin(t)).rotated(-.49))
	draw_polyline(line, MINT, 3, true)
	draw_circle(line[38], 9, MINT, true, -1, true)
	label("Q  U  A  N  T  U  M      G  O  L  F", x + 1, y - 43, 18, MINT, 700)
	button("play", "Play", x, y + 23, true)
	button("guide_menu", "How to play", x, y + 104)
	button("settings", "Settings", x, y + 170)
	button("quit", "Quit", x, y + 236)


func play_hud(w: float, h: float) -> void:
	panel(Rect2(36, 34, 322, 82), PANEL)
	icon("flag", Vector2(70, 75), MINT)
	label("HOLE  01     /     PAR  3", 96, 66, 14, MINT, 700)
	label("First Light", 96, 95, 25, PAPER, 650)
	draw_line(Vector2(246, 51), Vector2(246, 99), Color("ffffff40"), 1)
	label("SHOTS", 302, 66, 14, SOFT, 600, true)
	label(str(root.game.strokes), 302, 97, 28, PAPER, 750, true)
	for i in 2:
		var r := Rect2(w - 164 + i * 70, 34, 58, 58)
		var id := "view" if i == 0 else "pause"
		var active := register(r, id)
		panel(r, MINT if active else PANEL)
		icon(id, r.get_center(), INK if active else PAPER)
	if root.timer > 0:
		panel(Rect2(w * .5 - 179, 42, 358, 53), PANEL)
		label(root.report, w * .5, 76, 20, MINT, 600, true)
	var moving: bool = root.game.velocity != Vector2.ZERO
	var speed: float = root.game.velocity.length() if moving else root.speed
	var bx := w / 2. - 254.
	panel(Rect2(bx, h - 117, 508, 88), PANEL)
	label("ROLLING" if moving else "POWER", bx + 24, h - 79, 16, MINT, 700)
	label("%.1f m/s" % speed, bx + 124, h - 79, 22, PAPER, 600)
	label("%.2f eV" % Rules.energy(speed), bx + 244, h - 79, 22, PAPER, 600)
	panel(Rect2(bx + 24, h - 62, 315, 9), Color("345366"), 4)
	if speed > .4:
		panel(Rect2(bx + 24, h - 62, 315 * speed / Rules.MAX_SPEED, 9), MINT, 4)
	var shot := Rect2(bx + 360, h - 100, 130, 54)
	if not moving and not root.dragging:
		panel(shot, PAPER if register(shot, "shoot") else MINT, 10)
		label("Putt", shot.get_center().x, h - 65, 23, INK, 700, true)
	else:
		label(
			"Release" if not moving else "In play", shot.get_center().x, h - 66, 20, MINT, 600, true
		)
	if not moving:
		var shown := []
		for hit in root.route:
			if hit.kind != "gate" or hit.gate in shown:
				continue
			var idx: int = hit.gate
			shown.append(idx)
			var g: Dictionary = Rules.GATES[idx]
			var anchor: Vector2 = root.course.camera.unproject_position(
				Vector3(g.lo if idx == 0 else g.hi, 1.3, g.z)
			)
			var p := (
				anchor + Vector2(-184 if idx == 0 else (37 if root.course.top_view else 154), -55)
			)
			p.x = clampf(p.x, 20, w - 186)
			p.y = clampf(p.y, 125, h - 203)
			draw_line(anchor, p + Vector2(82, 31), PAPER, 1.7, true)
			panel(Rect2(p, Vector2(164, 62)), PANEL, 10)
			label(
				"%.0f%% pass" % (hit.probability * 100),
				p.x + 14,
				p.y + 26,
				21,
				Course.COLORS[idx].lightened(.32),
				700
			)
			label("%.2f / %.2f eV" % [hit.energy, g.ev], p.x + 14, p.y + 49, 16, SOFT)
		if root.game.strokes == 0 and not root.dragging and w > 1300:
			label("Hold to aim. Release to putt.", 42, h - 65, 19, PAPER, 550)
