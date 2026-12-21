class_name HarpStrings
extends Node3D
## A row of plucked strings built in code (a harp, a lyre). String i plays sound
## `sound_prefix` + i and gives a little shiver. Plucking `tune` (string indices) in a row sets
## `solved_flag`, then the strings play it back by themselves. Give the tune as something to work
## out (birds perched on five wires), not only something to hear. Strings run from `bottoms[i]` to `tops[i]` in local space; colours are optional.

signal solved

@export var tune: PackedInt32Array = []
@export var solved_flag: StringName
@export var sound_prefix := "harp_"
@export var bottoms: PackedVector3Array = []
@export var tops: PackedVector3Array = []
@export var colors: PackedColorArray = []
@export var names: PackedStringArray = []
@export var radius := 0.004

var played: Array[int] = []
var is_solved := false
var strings: Array[HarpString] = []


func _ready() -> void:
	is_solved = solved_flag != &"" and bool(GameState.get_flag(solved_flag))
	for i in mini(bottoms.size(), tops.size()):
		var s := HarpString.new()
		s.name = "String%d" % i
		s.index = i
		s.strings = self
		add_child(s)
		strings.append(s)


func string_name(i: int) -> String:
	return names[i] if i < names.size() else "string %d" % (i + 1)


func pluck(i: int, _player: Node) -> void:
	Sfx.play_at(StringName(sound_prefix + str(i)), strings[i], 0.0, 0.0)
	if is_solved or tune.is_empty():
		return
	played.append(i)
	while played.size() > tune.size():
		played.pop_front()
	if PackedInt32Array(played) == tune:
		is_solved = true
		get_tree().create_timer(0.8).timeout.connect(_announce)


func _announce() -> void:
	Sfx.play_at(&"unlock", self)
	if solved_flag != &"":
		GameState.set_flag(solved_flag, true)
	solved.emit()
	for i in tune:  # an encore: the strings play the song by themselves
		await get_tree().create_timer(0.28).timeout
		if not is_inside_tree():
			return
		strings[i].shiver()
		Sfx.play_at(StringName(sound_prefix + str(i)), strings[i], -3.0, 0.0)
