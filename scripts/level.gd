class_name Level
extends Node2D
## One playable level, built from GameData segments.

signal completed(stats: Dictionary)
signal failed

const T := GameData.TILE
const SOLID := "=#~><"

var idx := 0
var def: Dictionary
var zone := 0
var theme := "snowday"
var grid: Array[String] = []
var cols := 0
var level_w := 0.0
var level_h := 0.0
var floor_y := 440.0

var player: Player
var boss: Boss
var camera: Camera2D
var spawn := Vector2.ZERO
var presents: Array = []
var powerups: Array = []
var elves: Array = []
var checkpoints: Array = []
var spikes: Array[Rect2] = []
var movers: Array = []
var projectiles: Array = []
var particles: Array = []
var floats: Array = []
var goal := Rect2()
var goal_active := true
var enemies_node: Node2D
var items_node: Node2D
var fx_node: Node2D
var hud: Node2D
var bg: Node2D

var got_presents := 0
var got_elves := 0
var time := 0.0
var done := false
var _shake := 0.0
var _rng := RandomNumberGenerator.new()
var _banner := ""
var _banner_t := 0.0
var _respawn_t := -1.0
## The dogs' elf crew: rescued elves follow along the dog's path.
const MAX_CREW := 4
const CREW_GAP := 16
var trail: Array = []
var crew: Array = []


func setup(level_idx: int) -> void:
	idx = level_idx
	def = GameData.LEVELS[idx]
	zone = def["zone"]
	theme = GameData.ZONES[zone]["theme"]
	_rng.seed = idx * 977 + 13
	process_physics_priority = 10
	_build()


