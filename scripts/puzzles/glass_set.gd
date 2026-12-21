class_name GlassSet
extends Node3D
## Watches every TuneGlass below it. When each glass that counts holds its `target_water`, sets
## `solved_flag` (once) and the glasses can still be tapped but no longer poured.
## Sympathetic resonance: when a key on the `organ` (a NoteKeys row) sounds, every glass tuned to
## that same note hums along softly and shimmers, so whoever is at the glasses can see a match.

signal solved

@export var solved_flag: StringName
@export var organ: NodePath

var glasses: Array[TuneGlass] = []


func _ready() -> void:
	for n in find_children("*", "TuneGlass", true, false):
		var g := n as TuneGlass
		glasses.append(g)
		g.poured.connect(func(_w: int) -> void: _check())
	if solved_flag != &"" and GameState.get_flag(solved_flag):
		_lock()
	var keys := get_node_or_null(organ) as NoteKeys
	if keys:
		keys.note_played.connect(_on_organ)


func _on_organ(i: int, _player: Node) -> void:
	for g in glasses:
		if g.note() == i:
			g.resonate()


func is_solved() -> bool:
	var any := false
	for g in glasses:
		if g.counts():
			any = true
			if not g.is_right():
				return false
	return any


func _check() -> void:
	if solved_flag != &"" and GameState.get_flag(solved_flag):
		return
	if is_solved():
		_lock()
		solved.emit()
		if solved_flag != &"":
			GameState.set_flag(solved_flag, true)


func _lock() -> void:
	for g in glasses:
		g.settled = true
