extends Node
## Game root: lobby (players join with any device), split-screen session, pause menu.

const LEVEL_SCENE := preload("res://scenes/levels/test_room.tscn")
const PLAYER_SCENE := preload("res://scenes/player/player.tscn")

enum Mode { LOBBY, PLAYING, PAUSED }

var mode := Mode.LOBBY
var players: Array[Player] = []
var views: Array[PlayerView] = []
var level: Level
var player_count := 0
var paused_by := -1

var split: HBoxContainer
var lobby: Control
var lobby_label: Label
var pause_menu: Control
var pause_title: Label
var pause_buttons: Array[Button] = []
var switch_button: Button


func _ready() -> void:
	add_to_group(&"main")
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	InputRouter.device_claimed.connect(_on_device_claimed)
	if DevTools.requested_players > 0:
		start_game(DevTools.requested_players, true)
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
func start_game(count: int, virtual := false) -> void:
	_clear_session()
	player_count = count
	InputRouter.cancel_claim()
	if virtual:
		for i in count:
			InputRouter.assign(i, InputRouter.VIRTUAL)
	InputRouter.solo_any_device = count == 1 and not virtual
	GameState.reset()

	level = LEVEL_SCENE.instantiate()
	views[0].viewport.add_child(level)
	for i in count:
		var p: Player = PLAYER_SCENE.instantiate()
		p.player_index = i
		p.name = "Player%d" % (i + 1)
		p.input = InputRouter.player(i)
		level.add_child(p)
		p.set_spawn(level.get_spawn(i))
		views[i].attach(p)
		players.append(p)
	views[1].visible = count > 1

	lobby.visible = false
	split.visible = true
	mode = Mode.PLAYING
	_update_mouse_mode()


func _clear_session() -> void:
	get_tree().paused = false
	pause_menu.visible = false
	for p in players:
		p.queue_free()
	players.clear()
	if level:
		level.queue_free()
		level = null
	for v in views:
		v.player = null
		v.hud.player = null


func _process(_delta: float) -> void:
	match mode:
		Mode.LOBBY:
			_update_lobby()
		Mode.PLAYING:
			for p in players:
				if p.input.just_pressed(&"pause"):
					open_pause(p.player_index)
					break
		Mode.PAUSED:
			if InputRouter.claiming_for < 0 and paused_by >= 0:
				var inp := InputRouter.player(paused_by)
				if inp.just_pressed(&"pause") or inp.just_pressed(&"back"):
					resume()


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
	lines.append("Player 1: press Enter / Start to begin" + (" (solo)" if p2.device == InputRouter.NONE else ""))
	lobby_label.text = "\n".join(lines)
	if p1.just_pressed(&"start"):
		start_game(1 if p2.device == InputRouter.NONE else 2)


# --- Pause / device switching --------------------------------------------------

func open_pause(player_index: int) -> void:
	paused_by = player_index
	mode = Mode.PAUSED
	get_tree().paused = true
	pause_title.text = "Paused — Player %d" % (player_index + 1)
	switch_button.visible = player_count > 1
	pause_menu.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	pause_buttons[0].grab_focus()
	InputRouter.player(player_index).suppress_held()


func resume() -> void:
	InputRouter.cancel_claim()
	pause_menu.visible = false
	get_tree().paused = false
	mode = Mode.PLAYING
	for p in players:
		p.input.suppress_held()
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
	pause_buttons.append(_menu_button(pv, "Resume", resume))
	switch_button = _menu_button(pv, "Switch my input device", _begin_device_switch)
	pause_buttons.append(switch_button)
	pause_buttons.append(_menu_button(pv, "Back to lobby", show_lobby))
	pause_buttons.append(_menu_button(pv, "Quit", get_tree().quit))


func _menu_button(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(420, 56)
	b.add_theme_font_size_override("font_size", 24)
	b.pressed.connect(action)
	parent.add_child(b)
	return b
