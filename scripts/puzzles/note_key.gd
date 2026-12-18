class_name NoteKey
extends PuzzlePart
## One key of a NoteKeys row: click, or nudge while it's under the cursor, to play it.

var index := 0
var keys: NoteKeys

var _cap: Node3D
var _tween: Tween


func _ready() -> void:
	var gem: Array = NoteKeys.GEMS[index]
	_cap = Node3D.new()
	add_child(_cap)
	var w := keys.key_spacing * 0.86
	var mesh := MeshInstance3D.new()
	var box := BevelBoxMesh.new()
	box.size = Vector3(w, 0.022, 0.15)
	box.bevel = 0.004
	var mat := StandardMaterial3D.new()
	mat.albedo_color = (gem[1] as Color).lerp(Color(0.95, 0.92, 0.85), 0.15)
	mat.roughness = 0.25
	mat.clearcoat_enabled = true
	box.material = mat
	mesh.mesh = box
	mesh.position = Vector3(0, 0.011, 0.075)
	_cap.add_child(mesh)
	var inlay := MeshInstance3D.new()
	var dot := CylinderMesh.new()
	dot.top_radius = w * 0.18
	dot.bottom_radius = w * 0.18
	dot.height = 0.003
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.85, 0.65, 0.32)
	dmat.metallic = 0.9
	dmat.roughness = 0.3
	dot.material = dmat
	inlay.mesh = dot
	inlay.position = Vector3(0, 0.023, 0.12)
	_cap.add_child(inlay)
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(w, 0.04, 0.15)
	shape.shape = bs
	shape.position = Vector3(0, 0.015, 0.075)
	body.add_child(shape)
	add_child(body)


func get_hint(player: Node) -> String:
	return glyph(player) + "Play the %s key" % String(NoteKeys.GEMS[index][0]).to_lower()


func press(player: Node) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_cap, "rotation_degrees:x", 4.0, 0.05)
	_tween.tween_property(_cap, "rotation_degrees:x", 0.0, 0.15)
	keys.key_pressed(index, player)


func nudge(player: Node, _steps: int) -> void:
	press(player)
