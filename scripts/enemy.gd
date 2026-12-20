class_name Enemy
extends CharacterBody2D
## Peppermint robots, runaway toys, snowballs, jeans, hams, drones,
## ham cannons and icicles.

const GRAVITY := 2160.0

const KINDS := {
	"robot":    {"size": Vector2(34, 42), "hp": 2, "speed": 66.0, "sprite": "robot_walk", "height": 50.0},
	"teddy":    {"size": Vector2(36, 42), "hp": 2, "speed": 42.0, "sprite": "item_teddy", "height": 46.0},
	"train":    {"size": Vector2(56, 32), "hp": 2, "speed": 150.0, "sprite": "item_train", "height": 40.0},
	"horse":    {"size": Vector2(44, 40), "hp": 1, "speed": 0.0, "sprite": "item_horse", "height": 46.0},
	"plane":    {"size": Vector2(52, 26), "hp": 1, "speed": 0.0, "sprite": "item_plane", "height": 40.0, "air": true},
	"snowball": {"size": Vector2(30, 30), "hp": 1, "speed": 132.0},
	"jeans":    {"size": Vector2(30, 36), "hp": 1, "speed": 0.0},
	"ham":      {"size": Vector2(36, 26), "hp": 1, "speed": 0.0},
	"drone":    {"size": Vector2(40, 26), "hp": 1, "speed": 0.0, "air": true},
	"cannon":   {"size": Vector2(40, 40), "hp": 3, "speed": 0.0, "static": true},
	"icicle":   {"size": Vector2(16, 30), "hp": 99, "speed": 0.0, "static": true},
}

var kind := "robot"
var level: Node
var size: Vector2
var hp := 1
var dir := -1
var stun := 0.0
var dead := false
var t := 0.0
var home := Vector2.ZERO
var timer := 0.0
var state := ""
var zone := 0
var sprite: Sprite2D
var _scale := 1.0
var _flash := 0.0
var _spin := 0.0
var line := ""
var line_t := 0.0


func setup(k: String, lvl: Node, z: int) -> void:
	kind = k
	level = lvl
	zone = z
	var d: Dictionary = KINDS[k]
	size = d["size"]
	hp = d["hp"]
	collision_layer = 0
	collision_mask = 1
	floor_snap_length = 4.0
	var shape := RectangleShape2D.new()
	shape.size = size
	var cs := CollisionShape2D.new()
	cs.shape = shape
	add_child(cs)
	home = position
	timer = randf_range(0.5, 2.0)
	t = randf() * 10.0
	if k == "icicle":
		state = "hang"
	if d.has("sprite"):
		sprite = Sprite2D.new()
		sprite.centered = false
		add_child(sprite)
		var tx := Game.tex(d["sprite"])
		_scale = d["height"] / tx.get_height()
		_set_tex(d["sprite"])


func _set_tex(name: String) -> void:
	var tx := Game.tex(name)
	sprite.texture = tx
	sprite.scale = Vector2(_scale, _scale)
	var w := tx.get_width() * _scale
	var h := tx.get_height() * _scale
	# The rocking horse and plane art face left; the rest face right.
	sprite.flip_h = dir > 0 if kind in ["horse", "plane"] else dir < 0
	sprite.position = Vector2(-w / 2.0, size.y / 2.0 - h + 3)


func rect() -> Rect2:
	return Rect2(global_position - size / 2.0, size)


func harmful() -> bool:
	if dead:
		return false
	if kind == "icicle":
		return state == "fall"
	return stun <= 0


func stompable() -> bool:
	return kind != "icicle"


func barkable() -> bool:
	return kind != "icicle"


func hit(dmg: int, from_stomp: bool) -> void:
	if dead:
		return
	hp -= dmg
	_flash = 0.15
	if hp <= 0:
		kill()
	elif not from_stomp:
		stun = 2.2


func kill() -> void:
	if dead:
		return
	dead = true
	collision_mask = 0
	velocity = Vector2(dir * -60, -420)
	level.burst(global_position, _death_color(), 14)
	if kind == "robot" and sprite:
		_set_tex("robot_defeat")
	get_tree().create_timer(1.4).timeout.connect(queue_free)


func _death_color() -> Color:
	match kind:
		"snowball", "icicle": return Color("e8f6ff")
		"jeans": return Color("3b6fb6")
		"ham": return Color("e7907a")
		"teddy", "horse": return Color("b07a44")
		_: return Color("ff4d5e")


func _player() -> Player:
	return level.player


