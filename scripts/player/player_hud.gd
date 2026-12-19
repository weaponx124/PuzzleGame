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
var banner_label: Label  ## "Solved!" pop-up (banner()).
var subtitle_label: Label  ## Voices on the telephone (subtitle()).
var _subtitle_left := 0.0
var _banner_tween: Tween
var paper_title: Label
var paper_body: Label
var paper_foot: Label

const INV_COLUMNS := 4
const LEATHER := Color(0.11, 0.085, 0.065, 0.94)
const BRASS := Color(0.78, 0.6, 0.32)
const CREAM := Color(0.95, 0.9, 0.8)


## Where the inventory panel and its slots sit in a view of this size.
static func inventory_layout(n: int, view_size: Vector2) -> Dictionary:
	var s := clampf(view_size.x * 0.1, 64.0, 112.0)
	var gap := roundf(s * 0.14)
	var pad := 22.0
	var rows := maxi(1, ceili(n / float(INV_COLUMNS)))
	var grid := Vector2(INV_COLUMNS * s + (INV_COLUMNS - 1) * gap, rows * s + (rows - 1) * gap)
	var header := 40.0
	var details := 118.0
	var w := maxf(grid.x + pad * 2, minf(view_size.x - 40.0, 560.0))
	var h := pad + header + grid.y + pad + details + pad
	var panel := Rect2(Vector2((view_size.x - w) * 0.5, maxf(16.0, (view_size.y - h) * 0.5 - 30.0)), Vector2(w, h))
	var origin := panel.position + Vector2((w - grid.x) * 0.5, pad + header)
	var slots: Array[Rect2] = []
	for i in n:
		var c := i % INV_COLUMNS
		var r := i / INV_COLUMNS
		slots.append(Rect2(origin + Vector2(c * (s + gap), r * (s + gap)), Vector2(s, s)))
	return {
		"panel": panel,
		"slots": slots,
		"details": Rect2(panel.position.x + pad, origin.y + grid.y + pad, w - pad * 2, details),
	}


## The slot index under a point in the panel, or -1.
static func inventory_slot_at(pos: Vector2, n: int, view_size: Vector2) -> int:
	var slots: Array[Rect2] = inventory_layout(n, view_size).slots
	for i in slots.size():
		if slots[i].grow(4.0).has_point(pos):
			return i
	return -1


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
	banner_label = _label(44)
	banner_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_span(banner_label, 90, 200)
	banner_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.35))
	banner_label.add_theme_color_override("font_outline_color", Color(0.35, 0.12, 0.05))
	banner_label.add_theme_constant_override("outline_size", 10)
	banner_label.pivot_offset = Vector2(440, 55)
	banner_label.modulate.a = 0.0
	subtitle_label = _label(26)
	subtitle_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_span(subtitle_label, -260, -160)
	subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	subtitle_label.add_theme_color_override("font_color", Color(0.85, 0.95, 1.0))
	subtitle_label.add_theme_color_override("font_outline_color", Color(0.05, 0.08, 0.15))
	subtitle_label.add_theme_constant_override("outline_size", 8)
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


## Show a line of speech at the bottom for `seconds`.
func subtitle(text: String, seconds: float) -> void:
	subtitle_label.text = text
	_subtitle_left = seconds


## Pop a big "<title> solved!" in the top middle: it bounces in and fades after a moment.
func banner(text: String) -> void:
	banner_label.text = "%s solved!" % text
	if _banner_tween:
		_banner_tween.kill()
	banner_label.scale = Vector2(0.4, 0.4)
	banner_label.modulate.a = 1.0
	_banner_tween = create_tween()
	_banner_tween.tween_property(banner_label, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_banner_tween.tween_interval(1.8)
	_banner_tween.tween_property(banner_label, "modulate:a", 0.0, 0.6)


func _label(font_size: int) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	# A dark outline too, so prompts stay readable over bright walls and warm wood.
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.03, 0.9))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _span(l: Label, top: float, bottom: float) -> void:
	l.offset_top = top
	l.offset_bottom = bottom
	l.offset_left = -440
	l.offset_right = 440


func _process(delta: float) -> void:
	queue_redraw()
	if _subtitle_left > 0.0:
		_subtitle_left -= delta
		if _subtitle_left <= 0.0:
			subtitle_label.text = ""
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
				# Something down by the floor: remind them they can get down to it.
				if not player.crouching and player.focused.global_position.y < player.global_position.y + 0.7:
					text += "    " + Interactable.glyph(player, &"crouch") + "Crouch"
			if item:
				var n := player.inventory.size()
				held.text = "Holding: %s%s    %sPockets" % [item.display_name,
					(" (%d/%d)" % [player.inventory.held + 1, n]) if n > 1 else "",
					Interactable.glyph(player, &"inventory")]
			else:
				held.text = ""
		Player.State.INVENTORY:
			held.text = ""
			if item:
				text = Interactable.glyph(player, &"interact") + "Examine"
				if not player.inventory.find_recipe(item).is_empty():
					text += "    " + Interactable.glyph(player, &"combine") + "Combine"
				text += "    " + Interactable.glyph(player, &"back") + "Close  (hold: drop)"
			else:
				text = Interactable.glyph(player, &"back") + "Close"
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
				text += "    " + Interactable.glyph(player, &"combine") + "Combine"
			text += "    " + Interactable.glyph(player, &"back") + "Back to pockets"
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
		_draw_hotbar()
	elif player.state == Player.State.INVENTORY:
		_draw_inventory()
		if player.input and player.input.using_mouse:
			draw_arc(player.cursor, 9.0, 0, TAU, 24, Color(0, 0, 0, 0.6), 4.0)
			draw_arc(player.cursor, 9.0, 0, TAU, 24, CREAM, 2.0)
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


