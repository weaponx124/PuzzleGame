class_name NoteKeys
extends Node3D
## A row of jewel-coloured keys (organ manual, chimes) built in code; key i plays sound
## `sound_prefix` + i. Playing `tune` (key indices) in a row sets `solved_flag`.
## With `requires_flag` set the keys stay dumb until that flag is on: an organ with a bellows
## lever (Lever.on_flag) makes a two-person duet, and Lever.latch_in_solo keeps it soloable.
## With no `tune`, the row just plays; a Duet listens to `note_played` across two rows.

signal solved
signal note_played(index: int, player: Node)

## Name and colour of each key, shared with MusicBox so a tune can be read off its jewels.
const GEMS := [
	["Ruby", Color(0.85, 0.1, 0.12)], ["Amber", Color(1.0, 0.58, 0.08)],
	["Emerald", Color(0.1, 0.72, 0.3)], ["Sapphire", Color(0.12, 0.3, 0.95)],
	["Amethyst", Color(0.6, 0.22, 0.85)], ["Pearl", Color(0.95, 0.93, 0.86)],
]

@export var tune: PackedInt32Array = []
@export var solved_flag: StringName
@export var requires_flag: StringName
@export var silent_hint := "Nothing. There's no air in the pipes."
@export var sound_prefix := "organ_"
@export var key_spacing := 0.075

var played: Array[int] = []
var is_solved := false
var keys: Array[NoteKey] = []


func _ready() -> void:
	is_solved = solved_flag != &"" and bool(GameState.get_flag(solved_flag))
	for i in GEMS.size():
		var k := NoteKey.new()
		k.name = "Key%d" % i
		k.index = i
		k.keys = self
		k.position = Vector3((i - (GEMS.size() - 1) * 0.5) * key_spacing, 0, 0)
		add_child(k)
		keys.append(k)


func has_air() -> bool:
	return requires_flag == &"" or bool(GameState.get_flag(requires_flag))


func key_pressed(i: int, player: Node) -> void:
	if not has_air():
		Sfx.play_at(&"locked", keys[i])
		if player:
			player.notify(silent_hint)
		played.clear()
		return
	Sfx.play_at(StringName(sound_prefix + str(i)), keys[i], 0.0, 0.0)
	note_played.emit(i, player)
	if is_solved or tune.is_empty():
		return
	played.append(i)
	while played.size() > tune.size():
		played.pop_front()
	if played.size() == tune.size() and PackedInt32Array(played) == tune:
		is_solved = true
		Sfx.play_at(&"unlock", self)
		if solved_flag != &"":
			GameState.set_flag(solved_flag, true)
		solved.emit()
