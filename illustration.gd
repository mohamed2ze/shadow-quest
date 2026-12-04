extends Node2D

const INK := Color("#0d1724")
const GOLD := Color("#ffd287")


var is_cover := false


func _draw() -> void:
	if is_cover:
		draw_portal(Vector2(604, 142))
		return
	draw_rect(Rect2(0, 0, 1152, 720), INK)
	for y in range(58):
		var weight := 1.0 - absf(y / 57.0 - 0.45)
		draw_rect(Rect2(0, y * 13, 1152, 13), Color("#142439").lerp(INK, 1.0 - weight * 0.45))
	for i in range(100):
		var point := Vector2(20 + (i * 373) % 1110, 78 + (i * 137) % 600)
		draw_circle(point, 0.6 if i % 7 else 1.25, Color(0.72, 0.8, 0.89, 0.11))
	draw_line(Vector2(56, 109), Vector2(1096, 109), Color("#304157"))
	_draw_logo(Vector2(77, 67))


func draw_portal(origin: Vector2) -> void:
	var center := origin + Vector2(224, 182)
	for radius in range(225, 15, -5):
		var opacity := 0.01 * pow(1.0 - radius / 225.0, 1.4)
		draw_circle(center + Vector2(0, 75), radius, Color(0.9, 0.5, 0.24, opacity), true, -1, true)
	for i in range(80):
		var x := float((i * 59) % 426 + 10)
		var y := float((i * 83) % 480 + 9)
		var point := origin + Vector2(x, y)
		var glow := 0.12 + (i % 7) * 0.055
		draw_circle(point, 0.7 if i % 11 else 1.5, Color(1, 0.76, 0.46, glow), true, -1, true)
	for i in range(5):
		var shift := i * 17.0
		var radius := 157.0 - shift
		var stone := Color("#536277").lerp(Color("#8b684e"), i / 4.0)
		draw_arc(center, radius, PI, TAU, 50, stone, 1.7, true)
		draw_line(center + Vector2(-radius, 0), center + Vector2(-radius, 252 - shift * 0.35), stone, 1.7, true)
		draw_line(center + Vector2(radius, 0), center + Vector2(radius, 252 - shift * 0.35), stone, 1.7, true)
		for segment in range(1, 12):
			var angle := PI + PI * segment / 12
			var axis := Vector2.from_angle(angle)
			draw_line(center + axis * radius, center + axis * (radius + 5), stone, 1.0, true)
	for i in range(19):
		var y := 422.0 - pow(i / 18.0, 1.8) * 132.0
		var span := 206.0 - pow(i / 18.0, 1.1) * 160.0
		var color := Color("#3a4555").lerp(Color("#a0815d"), i / 18.0)
		draw_line(origin + Vector2(224 - span, y), origin + Vector2(224 + span, y), color, 1.0, true)
	for i in range(-5, 6):
		draw_line(origin + Vector2(224 + i * 37, 428), origin + Vector2(224 + i * 9, 289), Color("#3d4957"), 1.0, true)
	var jewel := center + Vector2(0, 112)
	for radius in range(100, 10, -4):
		draw_circle(jewel, radius, Color(1, 0.6, 0.23, 0.021), true, -1, true)
	for radius in [60.0, 43.0, 26.0]:
		draw_arc(jewel, radius, 0, TAU, 64, Color(1, 0.73, 0.36, 0.42), 1.0, true)
	draw_colored_polygon(PackedVector2Array([
		jewel + Vector2(0, -38), jewel + Vector2(21, 0),
		jewel + Vector2(0, 34), jewel + Vector2(-21, 0),
	]), Color("#dc9555"))
	draw_colored_polygon(PackedVector2Array([
		jewel + Vector2(0, -38), jewel + Vector2(4, 1),
		jewel + Vector2(0, 34), jewel + Vector2(-21, 0),
	]), GOLD)
	draw_line(jewel + Vector2(0, -38), jewel + Vector2(4, 1), Color("#fff2ce"), 1.0, true)
	draw_line(jewel + Vector2(4, 1), jewel + Vector2(0, 34), Color("#fff2ce"), 1.0, true)
	for sign_x in [-1, 1]:
		var flame := origin + Vector2(224 + sign_x * 148, 330)
		draw_circle(flame, 13, Color(1, 0.55, 0.2, 0.12), true, -1, true)
		draw_colored_polygon(PackedVector2Array([
			flame + Vector2(0, -8), flame + Vector2(4, 1),
			flame + Vector2(0, 5), flame + Vector2(-4, 1),
		]), GOLD)
		draw_line(flame + Vector2(-8, 9), flame + Vector2(8, 9), Color("#b28865"), 1.5, true)


func _draw_logo(center: Vector2) -> void:
	draw_arc(center, 18, 0, TAU, 36, Color("#836747"), 1.3, true)
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(0, -11), center + Vector2(6, 1),
		center + Vector2(0, 10), center + Vector2(-6, 1),
	]), GOLD)
