class_name GearBoard
extends Node3D
## A pegboard gear train. `GearPeg` children in a row, left to right (sorted by `index`): the first
## and last pegs hold fixed gears (`fixed_radius`), the rest take gear items. Turning the
## `GearCrank` turns the first gear; each gear turns the next only if their teeth just touch
## (peg distance = sum of radii). Too big and they jam; too small and the next one sits still.
## When the turn reaches the last gear, `solved_flag` is set (the train keeps working after).

signal cranked(reached: int, jammed: bool)

@export var solved_flag: StringName
@export var sfx_jam: StringName = &"deny"
const MESH_SLACK := 0.004  ## Metres of play allowed between pitch circles.

var pegs: Array[GearPeg] = []
var _spin: Array[float] = []  ## Accumulated turn of each peg's gear, radians.


func _ready() -> void:
	for n in find_children("*", "GearPeg", true, false):
		pegs.append(n as GearPeg)
	pegs.sort_custom(func(a: GearPeg, b: GearPeg) -> bool: return a.index < b.index)
	_spin.resize(pegs.size())
	_spin.fill(0.0)


func is_solved() -> bool:
	return solved_flag != &"" and bool(GameState.get_flag(solved_flag))


## How far the turn gets from the crank: the index of the last gear that turns, and whether the
## next one jams (gears overlapping) instead of just not touching.
func reach() -> Array:
	var last := 0
	for i in range(1, pegs.size()):
		var a := pegs[i - 1]
		var b := pegs[i]
		if b.radius() <= 0.0:
			return [last, false]
		var d := a.global_position.distance_to(b.global_position)
		var want := a.radius() + b.radius()
		if d < want - MESH_SLACK:
			return [last, true]
		if d > want + MESH_SLACK:
			return [last, false]
		last = i
	return [last, false]


## The crank turned by `angle` radians: turn every gear the train reaches (each the other way
## from its neighbour, faster when smaller), or shudder if it jams.
func crank(angle: float) -> void:
	var r := reach()
	var last: int = r[0]
	var jammed: bool = r[1]
	if jammed:
		Sfx.play_at(sfx_jam, self, -4.0)
		_shudder()
		cranked.emit(last, true)
		return
	var r0 := pegs[0].radius()
	for i in last + 1:
		var dir := 1.0 if i % 2 == 0 else -1.0
		_spin[i] += angle * dir * r0 / maxf(pegs[i].radius(), 0.001)
		pegs[i].spin_to(_spin[i])
	if last == pegs.size() - 1 and not is_solved():
		GameState.set_flag(solved_flag, true)
	cranked.emit(last, false)


func _shudder() -> void:
	for p in pegs:
		var g := p.gear_node()
		if g:
			var t := create_tween()
			t.tween_property(g, "rotation:z", g.rotation.z + 0.05, 0.05)
			t.tween_property(g, "rotation:z", g.rotation.z, 0.08)
