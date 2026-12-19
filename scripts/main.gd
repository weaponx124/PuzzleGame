extends Node
## Game root: lobby (players join with any device), split-screen session, pause menu,
## moving between rooms and saving.

const FIRST_LEVEL := "res://scenes/levels/study.tscn"
## Tests and captures start in the toolkit sandbox (the old Study) unless they pick a level.
const SANDBOX_LEVEL := "res://scenes/levels/test_room.tscn"
const AUTOSAVE_DELAY := 1.0
const PLAYER_SCENE := preload("res://scenes/player/player.tscn")

enum Mode { LOBBY, PLAYING, PAUSED }

var mode := Mode.LOBBY
var players: Array[Player] = []
var views: Array[PlayerView] = []
var level: Level
var level_path := ""
var _save_in := -1.0  ## Countdown to an autosave after progress; < 0 when nothing is pending.
var player_count := 0  ## Real players: 1 = solo, 2 = co-op.
var paused_by := -1
## Level path -> GameState snapshot from when the players walked in, in the order rooms were
## reached. Saved with the heist; the Restart page replays a room from its snapshot.
var room_starts: Dictionary = {}
var paused_input: PlayerInput

## Solo testing aid (debug builds): a second body you can swap into, so two-person
## puzzles can be tested alone. F2 adds/removes it; F3 or controller Back swaps control.
var test_partner := false
var controlled := 0  ## Which body the solo player is driving.
var _idle_input := PlayerInput.new(-1)

var split: HBoxContainer
var lobby: Control
var lobby_label: Label
var pause_menu: Control
var pause_title: Label
var pause_buttons: Array[Button] = []
var switch_button: Button
var pause_pages: Dictionary = {}  ## "main" / "hints" / "settings" -> VBoxContainer
var hints_list: VBoxContainer
var restart_page: VBoxContainer
var confirm_page: VBoxContainer
var confirm_label: Label
var _confirm_action := Callable()


func _ready() -> void:
	add_to_group(&"main")
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	InputRouter.device_claimed.connect(_on_device_claimed)
	GameState.flag_changed.connect(func(_f: StringName, _v: Variant) -> void: _queue_save())
	GameState.journal_added.connect(func(_e: Dictionary) -> void: _queue_save())
	GameState.loot_added.connect(func(_i: ItemDef) -> void: _queue_save())
	if DevTools.args.has("continue") and SaveSystem.exists():
		start_game(1, false, SaveSystem.read())
	elif DevTools.requested_players > 0:
		start_game(DevTools.requested_players, true)
	elif DevTools.solo:
		start_game(1)
	else:
		show_lobby()


# --- Session -----------------------------------------------------------------

func show_lobby() -> void:
	_clear_session()
	mode = Mode.LOBBY
	InputRouter.reset()
	InputRouter.start_claim(0, 0.2)
	lobby.visible = true
	split.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Start a session. With virtual=true the players are driven by scripts (tests/captures).
## Pass save data (SaveSystem.read()) to continue a heist instead of starting fresh.
func start_game(count: int, virtual := false, save: Dictionary = {}) -> void:
	_clear_session()
	player_count = count
	InputRouter.cancel_claim()
	if virtual:
		for i in count:
			InputRouter.assign(i, InputRouter.VIRTUAL)
	InputRouter.solo_any_device = count == 1 and not virtual
	if save.is_empty():
		GameState.reset()
	else:
		SaveSystem.restore_game_state(save)
	GameState.solo = count == 1

	var first := SANDBOX_LEVEL if DevTools.is_scripted() else FIRST_LEVEL
	var path: String = save.get("level", DevTools.args.get("level", first))
	if not path.begins_with("res://"):
		path = "res://scenes/levels/%s.tscn" % path  # --level=gadget_room
	if not ResourceLoader.exists(path):
		path = first
	room_starts = (save.get("room_starts", {}) as Dictionary).duplicate(true)
	if not room_starts.has(path):
		room_starts[path] = SaveSystem.snapshot_state()
	_load_level(path, save)
	for i in count:
		_spawn_player(i, InputRouter.player(i))
	if not save.is_empty():
		SaveSystem.restore_players(players, save)
	views[1].visible = count > 1

	lobby.visible = false
	split.visible = true
	mode = Mode.PLAYING
	_update_mouse_mode()


