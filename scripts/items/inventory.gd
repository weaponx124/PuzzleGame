class_name Inventory
extends RefCounted
## A player's items. `held` is the one in hand: what gets used on sockets, given or dropped.

signal changed

var items: Array[ItemDef] = []
var held := -1


func add(item: ItemDef) -> void:
	items.append(item)
	held = items.size() - 1
	changed.emit()


func remove(item: ItemDef) -> bool:
	var i := items.find(item)
	if i < 0:
		return false
	items.remove_at(i)
	if held >= items.size() or (held > i):
		held -= 1
	if held < 0 and not items.is_empty():
		held = 0
	changed.emit()
	return true


func held_item() -> ItemDef:
	return items[held] if held >= 0 and held < items.size() else null


func has(id: StringName) -> bool:
	for it in items:
		if it.id == id:
			return true
	return false


func size() -> int:
	return items.size()


func is_empty() -> bool:
	return items.is_empty()


func cycle(steps: int) -> void:
	if items.is_empty():
		held = -1
	else:
		held = posmod(held + steps, items.size())
	changed.emit()


## For a held item, the [other item, result] it can combine with right now, or [].
func find_recipe(item: ItemDef) -> Array:
	if item == null:
		return []
	for other in items:
		if other == item:
			continue
		if item.combine_with != &"" and other.id == item.combine_with and item.combine_result:
			return [other, item.combine_result]
		if other.combine_with != &"" and other.combine_with == item.id and other.combine_result:
			return [other, other.combine_result]
	return []
