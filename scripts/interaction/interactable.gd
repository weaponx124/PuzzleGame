class_name Interactable
extends Node3D
## Something a player can look at and press Interact on. Collision shapes for it live in
## descendant StaticBody3D/Area3D nodes on physics layer 2 ("interact").

@export var prompt := "Inspect"


func can_interact(_player: Node) -> bool:
	return true


func interact(_player: Node) -> void:
	pass


## Short control hint shown in the player's HUD while hovering this.
func get_hint(_using_mouse: bool) -> String:
	return prompt


## Walks up from a hit collider to the Interactable that owns it.
static func find_from(node: Node) -> Interactable:
	while node != null:
		if node is Interactable:
			return node
		node = node.get_parent()
	return null