func _load_level(path: String, save: Dictionary = {}) -> void:
	level_path = path
	level = (load(path) as PackedScene).instantiate()
	SaveSystem.prepare_level(level)
	views[0].viewport.add_child(level)
	SaveSystem.restore_level(level, save)


## Move everyone to the next room. Pockets are emptied (items belong to their room);
## loot, journal and flags carry on. Saves straight away.
func change_level(path: String) -> void:
	if level == null or not ResourceLoader.exists(path):
		push_error("change_level: no level at " + path)
		return
	for p in players:
		p.reset_to_walk()
		p.inventory.items.clear()
		p.inventory.held = -1
		p.inventory.changed.emit()
		level.remove_child(p)
	for ping in get_tree().get_nodes_in_group(&"pings"):
		ping.queue_free()
	level.get_parent().remove_child(level)
	level.queue_free()
	room_starts.erase(path)  # re-add last so the Restart page keeps the order rooms were reached
	room_starts[path] = SaveSystem.snapshot_state()
	_load_level(path)
	for p in players:
		level.add_child(p)
		p.set_spawn(level.get_spawn(p.player_index))
	for v in views:
		if v.player:
			v.snap_camera()
	save_now()


func save_now() -> void:
	_save_in = -1.0
	if level and mode != Mode.LOBBY:
		var data := SaveSystem.capture(level, players)
		data["room_starts"] = room_starts
		SaveSystem.write(data)


## Go back to the start of a room reached earlier: GameState rolls back to when the players
## first walked in (everything after is undone), and the room reloads fresh.
func replay_room(path: String) -> void:
	if not room_starts.has(path):
		return
	resume()
	var snap: Dictionary = room_starts[path]
	var solo := GameState.solo
	SaveSystem.restore_game_state(snap)
	GameState.solo = solo
	# Rooms reached after this one are forgotten: their snapshots hold the undone progress.
	var keep := {}
	for k: String in room_starts:
		keep[k] = room_starts[k]
		if k == path:
			break
	room_starts = keep
	change_level(path)


## Wipe the save and start over from the first room with the same players and devices.
func new_heist() -> void:
	var count := player_count
	resume()
	SaveSystem.erase()
	start_game(count)


func _queue_save() -> void:
	if mode != Mode.LOBBY and level:
		_save_in = AUTOSAVE_DELAY


func _spawn_player(i: int, inp: PlayerInput) -> Player:
	var p: Player = PLAYER_SCENE.instantiate()
	p.player_index = i
	p.name = "Player%d" % (i + 1)
	p.input = inp
	level.add_child(p)
	p.set_spawn(level.get_spawn(i))
	views[i].attach(p)
	players.append(p)
	for m in p.find_children("*", "MeshInstance3D", true, false):
		Level.outline(m as MeshInstance3D)
	return p


# --- Solo test partner ----------------------------------------------------------

func set_test_partner(enabled: bool) -> void:
	if player_count != 1 or enabled == test_partner or level == null:
		return
	if enabled:
		test_partner = true
		_spawn_player(1, _idle_input)
		views[1].visible = true
	else:
		if controlled == 1:
			swap_control()
		test_partner = false
		var p := players.pop_back() as Player
		p.end_inspect()
		p.queue_free()
		views[1].player = null
		views[1].hud.player = null
		views[1].visible = false


## Move the solo player's controls to the other body. The body left behind keeps its
## state (still inspecting, still standing on a plate...) but receives no input.
func swap_control() -> void:
	if not test_partner:
		return
	controlled = 1 - controlled
	for p in players:
		p.input = InputRouter.player(0) if p.player_index == controlled else _idle_input
	InputRouter.player(0).suppress_held()


func _input(event: InputEvent) -> void:
	if mode != Mode.PLAYING or player_count != 1 or not OS.is_debug_build():
		return
	var key := event as InputEventKey
	if key and key.pressed and not key.echo:
		if key.keycode == KEY_F2:
			set_test_partner(not test_partner)
		elif key.keycode == KEY_F3:
			swap_control()
	var pad := event as InputEventJoypadButton
	if pad and pad.pressed and pad.button_index == JOY_BUTTON_BACK:
		if not test_partner:
			set_test_partner(true)
		else:
			swap_control()


