class_name WhackStart
extends PuzzlePart
## Starts a WhackGame (`game_path`) when used, if the player holds `tool` (empty: bare hands).
## Works while walking.

@export var game_path: NodePath
@export var tool: StringName
@export var need_tool_text := "You need something to cut with."
@export var start_text := ""
## Take the tool from whoever started the winning round.
@export var consume_tool := true

var _starter: Node


func _ready() -> void:
	var g := _game()
	if g:
		g.solved.connect(_on_solved)


func _init() -> void:
	require_inspect = false


func is_pickable() -> bool:
	var g := _game()
	return enabled and g != null and not g.running and not g.is_solved()



func get_hint(player: Node) -> String:
	var held: ItemDef = player.inventory.held_item()
	if tool == &"" or (held and held.id == tool):
		return glyph(player) + prompt
	return need_tool_text


func press(player: Node) -> void:
	var g := _game()
	if g == null or g.running or g.is_solved():
		return
	var held: ItemDef = player.inventory.held_item()
	if tool != &"" and (held == null or held.id != tool):
		Sfx.play_at(&"deny", self)
		player.notify(need_tool_text)
		return
	Sfx.play_at(&"snip", self)
	if start_text != "":
		player.notify(start_text)
	_starter = player
	g.start()


func nudge(player: Node, _steps: int) -> void:
	press(player)


func _on_solved() -> void:
	var hb := get_node_or_null("Hitbox") as CollisionObject3D
	if hb:
		hb.collision_layer = 0
	if consume_tool and tool != &"" and _starter and _starter.inventory.has(tool):
		for it: ItemDef in _starter.inventory.items:
			if it.id == tool:
				_starter.inventory.remove(it)
				break


func _game() -> WhackGame:
	return get_node_or_null(game_path) as WhackGame
