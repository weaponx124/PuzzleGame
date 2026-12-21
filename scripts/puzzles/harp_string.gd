class_name HarpString
extends PuzzlePart
## One string of a HarpStrings: click, or nudge while it's under the cursor, to pluck it.

var index := 0
var strings: HarpStrings

var _mesh: MeshInstance3D
var _tween: Tween


func _ready() -> void:
	var a: Vector3 = strings.bottoms[index]
	var b: Vector3 = strings.tops[index]
	var length := a.distance_to(b)
	position = (a + b) * 0.5
	var up := (b - a).normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	basis = Basis(side, up, side.cross(up))
	_mesh = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = strings.radius
	cyl.bottom_radius = strings.radius
	cyl.height = length
	cyl.radial_segments = 6
	cyl.rings = 1
	var mat := StandardMaterial3D.new()
	var col: Color = strings.colors[index] if index < strings.colors.size() else Color(0.85, 0.7, 0.4)
	mat.albedo_color = col
	mat.metallic = 0.5
	mat.roughness = 0.35
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 0.15
	cyl.material = mat
	_mesh.mesh = cyl
	add_child(_mesh)
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.035, length, 0.035)  # fatter than the string, easy to hit
	shape.shape = bs
	body.add_child(shape)
	add_child(body)


func get_hint(player: Node) -> String:
	return glyph(player) + "Pluck the %s" % strings.string_name(index)


func press(player: Node) -> void:
	shiver()
	strings.pluck(index, player)


func shiver() -> void:
	if _tween:
		_tween.kill()
	_mesh.position = Vector3.ZERO
	_tween = create_tween()
	for k in 6:
		var amp := 0.006 * (1.0 - k / 6.0) * (1 if k % 2 == 0 else -1)
		_tween.tween_property(_mesh, "position:x", amp, 0.035)
	_tween.tween_property(_mesh, "position:x", 0.0, 0.035)


func nudge(player: Node, _steps: int) -> void:
	press(player)
