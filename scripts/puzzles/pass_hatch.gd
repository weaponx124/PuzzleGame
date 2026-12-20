class_name PassHatch
extends PuzzlePart
## One side of a pass-through hatch in a glass wall. Look at it holding an item and press: the
## item slides through and waits on the tray on the other side (the PassHatch at `other`, at its
## "Anchor" child), where anyone there can take it. Works while walking.

signal passed(item: ItemDef)

@export var other: NodePath
@export var sfx: StringName = &"slide"


func _init() -> void:
	require_inspect = false
	prompt = "Pass it through"


func get_hint(player: Node) -> String:
	var held: ItemDef = player.inventory.held_item()
	if held:
		return glyph(player) + "Pass the %s through the hatch" % held.display_name.to_lower()
	return "A hatch in the glass: hold something to pass it through"


func press(player: Node) -> void:
	if not can_use():
		return
	var held: ItemDef = player.inventory.held_item()
	if held == null:
		player.notify("Hold an item to pass it through the hatch.")
		return
	var to := get_node_or_null(other) as PassHatch
	if to == null:
		return
	player.inventory.remove(held)
	var anchor: Node3D = to.get_node_or_null("Anchor") if to.has_node("Anchor") else to
	var level: Node = owner if owner else get_tree().current_scene
	Pickup.spawn(held, level, anchor.global_position)
	Sfx.play_at(sfx, self)
	player.notify("Passed through: " + held.display_name)
	passed.emit(held)
