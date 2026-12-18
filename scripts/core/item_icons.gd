extends Node
## Autoload "ItemIcons": renders each ItemDef's model once into a small transparent
## texture for the inventory panel and hotbar. Icons are cached by item id.

const SIZE := 160

var _icons: Dictionary = {}  # StringName id -> Texture2D


## The icon for an item, or null if it has no model. Ready a frame or two after the first call.
func icon(item: ItemDef) -> Texture2D:
	if item == null or item.model == null:
		return null
	if _icons.has(item.id):
		return _icons[item.id]
	var vp := SubViewport.new()
	vp.size = Vector2i(SIZE, SIZE)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)

	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.72, 0.68)
	env.environment.ambient_light_energy = 0.9
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	vp.add_child(env)

	var model := item.model.instantiate() as Node3D
	vp.add_child(model)
	var box := _bounds(model)
	var centre := box.get_center()
	var radius := maxf(box.size.length() * 0.5, 0.01)

	var key := DirectionalLight3D.new()
	key.light_energy = 1.3
	vp.add_child(key)
	key.look_at_from_position(Vector3(1.0, 2.0, 2.0), Vector3.ZERO)
	var rim := DirectionalLight3D.new()
	rim.light_energy = 0.5
	rim.light_color = Color(0.8, 0.85, 1.0)
	vp.add_child(rim)
	rim.look_at_from_position(Vector3(-1.5, 0.5, -1.5), Vector3.ZERO)

	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = radius * 2.1
	cam.near = 0.001
	cam.far = radius * 10.0
	vp.add_child(cam)
	var dir := Vector3(0.45, 0.55, 1.0).normalized()  # models face +Z: a three-quarter view from above
	cam.look_at_from_position(centre + dir * radius * 4.0, centre)
	cam.current = true

	var tex := vp.get_texture()
	_icons[item.id] = tex
	return tex


static func _bounds(root: Node3D) -> AABB:
	var box := AABB()
	var first := true
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		var vi := n as VisualInstance3D
		if vi == null or n is Light3D:
			continue
		var local := (root.global_transform.affine_inverse() * vi.global_transform) * vi.get_aabb()
		if first:
			box = local
			first = false
		else:
			box = box.merge(local)
	return box