func _clear_session() -> void:
	test_partner = false
	controlled = 0
	get_tree().paused = false
	pause_menu.visible = false
	_save_in = -1.0
	players.clear()  # players are children of the level
	if level:
		# Detach now so a new session started this frame never overlaps the old one.
		level.get_parent().remove_child(level)
		level.queue_free()
		level = null
	for v in views:
		v.player = null
		v.hud.player = null


func _process(delta: float) -> void:
	if _save_in >= 0.0 and mode == Mode.PLAYING:
		_save_in -= delta
		if _save_in < 0.0:
			save_now()
	match mode:
		Mode.LOBBY:
			_update_lobby()
		Mode.PLAYING:
			for p in players:
				if p.input.just_pressed(&"pause"):
					open_pause(p.player_index)
					break
		Mode.PAUSED:
			if InputRouter.claiming_for < 0 and paused_input:
				if paused_input.just_pressed(&"pause"):
					resume()
				elif paused_input.just_pressed(&"back"):
					if pause_pages.main.visible:
						resume()
					else:
						show_pause_page("main")


func _update_mouse_mode() -> void:
	var wants_capture := false
	if mode == Mode.PLAYING and not DevTools.is_scripted():
		for p in players:
			if p.input.device == InputRouter.KBM or InputRouter.solo_any_device:
				wants_capture = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if wants_capture else Input.MOUSE_MODE_VISIBLE


# --- Lobby -------------------------------------------------------------------

func _update_lobby() -> void:
	var p1 := InputRouter.player(0)
	var p2 := InputRouter.player(1)
	if p1.device == InputRouter.NONE:
		lobby_label.text = "Player 1: press any button or click to join"
		return
	if p2.device == InputRouter.NONE and InputRouter.claiming_for != 1:
		InputRouter.start_claim(1)
	var lines := ["Player 1 — %s" % InputRouter.device_name(p1.device)]
	if p2.device == InputRouter.NONE:
		lines.append("Player 2: press any button on another device to join")
	else:
		lines.append("Player 2 — %s" % InputRouter.device_name(p2.device))
	lines.append("")
	var solo_tag := " (solo)" if p2.device == InputRouter.NONE else ""
	var count := 1 if p2.device == InputRouter.NONE else 2
	var keys := p1.device == InputRouter.KBM
	if SaveSystem.exists():
		lines.append("Player 1: %s continue the heist%s" % ["Enter —" if keys else "Start —", solo_tag])
		lines.append("%s start a new heist (erases the save)" % ["Tab —" if keys else "Y —"])
	else:
		lines.append("Player 1: press %s to begin%s" % ["Enter" if keys else "Start", solo_tag])
	lobby_label.text = "\n".join(lines)
	if p1.just_pressed(&"start"):
		start_game(count, false, SaveSystem.read())
	elif p1.just_pressed(&"inventory") and SaveSystem.exists():
		SaveSystem.erase()
		start_game(count)


# --- Pause / device switching --------------------------------------------------

func open_pause(player_index: int) -> void:
	paused_by = player_index
	paused_input = players[player_index].input
	mode = Mode.PAUSED
	get_tree().paused = true
	pause_title.text = "Paused — Player %d" % (player_index + 1)
	switch_button.visible = player_count > 1
	pause_menu.visible = true
	show_pause_page("main")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	paused_input.suppress_held()
	save_now()


func show_pause_page(page: String) -> void:
	for k in pause_pages:
		pause_pages[k].visible = k == page
	if page == "hints":
		_fill_hints()
	elif page == "restart":
		_fill_restart()
	var first := _first_focusable(pause_pages[page])
	if first:
		first.grab_focus()


func _first_focusable(n: Node) -> Control:
	for c in n.get_children():
		if c is BaseButton or c is Range:
			if (c as Control).visible:
				return c
		var deeper := _first_focusable(c)
		if deeper:
			return deeper
	return null


