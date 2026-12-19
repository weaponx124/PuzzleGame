class_name NoteBoard
extends Node3D
## Piece a torn note back together. Each slot is an ItemSocket (accepting one piece) with a
## `NoteTurner` beside it: a placed piece lands turned the wrong way, and clicking (or nudging)
## it turns it a quarter at a time. All pieces in and the right way up: `solved_flag`.

signal solved

@export var solved_flag: StringName
## Written in the journal once the note is whole.
@export var journal_title := ""
@export_multiline var journal_text := ""
var turners: Array[NoteTurner] = []


func _ready() -> void:
	for n in find_children("*", "NoteTurner", true, false):
		turners.append(n as NoteTurner)
	if solved_flag != &"" and GameState.get_flag(solved_flag):
		for t in turners:
			t.turns = 0
			t.apply()


func check() -> void:
	if solved_flag == &"" or GameState.get_flag(solved_flag):
		return
	for t in turners:
		if not t.is_unlocked() or t.turns != 0:
			return
	# Lock the pieces the moment they're right, so a click during the pause can't turn one away.
	for t in turners:
		t.enabled = false
	await get_tree().create_timer(0.35).timeout
	if journal_title != "":
		GameState.add_journal(String(solved_flag), journal_title, journal_text)
	GameState.set_flag(solved_flag, true)
	solved.emit()
