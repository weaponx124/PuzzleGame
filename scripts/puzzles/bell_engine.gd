class_name BellEngine
extends Node3D
## A marble-run music machine. Once it is ready (every flag in `ready_flags`), its `EngineStart`
## lets go of the marbles one by one, `interval` seconds apart. Each falls through `GateA`, then
## `GateB` (if A sends it left) or `GateC` (right), and rings one of four bells: B left/right =
## bell 0/1, C left/right = bell 2/3. The gates are read as a marble reaches them, so you flip
## them between drops. Ring the bells in `tune` order and `solved_flag` is set; a wrong bell
## clanks, the run stops and the marbles go back up. Solo, the marbles drop more slowly.
##
## Children: Marker3D "Hopper", "Bell0..3" (Node3D, swung when rung), BellGate "GateA/B/C",
## optional "Progress" with MeshInstance3D children Lamp0..N that light as notes come right.

signal rang(bell: int, right: bool)
signal failed
signal solved

@export var tune: PackedInt32Array = [0, 1, 2, 3, 0]
@export var ready_flags: Array[StringName] = []
@export var solved_flag: StringName
@export var interval := 2.6
@export var solo_interval := 4.2
@export var fall_time := 1.5  ## Seconds from the hopper to a bell.
var time_scale := 1.0  ## Tests speed the run up.

var running := false
var progress := 0
var _run_id := 0


func is_ready() -> bool:
	for f in ready_flags:
		if not GameState.get_flag(f):
			return false
	return true


func is_solved() -> bool:
	return solved_flag != &"" and bool(GameState.get_flag(solved_flag))


func gate(n: String) -> BellGate:
	return get_node_or_null("Gate" + n) as BellGate


## Which bell a marble rings with the gates as they are now.
func route() -> int:
	var a := gate("A")
	if a == null or not a.right:
		var b := gate("B")
		return 1 if b and b.right else 0
	var c := gate("C")
	return 3 if c and c.right else 2


func start() -> void:
	if running or is_solved() or not is_ready():
		return
	running = true
	progress = 0
	_run_id += 1
	_set_lamps(0)
	Sfx.play_at(&"mouse_wind", self)
	var my_run := _run_id
	var step := (solo_interval if GameState.solo else interval)
	for i in tune.size():
		if my_run != _run_id or not is_inside_tree():
			return
		_drop(my_run)
		await _wait(step)
	# Wait for the last marble to land before the next run may start.
	await _wait(fall_time)
	if my_run == _run_id:
		running = false


func _drop(my_run: int) -> void:
	var marble := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.018
	sm.height = 0.036
	sm.material = preload("res://materials/brass.tres")
	marble.mesh = sm
	add_child(marble)
	var hopper := get_node_or_null("Hopper") as Node3D
	marble.position = hopper.position if hopper else Vector3.ZERO
	Sfx.play_at(&"tick", self, -8.0)
	var t := fall_time / 3.0 / time_scale
	var a := gate("A")
	await _roll(marble, a.position if a else marble.position, t)
	if my_run != _run_id:
		marble.queue_free()
		return
	var left := a == null or not a.right
	var g := gate("B" if left else "C")
	await _roll(marble, g.position if g else marble.position, t)
	if my_run != _run_id:
		marble.queue_free()
		return
	var bell := (0 if left else 2) + (1 if g and g.right else 0)
	var bn := get_node_or_null("Bell%d" % bell) as Node3D
	await _roll(marble, bn.position if bn else marble.position, t)
	marble.queue_free()
	if my_run != _run_id:
		return
	_ring(bell)


func _roll(m: Node3D, to: Vector3, seconds: float) -> void:
	var tw := create_tween()
	tw.tween_property(m, "position", to, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished


func _ring(bell: int) -> void:
	var bn := get_node_or_null("Bell%d" % bell) as Node3D
	var right := progress < tune.size() and tune[progress] == bell
	Sfx.play_at(StringName("bell_%d" % bell), bn if bn else self)
	if bn:
		var tw := create_tween()
		tw.tween_property(bn, "rotation_degrees:z", 14.0, 0.08)
		tw.tween_property(bn, "rotation_degrees:z", -10.0, 0.14)
		tw.tween_property(bn, "rotation_degrees:z", 0.0, 0.2)
	if not right:
		_run_id += 1  # stops the drops still to come
		running = false
		progress = 0
		Sfx.play_at(&"buzz", self, -2.0)
		_set_lamps(0)
		rang.emit(bell, false)
		failed.emit()
		return
	progress += 1
	_set_lamps(progress)
	rang.emit(bell, true)  # after `progress` moves on, so listeners see the next note
	if progress >= tune.size():
		running = false
		_run_id += 1
		Sfx.play_at(&"solved", self)
		GameState.set_flag(solved_flag, true)
		for n in ["A", "B", "C"]:
			var gt := gate(n)
			if gt:
				gt.enabled = false
		solved.emit()


func _set_lamps(n: int) -> void:
	var p := get_node_or_null("Progress")
	if p == null:
		return
	var i := 0
	for c in p.get_children():
		var mi := c as MeshInstance3D
		if mi == null:
			continue
		var mat := mi.get_active_material(0) as StandardMaterial3D
		if mat:
			mat.emission_energy_multiplier = 3.0 if i < n else 0.05
		i += 1


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds / time_scale).timeout
