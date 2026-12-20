class_name GramophoneSpeed
extends PuzzlePart
## The speed knob on a gramophone: click (or nudge) to step through `speeds` (r.p.m.). Its
## "Pointer" child turns to point at the speed set. The `Gramophone` crank named by `gramophone`
## plays its record at speed / record_speed, so the wrong speed drags or squeaks and the tune
## comes out at the wrong pitch.

signal changed(rpm: int)

@export var speeds := PackedInt32Array([33, 45, 78])
@export var index := 1:
	set(v):
		index = posmod(v, maxi(1, speeds.size()))
		_apply()
## Pointer angle (degrees about the knob's +Z) for each speed, in order.
@export var angles := PackedFloat32Array([50.0, 0.0, -50.0])

@onready var pointer: Node3D = get_node_or_null("Pointer")


func _init() -> void:
	prompt = "Turn the speed knob"


func _ready() -> void:
	add_to_group(&"persist")
	_apply()


func rpm() -> int:
	return speeds[index] if index < speeds.size() else 78


func get_hint(player: Node) -> String:
	return glyph(player) + "Speed: %d r.p.m." % rpm()


func press(_player: Node) -> void:
	_step(1)


func nudge(_player: Node, s: int) -> void:
	_step(signi(s))


func _step(s: int) -> void:
	if s == 0:
		return
	index += s
	Sfx.play_at(&"click", self)
	changed.emit(rpm())


func _apply() -> void:
	if pointer and index < angles.size():
		pointer.rotation_degrees.z = angles[index]


func save_state() -> Dictionary:
	return {"index": index}


func load_state(d: Dictionary) -> void:
	index = int(d.get("index", index))