func _physics_process(delta: float) -> void:
	t += delta
	_flash -= delta
	line_t -= delta
	if dead:
		velocity.y += GRAVITY * delta
		position += velocity * delta
		_spin += delta * 8.0
		if sprite:
			sprite.rotation = _spin * 0.3
		queue_redraw()
		return
	if stun > 0:
		stun -= delta
		if not KINDS[kind].has("air") and not KINDS[kind].has("static"):
			velocity.x = 0
			velocity.y = minf(velocity.y + GRAVITY * delta, 900)
			move_and_slide()
		if sprite and kind == "robot":
			_set_tex("robot_alarm")
		queue_redraw()
		return
	var p := _player()
	var dx := p.global_position.x - global_position.x if p else 9999.0
	var dy := p.global_position.y - global_position.y if p else 9999.0
	match kind:
		"robot", "teddy", "train", "snowball":
			_walk(delta)
			if kind == "teddy":
				timer -= delta
				if timer <= 0 and absf(dx) < 420 and absf(dy) < 200:
					timer = 2.3
					dir = 1 if dx > 0 else -1
					level.spawn_projectile("form", global_position + Vector2(dir * 14, -14), Vector2(dir * 190, -300))
			if kind == "robot" and zone >= 2:
				timer -= delta
				if timer <= 0 and absf(dx) < 320 and absf(dy) < 40 and signf(dx) == dir:
					timer = 2.6
					state = "attack"
					level.spawn_projectile("laser", global_position + Vector2(dir * 20, -6), Vector2(dir * 360, 0))
					Game.sfx("laser")
					get_tree().create_timer(0.35).timeout.connect(func(): state = "")
		"horse", "jeans", "ham":
			_hop(delta, dx)
		"plane", "drone":
			var px := home.x + sin(t * 1.2) * 90.0
			dir = 1 if cos(t * 1.2) > 0 else -1
			position = Vector2(px, home.y + sin(t * 3.0) * 18.0)
			if kind == "drone":
				timer -= delta
				if timer <= 0 and absf(dx) < 30 and dy > 0:
					timer = 1.6
					level.spawn_projectile("packet", global_position + Vector2(0, 16), Vector2(0, 60))
		"cannon":
			dir = 1 if dx > 0 else -1
			timer -= delta
			if timer <= 0 and absf(dx) < 560:
				timer = 2.6
				var proj := "jeansp" if zone == 1 and randf() < 0.5 else "ham"
				level.spawn_projectile(proj, global_position + Vector2(dir * 22, -18), Vector2(clampf(dx * 0.9, -300, 300), -560))
				Game.sfx("shoot")
		"icicle":
			if state == "hang":
				if absf(dx) < 36 and dy > 0 and dy < 420:
					state = "shake"
					timer = 0.4
			elif state == "shake":
				timer -= delta
				if timer <= 0:
					state = "fall"
			elif state == "fall":
				velocity.y = minf(velocity.y + GRAVITY * 0.6 * delta, 900)
				position.y += velocity.y * delta
				if level.is_solid_at(global_position + Vector2(0, size.y / 2.0)):
					Game.sfx("break")
					kill()
	if sprite and kind == "robot":
		if state == "attack":
			_set_tex("robot_attack")
		else:
			_set_tex("robot_walk" if int(t * 4) % 2 == 0 else "robot_idle")
	elif sprite:
		_set_tex(KINDS[kind]["sprite"])
		if kind == "horse":
			sprite.rotation = sin(t * 6.0) * 0.15 if not is_on_floor() else sin(t * 3.0) * 0.08
	if kind == "ham" and line_t < -3.0 and randf() < 0.004:
		line = GameData.HAM_LINES[randi() % GameData.HAM_LINES.size()]
		line_t = 1.6
	queue_redraw()


func _walk(delta: float) -> void:
	var spd: float = KINDS[kind]["speed"]
	velocity.x = dir * spd
	velocity.y = minf(velocity.y + GRAVITY * delta, 900)
	move_and_slide()
	if is_on_wall():
		dir = -dir
	elif is_on_floor():
		var ahead := global_position + Vector2(dir * (size.x / 2.0 + 4), size.y / 2.0 + 6)
		if not level.is_solid_at(ahead):
			dir = -dir


func _hop(delta: float, dx: float) -> void:
	velocity.y = minf(velocity.y + GRAVITY * delta, 900)
	if is_on_floor():
		velocity.x = move_toward(velocity.x, 0, 1200 * delta)
		timer -= delta
		if timer <= 0:
			timer = randf_range(0.8, 1.4)
			if absf(dx) < 460:
				dir = 1 if dx > 0 else -1
			else:
				dir = -dir if randf() < 0.3 else dir
			velocity.y = -660.0 if kind == "ham" else -540.0
			velocity.x = dir * 130.0
	move_and_slide()
	if is_on_wall():
		dir = -dir
		velocity.x = dir * 130.0


func _draw() -> void:
	var tint := Color(1, 1, 1)
	if _flash > 0:
		tint = Color(2, 2, 2)
	match kind:
		"snowball": Art.snowball(self, size, t * dir * 4.0 + _spin, tint)
		"jeans": Art.jeans(self, size, is_on_floor(), tint)
		"ham": Art.ham(self, size, tint)
		"drone": Art.drone(self, size, t, tint)
		"cannon": Art.cannon(self, size, dir, tint, zone)
		"icicle":
			var shake := sin(t * 60.0) * 2.0 if state == "shake" else 0.0
			Art.icicle(self, size, shake)
		"teddy":
			# Accountant's glasses and visor on the teddy sprite
			var fx := -2.0 * dir
			draw_circle(Vector2(fx - 6, -12), 5, Color(1, 1, 1, 0.25))
			draw_arc(Vector2(fx - 6, -12), 5, 0, TAU, 14, Color("222222"), 1.6)
			draw_arc(Vector2(fx + 6, -12), 5, 0, TAU, 14, Color("222222"), 1.6)
			draw_line(Vector2(fx - 1, -12), Vector2(fx + 1, -12), Color("222222"), 1.6)
			draw_rect(Rect2(Vector2(fx - 13, -27), Vector2(26, 4)), Color(0.2, 0.7, 0.35, 0.9))
	if stun > 0 and not dead:
		for i in 3:
			var a := t * 4.0 + i * TAU / 3.0
			Art.star(self, Vector2(cos(a) * 14, -size.y / 2.0 - 8 + sin(a) * 4), 4.0, Color("ffe36b"))
	if sprite:
		sprite.modulate = tint
	if line_t > 0:
		Art.bubble(self, Vector2(0, -size.y / 2.0 - 22), line)
