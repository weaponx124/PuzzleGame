class_name ItemDef
extends Resource
## A carryable item. Instances live in res://items/*.tres.

@export var id: StringName
@export var display_name := ""
@export_multiline var description := ""
## Visual for the item, built facing +Z. Used in hand (examine), on the floor and in sockets.
@export var model: PackedScene
