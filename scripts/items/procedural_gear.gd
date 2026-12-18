@tool
class_name ProceduralGear
extends Node3D
## Simple gear mesh (disc + teeth) built in code, facing +Z. Used for items and clockwork.

@export var radius := 0.045:
	set(v):
		radius = v
		_rebuild()
@export var teeth := 12:
	set(v):
		teeth = v
		_rebuild()
@export var thickness := 0.01:
	set(v):
		thickness = v
		_rebuild()
@export var material: Material:
	set(v):
		material = v
		_rebuild()


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	for c in get_children():
		if c.has_meta(&"generated"):
			c.queue_free()
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = thickness
	disc.radial_segments = maxi(teeth * 2, 16)
	disc.material = material
	_add(disc, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO))
	var hub := CylinderMesh.new()
	hub.top_radius = radius * 0.25
	hub.bottom_radius = radius * 0.25
	hub.height = thickness * 1.8
	hub.material = material
	_add(hub, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO))
	var tooth := BoxMesh.new()
	tooth.size = Vector3(radius * 0.22, radius * 0.3, thickness)
	tooth.material = material
	for i in teeth:
		var a := TAU * i / teeth
		var b := Basis(Vector3.BACK, -a)
		_add(tooth, Transform3D(b, b * Vector3(0, radius + radius * 0.1, 0)))


func _add(mesh: Mesh, xform: Transform3D) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.transform = xform
	mi.set_meta(&"generated", true)
	add_child(mi)