# ---------------- Building ----------------
func _build() -> void:
	var rows: Array[String] = []
	rows.resize(GameData.ROWS)
	rows.fill("")
	for seg_name in def["segs"]:
		var seg: Array = GameData.SEGMENTS[seg_name]
		var w: int = seg[0].length()
		var pad: int = GameData.ROWS - seg.size()
		for r in GameData.ROWS:
			var line: String = ".".repeat(w) if r < pad else seg[r - pad]
			assert(line.length() == w, "Segment %s row %d has the wrong width" % [seg_name, r])
			rows[r] += line
	cols = rows[0].length()
	level_w = cols * T
	level_h = GameData.ROWS * T

	bg = Node2D.new()
	bg.set_script(load("res://scripts/background.gd"))
	var bgl := CanvasLayer.new()
	bgl.layer = -10
	add_child(bgl)
	bgl.add_child(bg)
	bg.setup(self)

	var tiles := Node2D.new()
	tiles.name = "Tiles"
	add_child(tiles)
	items_node = Node2D.new()
	add_child(items_node)
	items_node.draw.connect(_draw_items)
	enemies_node = Node2D.new()
	add_child(enemies_node)

	var bonus: Array = def.get("bonus", [])
	var bonus_i := 0
	var ground_pool: Array = GameData.ZONES[zone]["ground"]
	var air_pool: Array = GameData.ZONES[zone]["air"]
	var pending_enemies: Array = []
	for r in GameData.ROWS:
		var out := ""
		for c in cols:
			var ch := rows[r][c]
			var center := Vector2(c * T + T / 2.0, r * T + T / 2.0)
			var bottom := Vector2(c * T + T / 2.0, (r + 1) * T)
			match ch:
				"=", "#", "~", ">", "<", "p":
					out += ch
					continue
				"^":
					spikes.append(Rect2(c * T + 4, r * T + 18, T - 8, T - 18))
					out += "^"
					continue
				"1": spawn = bottom
				"o": presents.append({"pos": center, "kind": (c + r) % 3, "taken": false})
				"?":
					var b: String = bonus[bonus_i] if bonus_i < bonus.size() else "o"
					bonus_i += 1
					if b == "o":
						presents.append({"pos": center, "kind": c % 3, "taken": false})
					else:
						powerups.append({"pos": center, "type": b, "taken": false})
				"E": elves.append({"pos": bottom, "rescued": false, "t": 0.0, "line": ""})
				"K": checkpoints.append({"pos": bottom, "active": false})
				"H": goal = Rect2(bottom + Vector2(-50, -90), Vector2(100, 90))
				"X": pass
				"P": movers.append({"col": c, "row": r})
				"e": pending_enemies.append([ground_pool[_rng.randi() % ground_pool.size()], bottom])
				"a": pending_enemies.append([air_pool[_rng.randi() % air_pool.size()], center])
				"c": pending_enemies.append(["cannon", bottom])
				"i": pending_enemies.append(["icicle", Vector2(center.x, r * T + 15)])
			out += "."
		grid.append(out)

	_build_colliders(tiles)
	_build_movers()
	tiles.set_script(load("res://scripts/tiles_view.gd"))
	tiles.setup(self)

	# Invisible side walls
	for x in [-20.0, level_w + 20.0]:
		var wall := StaticBody2D.new()
		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = Vector2(40, level_h * 3)
		cs.shape = sh
		wall.position = Vector2(x, level_h / 2)
		wall.add_child(cs)
		add_child(wall)

	for e in pending_enemies:
		spawn_enemy(e[0], e[1] if e[0] in ["plane", "drone", "icicle"] else e[1] - Vector2(0, Enemy.KINDS[e[0]]["size"].y / 2.0))

	player = Player.new()
	add_child(player)
	player.setup(Game.char_id)
	player.global_position = spawn - Vector2(0, player.size.y / 2.0)
	player.barked.connect(_on_bark)
	_reset_trail()
	for i in mini(Game.elves, MAX_CREW - 1):
		crew.append({"t": randf() * 3.0, "line": "", "line_t": 0.0})

	if def.has("boss"):
		goal_active = false
		boss = Boss.new()
		add_child(boss)
		boss.setup(def["boss"], self)

	fx_node = Node2D.new()
	fx_node.z_index = 5
	add_child(fx_node)
	fx_node.draw.connect(_draw_fx)

	camera = Camera2D.new()
	camera.limit_left = 0
	camera.limit_right = int(level_w)
	if def.has("boss"):
		# One-screen arena: on wide phones, centre it and show scenery past the walls.
		var extra := 400
		camera.limit_left = -extra
		camera.limit_right = int(level_w) + extra
		tiles.set_meta("extend", extra)
	camera.limit_top = 0
	camera.limit_bottom = int(level_h)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8.0
	camera.zoom = Vector2(1.0, 1.0) if def.has("boss") else Vector2(1.15, 1.15)
	add_child(camera)
	camera.global_position = player.global_position
	camera.make_current()
	camera.reset_smoothing()

	var hl := CanvasLayer.new()
	hl.layer = 5
	add_child(hl)
	hud = Node2D.new()
	hl.add_child(hud)
	hud.draw.connect(_draw_hud)
	banner(def["name"])


func _build_colliders(parent: Node) -> void:
	for r in GameData.ROWS:
		var c := 0
		while c < cols:
			var ch := grid[r][c]
			if ch in SOLID or ch == "p":
				var kind := _surface(ch)
				var start := c
				while c < cols and _surface(grid[r][c]) == kind and (grid[r][c] in SOLID or grid[r][c] == "p"):
					c += 1
				_add_box(parent, Rect2(start * T, r * T, (c - start) * T, T if kind != "oneway" else 12), kind)
			else:
				c += 1


func _surface(ch: String) -> String:
	match ch:
		"~": return "ice"
		">": return "right"
		"<": return "left"
		"p": return "oneway"
		"=", "#": return "solid"
	return ""


func _add_box(parent: Node, r: Rect2, kind: String) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.position = r.get_center()
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = r.size
	cs.shape = sh
	if kind == "oneway":
		cs.one_way_collision = true
	body.add_child(cs)
	if kind == "ice":
		body.set_meta("surface", "ice")
	elif kind == "right":
		body.constant_linear_velocity = Vector2(95, 0)
	elif kind == "left":
		body.constant_linear_velocity = Vector2(-95, 0)
	parent.add_child(body)


