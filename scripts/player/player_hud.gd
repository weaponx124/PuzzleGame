class_name PlayerHud
extends Control
## Per-player overlay: centre dot (walking), inspect cursor, context hint, device tag.

var player: Player
var hint: Label
var tag: Label


func _ready() -> void:
	hint = Label.new()
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint.offset_top = -90
	hint.offset_bottom = -50
	hint.offset_left = -400
	hint.offset_right = 400
	hint.add_theme_font_size_override("font_size", 22)
	hint.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	add_child(hint)

	tag = Label.new()
	tag.position = Vector2(20, 14)
	tag.add_theme_font_size_override("font_size", 18)
	tag.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	add_child(tag)


func _process(_delta: float) -> void:
	queue_redraw()
	if player == null or player.input == null:
		return
	var inp := player.input
	if inp.device == InputRouter.NONE:
		tag.text = "P%d · test partner (F3 / Back to take control)" % (player.player_index + 1)
		hint.text = ""
		return
	tag.text = "P%d · %s" % [player.player_index + 1, "Keyboard & Mouse" if inp.using_mouse else "Controller"]
	if GameState.solo and OS.is_debug_build():
		var main := get_tree().get_first_node_in_group(&"main")
		if main and main.test_partner:
			tag.text += "  ◀ you"
		elif main:
			tag.text += "  ·  F2 / Back: add test partner"
	tag.modulate = Player.PLAYER_COLORS[player.player_index].lightened(0.3)
	var text := ""
	if player.state == Player.State.WALK:
		if player.focused:
			text = player.focused.get_hint(inp.using_mouse)
	else:
		var part := player.dragging_part if player.dragging_part else player.hovered_part
		if part:
			text = part.get_hint(inp.using_mouse)
		text += ("    " if text != "" else "") + ("[Q / Right-click] Back" if inp.using_mouse else "(B) Back")
	hint.text = text


func _draw() -> void:
	if player == null:
		return
	if player.state == Player.State.WALK:
		var r := 4.0 if player.focused else 2.5
		draw_circle(size * 0.5, r + 1.5, Color(0, 0, 0, 0.5))
		draw_circle(size * 0.5, r, Color(1, 1, 1, 0.9))
	else:
		var c := player.cursor
		var active := player.hovered_part != null or player.dragging_part != null
		var col := Color(1.0, 0.85, 0.5) if active else Color(1, 1, 1, 0.85)
		draw_arc(c, 13.0, 0, TAU, 32, Color(0, 0, 0, 0.5), 4.0)
		draw_arc(c, 13.0, 0, TAU, 32, col, 2.0)
		if player.dragging_part:
			draw_circle(c, 6.0, col)
		elif active:
			draw_circle(c, 3.0, col)
