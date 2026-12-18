extends SceneTree
## Print the size and origin offset of every imported model in assets/models (for placing props).
## godot --headless --path . --script tools/model_bounds.gd


func _init() -> void:
	for dir in DirAccess.get_directories_at("res://assets/models"):
		for f in DirAccess.get_files_at("res://assets/models/" + dir):
			if f.ends_with(".glb") or f.ends_with(".gltf"):
				var scene: PackedScene = load("res://assets/models/%s/%s" % [dir, f])
				var n := scene.instantiate()
				var box := AABB()
				var first := true
				for m in n.find_children("*", "MeshInstance3D", true, false):
					var mi := m as MeshInstance3D
					var b := _xform_to(mi, n) * mi.get_aabb()
					box = b if first else box.merge(b)
					first = false
				print("%-16s size %s  min %s" % [dir, box.size.snapped(Vector3.ONE * 0.001), box.position.snapped(Vector3.ONE * 0.001)])
				n.free()
	quit()


func _xform_to(node: Node3D, top: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	var cur: Node = node
	while cur != null and cur != top:
		if cur is Node3D:
			t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	if top is Node3D:
		t = (top as Node3D).transform * t
	return t