func _build_movers() -> void:
	for m in movers:
		var c: int = m["col"]
		var r: int = m["row"]
		var ground_row := r + 1
		var lo := c
		while lo > 0 and not (grid[ground_row][lo - 1] in SOLID):
			lo -= 1
		var hi := c
		while hi < cols - 1 and not (grid[ground_row][hi + 1] in SOLID):
			hi += 1
		var body := AnimatableBody2D.new()
		body.sync_to_physics = true
		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = Vector2(T * 2, 14)
		cs.shape = sh
		cs.one_way_collision = true
		body.add_child(cs)
		body.position = Vector2(c * T + T, (r + 1) * T + 7)
		add_child(body)
		m["body"] = body
		m["min"] = lo * T + T
		m["max"] = (hi + 1) * T - T
		m["dir"] = 1


# ---------------- Queries / spawning ----------------
func is_solid_at(p: Vector2) -> bool:
	var c := int(floor(p.x / T))
	var r := int(floor(p.y / T))
	if c < 0 or c >= cols:
		return true
	if r < 0 or r >= GameData.ROWS:
		return false
	var ch := grid[r][c]
	if ch in SOLID or ch == "p":
		return true
	for m in movers:
		var b: AnimatableBody2D = m["body"]
		if Rect2(b.position - Vector2(T, 7), Vector2(T * 2, 14)).has_point(p):
			return true
	return false


func spawn_enemy(kind: String, pos: Vector2) -> Enemy:
	var e := Enemy.new()
	e.position = pos
	enemies_node.add_child(e)
	e.setup(kind, self, zone)
	return e


func count_enemies() -> int:
	var n := 0
	for e in enemies_node.get_children():
		if not e.dead:
			n += 1
	return n


func spawn_projectile(kind: String, pos: Vector2, vel: Vector2) -> void:
	var g: float = {"form": 900.0, "ham": 1260.0, "jeansp": 1260.0, "laser": 0.0, "packet": 500.0,
		"snow": 1260.0, "wave": 0.0, "walnut": 1260.0}[kind]
	var r: float = {"form": 9.0, "ham": 13.0, "jeansp": 12.0, "laser": 6.0, "packet": 9.0,
		"snow": 12.0, "wave": 12.0, "walnut": 9.0}[kind]
	projectiles.append({"kind": kind, "pos": pos, "vel": vel, "g": g, "r": r, "life": 5.0,
		"bounces": 2 if kind == "walnut" else (1 if kind == "ham" else 0), "rot": 0.0})


func burst(pos: Vector2, col: Color, n: int) -> void:
	for i in n:
		var a := randf() * TAU
		var s := randf_range(60, 220)
		particles.append({"pos": pos, "vel": Vector2(cos(a), sin(a)) * s, "life": randf_range(0.4, 0.8), "col": col, "size": randf_range(2, 5)})


func float_text(pos: Vector2, text: String, col := Color.WHITE) -> void:
	floats.append({"pos": pos, "text": text, "life": 1.4, "col": col})


func banner(text: String) -> void:
	_banner = text
	_banner_t = 2.2


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


# ---------------- Update ----------------
func _physics_process(delta: float) -> void:
	if not done:
		time += delta
	_banner_t -= delta
	# Moving platforms
	for m in movers:
		var b: AnimatableBody2D = m["body"]
		b.position.x += m["dir"] * 80.0 * delta
		if b.position.x >= m["max"]:
			m["dir"] = -1
		elif b.position.x <= m["min"]:
			m["dir"] = 1

	_update_projectiles(delta)
	_update_particles(delta)
	if player.alive:
		var f := player.feet()
		if trail.is_empty() or f.distance_to(trail[-1]["pos"]) > 1.5:
			trail.append({"pos": f, "facing": player.facing, "ground": player.is_on_floor()})
			if trail.size() > (MAX_CREW + 1) * CREW_GAP:
				trail.pop_front()
	for c in crew:
		c["t"] += delta
		c["line_t"] -= delta
		if c["line_t"] < -6.0 and randf() < 0.002:
			c["line"] = GameData.ELF_LINES[_rng.randi() % GameData.ELF_LINES.size()]
			c["line_t"] = 1.6
	if player.alive and not done:
		_interact(delta)
	if _respawn_t > 0:
		_respawn_t -= delta
		if _respawn_t <= 0:
			_respawn()

	# Camera
	if def.has("boss"):
		camera.global_position = Vector2(level_w / 2.0, player.global_position.y - 40)
	else:
		camera.global_position = player.global_position + Vector2(0, -40)
	if _shake > 0:
		_shake -= delta
		camera.offset = Vector2(randf_range(-6, 6), randf_range(-6, 6)) * (_shake * 3.0)
	else:
		camera.offset = Vector2.ZERO

	items_node.queue_redraw()
	fx_node.queue_redraw()
	hud.queue_redraw()
	bg.queue_redraw()


