class_name MouseRun
extends PuzzlePart
## Whitlock's clockwork mouse and the mouse-ways in the walls. Put the mouse in its nest (an
## ItemSocket: `requires_flag` is its filled_flag), set the junction levers, then click (or nudge)
## to wind it and let it go. It scurries through the walls along the route the levers pick (you
## hear it go), pops out at the end, and trots home again. Reaching `goal` sets `solved_flag`.
##
## The tunnels are marker Node3Ds under `ways_path`, named for the places in `graph`. `graph` maps
## each junction to [where it goes with its lever up, where it goes with its lever down] (a plain
## tunnel, like the one from the nest, lists one place); `levers`
## maps each junction to its Lever. A place not in `graph` is an end. `ends` maps an end to what
## the players are told when the mouse comes out there (a "~sound" prefix plays that sound first).

signal ran(end: String)

@export var ways_path: NodePath = ^"../Ways"
@export var start := "Hole"
@export var graph: Dictionary = {}
@export var levers: Dictionary = {}
@export var ends: Dictionary = {}
@export var goal := "Vent"
@export var solved_flag: StringName
@export var speed := 1.8  ## Metres a second through the walls.
@export var runner_path: NodePath = ^"../Runner"  ## The mouse that pops out (hidden otherwise).
@export var socket_path: NodePath = ^"../Nest"  ## The nest: its mouse is hidden while it's out.

var running := false


func _ready() -> void:
	var r := get_node_or_null(runner_path) as Node3D
	if r:
		r.visible = false


## Until the mouse is in its nest, clicks go to the nest (the socket under this part).
func is_pickable() -> bool:
	return enabled and is_unlocked()


func get_hint(player: Node) -> String:
	if not is_unlocked():
		return "An empty mouse nest"
	if running:
		return "Off it goes!"
	return glyph(player) + "Wind the mouse and let it go"


var guard: GuessGuard
var _by: Node


func press(player: Node) -> void:
	_go(player)


func nudge(player: Node, _steps: int) -> void:
	_go(player)


## A run that misses the goal counts against a GuessGuard, so working through every lever
## setting in turn soon wears the spring out for a while.
func _go(player: Node) -> void:
	if running or not can_use():
		return
	if guard == null:
		guard = GuessGuard.for_node(self)
		guard.jam_text = "The mouse's spring is worn out. Let it rest %d seconds."
	if not guard.allow(player, self):
		return
	_by = player
	run()


## The places the mouse passes, start to end, with the levers as they are now.
func route() -> PackedStringArray:
	var path := PackedStringArray([start])
	var at := start
	var guard := 0
	while graph.has(at) and guard < 32:
		var lever := get_node_or_null(levers.get(at, NodePath())) as Lever
		var down := lever != null and lever.is_on
		var ways: Array = graph[at]
		at = String(ways[1 if down and ways.size() > 1 else 0])
		path.append(at)
		guard += 1
	return path


func run() -> void:
	if running or not can_use():
		return
	running = true
	var nest := get_node_or_null(socket_path)
	var nest_mouse := nest.get_node_or_null("Anchor") as Node3D if nest else null
	var path := route()
	var end := path[path.size() - 1]
	Sfx.play_at(&"mouse_wind", self)
	await get_tree().create_timer(0.5).timeout
	if nest_mouse:
		nest_mouse.visible = false
	# The scurry: a sound that moves through the walls from marker to marker.
	var ways := get_node_or_null(ways_path)
	var ear := Node3D.new()
	ear.name = "Scurry"
	add_child(ear)
	ear.global_position = global_position
	for k in range(1, path.size()):
		var m := ways.get_node_or_null(path[k]) as Node3D if ways else null
		if m == null:
			continue
		var from := ear.global_position
		var dur := maxf(0.25, from.distance_to(m.global_position) / speed)
		var t := 0.0
		var tick := 0.0
		while t < dur:
			var dt := get_process_delta_time()
			t += dt
			tick -= dt
			ear.global_position = from.lerp(m.global_position, minf(1.0, t / dur))
			if tick <= 0.0:
				Sfx.play_at(&"mouse_skitter", ear, -8.0, 0.15)
				tick = 0.16
			await get_tree().process_frame
	ear.queue_free()
	await _pop_out(end)
	if nest_mouse:
		nest_mouse.visible = true
	Sfx.play_at(&"mouse_squeak", self, -6.0, 0.2)
	running = false
	ran.emit(end)
	if end != goal:
		if guard:
			guard.wrong(_by if is_instance_valid(_by) else null, self)
	elif solved_flag != &"":
		GameState.set_flag(solved_flag, true)


func _pop_out(end: String) -> void:
	var ways := get_node_or_null(ways_path)
	var m := ways.get_node_or_null(end) as Node3D if ways else null
	var runner := get_node_or_null(runner_path) as Node3D
	var say := String(ends.get(end, ""))
	if say.begins_with("~"):
		var cut := say.find(" ")
		Sfx.play_at(StringName(say.substr(1, cut - 1)), m if m else self)
		say = say.substr(cut + 1)
	else:
		Sfx.play_at(&"mouse_squeak", m if m else self)
	if runner and m:
		runner.global_position = m.global_position
		runner.global_basis = m.global_basis
		runner.scale = Vector3.ONE * 0.01
		runner.visible = true
		var tw := create_tween()
		tw.tween_property(runner, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(runner, "position:y", runner.position.y + 0.04, 0.12)
		tw.tween_property(runner, "position:y", runner.position.y, 0.12)
	if say != "":
		_tell(say)
	await get_tree().create_timer(1.8).timeout
	if runner:
		runner.visible = false


func _tell(text: String) -> void:
	var main := get_tree().get_first_node_in_group(&"main")
	if main:
		for pl: Player in main.players:
			pl.notify(text)
