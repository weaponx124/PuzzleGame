@tool
class_name RingStack
extends Node3D
## Concentric turning rings (cipher wheel / combination rings), built in code.
## Each ring is a Dial with its letters on the ring; a fixed pointer marks the top.
## Inner rings sit slightly in front so the cursor always picks the ring it's over.
## Pair with a CodeLock (dials_root = this node) to make it a puzzle.

@export var rings: Array[PackedStringArray] = [
	PackedStringArray(["A", "B", "C", "D", "E", "F", "G", "H"]),
]
@export var outer_radius := 0.16
@export var ring_width := 0.04
@export var ring_colors: PackedColorArray = [Color(0.55, 0.38, 0.18), Color(0.35, 0.22, 0.12), Color(0.62, 0.48, 0.25)]

var built := false


func _ready() -> void:
	if not built:
		_build()


func _build() -> void:
	built = true
	for c in get_children():
		if c.has_meta(&"generated"):
			c.free()
	var pointer := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(0.018, 0.016, 0.006)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.9, 0.9, 0.85)
	pmat.emission_enabled = true
	pmat.emission = Color(1, 0.95, 0.8)
	pmat.emission_energy_multiplier = 0.3
	pm.material = pmat
	pointer.mesh = pm
	pointer.rotation_degrees.z = 180
	pointer.position = Vector3(0, outer_radius + 0.012, 0.01 + rings.size() * 0.006)
	pointer.set_meta(&"generated", true)
	add_child(pointer)
	for i in rings.size():
		var r_out := outer_radius - i * ring_width
		var dial := Dial.new()
		dial.name = "Ring%d" % (i + 1)
		dial.set_meta(&"generated", true)
		dial.symbols = rings[i]
		dial.labels_on_knob = true
		dial.label_radius = r_out - ring_width * 0.5
		dial.label_size = 56
		var knob := Node3D.new()
		knob.name = "Knob"
		dial.add_child(knob)
		var mesh := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = r_out
		cyl.bottom_radius = r_out
		cyl.height = 0.006
		cyl.radial_segments = 48
		var mat := StandardMaterial3D.new()
		mat.albedo_color = ring_colors[i % ring_colors.size()]
		mat.metallic = 0.6
		mat.roughness = 0.4
		cyl.material = mat
		mesh.mesh = cyl
		mesh.rotation_degrees.x = 90
		knob.add_child(mesh)
		var labels := Node3D.new()
		labels.name = "Labels"
		labels.position.z = 0.0035
		knob.add_child(labels)
		var body := StaticBody3D.new()
		body.name = "Hitbox"
		body.collision_layer = 2
		body.collision_mask = 0
		var shape := CollisionShape3D.new()
		var cs := CylinderShape3D.new()
		cs.radius = r_out
		cs.height = 0.006
		shape.shape = cs
		shape.rotation_degrees.x = 90
		body.add_child(shape)
		dial.add_child(body)
		dial.position.z = i * 0.006
		add_child(dial)
