class_name SlidingTiles
extends Node3D
## Classic sliding tile puzzle (size x size, one gap), built in code. Click a tile next to
## the gap to slide it. `labels` gives each tile's face (row by row; the last cell is the
## gap); the solved picture spells them in order. Shuffled with legal moves, so always solvable.

signal solved

@export var size := 3
@export var labels: PackedStringArray = ["1", "2", "3", "4", "5", "6", "7", "8"]
@export var tile_size := 0.06
@export var shuffle_moves := 40
@export var shuffle_seed := 7
@export var solved_flag: StringName = &"tiles_solved"

## grid[cell] = tile number (0-based) or -1 for the gap.
var grid: PackedInt32Array = []
var tiles: Array[SlidingTile] = []
var is_solved := false


func _ready() -> void:
	add_to_group(&"persist")
	for i in size * size - 1:
		var t := SlidingTile.new()
		t.number = i
		t.puzzle = self
		t.face = labels[i] if i < labels.size() else str(i + 1)
		t.edge = tile_size * 0.94
		t.name = "Tile%d" % (i + 1)
		add_child(t)
		tiles.append(t)
	grid.resize(size * size)
	for c in size * size:
		grid[c] = c if c < size * size - 1 else -1
	if GameState.get_flag(solved_flag):
		is_solved = true
	else:
		_shuffle()
	_place_all(false)


func cell_pos(cell: int) -> Vector3:
	var x := cell % size
	var y := cell / size
	var off := (size - 1) * 0.5
	return Vector3((x - off) * tile_size, (off - y) * tile_size, 0)


func gap() -> int:
	return grid.find(-1)


func neighbours(cell: int) -> Array[int]:
	var out: Array[int] = []
	var x := cell % size
	var y := cell / size
	if x > 0: out.append(cell - 1)
	if x < size - 1: out.append(cell + 1)
	if y > 0: out.append(cell - size)
	if y < size - 1: out.append(cell + size)
	return out


func can_move(number: int) -> bool:
	return not is_solved and neighbours(gap()).has(grid.find(number))


## Slide a tile into the gap if it's next to it. Returns true if it moved.
func move_tile(number: int) -> bool:
	if not can_move(number):
		return false
	var from := grid.find(number)
	var to := gap()
	grid[to] = number
	grid[from] = -1
	tiles[number].slide_to(cell_pos(to))
	Sfx.play_at(&"slide", tiles[number], -6.0)
	_check()
	return true


func _check() -> void:
	for c in size * size - 1:
		if grid[c] != c:
			return
	is_solved = true
	Sfx.play_at(&"unlock", self)
	GameState.set_flag(solved_flag, true)
	solved.emit()


func _shuffle() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = shuffle_seed
	var last := -1
	for i in shuffle_moves:
		var options := neighbours(gap())
		options.erase(last)
		var pick: int = options[rng.randi_range(0, options.size() - 1)]
		last = gap()
		grid[gap()] = grid[pick]
		grid[pick] = -1
	if _is_ordered():  # extremely unlikely, but never start solved
		var n := neighbours(gap())[0]
		grid[gap()] = grid[n]
		grid[n] = -1


func _is_ordered() -> bool:
	for c in size * size - 1:
		if grid[c] != c:
			return false
	return true


func _place_all(_animate: bool) -> void:
	for c in grid.size():
		if grid[c] >= 0:
			tiles[grid[c]].position = cell_pos(c)


func save_state() -> Dictionary:
	return {"grid": Array(grid)}


func load_state(d: Dictionary) -> void:
	if d.has("grid") and d.grid.size() == size * size:
		grid = PackedInt32Array(d.grid)
		_place_all(false)
