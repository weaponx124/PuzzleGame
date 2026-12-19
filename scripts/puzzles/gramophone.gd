class_name Gramophone
extends PuzzlePart
## A gramophone's crank: once its needle is fitted (`requires_flag`, e.g. an ItemSocket's
## filled flag) a press plays `record` (a sound) and, when it ends, writes `transcript` into the
## shared journal and sets `heard_flag`. A `Turntable` child spins while it plays.

signal played

@export var record: StringName = &"gramophone"
@export var duration := 9.0
@export var heard_flag: StringName
@export var journal_title := "The gramophone record"
@export_multiline var transcript := ""
@export var missing_hint := "There's no needle on the tone arm"

var playing := false
var _tween: Tween


func _init() -> void:
	prompt = "Play"


func get_hint(player: Node) -> String:
	if not is_unlocked():
		return missing_hint
	return "" if playing else glyph(player) + "Play the record"


func press(player: Node) -> void:
	if playing:
		return
	if not can_use():
		Sfx.play_at(&"locked", self)
		if player:
			player.notify(missing_hint + ".")
		return
	playing = true
	Sfx.play_at(record, self, 0.0, 0.0)
	if _tween:
		_tween.kill()
	_tween = create_tween()
	var table := get_node_or_null("../Turntable") as Node3D
	if table:
		_tween.tween_property(table, "rotation_degrees:y", table.rotation_degrees.y - 360.0 * duration * 0.75, duration)
	else:
		_tween.tween_interval(duration)
	_tween.tween_callback(_finish)


func nudge(player: Node, _steps: int) -> void:
	press(player)


func _finish() -> void:
	playing = false
	GameState.add_journal("record:" + String(get_path()), journal_title, transcript)
	if heard_flag != &"":
		GameState.set_flag(heard_flag, true)
	played.emit()
