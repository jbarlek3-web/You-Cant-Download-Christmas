extends Node2D
## Screen-space background: a soft-focus still from the song videos, a tint,
## a parallax silhouette layer per theme, and falling snow or sparkles.

var level: Node
var art: Texture2D
var flakes: Array = []
var t := 0.0
var vs := Vector2(960, 540)


func setup(lvl: Node) -> void:
	level = lvl
	art = Game.tex(GameData.THEME_ART[lvl.theme] + "-blur")
	for i in 90:
		flakes.append(Vector3(randf() * 1400, randf() * 540, randf_range(0.4, 1.0)))


func _process(delta: float) -> void:
	t += delta
	vs = get_viewport_rect().size
	for i in flakes.size():
		var f: Vector3 = flakes[i]
		f.y += (30 + 60 * f.z) * delta
		f.x += sin(t + i) * 12 * delta
		if f.y > 545:
			f.y = -5
			f.x = randf() * vs.x
		flakes[i] = f


func _cam() -> Vector2:
	if level and level.camera:
		return level.camera.get_screen_center_position() - vs / 2.0
	return Vector2.ZERO


func _draw() -> void:
	var cam := _cam()
	var theme: String = level.theme
	# Soft-focus still, slightly larger than the screen so it can drift.
	var drift := -fmod(cam.x * 0.03, 60.0)
	var aw := maxf(vs.x + 80.0, 1040.0)
	draw_texture_rect(art, Rect2(drift - 10, -20, aw, aw * 580.0 / 1040.0), false)
	var tint: Color = {"snowday": Color(0.1, 0.15, 0.35, 0.25), "village": Color(0.05, 0.05, 0.25, 0.35),
		"factory": Color(0.2, 0.05, 0.05, 0.3), "workshop": Color(0.25, 0.12, 0.02, 0.3),
		"core": Color(0.0, 0.05, 0.2, 0.55)}[theme]
	draw_rect(Rect2(Vector2.ZERO, vs), tint)
	match theme:
		"snowday": _snowday(cam)
		"village": _village(cam)
		"factory": _factory(cam)
		"workshop": _workshop(cam)
		"core": _core(cam)
	if theme in ["snowday", "village"]:
		for f in flakes:
			draw_circle(Vector2(f.x, f.y), 1.2 + f.z * 1.8, Color(1, 1, 1, 0.5 + f.z * 0.4))
	else:
		for i in 25:
			var f: Vector3 = flakes[i]
			draw_circle(Vector2(f.x, 540 - f.y), 1.5, Color(1, 0.9, 0.5, 0.35 * f.z))


func _tiled(cam: Vector2, factor: float, period: float, fn: Callable) -> void:
	var off := -fmod(cam.x * factor, period)
	var x := off - period
	var k := int(floor(cam.x * factor / period)) - 1
	while x < vs.x + period:
		fn.call(x, k)
		x += period
		k += 1


func _pine(x: float, base: float, h: float, col: Color) -> void:
	for i in 3:
		var w := h * (0.5 - i * 0.12)
		var y := base - i * h * 0.28
		draw_colored_polygon(PackedVector2Array([Vector2(x - w, y), Vector2(x + w, y), Vector2(x, y - h * 0.45)]), col)
		draw_colored_polygon(PackedVector2Array([Vector2(x - w * 0.6, y - h * 0.08), Vector2(x + w * 0.6, y - h * 0.08), Vector2(x, y - h * 0.4)]), Color(1, 1, 1, 0.35))


func _snowday(cam: Vector2) -> void:
	_tiled(cam, 0.2, 520, _layer1)
	_tiled(cam, 0.35, 480, _layer2)


func _village(cam: Vector2) -> void:
	for i in 3:
		var pts := PackedVector2Array()
		for x in range(0, 980, 40):
			pts.append(Vector2(x, 70 + i * 26 + sin(x * 0.01 + t * 0.6 + i) * 22))
		draw_polyline(pts, [Color(0.4, 1, 0.7, 0.25), Color(0.5, 0.6, 1, 0.22), Color(0.9, 0.5, 1, 0.18)][i], 18)
	_tiled(cam, 0.35, 420, _layer3)


func _factory(cam: Vector2) -> void:
	_tiled(cam, 0.3, 400, _layer4)


func _workshop(cam: Vector2) -> void:
	_tiled(cam, 0.35, 360, _layer5)


func _core(cam: Vector2) -> void:
	for i in int(vs.x / 48) + 2:
		var gx := -fmod(cam.x * 0.25, 48.0) + i * 48
		draw_line(Vector2(gx, 0), Vector2(gx, 540), Color(0.3, 0.8, 1, 0.08), 1)
	_tiled(cam, 0.35, 300, _layer6)


