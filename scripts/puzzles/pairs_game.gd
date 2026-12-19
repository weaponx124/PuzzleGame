class_name PairsGame
extends Node3D
## A memory game: `PairsCard` children lie face down; turn two over and if they belong together
## (same `pair`) they stay up, otherwise they flip back. Pairs needn't look alike: a bird's
## silhouette pairs with its name, so a clue elsewhere (a print) says what goes with what.
## Every pair found: `solved_flag`.

signal matched(pair: StringName)
signal solved

@export var solved_flag: StringName
@export var show_time := 1.1  ## How long a wrong pair stays up.
var time_scale := 1.0
var cards: Array[PairsCard] = []
var busy := false
var _first: PairsCard


func _ready() -> void:
	add_to_group(&"persist")
	for n in find_children("*", "PairsCard", true, false):
		cards.append(n as PairsCard)
	if is_solved():
		for c in cards:
			c.matched = true
			c.set_up(true, false)


func is_solved() -> bool:
	return solved_flag != &"" and bool(GameState.get_flag(solved_flag))


## A card was turned face up (PairsCard.press).
func card_up(c: PairsCard) -> void:
	if _first == null:
		_first = c
		return
	var a := _first
	_first = null
	if a.pair == c.pair:
		a.matched = true
		c.matched = true
		Sfx.play_at(&"spot_found", c)
		matched.emit(c.pair)
		if cards.all(func(x: PairsCard) -> bool: return x.matched):
			for x in cards:
				x.enabled = false
			GameState.set_flag(solved_flag, true)
			solved.emit()
		return
	busy = true
	await get_tree().create_timer(show_time / time_scale).timeout
	Sfx.play_at(&"tick", c)
	a.set_up(false, true)
	c.set_up(false, true)
	busy = false


func save_state() -> Dictionary:
	var names := []
	for c in cards:
		if c.matched:
			names.append(String(c.name))
	return {"matched": names}


func load_state(d: Dictionary) -> void:
	var names: Array = d.get("matched", [])
	for c in cards:
		if String(c.name) in names:
			c.matched = true
			c.set_up(true, false)