## Hints for the puzzles that are open right now. Each tier is a separate reveal.
func _fill_restart() -> void:
	for c in restart_page.get_children():
		restart_page.remove_child(c)
		c.queue_free()
	_note(restart_page, "Replay a room from the start. Progress made since you\nfirst entered it is undone (puzzles, loot, journal).")
	for path: String in room_starts:
		var title := _room_title(path)
		_menu_button(restart_page, "Replay " + title, _ask.bind(
			"Go back to the start of %s?\nEverything solved since then is undone." % title, replay_room.bind(path)))
	_menu_button(restart_page, "New heist", _ask.bind(
		"Start the whole heist over?\nThis erases the save.", new_heist))
	_menu_button(restart_page, "Back", show_pause_page.bind("main"))


func _ask(question: String, action: Callable) -> void:
	confirm_label.text = question
	_confirm_action = action
	show_pause_page("confirm")
	# Default to "No" so a double press can't wipe progress.
	confirm_page.get_child(2).grab_focus()


func _room_title(path: String) -> String:
	if level and level.scene_file_path == path and level.title != "":
		return level.title
	var st := (load(path) as PackedScene).get_state()
	for i in st.get_node_property_count(0):
		if st.get_node_property_name(0, i) == &"title":
			return String(st.get_node_property_value(0, i))
	return path.get_file().get_basename().capitalize()


func active_hints() -> Array[Hint]:
	var out: Array[Hint] = []
	for h in get_tree().get_nodes_in_group(&"hints"):
		if level and level.is_ancestor_of(h) and (h as Hint).is_active():
			out.append(h)
	return out


func _fill_hints() -> void:
	for c in hints_list.get_children():
		hints_list.remove_child(c)
		c.queue_free()
	var hints := active_hints()
	if hints.is_empty():
		_note(hints_list, "Nothing to hint at right now — look around!")
	for h in hints:
		var head := _note(hints_list, h.title)
		head.add_theme_font_size_override("font_size", 24)
		head.add_theme_color_override("font_color", Color(0.95, 0.8, 0.55))
		for t in h.revealed():
			_note(hints_list, "• " + t)
		var shown := h.revealed().size()
		if shown < h.tiers.size():
			var label := "Show a hint" if shown == 0 else ("Show the answer" if shown == h.tiers.size() - 1 else "Show another hint")
			var b := _menu_button(hints_list, "%s  (%d/%d)" % [label, shown + 1, h.tiers.size()], func() -> void:
				h.reveal_next()
				_fill_hints.call_deferred()
				_refocus_hints.call_deferred(h))
			b.set_meta(&"hint", h)
	if GameState.hints_used > 0:
		_note(hints_list, "Hints used this heist: %d" % GameState.hints_used)


func _refocus_hints(h: Hint) -> void:
	for c in hints_list.get_children():
		if c is Button and c.get_meta(&"hint", null) == h:
			c.grab_focus()
			return
	var b := _first_focusable(pause_pages.hints)
	if b:
		b.grab_focus()


