class_name Gramophone
extends PuzzlePart
## A gramophone's crank: once its needle is fitted (`requires_flag`, e.g. an ItemSocket's
## filled flag) a press plays `record` (a sound) and, when it ends, writes `transcript` into the
## shared journal and sets `heard_flag`. A `Turntable` child spins while it plays.
## With a `speed_knob` (GramophoneSpeed), the record plays at knob r.p.m. / `record_speed`: at the
## wrong speed it drags or squeaks, the tune comes out at the wrong pitch, the journal gets
## `slow_transcript` or `fast_transcript`, and `heard_flag` waits for the right speed.

signal played

@export var record: StringName = &"gramophone"
@export var duration := 9.0
@export var heard_flag: StringName
@export var journal_title := "The gramophone record"
@export_multiline var transcript := ""
@export var missing_hint := "There's no needle on the tone arm"
@export var speed_knob: NodePath
@export var record_speed := 78
@export_multiline var slow_transcript := ""
@export_multiline var fast_transcript := ""

var playing := false
var _tween: Tween
var _speed := 1.0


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
	_speed = speed()
	Sfx.play_at(record, self, 0.0, 0.0, _speed)
	if _tween:
		_tween.kill()
	_tween = create_tween()
	var length := duration / _speed
	var table := get_node_or_null("../Turntable") as Node3D
	if table:
		_tween.tween_property(table, "rotation_degrees:y", table.rotation_degrees.y - 360.0 * length * 0.75 * _speed, length)
	else:
		_tween.tween_interval(length)
	_tween.tween_callback(_finish)


func nudge(player: Node, _steps: int) -> void:
	press(player)


## Playback speed as a share of the record's own: 1.0 is right.
func speed() -> float:
	if speed_knob.is_empty():
		return 1.0
	var knob := get_node_or_null(speed_knob) as GramophoneSpeed
	return 1.0 if knob == null else float(knob.rpm()) / float(record_speed)


func _finish() -> void:
	playing = false
	if absf(_speed - 1.0) > 0.01:
		var slow := _speed < 1.0
		GameState.add_journal("record_%s:%s" % ["slow" if slow else "fast", get_path()], journal_title,
			slow_transcript if slow else fast_transcript)
		played.emit()
		return
	GameState.add_journal("record:" + String(get_path()), journal_title, transcript)
	if heard_flag != &"":
		GameState.set_flag(heard_flag, true)
	played.emit()
