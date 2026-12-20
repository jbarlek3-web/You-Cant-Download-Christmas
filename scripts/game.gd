extends Node
## Autoload "Game": run progress, save file, input map, textures, music and sound effects.

const SAVE_PATH := "user://save.json"

var char_id := "sniper"
var level_idx := 0
var lives := 3
var presents := 0
var elves := 0
var play_time := 0.0
var muted := false

var _tex := {}
var _music: AudioStreamPlayer
var _music_name := ""
var _sfx := {}
var _sfx_players: Array[AudioStreamPlayer] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	_music = AudioStreamPlayer.new()
	_music.volume_db = -6.0
	_music.bus = "Master"
	add_child(_music)
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.volume_db = -8.0
		add_child(p)
		_sfx_players.append(p)
	_build_sfx()
	var cfg := ConfigFile.new()
	if cfg.load("user://settings.cfg") == OK:
		muted = cfg.get_value("audio", "muted", false)


# ---------------- Input ----------------
func _add_action(action: String, keys: Array, pad_buttons: Array = []) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.3)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)
	for b in pad_buttons:
		var jb := InputEventJoypadButton.new()
		jb.button_index = b
		InputMap.action_add_event(action, jb)


func _setup_input() -> void:
	_add_action("move_left", [KEY_LEFT, KEY_A], [JOY_BUTTON_DPAD_LEFT])
	_add_action("move_right", [KEY_RIGHT, KEY_D], [JOY_BUTTON_DPAD_RIGHT])
	_add_action("jump", [KEY_SPACE, KEY_UP, KEY_W], [JOY_BUTTON_A])
	_add_action("bark", [KEY_X, KEY_J, KEY_SHIFT], [JOY_BUTTON_X, JOY_BUTTON_B])
	_add_action("confirm", [KEY_ENTER, KEY_SPACE, KEY_KP_ENTER], [JOY_BUTTON_A, JOY_BUTTON_START])
	_add_action("pause", [KEY_P, KEY_ESCAPE], [JOY_BUTTON_START])
	_add_action("mute", [KEY_M])
	_add_action("new_game", [KEY_N])
	_add_action("skip", [KEY_ESCAPE, KEY_S])
	var ax := InputEventJoypadMotion.new()
	ax.axis = JOY_AXIS_LEFT_X
	ax.axis_value = -1.0
	InputMap.action_add_event("move_left", ax)
	var ax2 := InputEventJoypadMotion.new()
	ax2.axis = JOY_AXIS_LEFT_X
	ax2.axis_value = 1.0
	InputMap.action_add_event("move_right", ax2)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("mute"):
		toggle_mute()


# ---------------- Textures ----------------
func tex(name: String) -> Texture2D:
	if not _tex.has(name):
		var path := "res://assets/sprites/%s.png" % name
		if not ResourceLoader.exists(path):
			path = "res://assets/art/%s.png" % name
		if not ResourceLoader.exists(path):
			path = "res://assets/art/%s.jpg" % name
		_tex[name] = load(path)
	return _tex[name]


# ---------------- Progress / save ----------------
func new_run(character: String) -> void:
	char_id = character
	level_idx = 0
	lives = 3
	presents = 0
	elves = 0
	play_time = 0.0


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_warning("Could not write save file: %s" % FileAccess.get_open_error())
		return
	f.store_string(JSON.stringify({
		"char": char_id, "level": level_idx, "lives": lives,
		"presents": presents, "elves": elves, "time": play_time,
	}))


func load_save() -> bool:
	if not has_save():
		return false
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(data) != TYPE_DICTIONARY or not GameData.CHARACTERS.has(str(data.get("char", ""))):
		clear_save()
		return false
	var lvl := int(data.get("level", 0))
	if lvl < 0 or lvl >= GameData.LEVELS.size():
		clear_save()
		return false
	char_id = data["char"]
	level_idx = lvl
	lives = clampi(int(data.get("lives", 3)), 1, 9)
	presents = maxi(0, int(data.get("presents", 0)))
	elves = maxi(0, int(data.get("elves", 0)))
	play_time = maxf(0.0, float(data.get("time", 0.0)))
	return true


func clear_save() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


