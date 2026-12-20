@tool
class_name GearVisual
extends Node3D
## A brass gear built from code: a disc with a hub and `teeth` square teeth round its rim, lying
## in the XY plane (its axle along Z). Used by the gear items and the gear board.

@export var radius := 0.06:
	set(v):
		radius = v
		_rebuild()
@export var thickness := 0.014
@export var material: Material

const TOOTH := 0.012  ## How far a tooth sticks out past the pitch circle (half in, half out).


func _ready() -> void:
	_rebuild()


## Teeth scale with size, so meshing gears look right whatever their radii.
func teeth() -> int:
	return maxi(8, int(round(radius * TAU / 0.026)))


func _rebuild() -> void:
	if not is_inside_tree():
		return
	for c in get_children():
		if c.has_meta(&"gear_part"):
			c.queue_free()
	var mat := material if material else preload("res://materials/brass.tres")
	var disc := CylinderMesh.new()
	disc.top_radius = radius - TOOTH * 0.5
	disc.bottom_radius = disc.top_radius
	disc.height = thickness
	disc.radial_segments = 40
	disc.material = mat
	_add(disc, Vector3.ZERO, Vector3(90, 0, 0))
	var hub := CylinderMesh.new()
	hub.top_radius = minf(0.016, radius * 0.35)
	hub.bottom_radius = hub.top_radius
	hub.height = thickness * 1.8
	hub.radial_segments = 16
	hub.material = preload("res://materials/brass_dark.tres")
	_add(hub, Vector3.ZERO, Vector3(90, 0, 0))
	var n := teeth()
	var tooth := BoxMesh.new()
	tooth.size = Vector3(TOOTH * 1.6, TOOTH * 1.3, thickness)
	tooth.material = mat
	for i in n:
		var a := TAU * i / n
		var mi := _add(tooth, Vector3(cos(a), sin(a), 0) * (radius - TOOTH * 0.1), Vector3(0, 0, rad_to_deg(a)))
		mi.name = "Tooth%d" % i
	# Spokes' holes suggested by a darker ring.
	if radius > 0.05:
		var ring := TorusMesh.new()
		ring.inner_radius = radius * 0.45
		ring.outer_radius = radius * 0.6
		ring.rings = 32
		ring.ring_segments = 6
		ring.material = preload("res://materials/brass_dark.tres")
		var r := _add(ring, Vector3(0, 0, thickness * 0.3), Vector3(90, 0, 0))
		r.scale = Vector3(1, 0.15, 1)


func _add(m: Mesh, pos: Vector3, rot: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.position = pos
	mi.rotation_degrees = rot
	mi.set_meta(&"gear_part", true)
	add_child(mi)
	return mi
