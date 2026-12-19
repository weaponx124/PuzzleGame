class_name TiltMaze
extends Node3D
## A marble maze in a box lid, built in code. Tilt it north, east, south or west (the four
## `TiltKnob`s round its rim: click, or nudge) and the marble rolls until it hits a wall.
## Roll it into the hole and `solved_flag` is set. `layout` is one string per row, top (north,
## local -Z) first: `#` wall, `.` floor, `o` the marble's start, `x` the hole.

signal solved

const DIRS := {"N": Vector2i(0, -1), "E": Vector2i(1, 0), "S": Vector2i(0, 1), "W": Vector2i(-1, 0)}

@export var layout: PackedStringArray = ["#####", "#o.x#", "#####"]
@export var cell := 0.05
@export var solved_flag: StringName
@export var wall_material: Material
@export var floor_material: Material

var marble_cell := Vector2i.ZERO
var start_cell := Vector2i.ZERO
var hole_cell := Vector2i.ZERO
var is_solved := false
var rolling := false
var moves := 0
var marble: MeshInstance3D
var _board: Node3D


func _ready() -> void:
	add_to_group(&"persist")
	_board = Node3D.new()
	_board.name = "Board"
	add_child(_board)
	var rows := layout.size()
	var cols := 0
	for r in layout:
		cols = maxi(cols, r.length())
	var base := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(cols * cell, cell * 0.3, rows * cell)
	bm.material = floor_material
	base.mesh = bm
	base.position = Vector3(0, -cell * 0.15, 0)
	_board.add_child(base)
	var wall := BoxMesh.new()
	wall.size = Vector3(cell, cell * 0.7, cell)
	wall.material = wall_material
	for y in rows:
		for x in cols:
			var ch := layout[y].substr(x, 1) if x < layout[y].length() else "#"
			if ch == "#":
				var w := MeshInstance3D.new()
				w.mesh = wall
				w.position = cell_pos(Vector2i(x, y)) + Vector3(0, cell * 0.35, 0)
				_board.add_child(w)
			elif ch == "o":
				start_cell = Vector2i(x, y)
			elif ch == "x":
				hole_cell = Vector2i(x, y)
	var hole := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = cell * 0.42
	hm.bottom_radius = cell * 0.42
	hm.height = 0.002
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.02, 0.02, 0.02)
	hm.material = dark
	hole.mesh = hm
	hole.position = cell_pos(hole_cell) + Vector3(0, 0.001, 0)
	_board.add_child(hole)
	marble = MeshInstance3D.new()
	marble.name = "Marble"
	var sm := SphereMesh.new()
	sm.radius = cell * 0.36
	sm.height = cell * 0.72
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.75, 0.85, 1.0)
	glass.metallic = 0.6
	glass.roughness = 0.08
	sm.material = glass
	marble.mesh = sm
	_board.add_child(marble)
	is_solved = solved_flag != &"" and bool(GameState.get_flag(solved_flag))
	marble_cell = hole_cell if is_solved else start_cell
	_place_marble()


func cell_pos(c: Vector2i) -> Vector3:
	var rows := layout.size()
	var cols := layout[0].length()
	return Vector3((c.x - (cols - 1) * 0.5) * cell, 0, (c.y - (rows - 1) * 0.5) * cell)


func is_wall(c: Vector2i) -> bool:
	if c.y < 0 or c.y >= layout.size() or c.x < 0 or c.x >= layout[c.y].length():
		return true
	return layout[c.y].substr(c.x, 1) == "#"


## Where the marble stops rolling from `from` in direction `d`: at a wall, or in the hole.
func slide_end(from: Vector2i, d: Vector2i) -> Vector2i:
	var c := from
	while not is_wall(c + d):
		c += d
		if c == hole_cell:
			break
	return c


## Tilt the board toward "N", "E", "S" or "W". Returns true if the marble moved.
func tilt(dir: String) -> bool:
	if is_solved or rolling or not DIRS.has(dir):
		return false
	var d: Vector2i = DIRS[dir]
	var end := slide_end(marble_cell, d)
	var t := create_tween()
	t.tween_property(_board, "rotation_degrees", Vector3(d.y * 6.0, 0, -d.x * 6.0), 0.12)
	if end == marble_cell:
		t.tween_property(_board, "rotation_degrees", Vector3.ZERO, 0.15)
		Sfx.play_at(&"tick", self, -8.0)
		return false
	rolling = true
	moves += 1
	var dist := float((end - marble_cell).length())
	marble_cell = end
	t.set_parallel(false)
	t.tween_property(marble, "position", cell_pos(end) + Vector3(0, cell * 0.36, 0), 0.07 * dist + 0.05)
	t.tween_property(_board, "rotation_degrees", Vector3.ZERO, 0.15)
	t.tween_callback(_landed)
	Sfx.play_at(&"slide", self, -10.0)
	return true


func _landed() -> void:
	rolling = false
	Sfx.play_at(&"tick", self, -4.0)
	if marble_cell == hole_cell and not is_solved:
		is_solved = true
		var t := create_tween()
		t.tween_property(marble, "position:y", -cell * 0.2, 0.25)
		Sfx.play_at(&"unlock", self)
		if solved_flag != &"":
			GameState.set_flag(solved_flag, true)
		solved.emit()


## Back to the start (the R knob, or after a save).
func reset_marble() -> void:
	if is_solved or rolling:
		return
	marble_cell = start_cell
	_place_marble()


func _place_marble() -> void:
	marble.position = cell_pos(marble_cell) + Vector3(0, cell * (0.36 if not is_solved else -0.2), 0)


func save_state() -> Dictionary:
	return {"cell": [marble_cell.x, marble_cell.y]}


func load_state(d: Dictionary) -> void:
	var c: Array = d.get("cell", [])
	if c.size() == 2 and not is_solved:
		marble_cell = Vector2i(int(c[0]), int(c[1]))
		_place_marble()
