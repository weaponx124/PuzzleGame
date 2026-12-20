class_name Spot
extends PuzzlePart
## One difference on a SpotDifference picture: a round hotspot of `radius` (built in code: a
## hitbox, and the red ink ring that appears when it's found).

@export var radius := 0.04

var is_found := false
var _ring: MeshInstance3D


func _ready() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = radius
	cyl.height = 0.02
	shape.shape = cyl
	shape.rotation_degrees = Vector3(90, 0, 0)
	body.add_child(shape)
	add_child(body)
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = radius * 0.86
	torus.outer_radius = radius
	torus.rings = 32
	torus.ring_segments = 6
	var sd := _owner_picture()
	if sd and sd.ring_material:
		torus.material = sd.ring_material
	else:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.85, 0.08, 0.06)
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		torus.material = m
	_ring.mesh = torus
	_ring.rotation_degrees = Vector3(90, 0, 0)
	_ring.scale = Vector3(1, 0.2, 1)
	_ring.visible = false
	add_child(_ring)


func is_pickable() -> bool:
	return enabled and not is_found


func get_hint(player: Node) -> String:
	return glyph(player) + "Circle a difference"


func press(player: Node) -> void:
	if is_found:
		return
	var sd := _owner_picture()
	if sd and not sd.allow(player):
		return
	mark(true)
	if sd:
		sd.spot_found(self)


func nudge(player: Node, _steps: int) -> void:
	press(player)


func mark(animate: bool) -> void:
	is_found = true
	if _ring == null:
		await ready
	_ring.visible = true
	if animate:
		Sfx.play_at(&"spot_found", self)
		_ring.scale = Vector3(0.2, 0.05, 0.2)
		create_tween().tween_property(_ring, "scale", Vector3(1, 0.2, 1), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _owner_picture() -> SpotDifference:
	var p := get_parent()
	while p and not p is SpotDifference:
		p = p.get_parent()
	return p as SpotDifference
