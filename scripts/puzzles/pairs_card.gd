class_name PairsCard
extends PuzzlePart
## One card of a PairsGame (its nearest PairsGame ancestor). Click or nudge to turn it over.
## Needs a `Flip` child (the pivot that turns 180° about Y) holding a `Back` facing +Z and a
## `Face` facing -Z, plus a layer-2 hitbox.

@export var pair: StringName
var face_up := false
var matched := false


func is_pickable() -> bool:
	return enabled and not face_up


func get_hint(player: Node) -> String:
	return glyph(player) + "Turn the card over"


func press(_player: Node) -> void:
	var g := _game()
	if not can_use() or face_up or matched or g == null or g.busy:
		return
	set_up(true, true)
	g.card_up(self)


func nudge(player: Node, _steps: int) -> void:
	press(player)


func set_up(up: bool, animate: bool) -> void:
	face_up = up
	var flip := get_node_or_null("Flip") as Node3D
	if flip == null:
		return
	var y := 180.0 if up else 0.0
	if animate:
		Sfx.play_at(&"slide", self, -6.0)
		var t := create_tween()
		t.tween_property(flip, "position:z", 0.02, 0.08)
		t.parallel().tween_property(flip, "rotation_degrees:y", y, 0.22)
		t.tween_property(flip, "position:z", 0.0, 0.08)
	else:
		flip.rotation_degrees.y = y


func _game() -> PairsGame:
	var p := get_parent()
	while p and not p is PairsGame:
		p = p.get_parent()
	return p as PairsGame
