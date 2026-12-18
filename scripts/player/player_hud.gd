class_name PlayerHud
extends Control
## Per-player overlay: centre dot / cursor, context hint, messages, held item, device tag.

var player: Player
var hint: Label
var tag: Label
var msg: Label
var held: Label
var title: Label


func _ready() -> void:
	hint = _label(22)
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_span(hint, -90, -50)
	msg = _label(24)
	msg.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_span(msg, -150, -105)
	msg.add_theme_color_override("font_color", Color(1.0, 0.88, 0.6))
	title = _label(26)
	title.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_span(title, 40, 140)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	held = _label(18)
	held.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	held.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	held.offset_left = -600
	held.offset_right = -20
	held.offset_top = -40
	held.offset_bottom = -12
	tag = _label(18)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	tag.position = Vector2(20, 14)


func _label(font_size: int) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _span(l: Label, top: float, bottom: float) -> void:
	l.offset_top = top
	l.offset_bottom = bottom
	l.offset_left = -440
	l.offset_right = 440


func _process(_delta: float) -> void:
	queue_redraw()
	if player == null or not is_instance_valid(player) or player.input == null:
		return
	var inp := player.input
	var m := inp.using_mouse
	msg.text = player.message if player.message_time > 0.0 else ""
	title.text = ""
	if inp.device == InputRouter.NONE:
		tag.text = "P%d · test partner (F3 / Back to take control)" % (player.player_index + 1)
		hint.text = ""
		held.text = ""
		return
	tag.text = "P%d · %s" % [player.player_index + 1, "Keyboard & Mouse" if m else "Controller"]
	tag.modulate = Player.PLAYER_COLORS[player.player_index].lightened(0.3)
	if GameState.solo and OS.is_debug_build():
		var main := get_tree().get_first_node_in_group(&"main")
		if main and main.test_partner:
			tag.text += "  ◀ you"
		elif main:
			tag.text += "  ·  F2 / Back: add test partner"

	var item := player.inventory.held_item()
	var text := ""
	match player.state:
		Player.State.WALK:
			if player.focused:
				text = player.focused.get_hint(player)
			if item:
				var n := player.inventory.size()
				held.text = "Holding: %s%s    %sItems    %sDrop" % [item.display_name,
					(" (%d/%d)" % [player.inventory.held + 1, n]) if n > 1 else "",
					Interactable.glyph(player, &"inventory"), Interactable.glyph(player, &"back")]
			else:
				held.text = ""
		Player.State.INSPECT:
			held.text = ("Holding: " + item.display_name) if item else ""
			text = _part_hint()
			text += ("    " if text != "" else "") + Interactable.glyph(player, &"back") + "Back"
		Player.State.EXAMINE:
			held.text = ""
			if item:
				title.text = item.display_name + ("\n" + item.description if item.description != "" else "")
			text = _part_hint()
			if text == "":
				text = "Drag to turn it over" if m else "Right stick to turn it over"
			if player.inventory.size() > 1:
				text += "    " + ("Scroll" if m else "LB/RB") + ": other items"
			text += "    " + Interactable.glyph(player, &"back") + "Put away"
	hint.text = text


func _part_hint() -> String:
	var part := player.dragging_part if player.dragging_part else player.hovered_part
	return part.get_hint(player) if part and is_instance_valid(part) else ""


func _draw() -> void:
	if player == null or not is_instance_valid(player):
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
