class_name HandoffTarget
extends Interactable
## Lives on each Player. The partner looks at you and presses Interact to hand over
## whatever they're holding.


func can_interact(player: Node) -> bool:
	return player != get_parent() and player.inventory.held_item() != null


func get_hint(player: Node) -> String:
	if not can_interact(player):
		return ""
	return glyph(player) + "Give %s to partner" % player.inventory.held_item().display_name


func interact(player: Node) -> void:
	var item: ItemDef = player.inventory.held_item()
	if item == null or player == get_parent():
		return
	var receiver: Node = get_parent()
	player.inventory.remove(item)
	receiver.inventory.add(item)
	Sfx.play_at(&"give", self)
	player.notify("Gave: " + item.display_name)
	receiver.notify("Partner gave you: " + item.display_name)
