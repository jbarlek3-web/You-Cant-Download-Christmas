class_name Art
## Procedural drawing for things the sprite sheet doesn't cover.

static func star(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2 + i * PI / 5
		var rr := r if i % 2 == 0 else r * 0.45
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	ci.draw_colored_polygon(pts, col)


static func heart(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	ci.draw_circle(c + Vector2(-s * 0.25, -s * 0.1), s * 0.3, col)
	ci.draw_circle(c + Vector2(s * 0.25, -s * 0.1), s * 0.3, col)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.54, 0), c + Vector2(s * 0.54, 0), c + Vector2(0, s * 0.55)]), col)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.52, -0.15 * s), c + Vector2(s * 0.52, -0.15 * s), c + Vector2(s * 0.54, 0), c + Vector2(-s * 0.54, 0)]), col)


static func bubble(ci: CanvasItem, c: Vector2, text: String) -> void:
	var font := ThemeDB.fallback_font
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 14
	ci.draw_rect(Rect2(c - Vector2(w / 2, 12), Vector2(w, 22)), Color(1, 1, 1, 0.95))
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-5, 10), c + Vector2(5, 10), c + Vector2(0, 17)]), Color(1, 1, 1, 0.95))
	ci.draw_string(font, c + Vector2(-w / 2 + 7, 4), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("7a1020"))


static func snowball(ci: CanvasItem, s: Vector2, rot: float, tint: Color) -> void:
	var r := s.x / 2
	ci.draw_circle(Vector2(0, 2), r, Color("9fb8d6") * tint)
	ci.draw_circle(Vector2(-2, 0), r - 1, Color("f4fbff") * tint)
	for i in 3:
		var a := rot + i * TAU / 3
		ci.draw_circle(Vector2(cos(a), sin(a)) * r * 0.55, 3, Color("d5e6f7"))
	# angry face
	ci.draw_line(Vector2(-9, -7), Vector2(-3, -4), Color("334"), 2.5)
	ci.draw_line(Vector2(9, -7), Vector2(3, -4), Color("334"), 2.5)
	ci.draw_circle(Vector2(-5, -1), 2.2, Color("223"))
	ci.draw_circle(Vector2(5, -1), 2.2, Color("223"))
	ci.draw_arc(Vector2(0, 9), 5, PI + 0.4, TAU - 0.4, 8, Color("334"), 2)


static func jeans(ci: CanvasItem, s: Vector2, grounded: bool, tint: Color) -> void:
	var sq := 1.0 if grounded else 1.12
	var h := s.y * sq
	var top := s.y / 2 - h
	var blue := Color("3b6fb6") * tint
	var dark := Color("244a80") * tint
	ci.draw_rect(Rect2(Vector2(-15, top), Vector2(30, 9)), dark)
	ci.draw_rect(Rect2(Vector2(-14, top + 8), Vector2(28, 8)), blue)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-14, top + 14), Vector2(-1, top + 14), Vector2(-3, s.y / 2), Vector2(-15, s.y / 2)]), blue)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(1, top + 14), Vector2(14, top + 14), Vector2(15, s.y / 2), Vector2(3, s.y / 2)]), blue)
	ci.draw_rect(Rect2(Vector2(-3, top + 1), Vector2(6, 6)), Color("c9a24b"))
	ci.draw_line(Vector2(-8, top + 10), Vector2(-8, s.y / 2 - 2), Color("f0c060", 0.6), 1)
	ci.draw_line(Vector2(8, top + 10), Vector2(8, s.y / 2 - 2), Color("f0c060", 0.6), 1)
	ci.draw_circle(Vector2(-5, top + 20), 2.4, Color.WHITE)
	ci.draw_circle(Vector2(5, top + 20), 2.4, Color.WHITE)
	ci.draw_circle(Vector2(-5, top + 20), 1.2, Color.BLACK)
	ci.draw_circle(Vector2(5, top + 20), 1.2, Color.BLACK)


static func ham(ci: CanvasItem, s: Vector2, tint: Color) -> void:
	ci.draw_rect(Rect2(Vector2(10, -3), Vector2(12, 6)), Color("f3ead7"))
	ci.draw_circle(Vector2(22, -4), 4, Color("f3ead7"))
	ci.draw_circle(Vector2(22, 4), 4, Color("f3ead7"))
	ci.draw_set_transform(Vector2(-3, 0), 0, Vector2(1.0, 0.72))
	ci.draw_circle(Vector2.ZERO, 16, Color("a0502f") * tint)
	ci.draw_circle(Vector2(-2, -2), 13, Color("d97a5a") * tint)
	ci.draw_set_transform(Vector2.ZERO)
	for i in 4:
		ci.draw_line(Vector2(-14 + i * 7, -9), Vector2(-8 + i * 7, 9), Color("f2b38f", 0.7), 1.5)
	ci.draw_circle(Vector2(-8, -2), 2.2, Color.WHITE)
	ci.draw_circle(Vector2(0, -2), 2.2, Color.WHITE)
	ci.draw_circle(Vector2(-8, -2), 1.1, Color.BLACK)
	ci.draw_circle(Vector2(0, -2), 1.1, Color.BLACK)


