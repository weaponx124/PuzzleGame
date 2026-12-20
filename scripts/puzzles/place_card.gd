class_name PlaceCard
extends PuzzlePart
## A place card on a `SeatingPlan` table, naming one guest. Works while walking: click picks it
## up (it lifts), click another to swap them; nudge swaps it with the next seat round.

@export var guest := ""
@export var seat := 0

var plan: SeatingPlan
var _lifted := false


func _init() -> void:
	require_inspect = false


func get_hint(player: Node) -> String:
	if plan and plan.selected and plan.selected != self:
		return glyph(player) + "Swap with %s" % plan.selected.guest
	if _lifted:
		return glyph(player) + "Put %s back" % guest
	return glyph(player) + "Pick up %s's card" % guest


func press(_player: Node) -> void:
	if can_use() and plan:
		plan.pick(self)


func nudge(_player: Node, steps: int) -> void:
	if can_use() and plan:
		plan.shift(self, steps)


func lift(on: bool) -> void:
	_lifted = on
	var card := get_node_or_null("Card") as Node3D
	if card:
		var t := create_tween()
		t.tween_property(card, "position:y", 0.05 if on else 0.0, 0.15)
