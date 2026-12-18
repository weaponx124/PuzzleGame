class_name LevelExit
extends Area3D
## When every player in the session stands inside (and requires_flag is set), the game
## moves on to next_level. One player waiting gets a "waiting for your partner" note.

@export_file("*.tscn") var next_level := ""
@export var requires_flag: StringName

var _inside: Array[Node] = []
var _nagged := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	monitoring = true
	body_entered.connect(_on_enter)
	body_exited.connect(_on_exit)


func _on_enter(body: Node) -> void:
	if body is Player and not _inside.has(body):
		_inside.append(body)


func _on_exit(body: Node) -> void:
	_inside.erase(body)
	_nagged = false


func _physics_process(_delta: float) -> void:
	if _inside.is_empty() or next_level == "":
		return
	if requires_flag != &"" and not GameState.get_flag(requires_flag):
		return
	var main := get_tree().get_first_node_in_group(&"main")
	if main == null:
		return
	var everyone: Array = main.players
	for p in _inside:
		if p.state != Player.State.WALK:
			return  # let them finish reading the last note first
	for p in everyone:
		if not _inside.has(p):
			if not _nagged:
				_nagged = true
				for q in _inside:
					q.notify("Waiting for your partner…")
			return
	set_physics_process(false)
	main.change_level.call_deferred(next_level)
