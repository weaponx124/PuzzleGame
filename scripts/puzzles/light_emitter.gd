class_name LightEmitter
extends Node3D
## Shines a beam along its local -Z. The beam bounces off Mirrors and lights LightTargets;
## walls and people block it. Uses physics layers 1 (world) and 3 (light).

const LIGHT_MASK := 1 | 4

@export var max_bounces := 8
@export var max_length := 20.0
@export var color := Color(1.0, 0.85, 0.45)
@export var requires_flag: StringName  ## Beam is off until this flag is set.

var segments: Array[PackedVector3Array] = []  ## For tests: [from, to] pairs this frame.
var lit_target: Node = null

var _beams: Array[MeshInstance3D] = []
var _mat: StandardMaterial3D


func _ready() -> void:
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.albedo_color = Color(color, 0.8)
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mat.emission_enabled = true
	_mat.emission = color
	_mat.emission_energy_multiplier = 4.0


func is_on() -> bool:
	return requires_flag == &"" or bool(GameState.get_flag(requires_flag))


func _physics_process(_delta: float) -> void:
	trace()


func trace() -> void:
	segments.clear()
	lit_target = null
	if is_on():
		var space := get_world_3d().direct_space_state
		var from := global_position
		var dir := -global_basis.z.normalized()
		var exclude: Array[RID] = []
		var remaining := max_length
		var bounces := 0
		var panes := 0
		while bounces <= max_bounces and panes < 8:
			var to := from + dir * remaining
			var q := PhysicsRayQueryParameters3D.create(from, to, LIGHT_MASK, exclude)
			q.collide_with_areas = true
			var hit := space.intersect_ray(q)
			if hit.is_empty():
				segments.append(PackedVector3Array([from, to]))
				break
			var p: Vector3 = hit.position
			segments.append(PackedVector3Array([from, p]))
			remaining -= from.distance_to(p)
			# Clear glass (a body with metadata clear_glass = true) lets the beam straight through.
			if hit.collider is Object and (hit.collider as Object).get_meta(&"clear_glass", false):
				panes += 1
				from = p + dir * 0.01
				exclude.append(hit.rid)
				continue
			var owner_node := _owner_of(hit.collider)
			if owner_node is Mirror:
				var n: Vector3 = (owner_node as Mirror).normal()
				if dir.dot(n) > 0.0:
					n = -n
				dir = (dir - 2.0 * dir.dot(n) * n).normalized()
				dir.y = 0.0  # keep beams level: puzzles are laid out on a plane
				dir = dir.normalized()
				from = p + dir * 0.01
				exclude = [hit.rid]
				bounces += 1
				continue
			if owner_node is LightTarget:
				lit_target = owner_node
				(owner_node as LightTarget).receive_light()
			break
	_draw_beams()


func _owner_of(n: Node) -> Node:
	while n != null:
		if n is Mirror or n is LightTarget:
			return n
		n = n.get_parent()
	return null


func _draw_beams() -> void:
	while _beams.size() < segments.size():
		var mi := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.011
		cyl.bottom_radius = 0.011
		cyl.height = 1.0
		cyl.radial_segments = 6
		cyl.rings = 1
		cyl.material = _mat
		mi.mesh = cyl
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.top_level = true
		add_child(mi)
		_beams.append(mi)
	for i in _beams.size():
		var mi := _beams[i]
		if i >= segments.size():
			mi.visible = false
			continue
		var a := segments[i][0]
		var b := segments[i][1]
		var length := a.distance_to(b)
		mi.visible = length > 0.001
		if not mi.visible:
			continue
		var y := (b - a) / length
		var x := y.cross(Vector3.UP if absf(y.y) < 0.99 else Vector3.RIGHT).normalized()
		var z := x.cross(y)
		mi.global_transform = Transform3D(Basis(x, y * length, z), (a + b) * 0.5)
