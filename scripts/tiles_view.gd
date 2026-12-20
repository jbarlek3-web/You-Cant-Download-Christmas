extends Node2D
## Draws the level's static tiles once, themed per zone.

const T := GameData.TILE

const PALETTES := {
	"snowday":  {"top": Color("f4fbff"), "top2": Color("cfe3f5"), "fill": Color("6e4a33"), "fill2": Color("5a3b28"), "edge": Color("3d2618"), "outdoor": true},
	"village":  {"top": Color("e8f2ff"), "top2": Color("b6cbe6"), "fill": Color("4b3a5e"), "fill2": Color("3c2e4c"), "edge": Color("241a30"), "outdoor": true},
	"factory":  {"top": Color("e3262f"), "top2": Color("f4f0e6"), "fill": Color("4a5563"), "fill2": Color("3a4350"), "edge": Color("232a33"), "outdoor": false},
	"workshop": {"top": Color("c4202b"), "top2": Color("f2d27a"), "fill": Color("7a4a2c"), "fill2": Color("6a3f25"), "edge": Color("3d2413"), "outdoor": false},
	"core":     {"top": Color("7ad7ff"), "top2": Color("ff4d5e"), "fill": Color("1b2238"), "fill2": Color("151b2d"), "edge": Color("0b0f1c"), "outdoor": false},
}

var level: Node


func setup(lvl: Node) -> void:
	level = lvl
	queue_redraw()


func _tile(r: int, c: int) -> String:
	if r < 0 or r >= level.grid.size():
		return "."
	return level.grid[r][clampi(c, 0, level.cols - 1)]


func _draw() -> void:
	var pal: Dictionary = PALETTES[level.theme]
	var ext := int(get_meta("extend", 0)) / T
	for r in level.grid.size():
		for c in range(-ext, level.cols + ext):
			var src := clampi(c, 0, level.cols - 1)
			var ch: String = level.grid[r][src]
			if src != c and not (ch in "=#"):
				continue
			if ch == ".":
				continue
			var p := Vector2(c * T, r * T)
			var above := _tile(r - 1, c)
			var open_top := not (above in "=#~><")
			match ch:
				"=", "#", ">", "<":
					var checker: bool = (r + c) % 2 == 0
					draw_rect(Rect2(p, Vector2(T, T)), pal["fill"] if checker else pal["fill2"])
					if pal["outdoor"]:
						draw_circle(p + Vector2(10 + (c * 7) % 18, 24), 3, pal["edge"])
					else:
						draw_rect(Rect2(p + Vector2(2, 2), Vector2(T - 4, T - 4)), Color(1, 1, 1, 0.04))
						draw_circle(p + Vector2(5, 5), 2, pal["edge"])
						draw_circle(p + Vector2(T - 5, 5), 2, pal["edge"])
					if open_top:
						_top(p, pal, c)
				"~":
					draw_rect(Rect2(p, Vector2(T, T)), Color("a7dcf7"))
					draw_rect(Rect2(p, Vector2(T, 8)), Color("e6f7ff"))
					draw_line(p + Vector2(6, 30), p + Vector2(20, 14), Color(1, 1, 1, 0.7), 2)
					draw_rect(Rect2(p + Vector2(0, T - 3), Vector2(T, 3)), Color("74b6db"))
				"p":
					draw_rect(Rect2(p, Vector2(T, 12)), Color("8a5a35"))
					draw_rect(Rect2(p, Vector2(T, 4)), Color("b07a4a"))
					draw_line(p + Vector2(0, 12), p + Vector2(T, 12), Color("4a2c18"), 2)
					# garland with lights
					draw_arc(p + Vector2(T / 2.0, 10), T / 2.0, 0.2, PI - 0.2, 8, Color("2f7a3c"), 4)
					draw_circle(p + Vector2(T / 2.0, 19), 3, [Color("ff4d5e"), Color("ffd84a"), Color("7ad7ff")][c % 3])
				"^":
					for i in 3:
						var bx := p.x + 4 + i * 11
						draw_colored_polygon(PackedVector2Array([Vector2(bx, p.y + T), Vector2(bx + 11, p.y + T), Vector2(bx + 5.5, p.y + 16)]), Color("d9e8f5") if pal["outdoor"] else Color("c9ced6"))
						draw_line(Vector2(bx + 5.5, p.y + 18), Vector2(bx + 3, p.y + T - 2), Color(1, 1, 1, 0.8), 1)


func _top(p: Vector2, pal: Dictionary, c: int) -> void:
	if pal["outdoor"]:
		draw_rect(Rect2(p + Vector2(0, -4), Vector2(T, 14)), pal["top"])
		draw_circle(p + Vector2(8, 10), 6, pal["top"])
		draw_circle(p + Vector2(28, 11), 5, pal["top"])
		draw_rect(Rect2(p + Vector2(0, 8), Vector2(T, 3)), pal["top2"])
	else:
		draw_rect(Rect2(p, Vector2(T, 10)), pal["top2"])
		for i in 4:
			var sx := p.x + i * 10 + (5 if c % 2 == 0 else 0)
			draw_colored_polygon(PackedVector2Array([Vector2(sx, p.y), Vector2(sx + 5, p.y), Vector2(sx + 10, p.y + 10), Vector2(sx + 5, p.y + 10)]), pal["top"])
		draw_line(p + Vector2(0, 10), p + Vector2(T, 10), pal["edge"], 2)
