class_name Boss
extends Node2D
## Five bosses. Each has an attack pattern, then a vulnerable window:
## stomp it or bark at it while it is dazed, overheated, tired or stuck.

var type := "plow"
var level: Node
var size: Vector2
var hp := 5
var max_hp := 5
var state := "intro"
var timer := 1.2
var dir := -1
var vel := Vector2.ZERO
var t := 0.0
var invuln := 0.0
var dead := false
var shots := 0
var beam_x := 0.0
var jaw := 0.0
var floor_y := 440.0


func setup(kind: String, lvl: Node) -> void:
	type = kind
	level = lvl
	var d: Dictionary = GameData.BOSSES[kind]
	size = d["size"]
	hp = d["hp"]
	max_hp = hp
	floor_y = lvl.floor_y
	if type == "downloader":
		position = Vector2(lvl.level_w / 2.0, 120)
	else:
		position.y = floor_y - size.y / 2.0
		# Start at the far right, away from the dog, which spawns on the left.
		position.x = lvl.level_w - 40 - size.x / 2.0
		dir = -1
	if type == "machine":
		position.x = lvl.level_w - 40 - size.x / 2.0 - 10
		timer = 1.5


func display_name() -> String:
	return GameData.BOSSES[type]["name"]


func rect() -> Rect2:
	return Rect2(global_position - size / 2.0, size)


func vulnerable() -> bool:
	return state in ["dazed", "overheat", "tired", "stuck", "recharge"] and not dead


func solid() -> bool:
	return type == "machine"


func phase2() -> bool:
	return hp <= max_hp / 2


func damage() -> void:
	if invuln > 0 or dead:
		return
	hp -= 1
	invuln = 0.6
	Game.sfx("boss_hit")
	level.burst(global_position, Color("ff4d5e"), 18)
	level.shake(0.25)
	if hp <= 0:
		dead = true
		state = "dying"
		timer = 1.8
	elif type != "machine":
		# Recover quickly after a hit so the fight keeps moving.
		timer = minf(timer, 0.5)


func _player() -> Player:
	return level.player


func _physics_process(delta: float) -> void:
	t += delta
	invuln -= delta
	timer -= delta
	if dead:
		if int(t * 10) % 2 == 0:
			level.burst(global_position + Vector2(randf_range(-size.x, size.x) / 2, randf_range(-size.y, size.y) / 2), [Color("ffd84a"), Color("ff4d5e"), Color.WHITE][randi() % 3], 6)
		if timer <= 0 and visible:
			visible = false
			level.on_boss_defeated()
		queue_redraw()
		return
	var p := _player()
	var px := p.global_position.x if p else position.x
	match type:
		"plow": _plow(delta, px)
		"machine": _machine(delta, px)
		"auditor": _auditor(delta, px)
		"nutcracker": _nutcracker(delta, px)
		"downloader": _downloader(delta, px)
	position.x = clampf(position.x, 40 + size.x / 2, level.level_w - 40 - size.x / 2)
	queue_redraw()


func _face(px: float) -> void:
	dir = 1 if px > position.x else -1


func _plow(delta: float, px: float) -> void:
	match state:
		"intro":
			if timer <= 0:
				state = "wind"
				timer = 0.9
		"wind":
			_face(px)
			position.x += sin(t * 60) * 1.5
			if timer <= 0:
				state = "charge"
				if phase2():
					level.spawn_projectile("snow", position + Vector2(0, -50), Vector2(dir * 260, -520))
		"charge":
			position.x += dir * (420.0 if not phase2() else 520.0) * delta
			if int(t * 20) % 2 == 0:
				level.burst(position + Vector2(-dir * size.x / 2, size.y / 2 - 6), Color("eef6ff"), 2)
			if position.x <= 40 + size.x / 2 + 1 or position.x >= level.level_w - 40 - size.x / 2 - 1:
				state = "dazed"
				timer = 2.4
				level.shake(0.35)
				Game.sfx("stomp")
		"dazed":
			if timer <= 0:
				state = "wind"
				timer = 0.8


