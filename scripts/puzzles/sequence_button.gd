class_name SequenceButton
extends PuzzlePart
## One coloured button of a SequenceGame (its nearest SequenceGame ancestor). Click or nudge to
## press. Give it a `Cap` mesh (with its own emissive material) and a layer-2 hitbox.

@export var index := 0
@export var colour_name := "red"


func get_hint(player: Node) -> String:
	var g := _game()
	if g and not g.started:
		return glyph(player) + "Press to start the signal"
	return glyph(player) + "Press " + colour_name


func press(_player: Node) -> void:
	if not can_use():
		return
	var cap := get_node_or_null("Cap") as Node3D
	if cap:
		var t := create_tween()
		t.tween_property(cap, "position:z", -0.008, 0.06)
		t.tween_property(cap, "position:z", 0.0, 0.1)
	var g := _game()
	if g:
		g.pressed(index)


func nudge(player: Node, _steps: int) -> void:
	press(player)


func _game() -> SequenceGame:
	var p := get_parent()
	while p and not p is SequenceGame:
		p = p.get_parent()
	return p as SequenceGame
