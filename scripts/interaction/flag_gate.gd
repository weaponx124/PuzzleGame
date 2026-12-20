class_name FlagGate
extends Node3D
## Sets `result_flag`, for good, the first time every flag in `flags` is on at once:
## two pressure plates stood on together, two levers held together. Place it where the
## result happens, so its sound plays there.

signal opened

@export var flags: Array[StringName] = []
@export var result_flag: StringName
@export var sfx: StringName = &"unlock"
## Solo (one body): set `result_flag` straight away, for gates that only keep two players apart.
@export var open_in_solo := false


func _ready() -> void:
	GameState.flag_changed.connect(_on_flag_changed)
	if open_in_solo and GameState.solo:
		_open_solo.call_deferred()  # once the whole level is in the tree


func _open_solo() -> void:
	if result_flag != &"" and not GameState.get_flag(result_flag):
		GameState.set_flag(result_flag, true)


func _on_flag_changed(_f: StringName, _v: Variant) -> void:
	check()


func check() -> void:
	if result_flag == &"" or GameState.get_flag(result_flag) or flags.is_empty():
		return
	for f in flags:
		if not GameState.get_flag(f):
			return
	GameState.set_flag(result_flag, true)
	Sfx.play_at(sfx, self)
	opened.emit()
