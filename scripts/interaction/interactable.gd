class_name Interactable
extends Node3D
## Something a player can look at and press Interact on. Collision shapes for it live in
## descendant StaticBody3D nodes on physics layer 2 ("interact").

@export var prompt := "Inspect"


func can_interact(_player: Node) -> bool:
	return true


func interact(_player: Node) -> void:
	pass


## Short control hint shown in this player's HUD while they hover this.
func get_hint(player: Node) -> String:
	return glyph(player) + prompt


## True if this player's prompts should show keyboard/mouse glyphs.
static func uses_mouse(player: Node) -> bool:
	return player == null or player.input == null or player.input.using_mouse


## Button label for an action, in the player's current device style.
static func glyph(player: Node, action := &"interact") -> String:
	var m := uses_mouse(player)
	match action:
		&"back":
			return "[Q] " if m else "(B) "
		&"inventory":
			return "[Tab] " if m else "(Y) "
		&"combine":
			return "[C] " if m else "(X) "
		&"crouch":
			return "[Ctrl] " if m else "(R3) "
		_:
			return "[E / Click] " if m else "(A) "


## Walks up from a hit collider to the Interactable that owns it.
static func find_from(node: Node) -> Interactable:
	while node != null:
		if node is Interactable:
			return node
		node = node.get_parent()
	return null
