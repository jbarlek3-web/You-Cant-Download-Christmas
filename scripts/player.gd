class_name Player
extends CharacterBody2D
## Keeley or Sniper. Same feel as Shadow Shepherds: run, variable jump,
## coyote time, jump buffer and a bark that stuns enemies in front.

signal barked(origin: Vector2, facing: int, reach: float)

const GRAVITY := 2160.0
const MAX_FALL := 960.0
const COYOTE := 0.135
const JUMP_BUFFER := 0.135

var data: Dictionary
var size: Vector2
var hp := 3
var facing := 1
var alive := true
var frozen := false          # true during level-complete celebration
var coyote := 0.0
var jump_buf := 0.0
var bark_cd := 0.0
var bark_anim := 0.0
var invuln := 0.0
var invincible := 0.0
var speed_boost := 0.0
var can_double := false
var has_double := false
var run_phase := 0.0
var anim_t := 0.0
var surface := ""

var sprite: Sprite2D
var _scale := 1.0


func setup(char_id: String) -> void:
	data = GameData.CHARACTERS[char_id]
	size = data["size"]
	hp = data["max_hp"]
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 6.0
	floor_max_angle = deg_to_rad(50)
	var shape := RectangleShape2D.new()
	shape.size = size
	var cs := CollisionShape2D.new()
	cs.shape = shape
	add_child(cs)
	sprite = Sprite2D.new()
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(sprite)
	var idle := Game.tex(char_id + "_idle")
	_scale = data["height"] / idle.get_height()
	_set_frame("idle")


func rect() -> Rect2:
	return Rect2(global_position - size / 2.0, size)


func feet() -> Vector2:
	return global_position + Vector2(0, size.y / 2.0)


func _set_frame(frame: String) -> void:
	var t := Game.tex(data["id"] + "_" + frame)
	sprite.texture = t
	sprite.scale = Vector2(_scale, _scale)
	var w := t.get_width() * _scale
	var h := t.get_height() * _scale
	sprite.flip_h = facing < 0
	sprite.position = Vector2(-w / 2.0, size.y / 2.0 - h + 2)


func _physics_process(delta: float) -> void:
	if not alive:
		velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL)
		velocity.x = 0
		move_and_slide()
		return
	if frozen:
		velocity.x = move_toward(velocity.x, 0, 2000 * delta)
		velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL)
		move_and_slide()
		_set_frame("happy")
		return

	var dir := Input.get_axis("move_left", "move_right")
	if absf(dir) > 0.2:
		facing = 1 if dir > 0 else -1
	var boost := 1.45 if speed_boost > 0 else 1.0
	var max_spd: float = data["run_speed"] * boost
	var accel := 2520.0 * boost
	var friction := 0.78
	if surface == "ice":
		accel *= 0.3
		friction = 0.975
	if absf(dir) > 0.2:
		velocity.x = clampf(velocity.x + signf(dir) * accel * delta, -max_spd, max_spd)
	else:
		velocity.x *= pow(friction, delta * 60.0)
		if absf(velocity.x) < 4.0:
			velocity.x = 0.0

	# Jumping
	if is_on_floor():
		coyote = COYOTE
		has_double = can_double
	else:
		coyote -= delta
	if Input.is_action_just_pressed("jump"):
		jump_buf = JUMP_BUFFER
	else:
		jump_buf -= delta
	if jump_buf > 0 and coyote > 0:
		velocity.y = -data["jump_power"]
		coyote = 0
		jump_buf = 0
		Game.sfx("jump")
	elif jump_buf > 0 and has_double:
		velocity.y = -data["jump_power"] * 0.92
		has_double = false
		jump_buf = 0
		Game.sfx("double")
		get_parent().burst(feet(), Color("aaeeff"), 10)
	if not Input.is_action_pressed("jump") and velocity.y < -360.0:
		velocity.y = -360.0

	velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL)

	# Bark
	bark_cd -= delta
	bark_anim -= delta
	if Input.is_action_just_pressed("bark") and bark_cd <= 0:
		bark_cd = data["bark_cooldown"]
		bark_anim = 0.3
		Game.sfx("bark")
		barked.emit(global_position, facing, data["bark_range"])

	move_and_slide()

	surface = ""
	if is_on_floor():
		for i in get_slide_collision_count():
			var c := get_slide_collision(i)
			if c.get_normal().y < -0.5 and c.get_collider() and c.get_collider().has_meta("surface"):
				surface = c.get_collider().get_meta("surface")

	invuln -= delta
	invincible -= delta
	speed_boost -= delta
	if absf(velocity.x) > 20:
		run_phase += delta * absf(velocity.x) / 22.0
	anim_t += delta

	# Animation
	# Animation frames rendered from the 3D models
	var frame := "idle_%d" % (int(anim_t * 6.25) % 10)
	if not is_on_floor():
		frame = "jump_0" if velocity.y < -250.0 else ("jump_1" if velocity.y < 250.0 else "jump_2")
	elif bark_anim > 0:
		frame = "bark_%d" % clampi(int((0.3 - bark_anim) / 0.3 * 6.0), 0, 5)
	elif absf(velocity.x) > 30:
		frame = "run_%d" % (int(run_phase) % 8)
	_set_frame(frame)
	sprite.modulate.a = 0.35 if invuln > 0 and int(invuln * 15) % 2 == 0 else 1.0
	if invincible > 0:
		sprite.modulate = Color(1.3, 1.15, 0.6, sprite.modulate.a)
	else:
		sprite.modulate = Color(1, 1, 1, sprite.modulate.a)
	queue_redraw()


func _draw() -> void:
	# Soft shadow and power-up auras
	if is_on_floor():
		draw_set_transform(Vector2(0, size.y / 2.0), 0, Vector2(1, 0.25))
		draw_circle(Vector2.ZERO, size.x * 0.55, Color(0, 0, 0, 0.25))
		draw_set_transform(Vector2.ZERO)
	if invincible > 0:
		draw_circle(Vector2.ZERO, 42, Color(1, 0.85, 0.3, 0.18 + 0.08 * sin(Time.get_ticks_msec() * 0.02)))
	if speed_boost > 0:
		for i in 3:
			draw_rect(Rect2(Vector2(-facing * (14 + i * 10) - 8, -6 + i * 6), Vector2(16, 3)), Color(0.6, 1, 0.8, 0.5))
	if bark_anim > 0:
		var t := 1.0 - bark_anim / 0.3
		var c := Vector2(facing * size.x * 0.6, -size.y * 0.25)
		for i in 3:
			var r: float = 10.0 + t * data["bark_range"] * 0.6 + i * 12.0
			draw_arc(c, r, -0.6 if facing > 0 else PI - 0.6, 0.6 if facing > 0 else PI + 0.6, 12, Color(1, 1, 0.85, (1.0 - t) * 0.8), 3.0)


func hurt(level: Node) -> void:
	if not alive or invuln > 0 or invincible > 0 or frozen:
		return
	hp -= 1
	invuln = 1.5
	velocity = Vector2(-facing * 240, -480)
	Game.sfx("hurt")
	level.burst(global_position, Color("ff5577"), 14)
	if hp <= 0:
		die(level)


func die(level: Node) -> void:
	if not alive:
		return
	hp = 0
	alive = false
	velocity = Vector2(0, -600)
	collision_mask = 0
	_set_frame("bow")
	level.on_player_died()


func respawn(at: Vector2) -> void:
	global_position = at
	velocity = Vector2.ZERO
	alive = true
	collision_mask = 1
	hp = data["max_hp"]
	invuln = 1.5
