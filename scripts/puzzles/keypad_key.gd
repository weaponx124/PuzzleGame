class_name KeypadKey
extends PuzzlePart
## One key of a Keypad. Built by the Keypad.

var symbol := "1"
var keypad: Keypad

var _cap: Node3D
var _tween: Tween


func _ready() -> void:
	_cap = Node3D.new()
	add_child(_cap)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.026, 0.026, 0.008)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.8, 0.62, 0.34) if symbol.is_valid_int() else Color(0.3, 0.12, 0.08)
	mat.metallic = 0.7
	mat.roughness = 0.35
	box.material = mat
	mesh.mesh = box
	mesh.position.z = 0.004
	_cap.add_child(mesh)
	var l := Label3D.new()
	l.text = symbol
	l.font_size = 48
	l.pixel_size = 0.0003
	l.outline_size = 0
	l.modulate = Color(0.12, 0.08, 0.05) if symbol.is_valid_int() else Color(0.95, 0.85, 0.6)
	l.position.z = 0.0085
	_cap.add_child(l)
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.03, 0.03, 0.016)
	shape.shape = bs
	shape.position.z = 0.006
	body.add_child(shape)
	add_child(body)


func get_hint(player: Node) -> String:
	match symbol:
		"✕":
			return glyph(player) + "Clear"
		"✓":
			return glyph(player) + "Enter"
	return glyph(player) + symbol


func press(player: Node) -> void:
	Sfx.play_at(&"tick", self, -2.0)
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_cap, "position:z", -0.004, 0.04)
	_tween.tween_property(_cap, "position:z", 0.0, 0.08)
	keypad.key_pressed(symbol, player)
