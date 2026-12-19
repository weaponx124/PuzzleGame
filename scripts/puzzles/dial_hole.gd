class_name DialHole
extends PuzzlePart
## One finger hole of a rotary dial: click (or nudge) to dial `digit`. The dial plate
## (`plate_path`) spins round to the finger stop and back, as a real one would.

@export var digit := 1
@export var phone_path: NodePath = ^"../.."
@export var plate_path: NodePath = ^".."


func get_hint(player: Node) -> String:
	return glyph(player) + "Dial %d" % digit


func press(_player: Node) -> void:
	var phone := get_node(phone_path) as Telephone
	if phone == null or phone.busy or phone.ringing:
		return
	phone.dial(digit)
	var plate := get_node_or_null(plate_path) as Node3D
	if plate:
		var turn := 30.0 + 30.0 * (digit if digit > 0 else 10)
		var t := plate.create_tween()
		t.tween_property(plate, "rotation_degrees:z", -turn, 0.12 + 0.02 * digit)
		t.tween_property(plate, "rotation_degrees:z", 0.0, 0.35)


func nudge(player: Node, _steps: int) -> void:
	press(player)
