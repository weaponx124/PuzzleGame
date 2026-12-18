@tool
class_name PanelFrame
extends Node3D
## A moulded frame of four bevelled strips around a rectangle (facing +Z): puts a proper edge on
## wall panels, signs and notes so they don't read as flat boards. Centred on this node.

@export var size := Vector2(0.5, 0.6):
	set(v):
		size = v
		_rebuild()
@export var width := 0.035:
	set(v):
		width = v
		_rebuild()
@export var depth := 0.02:
	set(v):
		depth = v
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
			c.free()
	var w := width
	var h := size / 2.0
	var bevel := minf(w, depth) * 0.35
	for spec: Array in [
		[Vector3(0, h.y - w / 2, 0), Vector3(size.x, w, depth)],
		[Vector3(0, -h.y + w / 2, 0), Vector3(size.x, w, depth)],
		[Vector3(-h.x + w / 2, 0, 0), Vector3(w, size.y - 2 * w, depth)],
		[Vector3(h.x - w / 2, 0, 0), Vector3(w, size.y - 2 * w, depth)],
	]:
		var m := BevelBoxMesh.new()
		m.size = spec[1]
		m.bevel = bevel
		m.material = material
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.position = spec[0]
		mi.set_meta(&"generated", true)
		add_child(mi)
