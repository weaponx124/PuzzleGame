class_name WhackGame
extends Node3D
## Whack-a-mole: once started (`start()`, e.g. from a WhackStart part), `WhackTarget` children
## pop up one after another for a moment each; hit `need` of them before `time_limit` runs out
## and `solved_flag` is set, else the round is lost and must be started again. Targets can be hit
## while walking, so two players clear it faster; solo the targets stay up longer.

signal hit_count(n: int)
signal lost
signal solved

@export var solved_flag: StringName
@export var need := 8
@export var time_limit := 25.0
@export var pop_time := 1.5
@export var solo_pop_time := 2.3
@export var interval := 0.75
@export var hit_sound: StringName = &"snip"
@export var lose_text := "Too slow! The briars grow back."
var time_scale := 1.0

var running := false
var hits := 0
var time_left := 0.0
var targets: Array[WhackTarget] = []
var _next := 0.0
var _rng := RandomNumberGenerator.new()
var _counter: Label3D


func _ready() -> void:
	for n in find_children("*", "WhackTarget", true, false):
		targets.append(n as WhackTarget)
	_rng.seed = 7
	_counter = Label3D.new()
	_counter.name = "Counter"
	_counter.font_size = 64
	_counter.pixel_size = 0.002
	_counter.outline_size = 12
	_counter.modulate = Color(1.0, 0.9, 0.4)
	_counter.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_counter.no_depth_test = true
	_counter.position = Vector3(0, 1.95, 0)
	_counter.visible = false
	add_child(_counter)


func is_solved() -> bool:
	return solved_flag != &"" and bool(GameState.get_flag(solved_flag))


func start() -> void:
	if running or is_solved():
		return
	running = true
	hits = 0
	time_left = time_limit
	_next = 0.3
	_counter.visible = true
	_update_counter()


func _process(delta: float) -> void:
	if not running:
		return
	var d := delta * time_scale
	time_left -= d
	_next -= d
	if time_left <= 0.0:
		_lose()
		return
	if _next <= 0.0:
		_next = interval
		_pop()
	_update_counter()


func _pop() -> void:
	var idle := targets.filter(func(t: WhackTarget) -> bool: return not t.up)
	if idle.is_empty():
		return
	var t: WhackTarget = idle[_rng.randi() % idle.size()]
	t.pop((solo_pop_time if GameState.solo else pop_time) / time_scale)


func hit(t: WhackTarget) -> void:
	if not running:
		return
	hits += 1
	Sfx.play_at(hit_sound, t)
	hit_count.emit(hits)
	_update_counter()
	if hits >= need:
		running = false
		_counter.visible = false
		for x in targets:
			x.drop()
			x.enabled = false
		GameState.set_flag(solved_flag, true)
		solved.emit()


func _lose() -> void:
	running = false
	_counter.visible = false
	for x in targets:
		x.drop()
	Sfx.play_at(&"buzz", self)
	var main := get_tree().get_first_node_in_group(&"main")
	if main:
		for pl: Player in main.players:
			pl.notify(lose_text)
	lost.emit()


func _update_counter() -> void:
	_counter.text = "%d / %d   %ds" % [hits, need, ceili(time_left)]
