class_name ItemDef
extends Resource
## A carryable item. Instances live in res://items/*.tres.

@export var id: StringName
@export var display_name := ""
@export_multiline var description := ""
## Visual for the item, built facing +Z. Used in hand (examine), on the floor and in sockets.
@export var model: PackedScene
## Journal text recorded when this item is examined (leave empty for none).
@export_multiline var clue_text := ""
## If set, this item combines with the item of this id...
@export var combine_with: StringName
## ...into this one.
@export var combine_result: ItemDef
## Valuables: > 0 means taking it adds to the take instead of the inventory.
@export var loot_value := 0