func _note(parent: Control, text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 560
	l.add_theme_font_size_override("font_size", 20)
	parent.add_child(l)
	return l


func resume() -> void:
	InputRouter.cancel_claim()
	pause_menu.visible = false
	get_tree().paused = false
	mode = Mode.PLAYING
	for p in players:
		p.input.suppress_held()
	paused_input = null
	_update_mouse_mode()


func _begin_device_switch() -> void:
	pause_title.text = "Player %d: press a button on the controller you want,\nor press a key / click for keyboard & mouse" % (paused_by + 1)
	for b in pause_buttons:
		b.visible = false
	InputRouter.start_claim(paused_by, 0.3)


func _on_device_claimed(player_index: int, _device: int) -> void:
	if mode == Mode.PAUSED and player_index == paused_by:
		for b in pause_buttons:
			b.visible = true
		switch_button.visible = player_count > 1
		resume()


# --- UI construction -----------------------------------------------------------

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.025, 0.02)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	split = HBoxContainer.new()
	split.name = "Split"
	split.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	split.add_theme_constant_override("separation", 4)
	split.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(split)
	for i in InputRouter.MAX_PLAYERS:
		var v := PlayerView.new(i)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.size_flags_vertical = Control.SIZE_EXPAND_FILL
		split.add_child(v)
		views.append(v)

	lobby = CenterContainer.new()
	lobby.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(lobby)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 24)
	lobby.add_child(lv)
	var title := Label.new()
	title.text = "PUZZLE GAME"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", Color(0.95, 0.8, 0.55))
	lv.add_child(title)
	lobby_label = Label.new()
	lobby_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lobby_label.add_theme_font_size_override("font_size", 26)
	lv.add_child(lobby_label)

	pause_menu = CenterContainer.new()
	pause_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_menu.visible = false
	add_child(pause_menu)
	var panel := PanelContainer.new()
	pause_menu.add_child(panel)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 12)
	panel.add_child(pv)
	pause_title = Label.new()
	pause_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_title.add_theme_font_size_override("font_size", 28)
	pv.add_child(pause_title)
	var pages := VBoxContainer.new()
	pv.add_child(pages)
	var main_page := VBoxContainer.new()
	main_page.add_theme_constant_override("separation", 12)
	pages.add_child(main_page)
	pause_pages["main"] = main_page
	pause_buttons.append(_menu_button(main_page, "Resume", resume))
	pause_buttons.append(_menu_button(main_page, "Hints", show_pause_page.bind("hints")))
	pause_buttons.append(_menu_button(main_page, "Settings", show_pause_page.bind("settings")))
	pause_buttons.append(_menu_button(main_page, "Restart", show_pause_page.bind("restart")))
	switch_button = _menu_button(main_page, "Switch my input device", _begin_device_switch)
	pause_buttons.append(switch_button)
	pause_buttons.append(_menu_button(main_page, "Save and go to lobby", func() -> void:
		save_now()
		show_lobby()))
	pause_buttons.append(_menu_button(main_page, "Save and quit", func() -> void:
		save_now()
		get_tree().quit()))

	var hints_page := VBoxContainer.new()
	hints_page.add_theme_constant_override("separation", 10)
	pages.add_child(hints_page)
	pause_pages["hints"] = hints_page
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(600, 420)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	hints_page.add_child(scroll)
	hints_list = VBoxContainer.new()
	hints_list.add_theme_constant_override("separation", 8)
	scroll.add_child(hints_list)
	_menu_button(hints_page, "Back", show_pause_page.bind("main"))

	restart_page = VBoxContainer.new()
	restart_page.add_theme_constant_override("separation", 12)
	pages.add_child(restart_page)
	pause_pages["restart"] = restart_page

	confirm_page = VBoxContainer.new()
	confirm_page.add_theme_constant_override("separation", 12)
	pages.add_child(confirm_page)
	pause_pages["confirm"] = confirm_page
	confirm_label = _note(confirm_page, "")
	_menu_button(confirm_page, "Yes", func() -> void:
		var act := _confirm_action
		_confirm_action = Callable()
		if act.is_valid():
			act.call())
	_menu_button(confirm_page, "No", show_pause_page.bind("restart"))

	var settings_page := VBoxContainer.new()
	settings_page.add_theme_constant_override("separation", 12)
	pages.add_child(settings_page)
	pause_pages["settings"] = settings_page
	_toggle(settings_page, "Levers: press once to hold, again to let go", &"hold_toggle")
	_toggle(settings_page, "Invert look up/down", &"invert_y")
	var sens_label := _note(settings_page, "")
	var slider := HSlider.new()
	slider.min_value = 0.3
	slider.max_value = 2.5
	slider.step = 0.1
	slider.custom_minimum_size = Vector2(420, 32)
	slider.value = Settings.look_sensitivity
	sens_label.text = "Look sensitivity: %.1f" % slider.value
	slider.value_changed.connect(func(v: float) -> void:
		Settings.set_option(&"look_sensitivity", v)
		sens_label.text = "Look sensitivity: %.1f" % v)
	settings_page.add_child(slider)
	_menu_button(settings_page, "Back", show_pause_page.bind("main"))
	for k in pause_pages:
		pause_pages[k].visible = k == "main"


func _toggle(parent: Control, text: String, option: StringName) -> CheckButton:
	var b := CheckButton.new()
	b.text = text
	b.button_pressed = Settings.get(option)
	b.add_theme_font_size_override("font_size", 22)
	b.toggled.connect(func(on: bool) -> void: Settings.set_option(option, on))
	parent.add_child(b)
	return b


func _menu_button(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(420, 56)
	b.add_theme_font_size_override("font_size", 24)
	b.pressed.connect(action)
	parent.add_child(b)
	return b