func _interact(delta: float) -> void:
	var pr := player.rect()
	var pc := pr.get_center()
	if player.global_position.y > level_h + 80:
		player.die(self)
		return
	for s in spikes:
		if pr.intersects(s):
			player.hurt(self)
	for p in presents:
		if not p["taken"] and pc.distance_to(p["pos"]) < 32:
			p["taken"] = true
			got_presents += 1
			Game.sfx("present")
			burst(p["pos"], Color("ffe9a8"), 8)
			if (Game.presents + got_presents) % 50 == 0:
				Game.lives += 1
				Game.sfx("oneup")
				float_text(p["pos"] + Vector2(0, -20), "1-UP!", Color("7cf5c4"))
	for p in powerups:
		if not p["taken"] and pc.distance_to(p["pos"]) < 34:
			p["taken"] = true
			Game.sfx("power")
			burst(p["pos"], Color("ffd84a"), 24)
			match p["type"]:
				"G":
					player.invincible = 6.0
					float_text(p["pos"], "GOLDEN BELL!", Color("ffd84a"))
				"J":
					player.can_double = true
					float_text(p["pos"], "DOUBLE JUMP!", Color("ff9aa8"))
				"F":
					player.speed_boost = 6.0
					float_text(p["pos"], "SHOOTING STAR!", Color("fff3b0"))
				"h":
					player.hp = mini(player.hp + 1, player.data["max_hp"])
					float_text(p["pos"], "+1 HEART", Color("ff6b81"))
	for e in elves:
		e["t"] += delta
		if not e["rescued"] and pr.grow(6).has_point(e["pos"] - Vector2(0, 20)):
			e["rescued"] = true
			e["t"] = 0.0
			e["line"] = GameData.ELF_LINES[_rng.randi() % GameData.ELF_LINES.size()]
			got_elves += 1
			e["joined"] = false
			Game.sfx("elf")
			burst(e["pos"] - Vector2(0, 30), Color("7cf5c4"), 16)
	for e in elves:
		if e["rescued"] and not e.get("joined", true) and e["t"] > 1.2:
			e["joined"] = true
			if crew.size() < MAX_CREW:
				crew.push_front({"t": 0.0, "line": "", "line_t": 0.0})
			else:
				crew[0]["line"] = "Room for one more!"
				crew[0]["line_t"] = 1.5
	for k in checkpoints:
		if not k["active"] and pc.distance_to(k["pos"] - Vector2(0, 30)) < 40:
			for k2 in checkpoints:
				k2["active"] = false
			k["active"] = true
			spawn = k["pos"]
			Game.sfx("checkpoint")
			float_text(k["pos"] - Vector2(0, 80), "CHECKPOINT!", Color("7cf5c4"))

	# Enemies: stomp or get hurt
	for e: Enemy in enemies_node.get_children():
		if e.dead:
			continue
		var er := e.rect()
		if not pr.intersects(er):
			continue
		var stomping := player.velocity.y > 60 and pr.end.y - er.position.y < 22 and e.stompable()
		if stomping:
			if e.kind == "cannon":
				e.hit(1, true)
			else:
				e.kill()
			Game.sfx("stomp")
			player.velocity.y = -780.0 if Input.is_action_pressed("jump") else -560.0
			player.has_double = player.can_double
		elif e.harmful():
			if player.invincible > 0 and e.kind != "icicle":
				e.kill()
			else:
				player.hurt(self)

	# Boss
	if boss and not boss.dead:
		var br := boss.rect()
		if boss.solid() and pr.intersects(br):
			if pr.end.y - br.position.y < 26 and player.velocity.y >= 0:
				player.global_position.y = br.position.y - player.size.y / 2.0
				if boss.vulnerable():
					boss.damage()
				player.velocity.y = -640.0
			else:
				player.global_position.x = br.position.x - player.size.x / 2.0 - 1
				player.velocity.x = minf(player.velocity.x, 0)
		elif pr.intersects(br):
			if boss.vulnerable() and player.velocity.y > 0 and pr.end.y - br.position.y < 30:
				boss.damage()
				player.velocity.y = -760.0
			elif not boss.vulnerable():
				player.hurt(self)
		for b in boss.beam_rects():
			if pr.intersects(b):
				player.hurt(self)

	# Goal
	if goal_active and pr.intersects(goal):
		_complete()


