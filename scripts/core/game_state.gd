extends Node
## Global progress shared by both players: puzzle flags, journal, hints, loot.
## Everything here goes into the save file (see SaveSystem).

signal flag_changed(flag: StringName, value: Variant)
signal journal_added(entry: Dictionary)
signal loot_added(item: ItemDef)
signal hint_revealed(id: StringName, tier: int)

var flags: Dictionary = {}
## True when one person is playing. Two-person puzzles check this to switch to their
## solo variant (see docs/DESIGN.md, "Solo play").
var solo := false
## Shared clue log: [{id, title, text}], in the order found.
var journal: Array[Dictionary] = []
## Valuables stolen so far (resource paths) and their total value.
var loot: Array[String] = []
var take := 0
## Hint id -> how many tiers have been revealed.
var hints_revealed: Dictionary = {}
var hints_used := 0
## Level-relative paths of authored Pickups that have been taken, per level path.
var taken_pickups: Dictionary = {}


func set_flag(flag: StringName, value: Variant = true) -> void:
	if flags.has(flag) and flags[flag] == value:
		return
	flags[flag] = value
	flag_changed.emit(flag, value)


func get_flag(flag: StringName, default: Variant = false) -> Variant:
	return flags.get(flag, default)


func reset() -> void:
	flags.clear()
	journal.clear()
	loot.clear()
	take = 0
	hints_revealed.clear()
	hints_used = 0
	taken_pickups.clear()


# --- Journal -------------------------------------------------------------------

## Adds a clue once (by id). Returns true if it was new.
func add_journal(id: String, title: String, text: String) -> bool:
	for e in journal:
		if e.id == id:
			return false
	var entry := {"id": id, "title": title, "text": text}
	journal.append(entry)
	journal_added.emit(entry)
	return true


func has_journal(id: String) -> bool:
	return journal.any(func(e: Dictionary) -> bool: return e.id == id)


# --- Loot ------------------------------------------------------------------------

func add_loot(item: ItemDef) -> void:
	if loot.has(item.resource_path):
		return
	loot.append(item.resource_path)
	take += item.loot_value
	loot_added.emit(item)


# --- Hints -----------------------------------------------------------------------

func hint_tier(id: StringName) -> int:
	return hints_revealed.get(id, 0)


## Reveal the next tier of a hint; returns the new tier count.
func reveal_hint(id: StringName, max_tiers: int) -> int:
	var t := mini(hint_tier(id) + 1, max_tiers)
	if t != hint_tier(id):
		hints_revealed[id] = t
		hints_used += 1
		hint_revealed.emit(id, t)
	return t


# --- Pickups -----------------------------------------------------------------------

func mark_taken(level_path: String, node_path: String) -> void:
	var list: Array = taken_pickups.get(level_path, [])
	if not list.has(node_path):
		list.append(node_path)
	taken_pickups[level_path] = list
