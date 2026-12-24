extends Control

const Rules = preload("res://game/physics.gd")
const Track = preload("res://game/track.gd")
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
var power_rect := Rect2()
var details := false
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
		"play", "playing", "next", "select":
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
		"center":
			draw_arc(Vector2.ZERO, 8., 0., TAU, 24, c, 2., true)
			for i in 4:
				var d := Vector2.RIGHT.rotated(i * PI / 2.)
				draw_line(d * 5., d * 12., c, 2., true)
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
	match buttons[idx].id:
		"power":
			root.sliding = true
			root.drag_speed = root.speed
			set_power(p.x)
		"details":
			details = not details
		_:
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
		if root.course.burst_time < .86 and not root.course.reduced and not root.course.top_view:
			drive_streaks(w, h, root.course.burst_time)
		play_hud(w, h)
		return
	if root.page == "home":
		draw_texture_rect(shade, Rect2(0, 0, w * .60, h), false)
		title(x, y)
		panel(Rect2(w - 378, h - 84, 333, 56), PANEL)
		icon("flag", Vector2(w - 347, h - 55), MINT)
		label(
			"%02d   /   %s" % [Track.index + 1, Track.current.name], w - 323, h - 48, 21, PAPER, 600
		)
		label("PAR %d" % Track.current.par, w - 120, h - 48, 17, MINT, 700)
		if root.best:
			label("BEST    %d   STROKES" % root.best, x, h - 48, 15, SOFT, 650)
		return
	draw_texture_rect(wide_shade, Rect2(0, 0, w * .79, h), false)
	match root.page:
		"select":
			selection(x, y)
		"guide_menu":
			label("F I E L D   G U I D E", x, y - 301, 16, MINT, 700)
			label("How to play", x, y - 228, 60, PAPER, 750)
			note(
				x,
				y - 159,
				"01    Aim & launch",
				"Drag up for power and sideways to aim. Release",
				"to shoot. Right-click to cancel. Use + or − for loft."
			)
			note(
				x,
				y - 48,
				"02    Read the green",
				"Purple wells pull in rolling shots. Loft over them or",
				"use their pull to bend a putt. Gold marks flight."
			)
			var tip: Array = [
				[
					"Tune the gates",
					"Dots assume a pass. At the twin gate, tune power",
					"to hit a peak on the graph for the best odds."
				],
				[
					"Spin filters",
					"Click Spin to match the arrows. A right angle gives",
					"50% odds. Opposite spins always bounce back."
				],
				[
					"Interference",
					"Adjust power to tune exit odds. Dots follow the",
					"likelier path. Pink on the map shows the other."
				],
				[
					"Energy exchange",
					"Gold adds energy once per stroke per gate.",
					"Blue takes a fixed amount if you have enough."
				]
			][Track.index]
			note(x, y + 63, "03    " + tip[0], tip[1], tip[2])
			label("Right-drag to turn. Scroll while aiming to set loft.", x, y + 182, 19, MINT, 550)
			label("Or set power with the slider and click Putt.", x, y + 211, 19, MINT, 550)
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
			label(
				"%02d   /   %s" % [Track.index + 1, Track.current.name.to_upper()],
				x,
				y - 230,
				18,
				MINT,
				700
			)
			label("Paused", x, y - 154, 68, PAPER, 750)
			button("playing", "Resume", x, y - 94, true)
			button("play", "Restart hole", x, y - 15)
			button("guide_menu", "How to play", x, y + 52)
			button("settings", "Settings", x, y + 119)
			button("select", "Choose hole", x, y + 186)
			button("home", "Main menu", x, y + 253)
		"won":
			label(
				(
					"%02d   /   %s     •     PAR %d"
					% [Track.index + 1, Track.current.name.to_upper(), Track.current.par]
				),
				x,
				y - 205,
				18,
				MINT,
				650
			)
			var score: int = root.game.strokes
			var result: String = (
				{-3: "Albatross!", -2: "Eagle!", -1: "Birdie!", 0: "Par!", 1: "Bogey"}
				. get(score - Track.current.par, "Hole complete")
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
			if Track.index + 1 < Track.HOLES.size():
				button("next", "Next hole", x, y + 72, true)
			else:
				button("select", "Choose hole", x, y + 72, true)
			button("play", "Play again", x, y + 153)
			button("home", "Main menu", x, y + 220)


func selection(x: float, y: float) -> void:
	label("Q O L F    /    V A L L E Y   T O U R", x, y - 319, 16, MINT, 700)
	label("Choose a hole", x - 2, y - 248, 59, PAPER, 750)
	for i in Track.HOLES.size():
		var h: Dictionary = Track.HOLES[i]
		var top := y - 202 + i * 121
		var rect := Rect2(x, top, 668, 109)
		var active := register(rect, "hole_%d" % i)
		var tint: Color = h.accent
		panel(rect, tint if active else Color("102e46f5"), 17)
		var fg := INK if active else PAPER
		var sub := Color("164459") if active else SOFT
		var accent := INK if active else tint
		label("%02d" % (i + 1), x + 22, top + 43, 25, accent, 750)
		label(h.name, x + 80, top + 43, 30, fg, 720)
		label(h.topic, x + 292, top + 42, 19, accent, 650)
		label(h.hint, x + 80, top + 79, 18, sub, 500)
		var best: int = root.scores.get(h.key, 0)
		draw_line(Vector2(x + 529, top + 20), Vector2(x + 529, top + 89), Color(sub, .33), 1.)
		label("PAR  %d" % h.par, x + 599, top + 43, 18, fg, 700, true)
		label("BEST  %s" % (str(best) if best else "–"), x + 599, top + 76, 16, sub, 600, true)
	button("back", "Back", x, y + 296)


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
	button("select", "Play", x, y + 23, true)
	button("guide_menu", "How to play", x, y + 104)
	button("settings", "Settings", x, y + 170)
	button("quit", "Quit", x, y + 236)


func map_point(p: Vector2) -> Vector2:
	return Vector2(size.x - 106 + (p.x - 2.) * 2.08, 430 + p.y * (282. / -Track.cup.y))


func draw_map() -> void:
	var rows := Track.sections
	panel(Rect2(size.x - 177, 111, 142, 381), Color("071d32df"), 18)
	var track := PackedVector2Array()
	for row in rows:
		track.append(map_point(Track.edge(row, -1)))
	for i in range(rows.size() - 1, -1, -1):
		track.append(map_point(Track.edge(rows[i], 1)))
	# Tee at the bottom, flag at the top.
	draw_colored_polygon(track, Color("418f78"))
	track.append(track[0])
	draw_polyline(track, Color("8bd7ac"), 1.6, true)
	for i in Track.gates.size():
		var g: Dictionary = Track.gates[i]
		draw_line(
			map_point(Vector2(g.lo, g.z)),
			map_point(Vector2(g.hi, g.z)),
			Course.gate_color(i),
			4.,
			true
		)
	for well in Track.wells:
		draw_circle(map_point(well.center), 4.8, Course.LILAC, true, -1, true)
		draw_circle(map_point(well.center), 2.8, INK, true, -1, true)
	for peg in Track.pegs:
		draw_circle(map_point(Vector2(peg.x, peg.y)), peg.z * 2.08, Color("ffba6a"), true, -1, true)
	var end := map_point(Track.cup)
	draw_circle(end, 4.2, PAPER)
	icon("flag", end + Vector2(6, -12), Color("ff9365"))
	if root.options.guide and not root.route.is_empty():
		var a := map_point(root.game.position)
		if not root.alternate.is_empty():
			var prev := a
			var split := false
			for hit in root.alternate:
				var to := map_point(hit.at)
				if split:
					draw_line(prev, to, Track.current.accent, 2., true)
				split = split or hit.has("left")
				prev = to
			draw_circle(prev, 3.6, Track.current.accent, false, 1.6, true)
		for hit in root.route:
			var b := map_point(hit.at)
			draw_line(a, b, Course.GOLD if hit.has("air") else PAPER, 1.55, true)
			a = b
		draw_circle(a, 3.1, Color("ff6047") if root.route.back().kind == "out" else PAPER)
	var ball := map_point(root.game.position)
	var d: Vector2 = (
		root.direction if root.game.velocity == Vector2.ZERO else root.game.velocity.normalized()
	)
	draw_line(ball, ball + d * 16., MINT, 2.2, true)
	draw_circle(ball, 7.6, INK, true, -1, true)
	draw_circle(ball, 5.5, MINT, true, -1, true)
	label("%.0f m left" % Track.to_pin(root.game.position), size.x - 106, 469, 17, PAPER, 600, true)


func set_power(x: float) -> void:
	var fraction := clampf((x - power_rect.position.x) / power_rect.size.x, 0., 1.)
	root.speed = lerpf(.65, Rules.MAX_SPEED, fraction)


func play_hud(w: float, h: float) -> void:
	var moving: bool = root.game.velocity != Vector2.ZERO
	var score := Rect2(24, 24, 311, 46)
	panel(score, PANEL, 23)
	icon("flag", Vector2(49, 47), MINT)
	label("%02d   /   Par %d" % [Track.index + 1, Track.current.par], 68, 53, 17, PAPER, 650)
	label(
		"%d shot%s" % [root.game.strokes, "" if root.game.strokes == 1 else "s"],
		212,
		53,
		16,
		MINT,
		650,
		true
	)
	label("%.0f m" % Track.to_pin(root.game.position), 291, 53, 16, SOFT, 500, true)
	for i in 3:
		if moving and i == 0:
			continue
		var r := Rect2(w - 178 + i * 54, 24, 46, 46)
		var id: String = ["center", "view", "pause"][i]
		var over := register(r, id)
		var active: bool = over or (id == "view" and root.course.top_view)
		panel(r, MINT if active else PANEL, 23)
		icon(id, r.get_center(), INK if active else PAPER)
		if over:
			var hint: String = [
				"Reset aim", "Chase view" if root.course.top_view else "View map", "Pause"
			][i]
			panel(Rect2(w - 154, 77, 130, 30), PANEL)
			label(hint, w - 89, 98, 15, PAPER, 550, true)
	if root.course.top_view:
		draw_map()
	if root.timer > 0:
		panel(Rect2(w * .5 - 165, 24, 330, 44), PANEL, 22)
		label(root.report, w * .5, 53, 18, MINT, 600, true)
	if moving:
		return
	if not root.route.is_empty() and root.route.back().kind == "out":
		panel(Rect2(w * .5 - 132, 79, 264, 38), Color("782d32f5"), 19)
		label("Out of bounds on landing", w * .5, 104, 17, PAPER, 650, true)
	forecast()
	var hot: bool = root.speed >= Rules.MAX_SPEED - .01
	var accent := Course.GOLD if hot else MINT
	var spin := Track.index == 1
	var width := 504. + (104. if spin else 0.)
	var x := (w - width) * .5
	var y := h - 54.
	if root.dragging:
		panel(Rect2(w * .5 - 121, y - 22, 242, 44), PANEL, 22)
		label(
			(
				"%.1f m/s    ·    %.2f eV    ·    %d°"
				% [root.speed, Rules.energy(root.speed), root.loft]
			),
			w * .5,
			y + 6,
			17,
			accent,
			650,
			true
		)
		draw_line(root.drag_origin, root.drag_pointer, Color("ffffff9b"), 2., true)
		draw_circle(root.drag_origin, 6., accent, false, 2., true)
		return
	panel(Rect2(x, y - 31, width, 62), PANEL, 31)
	x += 22.
	power_rect = Rect2(x, y - 19, 193, 38)
	var over := register(power_rect, "power")
	var fraction := inverse_lerp(.65, Rules.MAX_SPEED, root.speed)
	label("%.1f m/s" % root.speed, x, y - 2, 16, PAPER, 650)
	label("%.2f eV" % Rules.energy(root.speed), x + 125, y - 2, 15, SOFT, 550)
	panel(Rect2(x, y + 9, 193, 5), Color("38546b"), 3)
	panel(Rect2(x, y + 9, 193 * fraction, 5), accent, 3)
	draw_circle(
		Vector2(x + 193 * fraction, y + 11.5),
		8. if over or root.sliding else 6.,
		accent,
		true,
		-1.,
		true
	)
	x += 211
	for i in 3:
		var id: String = ["lower", "flat", "higher"][i]
		var r := Rect2(x, y - 21, 60 if i == 1 else 40, 42)
		var active := register(r, id)
		if active:
			panel(r, Color("284459"), 19)
		if i == 1:
			label("LOFT", r.get_center().x, y - 5, 11, SOFT, 650, true)
			label("%d°" % int(root.loft), r.get_center().x, y + 15, 18, accent, 650, true)
		else:
			label("−" if i == 0 else "+", r.get_center().x, y + 7, 23, PAPER, 600, true)
		x += r.size.x
	if spin:
		var r := Rect2(x + 4, y - 21, 96, 42)
		panel(r, Color("36516b") if register(r, "spin") else Color("1b394f"), 21)
		label("Spin", x + 16, y + 6, 17, PAPER, 650)
		arrow(Vector2(x + 76, y), root.prepared, Track.current.accent)
		x += 104.
	var shot := Rect2(x + 9, y - 22, 112, 44)
	panel(shot, PAPER if register(shot, "shoot") else accent, 22)
	label("Launch" if root.loft > 0 else "Putt", shot.get_center().x, y + 7, 20, INK, 700, true)


func forecast() -> void:
	# A single line while aiming. Open the full readings on demand.
	var text := ""
	var tint := MINT
	var axis := -1
	var inside := Rules.well_at(root.game.position)
	if inside >= 0 and root.loft == 0.:
		text = "Well   ·   Loft to escape"
		tint = Course.LILAC
	else:
		for hit in root.route:
			if hit.kind == "field" and text.is_empty():
				text = "Well   ·   −%.2f eV" % Track.wells[hit.well].depth
				tint = Course.LILAC
			if hit.kind not in ["gate", "clear"]:
				continue
			var g: Dictionary = Track.gates[hit.gate]
			tint = Course.gate_color(hit.gate).lightened(.32)
			if hit.kind == "clear":
				text = "Clears gate %d" % (hit.gate + 1)
			elif g.has("spin"):
				axis = g.spin
				text = "Spin   ·   %.0f%% pass" % (100. * hit.probability)
			elif g.has("path_nm"):
				var left := roundi(hit.left * 100.)
				text = "Left %d%%   /   Right %d%%" % [left, 100 - left]
			elif g.has("quantum"):
				text = (
					"Below %.2f eV" % -g.quantum
					if hit.exchange == 0
					else "Transfer   %+.2f eV" % hit.exchange
				)
			else:
				text = (
					"%s   ·   %.0f%% pass"
					% [
						"Twin gate" if g.has("gap") else "Gate %d" % (hit.gate + 1),
						100. * hit.probability
					]
				)
			break
	if text.is_empty():
		return
	var r := Rect2(24, 79, 244, 38)
	var active := register(r, "details")
	panel(r, Color("1b394f") if active else PANEL, 19)
	if axis >= 0:
		arrow(Vector2(47, 98), axis, tint)
	label(text, 71 if axis >= 0 else 42, 104, 16, tint, 650)
	label("−" if details else "+", 246, 105, 19, SOFT, 650, true)
	if details:
		predictions()


func predictions() -> void:
	var seen := []
	var y := 130.
	var inside := Rules.well_at(root.game.position)
	if inside >= 0 and root.loft <= 0.:
		well_info(y, inside)
		y += 72
		seen.append("well")
	for hit in root.route:
		if hit.kind == "field" and not "well" in seen:
			well_info(y, hit.well)
			y += 72
			seen.append("well")
		if hit.kind not in ["gate", "clear"] or hit.gate in seen:
			continue
		var idx: int = hit.gate
		seen.append(idx)
		var g: Dictionary = Track.gates[idx]
		var tint: Color = Course.gate_color(idx).lightened(.32)
		if hit.kind == "clear":
			panel(Rect2(36, y, 236, 48), PANEL, 12)
			label("Clears gate %d" % [idx + 1], 54, y + 31, 19, tint, 650)
			y += 60
			continue
		if not g.has("ev"):
			special_gate(y, hit, g, tint)
			y += 96.
			continue
		var twin := g.has("gap")
		panel(Rect2(36, y, 255, 132 if twin else 70), PANEL, 12)
		draw_circle(Vector2(59, y + 23), 6, Course.gate_color(idx), true, -1, true)
		var name_text: String = "Twin gate" if twin else "Gate %d" % (idx + 1)
		label("%s    %.0f%% pass" % [name_text, hit.probability * 100], 75, y + 30, 20, tint, 700)
		label("%.2f eV   /   %.2f eV barrier" % [hit.energy, g.ev], 54, y + 55, 16, SOFT)
		if twin:
			var max_e := maxf(1.5, hit.energy * 1.1)
			var path := PackedVector2Array()
			for i in 111:
				path.append(
					Vector2(
						54 + i * 1.98, y + 109 - 37. * Rules.gate_probability(max_e * i / 110., g)
					)
				)
			draw_polyline(path, tint, 2., true)
			var cx: float = 54. + 217.8 * hit.energy / max_e
			draw_line(Vector2(cx, y + 66), Vector2(cx, y + 115), PAPER, 1.5, true)
			draw_circle(Vector2(cx, y + 109. - 37. * hit.probability), 4., PAPER, true, -1, true)
			label("0", 54, y + 125, 12, SOFT)
			label("%.1f eV" % max_e, 230, y + 125, 12, SOFT)
		y += 145. if twin else 82.


func arrow(p: Vector2, axis: int, color: Color) -> void:
	var d := Vector2.UP.rotated(axis * PI / 2.)
	var tip := p + d * 13.
	draw_line(p - d * 13., tip, color, 3., true)
	for side in [-1., 1.]:
		draw_line(tip, tip - d * 10. + d.orthogonal() * 9. * side, color, 3., true)


func special_gate(y: float, hit: Dictionary, g: Dictionary, tint: Color) -> void:
	panel(Rect2(36, y, 288, 84), PANEL)
	if g.has("spin"):
		arrow(Vector2(70, y + 42), g.spin, tint)
		label("Spin filter    %.0f%% pass" % (100. * hit.probability), 102, y + 35, 19, tint, 700)
		label("Reflects" if hit.probability == 0 else "Dots follow a pass", 102, y + 61, 16, SOFT)
	elif g.has("path_nm"):
		var left := roundi(hit.left * 100.)
		label("Left  %d%%" % left, 54, y + 32, 20, tint, 700)
		label("Right  %d%%" % (100 - left), 190, y + 32, 20, MINT, 700)
		panel(Rect2(54, y + 45, 252, 9), MINT, 4)
		if left:
			panel(Rect2(54, y + 45, 252 * hit.left, 9), tint, 4)
		label(
			"Dots go %s   /   %.2f nm path diff." % ["left" if hit.to_left else "right", g.path_nm],
			54,
			y + 73,
			15,
			SOFT
		)
	else:
		var title := "Below threshold" if hit.exchange == 0 else "Transfer  %+.2f eV" % hit.exchange
		label(title, 54, y + 34, 20, tint, 700)
		var line := "%.2f eV in     %.2f eV out" % [hit.energy, hit.energy + hit.exchange]
		if hit.get("spent", false):
			title = "Gate discharged"
		elif hit.exchange == 0:
			line = "%.2f eV in     %.2f eV needed" % [hit.energy, -g.quantum]
		label(line, 54, y + 62, 17, SOFT)


func well_info(y: float, i: int) -> void:
	panel(Rect2(36, y, 255, 60), PANEL, 12)
	draw_arc(Vector2(63, y + 30), 11, 0, TAU, 32, Course.LILAC, 2., true)
	draw_circle(Vector2(63, y + 30), 5, Course.LILAC)
	label("Well   −%.2f eV" % Track.wells[i].depth, 88, y + 37, 19, Course.LILAC.lightened(.4), 650)


func drive_streaks(w: float, h: float, t: float) -> void:
	var center := Vector2(w * .5, h * .54)
	for i in 60:
		var theta := i * 2.39996
		var axis := Vector2(cos(theta) * w, sin(theta) * h)
		var phase := fposmod(i * .618 + t * 2., 1.)
		var start := center + axis * (.38 + phase * .28)
		var tip := start + axis * (.08 + .085 * sin(i * .75))
		var side: Vector2 = axis.orthogonal().normalized() * (1. + phase)
		var color := Color(1., .88, .56, .46 * (1. - t / .86) * sin(phase * PI))
		draw_colored_polygon(PackedVector2Array([start, tip - side, tip + side]), color)
