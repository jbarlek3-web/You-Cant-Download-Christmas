extends Node
## Game flow: title -> character select -> story -> zone intro -> levels -> ending.

var state := ""
var level: Level
var ui: Control
var ui_layer: CanvasLayer
var pause_panel: Control
var touch_layer: CanvasLayer
var story_cards: Array = []
var story_i := 0
var story_next := Callable()
var _input_lock := 0.0
var _select_idx := 1
var _intro_token := 0
var _last_view := Vector2.ZERO
var rotate_hint: ColorRect
var touch_buttons := {}
var _summary_dog: TextureRect
var _dog_buttons := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	RenderingServer.set_default_clear_color(Color("0b0d18"))
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 10
	add_child(ui_layer)
	_build_touch()
	_build_pause()
	if not _run_cmdline():
		show_title()


func _process(delta: float) -> void:
	_input_lock -= delta
	var vs := view_size()
	if vs != _last_view:
		_last_view = vs
		_layout()
	if state == "play" and level:
		Game.play_time += delta


# ---------------- Helpers ----------------
func _touch() -> bool:
	return DisplayServer.is_touchscreen_available()


## The game is designed at 960x540 but fills wider (phone) screens.
func view_size() -> Vector2:
	return get_viewport().get_visible_rect().size


func ui_scale() -> float:
	return minf(1.0, view_size().x / 960.0)


func view_offset() -> Vector2:
	return (view_size() - Vector2(960, 540) * ui_scale()) / 2.0


func _layout() -> void:
	var sc := ui_scale()
	var off := view_offset()
	var vs := view_size()
	for root in [ui, pause_panel]:
		if not is_instance_valid(root):
			continue
		root.scale = Vector2(sc, sc)
		root.position = off
		for c in root.get_children():
			if c.has_meta("bleed"):
				var r: Rect2 = c.get_meta("bleed")
				c.position = Vector2(-off.x / sc, r.position.y - off.y / sc)
				c.size = Vector2(vs.x / sc, r.size.y + (off.y / sc * 2.0 if r.size.y >= 540 else 0.0))
	_layout_touch(vs)
	if rotate_hint:
		var win := Vector2(DisplayServer.window_get_size())
		var portrait := win.y > win.x * 1.05
		rotate_hint.visible = portrait
		rotate_hint.size = vs
		var lbl: Label = rotate_hint.get_child(0)
		lbl.size = vs
		if portrait and state == "play" and not get_tree().paused:
			_toggle_pause()


func _bleed(c: Control, rect: Rect2) -> void:
	if rect.position.x <= 0 and rect.size.x >= 960:
		c.set_meta("bleed", rect)
func _clear_ui() -> void:
	if ui:
		ui.queue_free()
	ui = Control.new()
	ui.size = Vector2(960, 540)
	ui.mouse_filter = Control.MOUSE_FILTER_PASS
	ui_layer.add_child(ui)
	_input_lock = 0.25
	_layout.call_deferred()


func _label(text: String, size: int, color: Color, pos: Vector2, width := 960.0, align := HORIZONTAL_ALIGNMENT_CENTER, outline := 8) -> Label:
	var l := Label.new()
	l.text = text
	var ls := LabelSettings.new()
	ls.font_size = size
	ls.font_color = color
	ls.outline_size = outline
	ls.outline_color = Color(0.08, 0.02, 0.05)
	ls.shadow_size = 4
	ls.shadow_color = Color(0, 0, 0, 0.4)
	ls.shadow_offset = Vector2(2, 3)
	l.label_settings = ls
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.position = pos
	l.size = Vector2(width, size * 1.4)
	ui.add_child(l)
	return l


func _image(name: String, rect: Rect2, cover := true) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = Game.tex(name)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if cover else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.position = rect.position
	tr.size = rect.size
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(tr)
	_bleed(tr, rect)
	return tr


