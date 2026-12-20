class_name SeatingPlan
extends Node3D
## Place cards round a table. `Seat0..N` Marker3D children are the places; `PlaceCard` children
## each name a guest and sit at one seat. Click a card to pick it up, click another to swap the
## two (or nudge a card to swap it with its neighbour). When every guest sits where `solution`
## says (guest name per seat), `solved_flag` is set and the cards freeze.

signal swapped
signal solved

@export var solved_flag: StringName
@export var solution: PackedStringArray = []
@export var sfx_swap: StringName = &"slide"

var cards: Array[PlaceCard] = []
var selected: PlaceCard


func _ready() -> void:
	add_to_group(&"persist")
	for n in find_children("*", "PlaceCard", true, false):
		cards.append(n as PlaceCard)
	for c in cards:
		c.plan = self
		_snap(c)
	if is_solved():
		_freeze()


func save_state() -> Dictionary:
	var d := {}
	for c in cards:
		d[c.guest] = c.seat
	return {"seats": d}


func load_state(d: Dictionary) -> void:
	var seats: Dictionary = d.get("seats", {})
	for c in cards:
		if seats.has(c.guest):
			c.seat = int(seats[c.guest])
			_snap(c)
	if is_solved():
		_freeze()


func is_solved() -> bool:
	return solved_flag != &"" and bool(GameState.get_flag(solved_flag))


func seat_count() -> int:
	return solution.size()


func card_at(seat: int) -> PlaceCard:
	for c in cards:
		if c.seat == seat:
			return c
	return null


func guest_at(seat: int) -> String:
	var c := card_at(seat)
	return c.guest if c else ""


func pick(card: PlaceCard) -> void:
	if is_solved():
		return
	if selected == null:
		selected = card
		card.lift(true)
		Sfx.play_at(&"pickup", card, -6.0)
	elif selected == card:
		card.lift(false)
		selected = null
	else:
		var a := selected
		selected = null
		a.lift(false)
		swap(a, card)


## Swap a card with whatever card sits `steps` seats round from it.
func shift(card: PlaceCard, steps: int) -> void:
	if is_solved() or seat_count() == 0:
		return
	var other := card_at(posmod(card.seat + steps, seat_count()))
	if other and other != card:
		if selected:
			selected.lift(false)
			selected = null
		swap(card, other)


func swap(a: PlaceCard, b: PlaceCard) -> void:
	var s := a.seat
	a.seat = b.seat
	b.seat = s
	_snap(a, true)
	_snap(b, true)
	Sfx.play_at(sfx_swap, a, -4.0)
	swapped.emit()
	check()


func check() -> void:
	if is_solved():
		return
	for i in seat_count():
		if guest_at(i) != solution[i]:
			return
	Sfx.play_at(&"clock_chime", self)
	GameState.set_flag(solved_flag, true)
	_freeze()
	solved.emit()


func _freeze() -> void:
	for c in cards:
		c.enabled = false


func _snap(c: PlaceCard, animate := false) -> void:
	var m := get_node_or_null("Seat%d" % c.seat) as Node3D
	if m == null:
		return
	if animate and is_inside_tree():
		var t := create_tween().set_parallel()
		t.tween_property(c, "position", m.position, 0.3).set_trans(Tween.TRANS_CUBIC)
		t.tween_property(c, "rotation", m.rotation, 0.3)
	else:
		c.position = m.position
		c.rotation = m.rotation
