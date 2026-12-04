extends Node2D

const TILE := 42.0
const MAP := [
	"###############",
	"#S..#......F..#",
	"###.#.###.###.#",
	"#...#...#.....#",
	"#.#####.#####.#",
	"#...F...#.....#",
	"#.#.###.#.###.#",
	"#.#...X...#F..#",
	"#.###.#.###.#.#",
	"#...#.#.....#.#",
	"#...X......##.#",
	"#..#####.....E#",
	"###############",
]
const START := Vector2i(1, 1)
const EXIT := Vector2i(13, 11)
const EMBER_COUNT := 3
const AMBER := Color("#ffd287")
const GREEN := Color("#96ebc3")
const ROSE := Color("#f5a0aa")

var player := START
var embers := {}
var visual_player := Vector2(START) * TILE + Vector2.ONE * TILE * 0.5
var elapsed := 0.0
var damage_flash := 0.0


func reset() -> void:
	embers.clear()
	for y in range(MAP.size()):
		for x in range(MAP[y].length()):
			if MAP[y][x] == "F":
				embers[Vector2i(x, y)] = true
	player = START
	elapsed = 0.0
	damage_flash = 0.0
	visual_player = cell_center(player)
	queue_redraw()


func tile_at(cell: Vector2i) -> String:
	if cell.y < 0 or cell.y >= MAP.size() or cell.x < 0 or cell.x >= MAP[0].length():
		return "#"
	return MAP[cell.y][cell.x]


func cell_center(cell: Vector2i) -> Vector2:
	return Vector2(cell) * TILE + Vector2.ONE * TILE * 0.5


func advance(delta: float) -> void:
	elapsed += delta
	visual_player = visual_player.move_toward(cell_center(player), 430.0 * delta)
	damage_flash = maxf(0.0, damage_flash - 2.1 * delta)
	queue_redraw()


func move_to(cell: Vector2i, snap := false) -> void:
	player = cell
	if snap:
		visual_player = cell_center(cell)
	queue_redraw()


func _draw() -> void:
	for y in range(MAP.size()):
		for x in range(MAP[y].length()):
			_draw_tile(Vector2i(x, y), MAP[y][x])
	_draw_player(visual_player)


func _draw_tile(cell: Vector2i, token: String) -> void:
	var origin := Vector2(cell) * TILE
	var center := cell_center(cell)
	var variegation := (cell.x * 19 + cell.y * 11) % 7
	if token == "#":
		draw_rect(Rect2(origin, Vector2.ONE * TILE), Color("#18283c"))
		draw_rect(Rect2(origin + Vector2(1, 1), Vector2(TILE - 2, TILE - 5)),
			Color("#22344a").lightened(variegation * 0.006))
		draw_line(origin + Vector2(2, 3), origin + Vector2(TILE - 2, 3), Color("#32465b"))
		draw_line(origin + Vector2(1, 27), origin + Vector2(TILE - 1, 27), Color("#1a2a3e"))
		draw_line(origin + Vector2(17, 4), origin + Vector2(17, 27), Color("#19293a"))
		draw_line(origin + Vector2(29, 28), origin + Vector2(29, 36), Color("#19293a"))
		return

	draw_rect(Rect2(origin, Vector2.ONE * TILE - Vector2.ONE), Color("#101d2d").lightened(variegation * 0.004))
	draw_circle(origin + Vector2(7 + variegation, 31), 1.0, Color("#263648"))
	draw_circle(origin + Vector2(29, 8 + variegation), 0.8, Color("#263648"))

	if embers.has(cell):
		_draw_ember(center, cell.x * 0.8)
	elif token == "X":
		_draw_trap(center)
	elif token == "E":
		_draw_gate(center)


func _draw_ember(center: Vector2, phase: float) -> void:
	center.y += sin(elapsed * 4.2 + phase) * 2.0
	draw_circle(center, 15.0, Color(1.0, 0.55, 0.18, 0.08), true, -1.0, true)
	draw_circle(center, 10.0, Color(1.0, 0.65, 0.28, 0.13), true, -1.0, true)
	var diamond := PackedVector2Array([
		center + Vector2(0, -11), center + Vector2(7, 1),
		center + Vector2(0, 10), center + Vector2(-7, 1),
	])
	draw_colored_polygon(diamond, AMBER)
	draw_line(center + Vector2(0, -7), center + Vector2(0, 7), Color("#fff0c1"), 1.5, true)


func _draw_trap(center: Vector2) -> void:
	draw_rect(Rect2(center - Vector2.ONE * 15, Vector2.ONE * 30), Color("#372735"))
	draw_line(center + Vector2(-12, 10), center + Vector2(12, 10), ROSE, 1.0, true)
	for x in [-8, 0, 8]:
		draw_colored_polygon(PackedVector2Array([
			center + Vector2(x - 3, 7), center + Vector2(x, -8), center + Vector2(x + 3, 7),
		]), ROSE)


func _draw_gate(center: Vector2) -> void:
	var open := embers.is_empty()
	var accent := GREEN if open else Color("#a2b7d4")
	draw_rect(Rect2(center - Vector2(14, 12), Vector2(28, 28)), Color("#203341"))
	draw_arc(center + Vector2(0, -6), 12.0, PI, TAU, 16, accent, 2.0, true)
	draw_line(center + Vector2(-12, -6), center + Vector2(-12, 14), accent, 2.0, true)
	draw_line(center + Vector2(12, -6), center + Vector2(12, 14), accent, 2.0, true)
	draw_line(center + Vector2(-13, 14), center + Vector2(13, 14), accent, 2.0, true)
	if open:
		draw_line(center + Vector2(-4, 2), center + Vector2(5, 2), accent, 2.0, true)
		draw_line(center + Vector2(1, -2), center + Vector2(5, 2), accent, 2.0, true)
		draw_line(center + Vector2(1, 6), center + Vector2(5, 2), accent, 2.0, true)
	else:
		draw_rect(Rect2(center + Vector2(-4, 0), Vector2(8, 7)), accent)
		draw_arc(center, 3.0, PI, TAU, 10, accent, 1.0, true)


func _draw_player(center: Vector2) -> void:
	if damage_flash > 0.0:
		draw_circle(center, 19.0 - 5.0 * damage_flash, Color(1, 0.35, 0.45, damage_flash * 0.8), false, 2.0, true)
	draw_circle(center + Vector2(0, 6), 11.0, Color(0, 0, 0, 0.35), true, -1.0, true)
	draw_circle(center, 12.0, Color("#345f79"), true, -1.0, true)
	draw_circle(center, 10.5, Color("#b4e7f6"), false, 2.0, true)
	draw_circle(center + Vector2(-1, -1), 4.2, Color("#182f4e"), true, -1.0, true)
	draw_circle(center + Vector2(7, 6), 3.8, AMBER, true, -1.0, true)
