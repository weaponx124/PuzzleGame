class_name PipeGrid
extends Node3D
## A panel of pipe tiles, built in code. Click or nudge a tile to turn it a quarter turn.
## Water comes in at `source_cell` through its `source_side` once `water_flag` is set,
## runs through every tile joined to it, and the puzzle is solved when it leaves through
## `sink_cell`'s `sink_side`. Tiles the water reaches light up, so players see how far it gets.
##
## `layout` is one string per row, top first, one letter per tile:
##   I straight, L corner, T tee, + cross, space or . nothing.
##   Lower case (i, l, t) is a fixed tile that can't be turned.
## `rotations` gives each tile's starting quarter turns, clockwise, row by row.
## Sides are bit flags: N = 1, E = 2, S = 4, W = 8.

signal solved

const N := 1
const E := 2
const S := 4
const W := 8
const SHAPES := {"I": N | S, "L": N | E, "T": E | S | W, "+": N | E | S | W}

@export var layout: PackedStringArray = ["LI", "IL"]
@export var rotations: PackedInt32Array = []
@export var tile_size := 0.1
@export var source_cell := Vector2i(0, 0)
@export var source_side := W
@export var sink_cell := Vector2i(1, 1)
@export var sink_side := E
## No water reaches the pipes until this flag is set (e.g. a valve is fitted).
@export var water_flag: StringName
@export var solved_flag: StringName = &"pipes_connected"
## Water can reach the sink before this flag (full pressure, say) but only solves with it.
@export var solve_requires: StringName
## Other ways out: water leaving `outlets[i]` through `outlet_sides[i]` holds `outlet_flags[i]`
## on (and off again when it stops), e.g. sprinklers that run while they're fed.
@export var outlets: Array[Vector2i] = []
@export var outlet_sides: PackedInt32Array = []
@export var outlet_flags: Array[StringName] = []

var cols := 0
var rows := 0
var tiles: Array[PipeTile] = []
var wet: Dictionary = {}
var is_solved := false


func _ready() -> void:
	add_to_group(&"persist")
	rows = layout.size()
	for r in layout:
		cols = maxi(cols, r.length())
	for y in rows:
		for x in cols:
			var ch := layout[y].substr(x, 1) if x < layout[y].length() else " "
			var t := PipeTile.new()
			t.grid = self
			t.cell = Vector2i(x, y)
			t.base_mask = SHAPES.get(ch.to_upper(), 0)
			t.fixed = ch != ch.to_upper() or t.base_mask == 0
			var i := y * cols + x
			t.turns = rotations[i] % 4 if i < rotations.size() else 0
			t.edge = tile_size
			t.name = "Tile%d_%d" % [x, y]
			t.position = cell_pos(t.cell)
			add_child(t)
			tiles.append(t)
	_add_stub(source_cell, source_side)
	_add_stub(sink_cell, sink_side)
	for i in mini(outlets.size(), outlet_sides.size()):
		if outlets[i] != sink_cell or outlet_sides[i] != sink_side:
			_add_stub(outlets[i], outlet_sides[i])
	GameState.flag_changed.connect(_on_flag_changed)
	if GameState.get_flag(solved_flag):
		is_solved = true
	_flow(false)


func cell_pos(c: Vector2i) -> Vector3:
	return Vector3((c.x - (cols - 1) * 0.5) * tile_size, ((rows - 1) * 0.5 - c.y) * tile_size, 0)


func tile_at(c: Vector2i) -> PipeTile:
	if c.x < 0 or c.y < 0 or c.x >= cols or c.y >= rows:
		return null
	return tiles[c.y * cols + c.x]


static func turn_mask(mask: int, turns: int) -> int:
	var m := mask
	for i in posmod(turns, 4):
		m = ((m << 1) | (m >> 3)) & 15
	return m


static func opposite(side: int) -> int:
	return turn_mask(side, 2)


static func step(c: Vector2i, side: int) -> Vector2i:
	match side:
		N: return c + Vector2i(0, -1)
		E: return c + Vector2i(1, 0)
		S: return c + Vector2i(0, 1)
		_: return c + Vector2i(-1, 0)


func has_water() -> bool:
	return water_flag == &"" or bool(GameState.get_flag(water_flag))


## Turn a tile; returns true if it turned.
func turn_tile(t: PipeTile, steps: int) -> bool:
	if is_solved or t.fixed or steps == 0:
		return false
	t.turns = posmod(t.turns + steps, 4)
	t.show_turns(true)
	Sfx.play_at(&"pipe_turn", t, -6.0)
	_flow(true)
	return true


## Cells the water reaches from the source, given the current turns.
func reached() -> Dictionary:
	var out := {}
	var start := tile_at(source_cell)
	if start == null or not (start.mask() & source_side):
		return out
	var todo: Array[Vector2i] = [source_cell]
	out[source_cell] = true
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		var m := tile_at(c).mask()
		for side: int in [N, E, S, W]:
			if not (m & side):
				continue
			var n := step(c, side)
			var nt := tile_at(n)
			if nt and not out.has(n) and (nt.mask() & opposite(side)):
				out[n] = true
				todo.append(n)
	return out


func connects() -> bool:
	var r := reached()
	var sink := tile_at(sink_cell)
	return r.has(sink_cell) and sink != null and bool(sink.mask() & sink_side)


func outlet_flowing(i: int) -> bool:
	var c := outlets[i]
	var t := tile_at(c)
	return wet.has(c) and t != null and bool(t.mask() & outlet_sides[i])


func _on_flag_changed(f: StringName, _v: Variant) -> void:
	if f == water_flag or f == solved_flag or (f == solve_requires and f != &""):
		if f == solved_flag and GameState.get_flag(solved_flag):
			is_solved = true
		_flow(true)


func _flow(announce: bool) -> void:
	wet = reached() if has_water() else {}
	for t in tiles:
		t.set_wet(wet.has(t.cell))
	for i in mini(outlets.size(), outlet_flags.size()):
		var f := outlet_flags[i]
		if f != &"" and bool(GameState.get_flag(f)) != outlet_flowing(i):
			GameState.set_flag(f, outlet_flowing(i))
	if is_solved or not has_water() or not connects():
		return
	if solve_requires != &"" and not GameState.get_flag(solve_requires):
		return
	is_solved = true
	for t in tiles:
		t.enabled = false
	if announce:
		Sfx.play_at(&"water_flow", self)
	GameState.set_flag(solved_flag, true)
	solved.emit()


func _add_stub(c: Vector2i, side: int) -> void:
	# A fixed length of pipe from the tile's edge out through the panel's frame.
	var dir := Vector3(0, 1, 0)
	match side:
		E: dir = Vector3(1, 0, 0)
		S: dir = Vector3(0, -1, 0)
		W: dir = Vector3(-1, 0, 0)
	var m := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = tile_size * 0.13
	cyl.bottom_radius = tile_size * 0.13
	cyl.height = tile_size * 0.7
	cyl.radial_segments = 16
	cyl.material = PipeTile.PIPE_MAT
	m.mesh = cyl
	m.position = cell_pos(c) + dir * tile_size * 0.85 + Vector3(0, 0, 0.022)
	if dir.y == 0:
		m.rotation_degrees.z = 90
	add_child(m)


func save_state() -> Dictionary:
	var t: Array = []
	for tile in tiles:
		t.append(tile.turns)
	return {"turns": t}


func load_state(d: Dictionary) -> void:
	var t: Array = d.get("turns", [])
	if t.size() != tiles.size():
		return
	for i in tiles.size():
		tiles[i].turns = int(t[i])
		tiles[i].show_turns(false)
	_flow(false)
