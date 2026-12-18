@tool
class_name Rivets
extends MultiMeshInstance3D
## Rivet heads around a rectangle (facing +Z), for iron doors, plates and strongboxes.
## One draw call however many rivets.

@export var size := Vector2(1.0, 2.0):
	set(v):
		size = v
		_rebuild()
@export var spacing := 0.12:
	set(v):
		spacing = v
		_rebuild()
@export var radius := 0.012:
	set(v):
		radius = v
		_rebuild()
@export var material: Material:
	set(v):
		material = v
		_rebuild()


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	var head := SphereMesh.new()
	head.radius = radius
	head.height = radius * 1.2  # a flattened dome
	head.radial_segments = 12
	head.rings = 4
	head.material = material
	var points: Array[Vector3] = []
	var h := size / 2.0
	var nx := maxi(1, roundi(size.x / spacing))
	var ny := maxi(1, roundi(size.y / spacing))
	for i in nx + 1:
		var x := -h.x + size.x * i / nx
		points.append(Vector3(x, h.y, 0))
		points.append(Vector3(x, -h.y, 0))
	for j in range(1, ny):
		var y := -h.y + size.y * j / ny
		points.append(Vector3(-h.x, y, 0))
		points.append(Vector3(h.x, y, 0))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = head
	mm.instance_count = points.size()
	for k in points.size():
		mm.set_instance_transform(k, Transform3D(Basis(), points[k]))
	multimesh = mm
