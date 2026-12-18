class_name PlayerHud
extends Control
## Per-player overlay: centre dot / cursor, context hint, messages, held item, device tag.

var player: Player
var hint: Label
var tag: Label
var msg: Label
var held: Label
var title: Label
var paper: PanelContainer  ## Reading / journal sheet.
var paper_title: Label
var paper_body: Label
var paper_foot: Label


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
	_build_paper()


func _build_paper() -> void:
	paper = PanelContainer.new()
	paper.set_anchors_preset(Control.PRESET_CENTER)
	paper.anchor_left = 0.5; paper.anchor_right = 0.5; paper.anchor_top = 0.5; paper.anchor_bottom = 0.5
	paper.offset_left = -330; paper.offset_right = 330; paper.offset_top = -240; paper.offset_bottom = 240
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.93, 0.88, 0.76)
	sb.border_color = Color(0.45, 0.33, 0.2)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(28)
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 12
	paper.add_theme_stylebox_override("panel", sb)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(paper)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	paper.add_child(box)
	var ink := Color(0.18, 0.12, 0.08)
	paper_title = Label.new()
	paper_title.add_theme_font_size_override("font_size", 28)
	paper_title.add_theme_color_override("font_color", ink)
	paper_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(paper_title)
	paper_body = Label.new()
	paper_body.add_theme_font_size_override("font_size", 21)
	paper_body.add_theme_color_override("font_color", ink)
	paper_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	paper_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(paper_body)
	paper_foot = Label.new()
	paper_foot.add_theme_font_size_override("font_size", 16)
	paper_foot.add_theme_color_override("font_color", ink.lightened(0.3))
	paper_foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(paper_foot)
	paper.visible = false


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
	paper.visible = player.state in [Player.State.READ, Player.State.JOURNAL]
	if inp.device == InputRouter.NONE:
		tag.text = "P%d · test partner (F3 / Back to take control)" % (player.player_index + 1)
		hint.text = ""
		held.text = ""
		return
	tag.text = "P%d · %s    %s ping  ·  %s journal" % [player.player_index + 1,
		"Keyboard & Mouse" if m else "Controller", "[F]" if m else "D-pad ↑", "[J]" if m else "D-pad ↓"]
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
			if not player.inventory.find_recipe(item).is_empty():
				text += "    " + ("[C] " if m else "(X) ") + "Combine"
			text += "    " + Interactable.glyph(player, &"back") + "Put away"
		Player.State.READ:
			held.text = ""
			paper_title.text = player.reading_title
			paper_body.text = player.reading_text
			paper_foot.text = Interactable.glyph(player, &"back") + "Put it down"
		Player.State.JOURNAL:
			held.text = ""
			_fill_journal(m)
	hint.text = text if player.state != Player.State.READ and player.state != Player.State.JOURNAL else ""


func _fill_journal(m: bool) -> void:
	var entries := GameState.journal
	var loot := "Take so far: £%d  (%d valuables)" % [GameState.take, GameState.loot.size()]
	if entries.is_empty():
		paper_title.text = "Heist Journal"
		paper_body.text = "Nothing noted yet. Read notes and look closely at what you pick up — clues land here for both of you.\n\n" + loot
	else:
		var i := clampi(player.journal_index, 0, entries.size() - 1)
		var e: Dictionary = entries[i]
		paper_title.text = "%s   (%d/%d)" % [e.title, i + 1, entries.size()]
		paper_body.text = String(e.text) + "\n\n" + loot
	paper_foot.text = ("Scroll / W S" if m else "LB RB / stick") + ": flip pages    " + Interactable.glyph(player, &"back") + "Close"


func _part_hint() -> String:
	var part := player.dragging_part if player.dragging_part else player.hovered_part
	return part.get_hint(player) if part and is_instance_valid(part) else ""


func _draw() -> void:
	if player == null or not is_instance_valid(player):
		return
	_draw_pings()
	if player.state in [Player.State.READ, Player.State.JOURNAL]:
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


## Pings from anyone: a marker where they land, pinned to the screen edge when off-screen.
func _draw_pings() -> void:
	if player.view == null or size.x < 200 or size.y < 200:
		return
	var cam: Camera3D = player.view.camera
	var font := get_theme_default_font()
	for p in get_tree().get_nodes_in_group(&"pings"):
		var ping := p as Ping
		if ping == null or ping.is_queued_for_deletion():
			continue
		var col := ping.color
		var pos := ping.global_position
		var behind := cam.is_position_behind(pos)
		var sp := cam.unproject_position(pos)
		if behind:
			sp = size - sp
		var margin := 40.0
		var inside := not behind and Rect2(Vector2(margin, margin), size - Vector2(margin, margin) * 2).has_point(sp)
		if inside:
			continue  # the in-world marker shows it
		var centre := size * 0.5
		var dir := (sp - centre).normalized()
		if dir == Vector2.ZERO:
			dir = Vector2.DOWN
		var half := centre - Vector2(margin, margin)
		var t := minf(half.x / maxf(absf(dir.x), 0.001), half.y / maxf(absf(dir.y), 0.001))
		var at := centre + dir * t
		var tri := PackedVector2Array([at + dir * 18, at + dir.orthogonal() * 11, at - dir.orthogonal() * 11])
		draw_colored_polygon(tri, col)
		var d := player.global_position.distance_to(pos)
		draw_string(font, at - dir * 22 - Vector2(14, -6), "%dm" % roundi(d), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, col)
