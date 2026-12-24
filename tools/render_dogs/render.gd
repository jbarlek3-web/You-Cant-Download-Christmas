extends SceneTree
## Renders 2D sprite frames of the 3D dogs. Run with a display (not --headless):
##   godot --path . -s tools/render_dogs/render.gd -- OUT_DIR
## Writes OUT_DIR/<dog>_<clip>_<i>.png at 800x800 with a transparent background.

const SIZE := 800
const CAM_HEIGHT := 1.9           # world metres visible vertically (same for both dogs)
const YAW := 22.0                 # degrees turned toward the camera from a pure side view
const DOGS := {
	"keeley": "res://source_art/keeley/Keeley-Animated.glb",
	"sniper": "res://source_art/sniper/Sniper-Animated.glb",
}
## name -> [clip, start seconds, end seconds, frame count]
const SHOTS := {
	"idle": ["TailWag", 0.0, 1.6, 10],
	"run": ["Run", 0.0, -1.0, 8],
	"jump": ["Jump", 0.30, 0.70, 3],
	"bark": ["Bark", 0.0, 0.6, 6],
	"happy": ["PlayBow", 0.85, 0.85, 1],
	"bow": ["LieDown", 1.18, 1.18, 1],
	"sit": ["SitIdle", 0.5, 0.5, 1],
}

var out := ""
var vp: SubViewport
var holder: Node3D


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else "user://dog_frames"
	DirAccess.make_dir_recursive_absolute(out)
	vp = SubViewport.new()
	vp.size = Vector2i(SIZE, SIZE)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(1, 0.97, 0.93)
	env.environment.ambient_light_energy = 0.6
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	vp.add_child(env)
	var key := DirectionalLight3D.new()
	key.light_energy = 1.25
	key.rotation_degrees = Vector3(-38, -35, 0)
	vp.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.light_energy = 0.45
	fill.rotation_degrees = Vector3(-15, 160, 0)
	vp.add_child(fill)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = CAM_HEIGHT
	var yaw := deg_to_rad(YAW)
	var pos := Vector3(-cos(yaw) * 5.0, 1.15, sin(yaw) * 5.0)
	cam.transform = Transform3D(Basis.looking_at(Vector3(0, 0.7, 0) - pos, Vector3.UP), pos)
	cam.current = true
	vp.add_child(cam)
	holder = Node3D.new()
	vp.add_child(holder)
	_run.call_deferred()


func _run() -> void:
	for dog in DOGS:
		var inst: Node3D = (load(DOGS[dog]) as PackedScene).instantiate()
		holder.add_child(inst)
		var ap: AnimationPlayer = inst.find_children("*", "AnimationPlayer", true, false)[0]
		for shot in SHOTS:
			var s: Array = SHOTS[shot]
			var anim: Animation = ap.get_animation(s[0])
			var t1: float = s[2] if s[2] >= 0 else anim.length * (1.0 - 1.0 / s[3])
			for i in s[3]:
				var t: float = s[1] if s[3] == 1 else lerpf(s[1], t1, float(i) / (s[3] - 1))
				ap.play(s[0])
				ap.seek(t, true)
				ap.pause()
				for k in 3:
					await process_frame
				await RenderingServer.frame_post_draw
				var img := vp.get_texture().get_image()
				var name := "%s_%s_%d.png" % [dog, shot, i] if s[3] > 1 else "%s_%s.png" % [dog, shot]
				img.save_png(out.path_join(name))
		inst.queue_free()
		await process_frame
	print("RENDER DONE")
	quit()