func _machine(delta: float, px: float) -> void:
	match state:
		"intro":
			if timer <= 0:
				state = "fire"
				timer = 0.6
				shots = 0
		"fire":
			if timer <= 0:
				shots += 1
				timer = 0.55 if phase2() else 0.7
				var kind := "jeansp" if shots % 2 == 0 else "ham"
				var dx := px - (position.x - size.x / 2)
				var v := Vector2(clampf(dx * 0.95, -520, -80) + randf_range(-60, 60), randf_range(-640, -420))
				level.spawn_projectile(kind, position + Vector2(-size.x / 2 - 30, -size.y / 2 + 85), v)
				Game.sfx("shoot")
				if shots == 1 and phase2() and level.count_enemies() < 2:
					level.spawn_enemy("robot", Vector2(position.x - size.x / 2 - 40, floor_y - 30))
				if shots >= 6:
					state = "overheat"
					timer = 3.0
		"overheat":
			if int(t * 8) % 2 == 0:
				level.burst(position + Vector2(44, -size.y / 2 - 10), Color(0.9, 0.9, 0.9, 0.7), 1)
			if timer <= 0:
				state = "fire"
				timer = 0.8
				shots = 0


func _auditor(delta: float, px: float) -> void:
	match state:
		"intro":
			if timer <= 0:
				state = "walk"
				timer = 1.6
		"walk":
			_face(px)
			position.x += dir * (70.0 if not phase2() else 110.0) * delta
			if timer <= 0:
				state = "throw"
				timer = 0.8
				shots = 0
		"throw":
			if timer < 0.5 and shots == 0:
				shots = 1
				_face(px)
				var n := 5 if phase2() else 3
				for i in n:
					var spread := (i - (n - 1) / 2.0) * 70.0
					level.spawn_projectile("form", position + Vector2(dir * 40, -50), Vector2(dir * 230 + spread, -420 + absf(spread)))
				Game.sfx("shoot")
			if timer <= 0:
				state = "jump"
				_face(px)
				vel = Vector2(dir * 240, -840)
		"jump":
			vel.y += 2160 * delta
			position += vel * delta
			if position.y >= floor_y - size.y / 2:
				position.y = floor_y - size.y / 2
				level.shake(0.4)
				Game.sfx("stomp")
				level.spawn_projectile("wave", Vector2(position.x - 50, floor_y - 12), Vector2(-300, 0))
				level.spawn_projectile("wave", Vector2(position.x + 50, floor_y - 12), Vector2(300, 0))
				state = "tired"
				timer = 2.4
		"tired":
			if timer <= 0:
				state = "walk"
				timer = 1.2 if phase2() else 1.8


func _nutcracker(delta: float, px: float) -> void:
	jaw = move_toward(jaw, 0.0, 60 * delta)
	match state:
		"intro":
			if timer <= 0:
				state = "march"
				timer = 1.8
		"march":
			_face(px)
			position.x += dir * (80.0 if not phase2() else 120.0) * delta
			position.y = floor_y - size.y / 2 - absf(sin(t * 8)) * 4
			if timer <= 0:
				state = "chomp"
				timer = 1.0
		"chomp":
			jaw = 14.0 * absf(sin(t * 18))
			if timer > 0.3:
				position.x += dir * 300 * delta
			if timer <= 0:
				state = "walnuts"
				timer = 0.9
				shots = 0
		"walnuts":
			if shots < (4 if phase2() else 3) and timer < 0.9 - shots * 0.2:
				shots += 1
				level.spawn_projectile("walnut", position + Vector2(dir * 20, -60), Vector2(dir * randf_range(150, 330), -560))
				Game.sfx("shoot")
			if timer <= 0:
				state = "stuck"
				timer = 2.4
				jaw = 16.0
		"stuck":
			jaw = 16.0
			position.y = floor_y - size.y / 2
			if timer <= 0:
				state = "march"
				timer = 1.5


