class_name PipeTile
extends PuzzlePart
## One tile of a PipeGrid. Click to turn it a quarter turn clockwise; nudge turns it either
## way. Its hub glows once water reaches it.

var grid: PipeGrid
var cell := Vector2i.ZERO
var base_mask := 0
var turns := 0
var fixed := false
var edge := 0.1

var _pipes: Node3D
var _hub_mat: StandardMaterial3D
var _tween: Tween
var _wet := false

const PIPE_MAT := preload("res://materials/copper.tres")
const PLATE_MAT := preload("res://materials/iron_painted.tres")
const FIXED_MAT := preload("res://materials/brass_dark.tres")


func _ready() -> void:
	var plate := MeshInstance3D.new()
	var box := BevelBoxMesh.new()
	box.size = Vector3(edge * 0.95, edge * 0.95, 0.012)
	box.bevel = edge * 0.04
	box.material = FIXED_MAT if fixed else PLATE_MAT
	plate.mesh = box
	plate.position.z = 0.006
	add_child(plate)
	_pipes = Node3D.new()
	_pipes.name = "Pipes"
	_pipes.position.z = 0.022
	add_child(_pipes)
	var r := edge * 0.13
	for side: int in [PipeGrid.N, PipeGrid.E, PipeGrid.S, PipeGrid.W]:
		if not (base_mask & side):
			continue
		var m := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = r
		cyl.bottom_radius = r
		cyl.height = edge * 0.5
		cyl.radial_segments = 16
		cyl.material = PIPE_MAT
		m.mesh = cyl
		match side:
			PipeGrid.N: m.position = Vector3(0, edge * 0.25, 0)
			PipeGrid.S: m.position = Vector3(0, -edge * 0.25, 0)
			PipeGrid.E:
				m.position = Vector3(edge * 0.25, 0, 0)
				m.rotation_degrees.z = 90
			PipeGrid.W:
				m.position = Vector3(-edge * 0.25, 0, 0)
				m.rotation_degrees.z = 90
		_pipes.add_child(m)
		# A flange where the pipe meets the next tile.
		var fl := MeshInstance3D.new()
		var fc := CylinderMesh.new()
		fc.top_radius = r * 1.35
		fc.bottom_radius = r * 1.35
		fc.height = edge * 0.05
		fc.radial_segments = 16
		fc.material = PIPE_MAT
		fl.mesh = fc
		fl.position = m.position * 1.8
		fl.rotation_degrees = m.rotation_degrees
		_pipes.add_child(fl)
	if base_mask != 0:
		var hub := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = r * 1.6
		sm.height = r * 3.2
		sm.material = PIPE_MAT
		hub.mesh = sm
		_pipes.add_child(hub)
		# The sight glass on the hub: dark when dry, glowing water-blue when wet.
		var glass := MeshInstance3D.new()
		var gc := CylinderMesh.new()
		gc.top_radius = r * 0.95
		gc.bottom_radius = r * 0.95
		gc.height = 0.004
		gc.radial_segments = 20
		_hub_mat = StandardMaterial3D.new()
		_hub_mat.albedo_color = Color(0.05, 0.07, 0.08)
		_hub_mat.roughness = 0.1
		_hub_mat.emission = Color(0.25, 0.7, 1.0)
		_hub_mat.emission_energy_multiplier = 0.0
		gc.material = _hub_mat
		glass.mesh = gc
		glass.rotation_degrees.x = 90
		glass.position.z = r * 1.55
		_pipes.add_child(glass)
	if not fixed:
		var body := StaticBody3D.new()
		body.collision_layer = 2
		body.collision_mask = 0
		var shape := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(edge * 0.95, edge * 0.95, 0.05)
		shape.shape = bs
		shape.position.z = 0.025
		body.add_child(shape)
		add_child(body)
	show_turns(false)


func mask() -> int:
	return PipeGrid.turn_mask(base_mask, turns)


func get_hint(player: Node) -> String:
	if fixed or not can_use():
		return ""
	return glyph(player) + "Turn"


func press(_player: Node) -> void:
	grid.turn_tile(self, 1)


func nudge(_player: Node, steps: int) -> void:
	grid.turn_tile(self, signi(steps))


func show_turns(animate: bool) -> void:
	if _pipes == null:
		return
	var target := -turns * PI / 2
	if _tween:
		_tween.kill()
	if not animate or not is_inside_tree():
		_pipes.rotation.z = target
		return
	# Always turn the short way round (3 -> 0 is a quarter turn, not three).
	var from := _pipes.rotation.z
	while target - from > PI:
		target -= TAU
	while from - target > PI:
		target += TAU
	_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_pipes, "rotation:z", target, 0.18)


func set_wet(on: bool) -> void:
	if _hub_mat == null or on == _wet:
		return
	_wet = on
	_hub_mat.albedo_color = Color(0.2, 0.45, 0.6) if on else Color(0.05, 0.07, 0.08)
	_hub_mat.emission_energy_multiplier = 1.6 if on else 0.0