static func drone(ci: CanvasItem, s: Vector2, t: float, tint: Color) -> void:
	var pw := 18.0 * absf(sin(t * 30.0)) + 4
	ci.draw_line(Vector2(0, -13), Vector2(0, -8), Color("555"), 2)
	ci.draw_line(Vector2(-pw, -14), Vector2(pw, -14), Color("bbb"), 2)
	ci.draw_rect(Rect2(Vector2(-20, -8), Vector2(40, 20)), Color("e9e4da") * tint)
	ci.draw_rect(Rect2(Vector2(-16, -5), Vector2(32, 12)), Color("1b2238"))
	# download arrow
	var c := Color("ff4d5e")
	ci.draw_line(Vector2(0, -3), Vector2(0, 4), c, 2.5)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-5, 2), Vector2(5, 2), Vector2(0, 7)]), c)
	var prog := fmod(t * 0.3, 1.0)
	ci.draw_rect(Rect2(Vector2(-18, 13), Vector2(36, 3)), Color("333"))
	ci.draw_rect(Rect2(Vector2(-18, 13), Vector2(36 * prog, 3)), Color("7ad7ff"))


static func cannon(ci: CanvasItem, s: Vector2, dir: int, tint: Color, zone: int) -> void:
	ci.draw_rect(Rect2(Vector2(-18, 4), Vector2(36, 16)), Color("6b4a2e") * tint)
	ci.draw_circle(Vector2(-10, 18), 6, Color("2d2d2d"))
	ci.draw_circle(Vector2(10, 18), 6, Color("2d2d2d"))
	var base := Color("2f8f4e") if zone != 4 else Color("3a5f9e")
	var pts := PackedVector2Array([Vector2(-12, 6), Vector2(-14, -10), Vector2(dir * 24, -22), Vector2(dir * 26, -8)])
	ci.draw_colored_polygon(pts, base * tint)
	for i in 3:
		var a := Vector2(-8 + dir * (6 + i * 8), -6 - i * 4)
		ci.draw_line(a, a + Vector2(-dir * 2, 10), Color("e8333d"), 3)
	ci.draw_circle(Vector2(dir * 25, -15), 7, Color("1a1a1a"))
	ci.draw_circle(Vector2(0, -2), 3, Color("ffd84a"))


static func icicle(ci: CanvasItem, s: Vector2, shake: float) -> void:
	var o := Vector2(shake, 0)
	ci.draw_colored_polygon(PackedVector2Array([o + Vector2(-8, -15), o + Vector2(8, -15), o + Vector2(0, 15)]), Color("bfe7ff"))
	ci.draw_line(o + Vector2(-3, -13), o + Vector2(0, 8), Color(1, 1, 1, 0.8), 2)


static func present(ci: CanvasItem, c: Vector2, kind: int, bob: float) -> void:
	var tex := Game.tex(["item_gift_red", "item_gift_green", "item_gift_blue"][kind % 3])
	var h := 26.0
	var w := h * tex.get_width() / tex.get_height()
	ci.draw_texture_rect(tex, Rect2(c + Vector2(-w / 2, -h / 2 + bob), Vector2(w, h)), false)


static func sprite_at(ci: CanvasItem, name: String, foot: Vector2, height: float, flip := false, mod := Color.WHITE) -> void:
	var tex := Game.tex(name)
	var w := height * tex.get_width() / tex.get_height()
	var r := Rect2(foot + Vector2(-w / 2, -height), Vector2(w, height))
	if flip:
		r = Rect2(r.position + Vector2(w, 0), Vector2(-w, height))
	ci.draw_texture_rect(tex, r, false, mod)


