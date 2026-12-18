class_name Ping
extends Node3D
## A "look here!" marker placed by a player. Visible to both players through walls;
## the partner's HUD also shows an arrow at the screen edge when it's off-screen.

const LIFETIME := 4.0

var owner_index := 0
var color := Color.WHITE
var age := 0.0

var _label: Label3D


static func place(level: Node, at: Vector3, player_index: int, tint: Color) -> Ping:
	for p in level.get_tree().get_nodes_in_group(&"pings"):
		if p.owner_index == player_index:
			p.queue_free()  # one ping per player
	var ping := Ping.new()
	ping.owner_index = player_index
	ping.color = tint
	level.add_child(ping)
	ping.global_position = at
	return ping


func _ready() -> void:
	add_to_group(&"pings")
	_label = Label3D.new()
	_label.text = "▼"
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.fixed_size = true
	_label.no_depth_test = true
	_label.render_priority = 10
	_label.pixel_size = 0.0012
	_label.font_size = 48
	_label.outline_size = 12
	_label.modulate = color
	_label.outline_modulate = Color(0, 0, 0, 0.8)
	_label.offset = Vector2(0, 22)
	add_child(_label)
	Sfx.play_at(&"ping", self, -6.0, 0.0)


func _process(delta: float) -> void:
	age += delta
	if age >= LIFETIME:
		queue_free()
		return
	var pulse := 1.0 + 0.25 * sin(age * 9.0) * maxf(0.0, 1.0 - age)
	_label.scale = Vector3.ONE * pulse
	_label.modulate.a = clampf((LIFETIME - age) / 0.6, 0.0, 1.0)