# ---------------- Music ----------------
func play_music(name: String) -> void:
	if name == _music_name and _music.playing:
		return
	_music_name = name
	var stream: AudioStreamMP3 = load("res://assets/music/%s.mp3" % name)
	stream.loop = true
	_music.stream = stream
	if not muted:
		_music.play()


func toggle_mute() -> void:
	muted = not muted
	if muted:
		_music.stop()
	elif _music.stream:
		_music.play()
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "muted", muted)
	cfg.save("user://settings.cfg")


# ---------------- Sound effects (synthesized) ----------------
func sfx(name: String) -> void:
	if muted or not _sfx.has(name):
		return
	for p in _sfx_players:
		if not p.playing:
			p.stream = _sfx[name]
			p.play()
			return
	_sfx_players[0].stream = _sfx[name]
	_sfx_players[0].play()


func _make_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 22050
	w.stereo = false
	w.data = bytes
	return w


## notes: array of [start_freq, end_freq, duration, wave, volume]
func _tone(notes: Array) -> AudioStreamWAV:
	var rate := 22050.0
	var out := PackedFloat32Array()
	for n in notes:
		var count := int(n[2] * rate)
		var phase := 0.0
		for i in count:
			var t := float(i) / count
			var f: float = lerpf(n[0], n[1], t)
			phase += f / rate
			var v := 0.0
			match n[3]:
				"sq": v = 1.0 if fmod(phase, 1.0) < 0.5 else -1.0
				"saw": v = fmod(phase, 1.0) * 2.0 - 1.0
				"tri": v = absf(fmod(phase, 1.0) * 4.0 - 2.0) - 1.0
				"bell": v = sin(phase * TAU) * 0.6 + sin(phase * TAU * 2.76) * 0.25 + sin(phase * TAU * 5.4) * 0.15
				"noise": v = randf() * 2.0 - 1.0
				_: v = sin(phase * TAU)
			var env := (1.0 - t) * minf(1.0, i / 120.0)
			out.append(v * env * n[4])
	return _make_wav(out)


func _build_sfx() -> void:
	_sfx["jump"] = _tone([[420, 760, 0.09, "sq", 0.25]])
	_sfx["double"] = _tone([[600, 1100, 0.1, "sq", 0.25]])
	_sfx["bark"] = _tone([[320, 150, 0.08, "saw", 0.5], [300, 140, 0.09, "saw", 0.45]])
	_sfx["present"] = _tone([[1320, 1320, 0.07, "bell", 0.5], [1760, 1760, 0.16, "bell", 0.45]])
	_sfx["stomp"] = _tone([[300, 90, 0.12, "sq", 0.35]])
	_sfx["hurt"] = _tone([[240, 90, 0.25, "saw", 0.4]])
	_sfx["power"] = _tone([[523, 523, 0.07, "bell", 0.5], [659, 659, 0.07, "bell", 0.5], [784, 784, 0.07, "bell", 0.5], [1046, 1046, 0.2, "bell", 0.5]])
	_sfx["elf"] = _tone([[880, 880, 0.08, "bell", 0.5], [1175, 1175, 0.08, "bell", 0.5], [1568, 1568, 0.22, "bell", 0.5]])
	_sfx["boss_hit"] = _tone([[180, 60, 0.2, "saw", 0.5], [0, 0, 0.02, "sine", 0], [200, 80, 0.15, "noise", 0.3]])
	_sfx["shoot"] = _tone([[700, 300, 0.12, "tri", 0.3]])
	_sfx["break"] = _tone([[900, 200, 0.15, "noise", 0.3]])
	_sfx["checkpoint"] = _tone([[660, 660, 0.08, "bell", 0.5], [990, 990, 0.25, "bell", 0.5]])
	_sfx["select"] = _tone([[880, 880, 0.06, "sq", 0.2]])
	_sfx["oneup"] = _tone([[784, 784, 0.08, "bell", 0.5], [988, 988, 0.08, "bell", 0.5], [1175, 1175, 0.08, "bell", 0.5], [1568, 1568, 0.3, "bell", 0.5]])
	_sfx["laser"] = _tone([[1400, 400, 0.2, "sq", 0.2]])