func _on_bark(origin: Vector2, facing: int, reach: float) -> void:
	for e: Enemy in enemies_node.get_children():
		if e.dead or not e.barkable():
			continue
		var d := e.global_position - origin
		if (signf(d.x) == facing or absf(d.x) < 20) and d.length() < reach:
			e.hit(1, false)
			burst(e.global_position, Color("fff3c0"), 6)
	for p in projectiles:
		var d: Vector2 = p["pos"] - origin
		if (signf(d.x) == facing or absf(d.x) < 20) and d.length() < reach + 10:
			p["life"] = 0.0
			burst(p["pos"], Color.WHITE, 5)
	if boss and boss.vulnerable():
		var bd := boss.global_position - origin
		if absf(bd.x) < reach + boss.size.x / 2.0 and absf(bd.y) < boss.size.y / 2.0 + 60 and (signf(bd.x) == facing or absf(bd.x) < boss.size.x / 2.0):
			boss.damage()


func _update_projectiles(delta: float) -> void:
	var pr := player.rect() if player.alive else Rect2()
	for p in projectiles:
		p["vel"].y += p["g"] * delta
		p["pos"] += p["vel"] * delta
		p["rot"] += delta * 8.0
		p["life"] -= delta
		if p["kind"] == "wave":
			p["life"] = minf(p["life"], 2.0)
		if is_solid_at(p["pos"]) and p["kind"] != "wave":
			if p["bounces"] > 0 and p["vel"].y > 0:
				p["bounces"] -= 1
				p["pos"].y -= 4
				p["vel"].y = -absf(p["vel"].y) * 0.55
			else:
				p["life"] = 0.0
				burst(p["pos"], Color("eeeeee"), 4)
		if p["pos"].x < -50 or p["pos"].x > level_w + 50 or p["pos"].y > level_h + 50:
			p["life"] = 0.0
		if p["life"] > 0 and player.alive and pr.grow(-4).intersects(Rect2(p["pos"] - Vector2(p["r"], p["r"]), Vector2(p["r"], p["r"]) * 2)):
			p["life"] = 0.0
			player.hurt(self)
	projectiles = projectiles.filter(func(p): return p["life"] > 0)


func _update_particles(delta: float) -> void:
	for p in particles:
		p["vel"].y += 500 * delta
		p["pos"] += p["vel"] * delta
		p["life"] -= delta
	particles = particles.filter(func(p): return p["life"] > 0)
	for f in floats:
		f["pos"].y -= 40 * delta
		f["life"] -= delta
	floats = floats.filter(func(f): return f["life"] > 0)


func on_player_died() -> void:
	Game.lives -= 1
	shake(0.3)
	_respawn_t = 1.4


func _respawn() -> void:
	if Game.lives <= 0:
		failed.emit()
		return
	player.respawn(spawn - Vector2(0, player.size.y / 2.0 + 2))
	_reset_trail()
	camera.reset_smoothing()
	projectiles.clear()


func _reset_trail() -> void:
	trail.clear()
	var f := player.feet()
	for i in (MAX_CREW + 1) * CREW_GAP:
		trail.append({"pos": f - Vector2(((MAX_CREW + 1) * CREW_GAP - i) * 1.5, 0), "facing": 1, "ground": true})


func on_boss_defeated() -> void:
	for c in crew:
		c["line"] = "Woohoo!"
		c["line_t"] = 2.0

	Game.sfx("oneup")
	banner("BOSS DEFEATED!")
	for i in 40:
		burst(boss.global_position, [Color("ffd84a"), Color("ff4d5e"), Color("7cf5c4"), Color.WHITE][i % 4], 1)
	for e: Enemy in enemies_node.get_children():
		e.kill()
	projectiles.clear()
	goal = Rect2(Vector2(level_w / 2 - 50, floor_y - 90), Vector2(100, 90))
	goal_active = true


