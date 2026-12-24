extends RefCounted
## An intentional par line. The fourth shot aims at the launch strip,
## and uses the right bridge rail to bank back toward the centre.
const R = preload("res://game/physics.gd")
const TARGETS := [
	Vector2(3.95, -19),
	Vector2(13.9, -32.3),
	Vector2(8.6, -42.6),
	Vector2(14, -57),
	Vector2(6, -88.5),
	Vector2(-10.6, -96.4),
	Vector2(-8.8, -107.9),
	Vector2(-2.55, -123.35),
	R.Track.HOLES[0].cup
]


static func launch(p: Vector2, i: int) -> Vector2:
	var target: Vector2 = TARGETS[i]
	var climb := R.Track.height(target.y) - R.Track.height(p.y)
	var speed := 12. if i == 3 else sqrt(2. * (R.DRAG * p.distance_to(target) + R.GRAVITY * climb))
	return p.direction_to(target) * speed