func _layer1(x: float, k: int) -> void:
	draw_circle(Vector2(x + 260, 640), 300, Color("dfeaf6"))


func _layer2(x: float, k: int) -> void:
	var hx: float = x + 120
	draw_rect(Rect2(hx, 330, 130, 90), Color("8c3b33"))
	draw_colored_polygon(PackedVector2Array([Vector2(hx - 12, 332), Vector2(hx + 142, 332), Vector2(hx + 65, 270)]), Color("f4fbff"))
	for wi in 2:
		draw_rect(Rect2(hx + 20 + wi * 64, 356, 24, 22), Color("ffd27a"))
	draw_rect(Rect2(hx + 0, 400, 480, 140), Color("eef5fc"))
	_pine(x + 40, 410, 110, Color("2e5a46"))
	_pine(x + 340, 420, 140, Color("27503e"))
	_pine(x + 420, 410, 90, Color("2e5a46"))


func _layer3(x: float, k: int) -> void:
	var hx: float = x + 80
	draw_rect(Rect2(hx, 320, 140, 100), Color("b9773f"))
	draw_colored_polygon(PackedVector2Array([Vector2(hx - 14, 324), Vector2(hx + 154, 324), Vector2(hx + 70, 250)]), Color("f4fbff"))
	for i in 7:
		draw_circle(Vector2(hx + i * 22, 330), 5, [Color("ff4d5e"), Color.WHITE][i % 2])
	draw_rect(Rect2(hx + 56, 368, 28, 52), Color("6e3d1f"))
	draw_rect(Rect2(hx + 14, 346, 26, 22), Color("ffd27a"))
	draw_rect(Rect2(hx + 100, 346, 26, 22), Color("ffd27a"))
	draw_rect(Rect2(x, 410, 420, 140), Color("dde8f7"))
	_pine(x + 300, 420, 130, Color("1f4a3a"))


func _layer4(x: float, k: int) -> void:
	var c := Vector2(x + 120, 250)
	var col := Color(0.15, 0.1, 0.12, 0.55)
	draw_circle(c, 70, col)
	for i in 10:
		var a: float = t * (0.4 if k % 2 == 0 else -0.4) + i * TAU / 10
		draw_rect(Rect2(c + Vector2(cos(a), sin(a)) * 72 - Vector2(10, 10), Vector2(20, 20)), col)
	draw_circle(c, 22, Color(0.35, 0.3, 0.3, 0.5))
	draw_rect(Rect2(x + 260, 0, 26, 420), Color(0.15, 0.1, 0.12, 0.45))
	draw_rect(Rect2(x, 90, 400, 20), Color(0.15, 0.1, 0.12, 0.45))
	draw_line(Vector2(x + 330, 0), Vector2(x + 330, 60), Color(0.1, 0.1, 0.1, 0.6), 2)
	draw_circle(Vector2(x + 330, 66), 10, Color(1, 0.85, 0.5, 0.8))


func _layer5(x: float, k: int) -> void:
	for i in 3:
		var cx: float = x + 40 + i * 70
		draw_rect(Rect2(cx, 250, 60, 170), Color(0.35, 0.36, 0.4, 0.6))
		for d in 3:
			draw_rect(Rect2(cx + 6, 262 + d * 52, 48, 40), Color(0.45, 0.46, 0.5, 0.6))
			draw_rect(Rect2(cx + 22, 278 + d * 52, 16, 5), Color(0.8, 0.8, 0.8, 0.7))
	var pts := PackedVector2Array()
	for i in 13:
		pts.append(Vector2(x + i * 30, 40 + sin(i / 12.0 * PI) * 30))
	draw_polyline(pts, Color("2f7a3c"), 4)
	for i in 12:
		var p := pts[i]
		draw_colored_polygon(PackedVector2Array([p, p + Vector2(22, 0), p + Vector2(11, 22)]), [Color("ff4d5e"), Color("ffd84a"), Color("2f9e5a")][i % 3])


func _layer6(x: float, k: int) -> void:
	draw_rect(Rect2(x + 40, 150, 90, 270), Color(0.05, 0.08, 0.16, 0.85))
	for r in 9:
		for c in 3:
			var on := sin(t * 3 + r * 1.7 + c * 2.3 + k) > 0.3
			draw_rect(Rect2(x + 52 + c * 24, 166 + r * 28, 10, 6), Color("ff4d5e") if on and c == 0 else (Color("7ad7ff") if on else Color(0.2, 0.25, 0.35)))
	for d in 6:
		var y := fmod(t * 120 + d * 90 + k * 37, 540)
		draw_string(ThemeDB.fallback_font, Vector2(x + 200, y), "0 1 0", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.5, 0.9, 1, 0.3))