func _complete() -> void:
	if done:
		return
	done = true
	player.frozen = true
	Game.sfx("power")
	banner("WOOF! LEVEL CLEAR!")
	await get_tree().create_timer(1.6).timeout
	completed.emit({"presents": got_presents, "presents_total": presents.size(),
		"elves": got_elves, "elves_total": elves.size(), "time": time})


# ---------------- Drawing ----------------
func _draw_items() -> void:
	var ci := items_node
	var now := Time.get_ticks_msec() / 1000.0
	var cam_x := camera.get_screen_center_position().x if camera else 0.0
	# Conveyor chevrons
	var c0 := maxi(0, int((cam_x - 520) / T))
	var c1 := mini(cols - 1, int((cam_x + 520) / T))
	for r in grid.size():
		for c in range(c0, c1 + 1):
			var ch := grid[r][c]
			if ch == ">" or ch == "<":
				var d := 1.0 if ch == ">" else -1.0
				ci.draw_rect(Rect2(c * T, r * T, T, 10), Color("2b2b2b"))
				var o := fmod(now * 95.0 * d, 20.0)
				for k in 3:
					var x := c * T + fposmod(k * 20 + o, 40.0)
					ci.draw_line(Vector2(x, r * T + 2), Vector2(x + 5 * d, r * T + 5), Color("ffd84a"), 2)
					ci.draw_line(Vector2(x + 5 * d, r * T + 5), Vector2(x, r * T + 8), Color("ffd84a"), 2)
	# Moving platforms: a big wrapped present to ride on
	for m in movers:
		var b: AnimatableBody2D = m["body"]
		var mr := Rect2(b.position - Vector2(T, 7), Vector2(T * 2, 20))
		ci.draw_rect(mr, Color("2f9e5a"))
		ci.draw_rect(Rect2(mr.position.x + T - 5, mr.position.y, 10, 20), Color("ffd84a"))
		ci.draw_rect(Rect2(mr.position.x, mr.position.y + 6, T * 2, 5), Color("ffd84a"))
	for p in presents:
		if not p["taken"] and absf(p["pos"].x - cam_x) < 560:
			Art.present(ci, p["pos"], p["kind"], sin(now * 3 + p["pos"].x) * 3)
	for p in powerups:
		if p["taken"]:
			continue
		var name: String = {"G": "item_bell", "J": "item_candycane", "F": "item_star", "h": "item_ornament"}[p["type"]]
		ci.draw_circle(p["pos"], 22 + sin(now * 4) * 3, Color(1, 0.95, 0.6, 0.25))
		Art.sprite_at(ci, name, p["pos"] + Vector2(0, 18 + sin(now * 3) * 3), 36)
	for k in checkpoints:
		var base: Vector2 = k["pos"]
		Art.sprite_at(ci, "item_candycane", base + Vector2(0, 2), 64, false, Color.WHITE if k["active"] else Color(0.6, 0.6, 0.65))
		if k["active"]:
			Art.star(ci, base + Vector2(4, -70), 10 + sin(now * 6) * 2, Color("ffd84a"))
	for e in elves:
		var pos: Vector2 = e["pos"]
		if e["rescued"] and e.get("joined", false):
			continue
		if e["rescued"]:
			var hop := absf(sin(e["t"] * 6)) * 10
			Art.sprite_at(ci, "elf_cheer", pos - Vector2(0, hop), 54)
			if e["t"] < 2.5:
				Art.bubble(ci, pos - Vector2(0, 76), e["line"])
		else:
			var shiver := sin(now * 40) * 1.2
			Art.sprite_at(ci, "elf_surprised", pos + Vector2(shiver, 0), 54)
			ci.draw_string(ThemeDB.fallback_font, pos + Vector2(-5, -62 - absf(sin(now * 4)) * 4), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("ffd84a"))
	_draw_crew(ci, now)
	if goal_active:
		var foot := goal.position + Vector2(goal.size.x / 2, goal.size.y)
		ci.draw_circle(foot - Vector2(0, 45), 60 + sin(now * 3) * 4, Color(1, 0.9, 0.5, 0.18))
		if def.get("goal", "") == "sleigh":
			_draw_sleigh(ci, foot + Vector2(40, 0))
		Art.sprite_at(ci, "item_sack", foot + Vector2(-38, 0), 40)
		Art.sprite_at(ci, "santa_cheer" if done else "santa_wave", foot + Vector2(8, 0), 96, true)


