class_name SpotDifference
extends Node3D
## Spot the difference: `Spot` parts mark what's different on a picture (compare it with
## another one somewhere in the room). Click each to ring it in red; a click anywhere else on the
## picture (a `SpotMiss` part behind them) is a miss. Every spot found sets `solved_flag`.
## Misses count against a GuessGuard: a few are free, then the picture "jams" for a while, so
## clicking all over it can't find the differences.

signal found(spot: Spot)
signal solved

@export var solved_flag: StringName
@export var ring_material: Material
var spots: Array[Spot] = []
var guard: GuessGuard


func _guard() -> GuessGuard:
	if guard == null:
		guard = GuessGuard.for_node(self)
		guard.jam_text = "Your eyes are swimming. Look again in %d seconds."
	return guard


func allow(player: Node) -> bool:
	return _guard().allow(player)


## A click on the plain canvas. True if it was one miss too many and the picture jammed.
func missed(player: Node, at: Node3D) -> bool:
	return _guard().wrong(player, at)


func _ready() -> void:
	add_to_group(&"persist")
	for n in find_children("*", "Spot", true, false):
		spots.append(n as Spot)
	if solved_flag != &"" and GameState.get_flag(solved_flag):
		for s in spots:
			s.mark(false)
		_retire.call_deferred()


## Once solved, the picture stops reacting to clicks (it may swing open, say).
func _retire() -> void:
	for p in find_children("*", "PuzzlePart", true, false):
		(p as PuzzlePart).enabled = false


func found_count() -> int:
	return spots.filter(func(s: Spot) -> bool: return s.is_found).size()


func spot_found(s: Spot) -> void:
	_guard().right()
	found.emit(s)
	if found_count() == spots.size() and solved_flag != &"" and not GameState.get_flag(solved_flag):
		GameState.set_flag(solved_flag, true)
		_retire()
		solved.emit()


func save_state() -> Dictionary:
	var names := []
	for s in spots:
		if s.is_found:
			names.append(String(s.name))
	return {"found": names}


func load_state(d: Dictionary) -> void:
	var names: Array = d.get("found", [])
	for s in spots:
		if String(s.name) in names:
			s.mark(false)
