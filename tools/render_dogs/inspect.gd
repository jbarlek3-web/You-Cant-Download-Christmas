extends SceneTree
func _init():
	for p in ["res://source_art/keeley/Keeley-Animated.glb", "res://source_art/sniper/Sniper-Animated.glb"]:
		var sc: PackedScene = load(p)
		var n := sc.instantiate()
		var ap: AnimationPlayer = n.find_children("*", "AnimationPlayer", true, false)[0]
		print(p, " anims=", ap.get_animation_list().size(), " first=", Array(ap.get_animation_list()).slice(0, 6))
		var aabb := AABB()
		for m in n.find_children("*", "MeshInstance3D", true, false):
			print("  mesh ", m.name, " aabb ", m.get_aabb(), " skin ", m.skin != null)
		n.free()
	quit()