func _shade(rect: Rect2, col: Color) -> ColorRect:
	var c := ColorRect.new()
	c.color = col
	c.position = rect.position
	c.size = rect.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(c)
	_bleed(c, rect)
	return c


func _style(bg: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(3)
	s.set_corner_radius_all(14)
	s.content_margin_left = 16
	s.content_margin_right = 16
	return s


func _button(text: String, pos: Vector2, size: Vector2, cb: Callable, parent: Control = null) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = size
	b.add_theme_font_size_override("font_size", 24)
	b.add_theme_color_override("font_color", Color("fff6e0"))
	b.add_theme_color_override("font_focus_color", Color("1a0d05"))
	b.add_theme_color_override("font_hover_color", Color("1a0d05"))
	b.add_theme_stylebox_override("normal", _style(Color(0.55, 0.06, 0.1, 0.92), Color("ffd84a")))
	b.add_theme_stylebox_override("hover", _style(Color("ffd84a"), Color.WHITE))
	b.add_theme_stylebox_override("focus", _style(Color("ffd84a"), Color.WHITE))
	b.add_theme_stylebox_override("pressed", _style(Color("ffe9a8"), Color.WHITE))
	b.pressed.connect(_on_button.bind(cb))
	(parent if parent else ui).add_child(b)
	return b


func _confirm_pressed(event: InputEvent) -> bool:
	if _input_lock > 0:
		return false
	if event.is_action_pressed("confirm") or event.is_action_pressed("jump") or event.is_action_pressed("bark"):
		return true
	if event is InputEventScreenTouch and event.pressed:
		return true
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		return true
	return false


# ---------------- Title ----------------
func show_title() -> void:
	_end_level()
	state = "title"
	Game.play_music("chorus")
	_clear_ui()
	_image("title", Rect2(0, 0, 960, 540))
	var g := TextureRect.new()
	var grad := GradientTexture2D.new()
	grad.gradient = Gradient.new()
	grad.gradient.set_color(0, Color(0, 0, 0, 0.0))
	grad.gradient.set_color(1, Color(0.05, 0.0, 0.08, 0.85))
	grad.fill_from = Vector2(0, 0.3)
	grad.fill_to = Vector2(0, 1)
	g.texture = grad
	g.position = Vector2.ZERO
	g.size = Vector2(960, 540)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(g)
	_bleed(g, Rect2(0, 0, 960, 540))
	_image("logo", Rect2(265, 4, 430, 454), false)
	var y := 372.0
	var first: Button
	if Game.has_save():
		first = _button("CONTINUE", Vector2(330, y), Vector2(300, 56), _continue_game)
		y += 68
	var ng := _button("NEW GAME", Vector2(330, y), Vector2(300, 56), show_select)
	if not first:
		first = ng
	first.grab_focus()
	var help := "Use the on-screen buttons to run, jump and bark.  Add to Home Screen to play offline." if _touch() else "Arrows/WASD move  -  Space jump  -  X bark  -  P pause  -  M music  -  F sound fx"
	_label(help, 15, Color(1, 1, 1, 0.8), Vector2(0, 492))
	_label("© 2026 jbarlek3-web. All rights reserved.  Made with Godot Engine.", 12, Color(1, 1, 1, 0.6), Vector2(0, 516), 960.0, HORIZONTAL_ALIGNMENT_CENTER, 4)


func _continue_game() -> void:
	if Game.load_save():
		start_zone_or_level(true)
	else:
		show_select()


# ---------------- Character select ----------------
func show_select() -> void:
	state = "select"
	Game.play_music("hey-hey")
	_clear_ui()
	_image("run-blur", Rect2(0, 0, 960, 540))
	_shade(Rect2(0, 0, 960, 540), Color(0.05, 0.02, 0.1, 0.55))
	_label("CHOOSE YOUR HERO", 44, Color("ffd84a"), Vector2(0, 20))
	var buttons: Array[Button] = []
	var ids := ["keeley", "sniper"]
	for i in 2:
		var id: String = ids[i]
		var d: Dictionary = GameData.CHARACTERS[id]
		var b := _button("", Vector2(90 + i * 410, 90), Vector2(370, 390), func(): _pick(id))
		b.add_theme_stylebox_override("normal", _style(Color(0.1, 0.05, 0.15, 0.85), Color("8a6a3a")))
		b.add_theme_stylebox_override("focus", _style(Color(0.35, 0.08, 0.12, 0.95), Color("ffd84a")))
		b.add_theme_stylebox_override("hover", _style(Color(0.35, 0.08, 0.12, 0.95), Color("ffd84a")))
		var pic := TextureRect.new()
		pic.texture = Game.tex(id + "_happy")
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.position = Vector2(85, 14)
		pic.size = Vector2(200, 170)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(pic)
		var name := _label(d["name"], 36, Color("fff6e0"), Vector2(0, 186), 370)
		name.reparent(b, false)
		var tag := _label(d["tagline"], 16, Color("ffe9a8"), Vector2(20, 232), 330, HORIZONTAL_ALIGNMENT_CENTER, 4)
		tag.reparent(b, false)
		var sy := 286
		for stat in d["stats"]:
			var sl := _label(stat, 15, Color.WHITE, Vector2(40, sy - 4), 100, HORIZONTAL_ALIGNMENT_LEFT, 4)
			sl.reparent(b, false)
			for k in 5:
				var pip := ColorRect.new()
				pip.color = Color("ff4d5e") if k < d["stats"][stat] else Color(1, 1, 1, 0.15)
				pip.position = Vector2(140 + k * 38, sy)
				pip.size = Vector2(32, 12)
				pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
				b.add_child(pip)
			sy += 24
		buttons.append(b)
	buttons[0].focus_neighbor_right = buttons[1].get_path()
	buttons[1].focus_neighbor_left = buttons[0].get_path()
	buttons[_select_idx].grab_focus()
	_label("Tap a hero to start" if _touch() else "Left / Right to choose, Space to start", 16, Color(1, 1, 1, 0.8), Vector2(0, 496))


func _pick(id: String) -> void:
	_select_idx = 0 if id == "keeley" else 1
	Game.new_run(id)
	Game.clear_save()
	start_zone_or_level(false)


# ---------------- Story ----------------
func play_story(key: String, then: Callable) -> void:
	state = "story"
	story_cards = GameData.STORY[key]
	story_i = 0
	story_next = then
	_show_card()


func _show_card() -> void:
	_clear_ui()
	var card: Dictionary = story_cards[story_i]
	var img := _image(card["art"], Rect2(0, 0, 960, 540))
	img.pivot_offset = Vector2(480, 270)
	var tw := create_tween()
	tw.tween_property(img, "scale", Vector2(1.08, 1.08), 7.0).from(Vector2(1.0, 1.0))
	_shade(Rect2(0, 400, 960, 140), Color(0.05, 0.02, 0.08, 0.82))
	_label(card["text"], 22, Color("fff6e0"), Vector2(40, 418), 880, HORIZONTAL_ALIGNMENT_CENTER, 6)
	var hint := "TAP TO CONTINUE" if _touch() else "SPACE TO CONTINUE  -  ESC TO SKIP"
	_label("%d / %d    %s" % [story_i + 1, story_cards.size(), hint], 14, Color("ffd84a"), Vector2(0, 512))


func _advance_story(skip_all := false) -> void:
	story_i += 1
	if skip_all or story_i >= story_cards.size():
		story_next.call()
	else:
		_show_card()


# ---------------- Zones and levels ----------------
func start_zone_or_level(from_save: bool) -> void:
	var def: Dictionary = GameData.LEVELS[Game.level_idx]
	var z: int = def["zone"]
	var first_of_zone: bool = Game.level_idx == 0 or GameData.LEVELS[Game.level_idx - 1]["zone"] != z
	if first_of_zone and not from_save:
		Game.play_music(GameData.ZONES[z]["music"])
		play_story("intro" if z == 0 else "zone%d" % z, func(): show_zone_intro(z))
	elif from_save:
		show_zone_intro(z)
	else:
		start_level()


func show_zone_intro(z: int) -> void:
	state = "zone_intro"
	var zd: Dictionary = GameData.ZONES[z]
	Game.play_music(zd["music"])
	_clear_ui()
	_image(GameData.THEME_ART[zd["theme"]] + "-blur", Rect2(0, 0, 960, 540))
	_shade(Rect2(0, 0, 960, 540), Color(0, 0, 0, 0.45))
	_label("ZONE %d" % (z + 1), 28, Color("ffd84a"), Vector2(0, 170))
	_label(zd["name"], 52, zd["color"], Vector2(0, 210))
	_label(zd["subtitle"], 20, Color("fff6e0"), Vector2(80, 296), 800)
	_label("TAP to start" if _touch() else "SPACE to start", 16, Color(1, 1, 1, 0.75), Vector2(0, 470))
	_intro_token += 1
	get_tree().create_timer(3.5).timeout.connect(_auto_start.bind(_intro_token))


func start_level() -> void:
	_end_level()
	_clear_ui()
	state = "play"
	Game.save()
	var def: Dictionary = GameData.LEVELS[Game.level_idx]
	Game.enter_level_music(GameData.ZONES[def["zone"]]["music"])
	level = Level.new()
	level.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(level)
	level.setup(Game.level_idx)
	level.completed.connect(_on_level_completed)
	level.failed.connect(_on_level_failed)
	touch_layer.visible = true


func _end_level() -> void:
	Game.exit_level_music()
	get_tree().paused = false
	if pause_panel:
		pause_panel.visible = false
	if touch_layer:
		touch_layer.visible = false
	if level:
		level.queue_free()
		level = null


func _on_level_completed(stats: Dictionary) -> void:
	Game.presents += stats["presents"]
	Game.elves += stats["elves"]
	var was_boss: bool = GameData.LEVELS[Game.level_idx].has("boss")
	_end_level()
	state = "summary"
	Game.play_music(GameData.ZONES[GameData.LEVELS[Game.level_idx]["zone"]]["music"])
	_clear_ui()
	var z: int = GameData.LEVELS[Game.level_idx]["zone"]
	_image(GameData.THEME_ART[GameData.ZONES[z]["theme"]] + "-blur", Rect2(0, 0, 960, 540))
	_shade(Rect2(0, 0, 960, 540), Color(0.05, 0.02, 0.1, 0.55))
	_label("ZONE CLEAR!" if was_boss else "LEVEL CLEAR!", 52, Color("ffd84a"), Vector2(0, 40))
	_label(GameData.LEVELS[Game.level_idx]["name"], 22, Color("fff6e0"), Vector2(0, 112))
	_summary_dog = _image(Game.char_id + "_happy", Rect2(60, 180, 260, 240), false)
	if Game.elves > 0:
		_image("elf_cheer", Rect2(250, 260, 110, 150), false)
	_image("santa_thumbs", Rect2(640, 170, 240, 260), false)
	var lines := "Presents   %d / %d\nElves rescued   %d / %d\nTime   %d:%02d" % [
		stats["presents"], stats["presents_total"], stats["elves"], stats["elves_total"],
		int(stats["time"]) / 60, int(stats["time"]) % 60]
	_label(lines, 26, Color.WHITE, Vector2(300, 210), 360)
	if stats["elves_total"] > 0 and stats["elves"] == stats["elves_total"]:
		_label("Every elf is back on the team!", 18, Color("7cf5c4"), Vector2(0, 370))
	Game.level_idx += 1
	var last: bool = Game.level_idx >= GameData.LEVELS.size()
	if not last:
		Game.save()
	var b := _button("THE END?" if last else "CONTINUE", Vector2(330, 440), Vector2(300, 56), _after_summary)
	_dog_buttons.clear()
	if not last:
		# Switch dogs for the next level: K = Keeley, S = Sniper.
		_label("NEXT DOG", 16, Color("ffe9a8"), Vector2(80, 420), 220, HORIZONTAL_ALIGNMENT_CENTER, 4)
		var ids := ["keeley", "sniper"]
		for i in 2:
			var id: String = ids[i]
			var db := _button(id.left(1).to_upper(), Vector2(100 + i * 100, 446), Vector2(80, 52), func(): _switch_dog(id))
			db.tooltip_text = GameData.CHARACTERS[id]["name"]
			_dog_buttons[id] = db
		_dog_buttons["sniper"].focus_neighbor_right = b.get_path()
		b.focus_neighbor_left = _dog_buttons["sniper"].get_path()
		_refresh_dog_buttons()
	b.grab_focus()


func _switch_dog(id: String) -> void:
	if state != "summary" or Game.char_id == id:
		return
	Game.char_id = id
	Game.save()
	if is_instance_valid(_summary_dog):
		_summary_dog.texture = Game.tex(id + "_happy")
	_refresh_dog_buttons()


func _refresh_dog_buttons() -> void:
	for id in _dog_buttons:
		var db: Button = _dog_buttons[id]
		if id == Game.char_id:
			db.add_theme_stylebox_override("normal", _style(Color("ffd84a"), Color.WHITE))
			db.add_theme_color_override("font_color", Color("1a0d05"))
		else:
			db.add_theme_stylebox_override("normal", _style(Color(0.55, 0.06, 0.1, 0.92), Color("ffd84a")))
			db.add_theme_color_override("font_color", Color("fff6e0"))


func _after_summary() -> void:
	if Game.level_idx >= GameData.LEVELS.size():
		Game.clear_save()
		Game.play_music("hey-hey")
		play_story("ending", show_ending)
	else:
		start_zone_or_level(false)


func _on_level_failed() -> void:
	_end_level()
	state = "gameover"
	_clear_ui()
	_image("cocoa-blur", Rect2(0, 0, 960, 540))
	_shade(Rect2(0, 0, 960, 540), Color(0.05, 0.0, 0.05, 0.65))
	_label("THE WORKSHOP STILL NEEDS YOU!", 40, Color("ff6b81"), Vector2(0, 90))
	_image(Game.char_id + "_bow", Rect2(360, 150, 240, 200), false)
	var b := _button("TRY AGAIN", Vector2(330, 370), Vector2(300, 56), _retry)
	_button("TITLE", Vector2(330, 438), Vector2(300, 56), show_title)
	b.grab_focus()


func show_ending() -> void:
	state = "ending"
	Game.play_music("hey-hey")
	_clear_ui()
	_image("sunset", Rect2(0, 0, 960, 540))
	_shade(Rect2(0, 0, 960, 540), Color(0.08, 0.0, 0.1, 0.45))
	_label("LONG LIVE CHRISTMAS DAY!", 50, Color("ffd84a"), Vector2(0, 30))
	_label("Christmas was saved by Keeley & Sniper.", 22, Color("fff6e0"), Vector2(0, 100))
	_image("elf_gift", Rect2(20, 290, 120, 150), false)
	_image("keeley_happy", Rect2(110, 250, 200, 190), false)
	_image("elf_cheer", Rect2(285, 285, 110, 155), false)
	_image("sniper_happy", Rect2(360, 230, 220, 210), false)
	_image("elf_carry", Rect2(560, 290, 120, 150), false)
	_image("santa_cheer", Rect2(680, 200, 230, 240), false)
	var stats := "Presents %d   -   Elves rescued %d   -   Time %d:%02d" % [Game.presents, Game.elves, int(Game.play_time) / 60, int(Game.play_time) % 60]
	_label(stats, 20, Color.WHITE, Vector2(0, 150))
	_label("You can't download Christmas. But you can share it.", 18, Color("ffe9a8"), Vector2(0, 186))
	var b := _button("TITLE", Vector2(380, 466), Vector2(200, 52), show_title)
	b.grab_focus()


# ---------------- Input ----------------
func _unhandled_input(event: InputEvent) -> void:
	match state:
		"story":
			if event.is_action_pressed("skip"):
				_advance_story(true)
			elif _confirm_pressed(event):
				_advance_story()
		"zone_intro":
			if _confirm_pressed(event):
				start_level()
		"play":
			if event.is_action_pressed("pause"):
				_toggle_pause()
		"title":
			if event.is_action_pressed("new_game"):
				show_select()
		"summary":
			if event is InputEventKey and event.pressed and not event.echo:
				if event.physical_keycode == KEY_K and _dog_buttons.has("keeley"):
					_switch_dog("keeley")
				elif event.physical_keycode == KEY_S and _dog_buttons.has("sniper"):
					_switch_dog("sniper")


# ---------------- Pause ----------------
func _build_pause() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	pause_panel = Control.new()
	pause_panel.size = Vector2(960, 540)
	pause_panel.visible = false
	layer.add_child(pause_panel)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.08, 0.7)
	dim.size = Vector2(960, 540)
	pause_panel.add_child(dim)
	dim.set_meta("bleed", Rect2(0, 0, 960, 540))
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", _style(Color("19243b"), Color("c79851")))
	panel.position = Vector2(300, 78)
	panel.size = Vector2(360, 372)
	pause_panel.add_child(panel)
	var title := Label.new()
	title.text = "PAUSED"
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color("ffce79"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(300, 92)
	title.size = Vector2(360, 50)
	pause_panel.add_child(title)
	var resume := _button("RESUME", Vector2(330, 150), Vector2(300, 48), _toggle_pause, pause_panel)
	_button("RESTART LEVEL", Vector2(330, 206), Vector2(300, 48), start_level, pause_panel)
	var music := _button("MUSIC: OFF", Vector2(330, 262), Vector2(300, 48), _toggle_music, pause_panel)
	var sfxb := _button("SOUND FX: ON", Vector2(330, 318), Vector2(300, 48), _toggle_sfx, pause_panel)
	_button("SAVE & QUIT", Vector2(330, 374), Vector2(300, 48), show_title, pause_panel)
	pause_panel.set_meta("resume", resume)
	pause_panel.set_meta("music", music)
	pause_panel.set_meta("sfx", sfxb)


func _toggle_pause() -> void:
	if state != "play":
		return
	var p := not get_tree().paused
	get_tree().paused = p
	pause_panel.visible = p
	touch_layer.visible = not p
	if p:
		_input_lock = 0.0
		_refresh_audio_buttons()
		(pause_panel.get_meta("resume") as Button).grab_focus()


# ---------------- Touch controls ----------------
func _circle_tex(r: int, col: Color, label: String) -> Texture2D:
	var img := Image.create(r * 2, r * 2, false, Image.FORMAT_RGBA8)
	for y in r * 2:
		for x in r * 2:
			var d := Vector2(x - r + 0.5, y - r + 0.5).length()
			if d < r - 3:
				img.set_pixel(x, y, col)
			elif d < r:
				img.set_pixel(x, y, Color(1, 0.85, 0.5, 0.75))
	return ImageTexture.create_from_image(img)


func _touch_button(action: String, pos: Vector2, r: int, label: String) -> void:
	touch_buttons[action] = r
	var b := TouchScreenButton.new()
	b.texture_normal = _circle_tex(r, Color(0.15, 0.15, 0.25, 0.45), label)
	b.texture_pressed = _circle_tex(r, Color(1, 0.8, 0.4, 0.55), label)
	b.action = action
	b.position = pos
	b.visibility_mode = TouchScreenButton.VISIBILITY_TOUCHSCREEN_ONLY
	b.passby_press = true
	b.name = action
	var shape := CircleShape2D.new()
	shape.radius = r * 1.25
	b.shape = shape
	b.shape_centered = true
	touch_layer.add_child(b)
	var l := Label.new()
	l.text = label
	l.add_theme_font_size_override("font_size", 22 if label.length() < 3 else 16)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size = Vector2(r * 2, r * 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.visible = DisplayServer.is_touchscreen_available()
	b.add_child(l)


func _build_touch() -> void:
	touch_layer = CanvasLayer.new()
	touch_layer.layer = 15
	touch_layer.visible = false
	add_child(touch_layer)
	_touch_button("move_left", Vector2.ZERO, 54, "<")
	_touch_button("move_right", Vector2.ZERO, 54, ">")
	_touch_button("jump", Vector2.ZERO, 60, "^")
	_touch_button("bark", Vector2.ZERO, 48, "BARK")
	_touch_button("pause", Vector2.ZERO, 26, "II")
	# Portrait warning: the game is played sideways.
	var hl := CanvasLayer.new()
	hl.layer = 30
	add_child(hl)
	rotate_hint = ColorRect.new()
	rotate_hint.color = Color(0.04, 0.03, 0.09, 0.97)
	rotate_hint.visible = false
	hl.add_child(rotate_hint)
	var l := Label.new()
	l.text = "Turn your phone sideways\nto play!"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 40)
	l.add_theme_color_override("font_color", Color("ffd84a"))
	rotate_hint.add_child(l)


## Touch buttons sit in the screen corners, clear of the safe-area edges.
func _layout_touch(vs: Vector2) -> void:
	if touch_buttons.is_empty():
		return
	var m := 22.0
	var place := {
		"move_left": Vector2(m, vs.y - m - 108),
		"move_right": Vector2(m + 122, vs.y - m - 108),
		"jump": Vector2(vs.x - m - 120, vs.y - m - 120),
		"bark": Vector2(vs.x - m - 236, vs.y - m - 150),
		"pause": Vector2(vs.x - m - 52, 52),
	}
	for a in place:
		var b: TouchScreenButton = touch_layer.get_node_or_null(a)
		if b:
			b.position = place[a]


func _on_button(cb: Callable) -> void:
	if _input_lock <= 0:
		Game.sfx("select")
		cb.call()


func _auto_start(token: int) -> void:
	if state == "zone_intro" and token == _intro_token:
		start_level()


func _retry() -> void:
	Game.lives = 3
	start_level()


func _refresh_audio_buttons() -> void:
	(pause_panel.get_meta("music") as Button).text = "MUSIC: ON" if Game.music_audible() else "MUSIC: OFF"
	(pause_panel.get_meta("sfx") as Button).text = "SOUND FX: ON" if Game.sfx_on else "SOUND FX: OFF"


func _toggle_music() -> void:
	Game.toggle_music()
	_refresh_audio_buttons()


func _toggle_sfx() -> void:
	Game.toggle_sfx()
	_refresh_audio_buttons()


# ---------------- Automated checks (run with: godot -- --selftest / --shot=...) ----------------
func _run_cmdline() -> bool:
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a == "--selftest":
			_selftest.call_deferred()
			return true
		if a.begins_with("--bot="):
			_bot.call_deferred(a.substr(6))
			return true
		if a.begins_with("--shot="):
			_shot.call_deferred(a.substr(7))
			return true
	return false


func _selftest() -> void:
	var problems := 0
	for i in GameData.LEVELS.size():
		Game.new_run("sniper" if i % 2 == 0 else "keeley")
		Game.level_idx = i
		start_level()
		var lv := level
		await get_tree().create_timer(2.0).timeout
		if not is_instance_valid(lv):
			print("LEVEL %d vanished" % i)
			problems += 1
			continue
		if lv.boss:
			while not lv.boss.dead:
				lv.boss.invuln = 0
				lv.boss.damage()
			await get_tree().create_timer(2.6).timeout
			if not lv.goal_active:
				print("LEVEL %d boss goal not active" % i)
				problems += 1
		# Teleport onto the goal
		lv.player.global_position = lv.goal.get_center()
		await get_tree().create_timer(2.2).timeout
		if state != "summary":
			print("LEVEL %d did not complete (state=%s)" % [i, state])
			problems += 1
		else:
			print("LEVEL %d ok: %s, %d cols, %d presents, %d elves, %d enemies" % [i, GameData.LEVELS[i]["name"], lv.cols if is_instance_valid(lv) else -1, lv.presents.size() if is_instance_valid(lv) else -1, lv.elves.size() if is_instance_valid(lv) else -1, 0])
	print("SELFTEST DONE problems=%d" % problems)
	get_tree().quit(1 if problems else 0)


func _shot(spec: String) -> void:
	# spec: what:arg:seconds:path
	var p := spec.split(":")
	match p[0]:
		"title": show_title()
		"select": show_select()
		"story": play_story(p[1], show_title)
		"zone": show_zone_intro(int(p[1]))
		"ending": show_ending()
		"summary":
			# summary:<level>[k]: level-clear screen; a trailing k switches to Keeley.
			Game.new_run("sniper")
			Game.level_idx = int(p[1].trim_suffix("k"))
			_on_level_completed({"presents": 12, "presents_total": 20, "elves": 1, "elves_total": 2, "time": 75.0})
			if p[1].ends_with("k"):
				_input_lock = 0.0
				_switch_dog("keeley")
		"level":
			Game.new_run("keeley" if p[1].ends_with("k") else "sniper")
			Game.level_idx = int(p[1].trim_suffix("k"))
			Game.elves = 3
			start_level()
			Input.action_press("move_right")
	await get_tree().create_timer(float(p[2])).timeout
	if p[0] == "level" and p.size() > 4:
		level.player.global_position.x = float(p[4])
		level.camera.reset_smoothing()
		await get_tree().create_timer(0.8).timeout
	var img := get_viewport().get_texture().get_image()
	img.save_png(p[3])
	get_tree().quit()


## Simple bot: hold right, jump when blocked or at a ledge, bark at things ahead.
func _bot(spec: String) -> void:
	var p := spec.split(":")
	Game.new_run(p[1])
	Game.level_idx = int(p[0])
	start_level()
	var lv := level
	var best := 0.0
	var stuck := 0.0
	var last_x := 0.0
	var secs := float(p[2])
	var t := 0.0
	Input.action_press("move_right")
	while t < secs and is_instance_valid(lv) and state == "play":
		await get_tree().physics_frame
		t += 1.0 / 60.0
		if not is_instance_valid(lv) or state != "play":
			break
		var pl := lv.player
		if not pl.alive:
			continue
		best = maxf(best, pl.global_position.x)
		var ahead := pl.feet() + Vector2(46, 8)
		var gap := pl.is_on_floor() and not lv.is_solid_at(ahead) and not lv.is_solid_at(ahead + Vector2(0, 40))
		if absf(pl.global_position.x - last_x) < 0.5:
			stuck += 1.0 / 60.0
		else:
			stuck = 0.0
		last_x = pl.global_position.x
		if pl.is_on_floor() and (gap or stuck > 0.1 or pl.is_on_wall()):
			Input.action_press("jump")
		elif not pl.is_on_floor() and pl.velocity.y > 0:
			Input.action_release("jump")
		if int(t * 60) % 30 == 0:
			Input.action_press("bark")
		else:
			Input.action_release("bark")
	Input.action_release("move_right")
	Input.action_release("jump")
	print("BOT level %s char %s: state=%s time=%.1f best_x=%d lives_left=%d" % [p[0], p[1], state, t, int(best), Game.lives])
	get_tree().quit()
