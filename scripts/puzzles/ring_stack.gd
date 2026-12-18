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
## Ring faces, outermost first, repeating. Engraved letters are dark on light rings and light
## on dark ones.
@export var ring_materials: Array[Material] = [
	preload("res://materials/brass.tres"), preload("res://materials/brass_dark.tres")]
@export var rim_material: Material = preload("res://materials/brass.tres")

const SERIF := preload("res://assets/fonts/LibreBaskerville-Regular.ttf")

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
	pm.size = Vector3(0.02, 0.02, 0.008)
	pm.material = rim_material
	pointer.mesh = pm
	pointer.rotation_degrees.z = 180
	pointer.position = Vector3(0, outer_radius + 0.012, 0.01 + rings.size() * 0.006)
	pointer.set_meta(&"generated", true)
	add_child(pointer)
	# Fixed bezel around the whole stack.
	var bezel := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = outer_radius - 0.002
	tm.outer_radius = outer_radius + 0.012
	tm.rings = 64
	tm.ring_segments = 12
	tm.material = rim_material
	bezel.mesh = tm
	bezel.rotation_degrees.x = 90
	bezel.position.z = 0.002
	bezel.set_meta(&"generated", true)
	add_child(bezel)
	for i in rings.size():
		var r_out := outer_radius - i * ring_width
		var dial := Dial.new()
		dial.name = "Ring%d" % (i + 1)
		dial.set_meta(&"generated", true)
		dial.symbols = rings[i]
		dial.labels_on_knob = true
		dial.label_radius = r_out - ring_width * 0.5
		dial.label_size = 60
		dial.label_font = SERIF
		var face: Material = ring_materials[i % ring_materials.size()]
		dial.label_color = Color(0.12, 0.08, 0.04) if i % 2 == 0 else Color(0.95, 0.86, 0.62)
		var knob := Node3D.new()
		knob.name = "Knob"
		dial.add_child(knob)
		var mesh := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = r_out
		cyl.bottom_radius = r_out
		cyl.height = 0.006
		cyl.radial_segments = 48
		cyl.material = face
		mesh.mesh = cyl
		mesh.rotation_degrees.x = 90
		knob.add_child(mesh)
		# A thin raised rim on each ring's outer edge, so the rings read as separate pieces.
		var rim := MeshInstance3D.new()
		var rt := TorusMesh.new()
		rt.inner_radius = r_out - 0.004
		rt.outer_radius = r_out
		rt.rings = 64
		rt.ring_segments = 8
		rt.material = rim_material
		rim.mesh = rt
		rim.rotation_degrees.x = 90
		rim.position.z = 0.003
		knob.add_child(rim)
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