func _draw_crew(ci: CanvasItem, now: float) -> void:
	var moving := absf(player.velocity.x) > 30 and player.alive
	for i in crew.size():
		var k := trail.size() - 1 - (i + 1) * CREW_GAP
		var tp: Dictionary = trail[clampi(k, 0, trail.size() - 1)]
		var c: Dictionary = crew[i]
		var foot: Vector2 = tp["pos"]
		var flip: bool = tp["facing"] < 0
		var name := "elf_idle"
		if done or not player.alive:
			name = "elf_cheer"
			foot.y -= absf(sin(now * 7 + i)) * 10
		elif not tp["ground"]:
			name = "elf_run"
		elif moving:
			name = ["elf_walk", "elf_run"][int(now * 6 + i) % 2]
		Art.sprite_at(ci, name, foot, 50, flip)
		if c["line_t"] > 0:
			Art.bubble(ci, foot - Vector2(0, 70), c["line"])


func _draw_sleigh(ci: CanvasItem, foot: Vector2) -> void:
	ci.draw_colored_polygon(PackedVector2Array([foot + Vector2(-70, -14), foot + Vector2(60, -14), foot + Vector2(80, -60), foot + Vector2(40, -50), foot + Vector2(30, -30), foot + Vector2(-60, -30), foot + Vector2(-80, -64)]), Color("c4202b"))
	ci.draw_line(foot + Vector2(-80, -4), foot + Vector2(76, -4), Color("e0b44a"), 4)
	ci.draw_arc(foot + Vector2(76, -16), 12, -PI / 2, PI / 2, 8, Color("e0b44a"), 4)
	ci.draw_line(foot + Vector2(-60, -14), foot + Vector2(-60, -4), Color("e0b44a"), 3)
	ci.draw_line(foot + Vector2(40, -14), foot + Vector2(40, -4), Color("e0b44a"), 3)


