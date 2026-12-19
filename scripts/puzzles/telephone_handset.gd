class_name TelephoneHandset
extends PuzzlePart
## The telephone's earpiece on its hook: click (or nudge) to lift it and answer.

@export var phone_path: NodePath = ^".."


func get_hint(player: Node) -> String:
	var phone := get_node(phone_path) as Telephone
	if phone and phone.ringing:
		return glyph(player) + "Answer the telephone"
	return glyph(player) + "Lift the earpiece"


func press(_player: Node) -> void:
	var phone := get_node(phone_path) as Telephone
	if phone:
		phone.lift()
		var t := create_tween()
		t.tween_property(self, "position:y", position.y + 0.04, 0.12)
		t.tween_property(self, "position:y", position.y, 0.2).set_delay(0.3)


func nudge(player: Node, _steps: int) -> void:
	press(player)
