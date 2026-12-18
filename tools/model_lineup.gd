extends SceneTree
## Render every model in assets/models side by side, each scaled to about 1 m, seen from +Z
## (the direction props should face). Saves captures/lineup.png. Needs a renderer:
## xvfb-run -a godot --path . --rendering-driver vulkan --script tools/model_lineup.gd

var _frames := 0
var _labels := []


func _init() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.25, 0.25, 0.27)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.6, 0.6)
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	world.add_child(sun)
	var x := 0.0
	for dir in DirAccess.get_directories_at("res://assets/models"):
		for f in DirAccess.get_files_at("res://assets/models/" + dir):
			if not (f.ends_with(".glb") or f.ends_with(".gltf")):
				continue
			var n: Node3D = (load("res://assets/models/%s/%s" % [dir, f]) as PackedScene).instantiate()
			var holder := Node3D.new()
			holder.add_child(n)
			world.add_child(holder)
			var box := _bounds(n)
			var s := 1.0 / maxf(box.size.x, maxf(box.size.y, box.size.z))
			holder.scale = Vector3.ONE * s
			var col := int(x) % 5
			var row := int(x) / 5
			var at := Vector3(col * 1.3, -row * 1.5, 0)
			holder.position = at - (box.get_center() - Vector3(0, box.size.y * 0.5, 0)) * s
			var l := Label3D.new()
			l.text = dir
			l.pixel_size = 0.0025
			l.position = at + Vector3(0, -0.15, 0.5)
			world.add_child(l)
			x += 1.0
	var cam := Camera3D.new()
	cam.position = Vector3(2.6, -0.4, 5.2)
	world.add_child(cam)
	cam.look_at(Vector3(2.6, -0.4, 0))
	cam.current = true


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 30:
		root.get_texture().get_image().save_png("res://captures/lineup.png")
		return true
	return false


func _bounds(n: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var t := Transform3D.IDENTITY
		var cur: Node = mi
		while cur != null and cur != n.get_parent():
			if cur is Node3D:
				t = (cur as Node3D).transform * t
			cur = cur.get_parent()
		var b := t * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box
