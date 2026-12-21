class_name Duet
extends Node3D
## A tune shared by two NoteKeys rows across a room: `tune` is played note by note, the
## instruments taking turns (`leader` plays notes 1, 3, 5..., `follower` 2, 4, 6...). In co-op
## each note must come within `window` seconds of the last, too quick to walk between the
## instruments, so one player sits at each and they call "you" and "me". Solo has no clock.
## A wrong note, or the wrong instrument, starts the tune again; a few of those in a row jam the
## duet for a while (`GuessGuard`), so the tune can't be found by trying keys note by note.
## Sets `solved_flag`.

signal solved
signal progressed(step: int)

@export var leader: NodePath
@export var follower: NodePath
@export var tune: PackedInt32Array = []
@export var solved_flag: StringName
@export var window := 3.5

var step := 0
var is_solved := false
var _last := -1000.0
var guard: GuessGuard


func _ready() -> void:
	is_solved = solved_flag != &"" and bool(GameState.get_flag(solved_flag))
	for p in [leader, follower]:
		var keys := get_node_or_null(p) as NoteKeys
		if keys:
			keys.note_played.connect(_on_note.bind(keys))


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func expected_keys() -> NoteKeys:
	return get_node(leader if step % 2 == 0 else follower) as NoteKeys


func _on_note(i: int, player: Node, keys: NoteKeys) -> void:
	if is_solved:
		return
	if guard == null:
		guard = GuessGuard.for_node(self)
	if not guard.allow(player, keys):
		step = 0
		return
	var late := step > 0 and not GameState.solo and _now() - _last > window
	if late:
		step = 0
		if player:
			player.notify("Too slow: the tune fell apart.")
	if keys == expected_keys() and i == tune[step]:
		step += 1
		_last = _now()
		progressed.emit(step)
		if step == tune.size():
			is_solved = true
			guard.right()
			get_tree().create_timer(0.9).timeout.connect(_announce)
		return
	var restart := keys == get_node(leader) and i == tune[0]
	if step > 0 and not restart:
		Sfx.play_at(&"deny", keys, -6.0)
		guard.wrong(player, keys)
	step = 1 if restart else 0
	_last = _now()


func _announce() -> void:
	Sfx.play_at(&"unlock", self)
	if solved_flag != &"":
		GameState.set_flag(solved_flag, true)
	solved.emit()
