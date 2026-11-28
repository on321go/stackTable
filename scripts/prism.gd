class_name Prism
extends RefCounted
## Draws a wireframe prism in fake isometric: a footprint polygon, squashed
## vertically by K and extruded straight up the screen.

const K := 0.5
## Fill colour behind the wireframe. main.gd sets it to the current look's background.
static var bg := Color("0c0f17")
const EDGE := 4.5

enum { SQUARE, TRIANGLE, CIRCLE, HEXAGON, CROSS, ELL, HALF, STAR, RECTANGLE, OVAL }


static func is_smooth(shape: int) -> bool:
	return shape == CIRCLE or shape == OVAL or shape == HALF


static func footprint(shape: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	match shape:
		SQUARE:
			pts = PackedVector2Array([Vector2(-0.8, -0.8), Vector2(0.8, -0.8), Vector2(0.8, 0.8), Vector2(-0.8, 0.8)])
		TRIANGLE:
			for i in 3:
				pts.append(Vector2.from_angle(-PI / 2.0 + TAU * i / 3.0) * 1.05)
		CIRCLE:
			for i in 24:
				pts.append(Vector2.from_angle(TAU * i / 24.0) * 0.85)
		HEXAGON:
			for i in 6:
				pts.append(Vector2.from_angle(TAU * i / 6.0) * 0.95)
		CROSS:
			var a := 0.32
			var b := 0.95
			pts = PackedVector2Array([
				Vector2(-a, -b), Vector2(a, -b), Vector2(a, -a), Vector2(b, -a),
				Vector2(b, a), Vector2(a, a), Vector2(a, b), Vector2(-a, b),
				Vector2(-a, a), Vector2(-b, a), Vector2(-b, -a), Vector2(-a, -a)])
		ELL:
			pts = PackedVector2Array([Vector2(-0.85, -0.9), Vector2(-0.15, -0.9), Vector2(-0.15, 0.2),
				Vector2(0.85, 0.2), Vector2(0.85, 0.9), Vector2(-0.85, 0.9)])
		HALF:
			for i in 17:
				pts.append(Vector2(0.0, 0.45) + Vector2.from_angle(PI + PI * i / 16.0) * Vector2(1.0, 1.0))
		STAR:
			for i in 10:
				pts.append(Vector2.from_angle(-PI / 2.0 + TAU * i / 10.0) * (1.1 if i % 2 == 0 else 0.5))
		RECTANGLE:
			pts = PackedVector2Array([Vector2(-1.05, -0.5), Vector2(1.05, -0.5), Vector2(1.05, 0.5), Vector2(-1.05, 0.5)])
		_:
			for i in 24:
				var v := Vector2.from_angle(TAU * i / 24.0)
				pts.append(Vector2(v.x * 1.05, v.y * 0.55))
	return pts


static func draw(ci: CanvasItem, base: Vector2, shape: int, yaw: float, size: float, height: float, col: Color, alpha: float = 1.0) -> void:
	var fp := footprint(shape)
	var n := fp.size()
	var bot := PackedVector2Array()
	var top := PackedVector2Array()
	for pt in fp:
		var q := pt.rotated(yaw) * size
		var b := base + Vector2(q.x, q.y * K)
		bot.append(b)
		top.append(b + Vector2(0.0, -height))

	var area := 0.0
	for i in n:
		area += bot[i].x * bot[(i + 1) % n].y - bot[(i + 1) % n].x * bot[i].y
	var winding := signf(area)

	var side_fill := bg.lerp(col, 0.15)
	side_fill.a = 0.94 * alpha
	var top_fill := bg.lerp(col, 0.27)
	top_fill.a = 0.94 * alpha
	var line := Color(col.r, col.g, col.b, alpha)
	var glow := Color(col.r, col.g, col.b, 0.13 * alpha)
	var detail := Color(col.r, col.g, col.b, 0.42 * alpha)

	var facing: Array[bool] = []
	for i in n:
		var e := bot[(i + 1) % n] - bot[i]
		facing.append(-e.x * winding > 0.0)

	for i in n:
		if not facing[i]:
			continue
		var j := (i + 1) % n
		if absf(bot[j].x - bot[i].x) * height < 2.0:
			continue
		ci.draw_colored_polygon(PackedVector2Array([bot[i], bot[j], top[j], top[i]]), side_fill)
	ci.draw_colored_polygon(top, top_fill)

	var smooth := is_smooth(shape)
	# Two thin lines across each visible face, as on the reference boxes.
	var inset := 0.0 if smooth else 0.16
	for i in n:
		if not facing[i]:
			continue
		var j := (i + 1) % n
		if not smooth and bot[i].distance_to(bot[j]) < 30.0:
			continue
		for f: float in [0.15, 0.85]:
			var up := Vector2(0.0, -height * f)
			ci.draw_line(bot[i].lerp(bot[j], inset) + up, bot[i].lerp(bot[j], 1.0 - inset) + up, detail, 2.0, true)
	for i in n:
		var prev := (i + n - 1) % n
		var j := (i + 1) % n
		if facing[i]:
			ci.draw_line(bot[i], bot[j], glow, 13.0, true)
			ci.draw_line(bot[i], bot[j], line, EDGE, true)
		var silhouette := facing[i] != facing[prev]
		if silhouette or (facing[i] and facing[prev] and not smooth):
			ci.draw_line(bot[i], top[i], line, EDGE, true)
	var closed := top.duplicate()
	closed.append(top[0])
	ci.draw_polyline(closed, glow, 13.0, true)
	ci.draw_polyline(closed, line, EDGE, true)