func _draw_fx() -> void:
	var ci := fx_node
	for p in projectiles:
		var pos: Vector2 = p["pos"]
		match p["kind"]:
			"form":
				ci.draw_set_transform(pos, p["rot"] * 0.5)
				ci.draw_rect(Rect2(-8, -10, 16, 20), Color("f4f0e6"))
				for i in 3:
					ci.draw_line(Vector2(-5, -5 + i * 5), Vector2(5, -5 + i * 5), Color("8899aa"), 1)
				ci.draw_rect(Rect2(-8, -10, 16, 4), Color("c4202b"))
				ci.draw_set_transform(Vector2.ZERO)
			"ham":
				ci.draw_set_transform(pos, p["rot"] * 0.3)
				Art.ham(ci, Vector2(36, 26), Color.WHITE)
				ci.draw_set_transform(Vector2.ZERO)
			"jeansp":
				ci.draw_set_transform(pos, p["rot"] * 0.3, Vector2(0.8, 0.8))
				Art.jeans(ci, Vector2(30, 36), true, Color.WHITE)
				ci.draw_set_transform(Vector2.ZERO)
			"laser":
				ci.draw_line(pos - Vector2(14, 0), pos + Vector2(14, 0), Color(1, 0.3, 0.3, 0.6), 8)
				ci.draw_line(pos - Vector2(12, 0), pos + Vector2(12, 0), Color(1, 0.9, 0.9), 3)
			"packet":
				ci.draw_rect(Rect2(pos - Vector2(9, 9), Vector2(18, 18)), Color("7ad7ff"))
				ci.draw_string(ThemeDB.fallback_font, pos + Vector2(-6, 5), "01", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("101626"))
			"snow":
				Art.snowball(ci, Vector2(24, 24), p["rot"], Color.WHITE)
			"wave":
				for i in 3:
					ci.draw_circle(pos + Vector2(i * 8 * -signf(p["vel"].x), 4 - i * 3), 10 - i * 2, Color(1, 1, 1, 0.8 - i * 0.2))
			"walnut":
				ci.draw_circle(pos, 9, Color("8a5a2b"))
				ci.draw_arc(pos, 6, p["rot"], p["rot"] + PI, 8, Color("5a3a1b"), 2)
	for p in particles:
		ci.draw_rect(Rect2(p["pos"], Vector2(p["size"], p["size"])), Color(p["col"], clampf(p["life"] * 2, 0, 1)))
	var font := ThemeDB.fallback_font
	for f in floats:
		var s: String = f["text"]
		var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		ci.draw_string_outline(font, f["pos"] - Vector2(w / 2, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 5, Color(0, 0, 0, f["life"]))
		ci.draw_string(font, f["pos"] - Vector2(w / 2, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(f["col"], minf(1, f["life"])))


func _text(ci: CanvasItem, pos: Vector2, s: String, size: int, col: Color, center := false) -> void:
	var font := ThemeDB.fallback_font
	if center:
		pos.x -= font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x / 2
	ci.draw_string_outline(font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 6, Color(0.05, 0.03, 0.08, 0.9))
	ci.draw_string(font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _draw_hud() -> void:
	var ci := hud
	var vw := hud.get_viewport_rect().size.x
	var cx := vw / 2.0
	ci.draw_rect(Rect2(0, 0, vw, 44), Color(0.05, 0.03, 0.1, 0.55))
	for i in player.data["max_hp"]:
		Art.heart(ci, Vector2(24 + i * 30, 22), 24, Color("ff4d6d") if i < player.hp else Color(1, 1, 1, 0.2))
	var hx: float = 24 + player.data["max_hp"] * 30 + 10
	Art.sprite_at(ci, Game.char_id + "_idle", Vector2(hx + 16, 40), 34)
	_text(ci, Vector2(hx + 36, 30), "x%d" % Game.lives, 20, Color.WHITE)
	Art.present(ci, Vector2(hx + 100, 22), 0, 0)
	_text(ci, Vector2(hx + 118, 30), "%d" % (Game.presents + got_presents), 20, Color("ffe9a8"))
	if elves.size() > 0:
		Art.sprite_at(ci, "elf_idle", Vector2(hx + 186, 42), 36)
		_text(ci, Vector2(hx + 204, 30), "%d/%d" % [got_elves, elves.size()], 20, Color("7cf5c4"))
	_text(ci, Vector2(vw - 20 - ThemeDB.fallback_font.get_string_size(def["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x, 20), def["name"], 16, GameData.ZONES[zone]["color"])
	var tstr := "%d:%02d" % [int(time) / 60, int(time) % 60]
	_text(ci, Vector2(vw - 20 - ThemeDB.fallback_font.get_string_size(tstr, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x, 38), tstr, 16, Color.WHITE)
	# power-ups
	var py := 64
	if player.invincible > 0:
		_text(ci, Vector2(16, py), "GOLDEN BELL %d" % ceili(player.invincible), 15, Color("ffd84a"))
		py += 20
	if player.speed_boost > 0:
		_text(ci, Vector2(16, py), "SHOOTING STAR %d" % ceili(player.speed_boost), 15, Color("fff3b0"))
		py += 20
	if player.can_double:
		_text(ci, Vector2(16, py), "DOUBLE JUMP", 15, Color("ff9aa8"))
	# boss bar
	if boss and not boss.dead:
		var bw := 420.0
		var bx := cx - bw / 2
		ci.draw_rect(Rect2(bx - 4, 500, bw + 8, 22), Color(0, 0, 0, 0.7))
		ci.draw_rect(Rect2(bx, 504, bw * boss.hp / boss.max_hp, 14), Color("ff4d5e"))
		var label := boss.display_name()
		if boss.type == "downloader":
			label = "DOWNLOADING CHRISTMAS... %d%%" % boss.download_pct()
		_text(ci, Vector2(cx, 494), label, 18, Color.WHITE, true)
		if boss.vulnerable():
			_text(ci, Vector2(cx, 476), "NOW! STOMP OR BARK!", 16, Color("ffe36b"), true)
	if _banner_t > 0:
		var a := clampf(_banner_t * 2, 0, 1)
		_text(ci, Vector2(cx, 150), _banner, 34, Color(1, 0.95, 0.75, a), true)
	if not player.alive and Game.lives <= 0:
		_text(ci, Vector2(cx, 270), "OH NO!", 40, Color("ff6b81"), true)