func _downloader(delta: float, px: float) -> void:
	var hover_y := 120.0
	match state:
		"intro":
			if timer <= 0:
				state = "hover"
				timer = 2.6
		"hover":
			position.x = move_toward(position.x, px, (120.0 if not phase2() else 180.0) * delta)
			position.y = hover_y + sin(t * 2) * 12
			shots += 1
			if shots % (50 if not phase2() else 34) == 0:
				level.spawn_projectile("packet", position + Vector2(randf_range(-60, 60), size.y / 2), Vector2(0, 120))
			if timer <= 0:
				state = "aim"
				timer = 0.9
				beam_x = px
		"aim":
			if timer <= 0:
				state = "beam"
				timer = 0.8
				Game.sfx("laser")
		"beam":
			if timer <= 0:
				if level.count_enemies() < 2:
					level.spawn_enemy("drone", Vector2(clampf(px + 200, 100, level.level_w - 100), 200))
				state = "descend"
				timer = 0.6
		"descend":
			position.y = move_toward(position.y, floor_y - size.y / 2, 600 * delta)
			if timer <= 0:
				state = "recharge"
				timer = 2.6
		"recharge":
			position.y = floor_y - size.y / 2
			if timer <= 0:
				state = "ascend"
				timer = 0.7
		"ascend":
			position.y = move_toward(position.y, hover_y, 500 * delta)
			if timer <= 0:
				state = "hover"
				timer = 2.4


func beam_rects() -> Array:
	if type == "downloader" and state == "beam":
		var r := [Rect2(beam_x - 22, 0, 44, floor_y)]
		if phase2():
			r.append(Rect2(level.level_w - beam_x - 22, 0, 44, floor_y))
		return r
	return []


func download_pct() -> int:
	return clampi(99 - (max_hp - hp) * 10, 0, 99)


func _draw() -> void:
	var tint := Color(2, 2, 2) if invuln > 0.45 else Color.WHITE
	if type == "downloader" and state in ["aim", "beam"]:
		var xs := [beam_x]
		if phase2():
			xs.append(level.level_w - beam_x)
		for bx in xs:
			var lx: float = bx - position.x
			if state == "aim":
				draw_line(Vector2(lx, size.y / 2), Vector2(lx, floor_y - position.y), Color(1, 0.2, 0.3, 0.5 + 0.4 * sin(t * 30)), 2)
			else:
				draw_rect(Rect2(lx - 22, size.y / 2 - 10, 44, floor_y - position.y - size.y / 2 + 10), Color(1, 0.3, 0.4, 0.75))
				draw_rect(Rect2(lx - 8, size.y / 2 - 10, 16, floor_y - position.y - size.y / 2 + 10), Color(1, 0.95, 0.95, 0.95))
	match type:
		"plow": Art.plow(self, size, dir, t, tint, state == "dazed")
		"machine": Art.machine(self, size, t, tint, state == "overheat")
		"nutcracker": Art.nutcracker(self, size, dir, t, tint, jaw, state == "stuck")
		"downloader": Art.downloader(self, size, t, tint, state == "recharge", download_pct())
		"auditor":
			Art.sprite_at(self, "item_teddy", Vector2(0, size.y / 2 + 4), size.y + 10, dir > 0, tint)
			var fy := -size.y / 2 + 36
			for sx in [-16, 16]:
				draw_circle(Vector2(sx, fy), 13, Color(1, 1, 1, 0.3))
				draw_arc(Vector2(sx, fy), 13, 0, TAU, 20, Color("222"), 3)
			draw_line(Vector2(-3, fy), Vector2(3, fy), Color("222"), 3)
			draw_rect(Rect2(-36, -size.y / 2 + 4, 72, 10), Color(0.2, 0.7, 0.35))
			draw_rect(Rect2(-26, 18, 52, 34), Color("f4f0e6"))
			for i in 4:
				draw_line(Vector2(-20, 26 + i * 6), Vector2(20, 26 + i * 6), Color("8899aa"), 1.5)
			draw_string(ThemeDB.fallback_font, Vector2(-20, 24), "1040", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("c4202b"))
	if vulnerable():
		for i in 3:
			var a := t * 3.0 + i * TAU / 3.0
			Art.star(self, Vector2(cos(a) * 30, -size.y / 2 - 14 + sin(a) * 6), 6, Color("ffe36b"))
		if type == "auditor":
			draw_string(ThemeDB.fallback_font, Vector2(30, -size.y / 2 - 6 - fmod(t * 20, 20)), "z z z", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
