class_name FlagGate
extends Node3D
## Sets `result_flag`, for good, the first time every flag in `flags` is on at once:
## two pressure plates stood on together, two levers held together. Place it where the
## result happens, so its sound plays there.

signal opened

@export var flags: Array[StringName] = []
## Flags that must be off at that moment (somebody on the wrong stepping stone).
@export var forbid: Array[StringName] = []
@export var result_flag: StringName
@export var sfx: StringName = &"unlock"

## Wrong tries (e.g. someone stepping on a wrong stepping stone) count against a GuessGuard;
## while it's jammed the gate stays shut, and it checks again once the jam clears.
var guard: GuessGuard


func wrong(player: Node) -> void:
	if guard == null:
		guard = GuessGuard.for_node(self)
		guard.jam_text = "The sluice has jammed. Give it %d seconds."
	if guard.wrong(player, self):
		get_tree().create_timer(guard.seconds_left() + 0.1).timeout.connect(check)


func _ready() -> void:
	GameState.flag_changed.connect(_on_flag_changed)


func _on_flag_changed(_f: StringName, _v: Variant) -> void:
	check()


func check() -> void:
	if result_flag == &"" or GameState.get_flag(result_flag) or flags.is_empty():
		return
	if guard and guard.jammed():
		return
	for f in flags:
		if not GameState.get_flag(f):
			return
	for f in forbid:
		if GameState.get_flag(f):
			return
	GameState.set_flag(result_flag, true)
	Sfx.play_at(sfx, self)
	opened.emit()