# ---------------- Bosses ----------------
static func plow(ci: CanvasItem, s: Vector2, dir: int, t: float, tint: Color, dazed: bool) -> void:
	var hw := s.x / 2
	var hh := s.y / 2
	ci.draw_rect(Rect2(Vector2(-hw + 20, -hh + 10), Vector2(s.x - 40, s.y - 34)), Color("d6352f") * tint)
	ci.draw_rect(Rect2(Vector2(-hw + 26, -hh - 6), Vector2(56, 34)), Color("e9e4da") * tint)
	ci.draw_rect(Rect2(Vector2(-hw + 32, -hh), Vector2(44, 20)), Color("1b2238"))
	var eye := Color("ffd84a") if not dazed else Color("7ad7ff")
	if dazed:
		ci.draw_string(ThemeDB.fallback_font, Vector2(-hw + 36, -hh + 16), "x  x", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, eye)
	else:
		ci.draw_circle(Vector2(-hw + 44, -hh + 10), 5, eye)
		ci.draw_circle(Vector2(-hw + 64, -hh + 10), 5, eye)
	# blade
	var bx := hw - 8 if dir > 0 else -hw + 8
	ci.draw_colored_polygon(PackedVector2Array([Vector2(bx - dir * 18, -hh + 14), Vector2(bx + dir * 4, -hh + 4), Vector2(bx + dir * 10, hh - 4), Vector2(bx - dir * 18, hh - 4)]), Color("9aa7b4") * tint)
	for i in 4:
		ci.draw_line(Vector2(bx - dir * 14, -hh + 20 + i * 14), Vector2(bx + dir * 4, -hh + 20 + i * 14), Color("c9d4de"), 3)
	# treads
	ci.draw_rect(Rect2(Vector2(-hw + 14, hh - 26), Vector2(s.x - 28, 24)), Color("2b2b2b"))
	for i in 6:
		ci.draw_circle(Vector2(-hw + 26 + i * 20, hh - 14), 8, Color("555"))
	# peppermint
	peppermint(ci, Vector2(0, -2), 14, t)


static func peppermint(ci: CanvasItem, c: Vector2, r: float, t: float) -> void:
	ci.draw_circle(c, r, Color.WHITE)
	for i in 6:
		var a := t + i * TAU / 6
		ci.draw_colored_polygon(PackedVector2Array([c, c + Vector2(cos(a), sin(a)) * r, c + Vector2(cos(a + 0.5), sin(a + 0.5)) * r]), Color("e3262f"))
	ci.draw_arc(c, r, 0, TAU, 20, Color("8a1018"), 1.5)


static func machine(ci: CanvasItem, s: Vector2, t: float, tint: Color, open: bool) -> void:
	var hw := s.x / 2
	var hh := s.y / 2
	ci.draw_rect(Rect2(Vector2(-hw, -hh + 30), Vector2(s.x, s.y - 30)), Color("7b2430") * tint)
	ci.draw_rect(Rect2(Vector2(-hw + 8, -hh + 38), Vector2(s.x - 16, s.y - 46)), Color("a8323e") * tint)
	for i in 6:
		ci.draw_rect(Rect2(Vector2(-hw + i * 30, -hh + 30), Vector2(15, 8)), Color("f4f0e6"))
	# chute
	ci.draw_rect(Rect2(Vector2(-hw - 30, -hh + 70), Vector2(40, 30)), Color("53606e") * tint)
	ci.draw_rect(Rect2(Vector2(-hw - 34, -hh + 66), Vector2(8, 38)), Color("2d343c"))
	# gauges and gears
	for i in 2:
		var gc := Vector2(-40 + i * 80, 10)
		ci.draw_circle(gc, 26, Color("e0b44a"))
		for k in 8:
			var a := t * (1.5 if i == 0 else -1.5) + k * TAU / 8
			ci.draw_rect(Rect2(gc + Vector2(cos(a), sin(a)) * 26 - Vector2(5, 5), Vector2(10, 10)), Color("e0b44a"))
		ci.draw_circle(gc, 9, Color("6b4a2e"))
	ci.draw_rect(Rect2(Vector2(-hw + 20, hh - 60), Vector2(s.x - 40, 26)), Color("1b2238"))
	var msg := "JAMMED!" if not open else "OVERHEAT"
	ci.draw_string(ThemeDB.fallback_font, Vector2(-hw + 30, hh - 41), msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("ffd84a") if int(t * 4) % 2 == 0 else Color("ff4d5e"))
	# top hatch
	if open:
		ci.draw_rect(Rect2(Vector2(-40, -hh + 14), Vector2(80, 18)), Color("2d343c"))
		ci.draw_circle(Vector2(0, -hh + 22), 16 + sin(t * 10) * 3, Color(1, 0.6, 0.2, 0.9))
		ci.draw_circle(Vector2(0, -hh + 22), 8, Color("fff3b0"))
	else:
		ci.draw_rect(Rect2(Vector2(-44, -hh + 18), Vector2(88, 14)), Color("53606e"))
	ci.draw_rect(Rect2(Vector2(36, -hh - 10), Vector2(16, 42)), Color("53606e"))