## Small icons of everything carried, above the "Holding" line; the one in hand is lit.
func _draw_hotbar() -> void:
	var inv := player.inventory
	if inv.is_empty() or player.input == null or player.input.device == InputRouter.NONE:
		return
	var s := 44.0
	var gap := 6.0
	var right := size.x - 20.0
	var y := size.y - 44.0 - s
	for i in inv.size():
		var r := Rect2(Vector2(right - (inv.size() - i) * (s + gap) + gap, y), Vector2(s, s))
		var sel := i == inv.held
		draw_rect(r, Color(0, 0, 0, 0.55 if sel else 0.35))
		_draw_item_picture(inv.items[i], r.grow(-3), 11, 1.0 if sel else 0.6)
		draw_rect(r, BRASS if sel else Color(1, 1, 1, 0.2), false, 2.0 if sel else 1.0)


func _draw_inventory() -> void:
	var inv := player.inventory
	var font := get_theme_default_font()
	var lay := inventory_layout(inv.size(), size)
	var panel: Rect2 = lay.panel
	draw_rect(Rect2(panel.position + Vector2(6, 8), panel.size), Color(0, 0, 0, 0.35))
	draw_rect(panel, LEATHER)
	draw_rect(panel.grow(-5), BRASS.darkened(0.45), false, 1.0)
	draw_rect(panel, BRASS, false, 2.0)
	var head := "Pockets  ·  P%d" % (player.player_index + 1)
	draw_string(font, panel.position + Vector2(0, 42), head, HORIZONTAL_ALIGNMENT_CENTER, panel.size.x, 24, BRASS.lightened(0.25))
	var held := inv.held_item()
	var partner_of := inv.find_recipe(held)
	var slots: Array[Rect2] = lay.slots
	for i in slots.size():
		var r := slots[i]
		var it := inv.items[i]
		var sel := i == inv.held
		draw_rect(r, Color(0.25, 0.2, 0.15, 0.95) if sel else Color(0.05, 0.04, 0.03, 0.8))
		_draw_item_picture(it, r.grow(-6), 13, 1.0)
		if not partner_of.is_empty() and partner_of[0] == it:
			draw_string(font, r.position + Vector2(r.size.x - 22, 22), "+", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.6, 0.95, 0.6))
		draw_rect(r, BRASS.lightened(0.2) if sel else BRASS.darkened(0.5), false, 3.0 if sel else 1.0)
		if sel and player.drop_progress >= 0.0:
			var c := r.get_center()
			var rad := r.size.x * 0.5 + 8.0
			draw_arc(c, rad, -PI / 2, -PI / 2 + TAU * clampf(player.drop_progress, 0.0, 1.0), 48, Color(1.0, 0.45, 0.3), 4.0)
	var d: Rect2 = lay.details
	if held:
		draw_string(font, d.position + Vector2(0, 26), held.display_name, HORIZONTAL_ALIGNMENT_CENTER, d.size.x, 24, CREAM)
		if player.drop_progress >= 0.0:
			draw_string(font, d.position + Vector2(0, 58), "Keep holding to drop it…", HORIZONTAL_ALIGNMENT_CENTER, d.size.x, 18, Color(1.0, 0.55, 0.4))
		else:
			var desc := held.description
			if not partner_of.is_empty():
				desc += "  It might fit together with the %s." % (partner_of[0] as ItemDef).display_name.to_lower()
			draw_multiline_string(font, d.position + Vector2(0, 56), desc, HORIZONTAL_ALIGNMENT_CENTER, d.size.x, 17, 3, CREAM.darkened(0.15))
	else:
		draw_string(font, d.position + Vector2(0, 26), "Your pockets are empty.", HORIZONTAL_ALIGNMENT_CENTER, d.size.x, 22, CREAM.darkened(0.2))
	var partner := _partner_items()
	if partner != "":
		draw_string(font, d.position + Vector2(0, d.size.y - 4), partner, HORIZONTAL_ALIGNMENT_CENTER, d.size.x, 15, CREAM.darkened(0.4))


## The item's rendered icon, or its name when it has no model.
func _draw_item_picture(it: ItemDef, r: Rect2, font_size: int, alpha: float) -> void:
	var tex := ItemIcons.icon(it)
	if tex:
		draw_texture_rect(tex, r, false, Color(1, 1, 1, alpha))
	else:
		draw_multiline_string(get_theme_default_font(), r.position + Vector2(0, r.size.y * 0.45), it.display_name,
			HORIZONTAL_ALIGNMENT_CENTER, r.size.x, font_size, 3, Color(CREAM, alpha))


func _partner_items() -> String:
	var main := get_tree().get_first_node_in_group(&"main")
	if main == null:
		return ""
	for p in main.players:
		var other := p as Player
		if other == null or other == player or other.inventory.is_empty():
			continue
		var names: PackedStringArray = []
		for it in other.inventory.items:
			names.append(it.display_name)
		return "P%d carries: %s" % [other.player_index + 1, ", ".join(names)]
	return ""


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