static func nutcracker(ci: CanvasItem, s: Vector2, dir: int, t: float, tint: Color, jaw: float, stuck: bool) -> void:
	var hh := s.y / 2
	# boots and legs
	ci.draw_rect(Rect2(Vector2(-26, hh - 18), Vector2(22, 18)), Color("111"))
	ci.draw_rect(Rect2(Vector2(4, hh - 18), Vector2(22, 18)), Color("111"))
	ci.draw_rect(Rect2(Vector2(-22, hh - 62), Vector2(16, 46)), Color("f2f2f2") * tint)
	ci.draw_rect(Rect2(Vector2(6, hh - 62), Vector2(16, 46)), Color("f2f2f2") * tint)
	# coat
	ci.draw_rect(Rect2(Vector2(-30, hh - 116), Vector2(60, 58)), Color("c4202b") * tint)
	ci.draw_rect(Rect2(Vector2(-30, hh - 70), Vector2(60, 8)), Color("111"))
	ci.draw_rect(Rect2(Vector2(-5, hh - 72), Vector2(10, 12)), Color("e0b44a"))
	for i in 3:
		ci.draw_circle(Vector2(0, hh - 108 + i * 13), 3, Color("e0b44a"))
	ci.draw_rect(Rect2(Vector2(-38, hh - 116), Vector2(10, 14)), Color("e0b44a"))
	ci.draw_rect(Rect2(Vector2(28, hh - 116), Vector2(10, 14)), Color("e0b44a"))
	# head
	var hy := hh - 150.0
	ci.draw_rect(Rect2(Vector2(-22, hy), Vector2(44, 36)), Color("f2c9a0") * tint)
	ci.draw_rect(Rect2(Vector2(-22, hy + 22 + jaw), Vector2(44, 12)), Color("f2c9a0").darkened(0.15) * tint)
	ci.draw_rect(Rect2(Vector2(-22, hy + 20), Vector2(44, jaw + 2)), Color("3a0d0d"))
	for i in 5:
		ci.draw_rect(Rect2(Vector2(-18 + i * 8, hy + 20), Vector2(6, 4)), Color.WHITE)
	ci.draw_rect(Rect2(Vector2(-24, hy + 14 + jaw), Vector2(48, 8)), Color("f4f4f4"))
	var eye := Color("111") if not stuck else Color("7ad7ff")
	ci.draw_circle(Vector2(-9 + dir * 2, hy + 9), 3, eye)
	ci.draw_circle(Vector2(9 + dir * 2, hy + 9), 3, eye)
	ci.draw_line(Vector2(-14, hy + 3), Vector2(-4, hy + 5), Color("111"), 2)
	ci.draw_line(Vector2(14, hy + 3), Vector2(4, hy + 5), Color("111"), 2)
	# hat
	ci.draw_rect(Rect2(Vector2(-24, hy - 26), Vector2(48, 28)), Color("111"))
	ci.draw_rect(Rect2(Vector2(-24, hy - 6), Vector2(48, 6)), Color("e0b44a"))
	star(ci, Vector2(0, hy - 14), 7, Color("e0b44a"))


static func downloader(ci: CanvasItem, s: Vector2, t: float, tint: Color, charging: bool, pct: int) -> void:
	var hw := s.x / 2
	var hh := s.y / 2
	for i in 2:
		var px := -hw + 20 + i * (s.x - 40)
		var pw := 30.0 * absf(sin(t * 25 + i))
		ci.draw_line(Vector2(px - pw, -hh - 8), Vector2(px + pw, -hh - 8), Color("ccc"), 3)
		ci.draw_line(Vector2(px, -hh - 8), Vector2(px, -hh + 6), Color("666"), 3)
	ci.draw_rect(Rect2(Vector2(-hw, -hh + 4), Vector2(s.x, s.y - 20)), Color("ece6da") * tint)
	ci.draw_rect(Rect2(Vector2(-hw + 12, -hh + 14), Vector2(s.x - 24, 56)), Color("101626"))
	var eye := Color("ffd84a") if not charging else Color("7ad7ff")
	ci.draw_arc(Vector2(-34, -hh + 42), 13, 0, TAU, 18, eye, 5)
	ci.draw_arc(Vector2(34, -hh + 42), 13, 0, TAU, 18, eye, 5)
	if not charging:
		ci.draw_line(Vector2(-50, -hh + 22), Vector2(-22, -hh + 30), eye, 4)
		ci.draw_line(Vector2(50, -hh + 22), Vector2(22, -hh + 30), eye, 4)
	ci.draw_rect(Rect2(Vector2(-hw + 12, hh - 26), Vector2(s.x - 24, 12)), Color("333"))
	ci.draw_rect(Rect2(Vector2(-hw + 12, hh - 26), Vector2((s.x - 24) * pct / 100.0, 12)), Color("ff4d5e"))
	peppermint(ci, Vector2(0, hh - 46), 10, t)
	# claws
	ci.draw_line(Vector2(-hw, 0), Vector2(-hw - 24, 22), Color("c4202b"), 7)
	ci.draw_line(Vector2(hw, 0), Vector2(hw + 24, 22), Color("c4202b"), 7)
