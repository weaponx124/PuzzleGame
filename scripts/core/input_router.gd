extends Node
## Routes raw keyboard/mouse and gamepad input to per-player PlayerInput objects.
##
## Co-op: each player owns exactly one device (keyboard+mouse or one controller) and can
## switch to another free device at any time from the pause menu (see start_claim()).
## Solo: player 1 listens to every device at once, so you can put the controller down
## and grab the mouse mid-puzzle without touching a menu.

signal device_claimed(player_index: int, device: int)

const KBM := -1
const VIRTUAL := -2
const NONE := -3
const MAX_PLAYERS := 2

const MOUSE_LOOK_SENS := 0.0025  # radians per pixel
const STICK_LOOK_SPEED := 2.8  # radians per second at full tilt
const STICK_CURSOR_SPEED := 900.0  # pixels per second at full tilt
const DEADZONE := 0.18

const KEY_MAP := {
	&"interact": [KEY_E],
	&"back": [KEY_Q, KEY_BACKSPACE],
	&"pause": [KEY_ESCAPE],
	&"start": [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE],
	&"inventory": [KEY_TAB, KEY_I],
	&"nudge_left": [KEY_LEFT, KEY_Z],
	&"nudge_right": [KEY_RIGHT, KEY_X],
	&"ping": [KEY_F],
	&"journal": [KEY_J],
	&"combine": [KEY_C],
	&"crouch": [KEY_CTRL],
}
const MOUSE_MAP := {
	&"interact": MOUSE_BUTTON_LEFT,
	&"back": MOUSE_BUTTON_RIGHT,
	&"ping": MOUSE_BUTTON_MIDDLE,
}
const JOY_MAP := {
	&"interact": [JOY_BUTTON_A],
	&"back": [JOY_BUTTON_B],
	&"pause": [JOY_BUTTON_START],
	&"start": [JOY_BUTTON_START, JOY_BUTTON_A],
	&"inventory": [JOY_BUTTON_Y],
	&"nudge_left": [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_DPAD_LEFT],
	&"nudge_right": [JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_DPAD_RIGHT],
	&"ping": [JOY_BUTTON_DPAD_UP],
	&"journal": [JOY_BUTTON_DPAD_DOWN],
	&"combine": [JOY_BUTTON_X],
	&"crouch": [JOY_BUTTON_RIGHT_STICK],
}

var players: Array[PlayerInput] = []
var solo_any_device := false
var claiming_for := -1

var _claim_ready_msec := 0
var _mouse_accum := Vector2.ZERO
var _wheel_accum := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -1000
	for i in MAX_PLAYERS:
		players.append(PlayerInput.new(i))


func player(i: int) -> PlayerInput:
	return players[i]


func reset() -> void:
	for p in players:
		p.device = NONE
		p.clear()
	solo_any_device = false
	claiming_for = -1


func device_in_use(device: int, except_player := -1) -> bool:
	if device == VIRTUAL or device == NONE:
		return false
	for p in players:
		if p.index != except_player and p.device == device:
			return true
	return false


func assign(player_index: int, device: int) -> bool:
	if device_in_use(device, player_index):
		return false
	var p := players[player_index]
	p.device = device
	p.using_mouse = device == KBM
	p.suppress_held()
	device_claimed.emit(player_index, device)
	return true


## The next button press from a free device is assigned to this player.
func start_claim(player_index: int, delay_sec := 0.25) -> void:
	claiming_for = player_index
	_claim_ready_msec = Time.get_ticks_msec() + int(delay_sec * 1000.0)


func cancel_claim() -> void:
	claiming_for = -1


static func device_name(device: int) -> String:
	match device:
		KBM:
			return "Keyboard & Mouse"
		VIRTUAL:
			return "Scripted"
		NONE:
			return "—"
		_:
			var n := Input.get_joy_name(device)
			return n if n != "" else "Controller %d" % (device + 1)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_mouse_accum += (event as InputEventMouseMotion).relative
	elif event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_wheel_accum += 1
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_wheel_accum -= 1

	if claiming_for >= 0 and Time.get_ticks_msec() >= _claim_ready_msec:
		var dev := _device_of_press(event)
		if dev != NONE and not device_in_use(dev, claiming_for):
			var i := claiming_for
			claiming_for = -1
			assign(i, dev)
			get_viewport().set_input_as_handled()


func _device_of_press(event: InputEvent) -> int:
	if event is InputEventKey and event.pressed and not event.echo:
		return KBM
	if event is InputEventMouseButton and event.pressed:
		var b := (event as InputEventMouseButton).button_index
		if b == MOUSE_BUTTON_LEFT or b == MOUSE_BUTTON_RIGHT:
			return KBM
	if event is InputEventJoypadButton and event.pressed:
		return event.device
	return NONE


func _process(delta: float) -> void:
	for p in players:
		p.begin_frame()
		if p.device == VIRTUAL:
			_apply_virtual(p)
		elif p.device == NONE:
			pass
		elif solo_any_device and p.index == 0:
			_poll_kbm(p, delta)
			for joy in Input.get_connected_joypads():
				_poll_joy(p, joy, delta)
			_finish_nudge(p, _wheel_accum)
		elif p.device == KBM:
			_poll_kbm(p, delta)
			_finish_nudge(p, _wheel_accum)
		else:
			_poll_joy(p, p.device, delta)
			_finish_nudge(p, 0)
	_mouse_accum = Vector2.ZERO
	_wheel_accum = 0


func _apply_virtual(p: PlayerInput) -> void:
	p.move = p.v_move.limit_length(1.0)
	p.look = p.v_look
	p.cursor = p.v_cursor
	p.v_cursor = Vector2.ZERO  # cursor deltas are one-shot
	p.v_look = Vector2.ZERO
	for b in PlayerInput.BUTTONS:
		p.set_down(b, p.v_down.get(b, false))
	_finish_nudge(p, 0)


func _poll_kbm(p: PlayerInput, _delta: float) -> void:
	var mv := Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S)))
	var any := mv != Vector2.ZERO or _mouse_accum != Vector2.ZERO or _wheel_accum != 0
	if mv.length() > p.move.length():
		p.move = mv.limit_length(1.0)
	p.look += Vector2(_mouse_accum.x, -_mouse_accum.y * _invert()) * MOUSE_LOOK_SENS * Settings.look_sensitivity
	p.cursor += _mouse_accum
	for b in KEY_MAP:
		var down := false
		for k in KEY_MAP[b]:
			if Input.is_physical_key_pressed(k):
				down = true
		if MOUSE_MAP.has(b) and Input.is_mouse_button_pressed(MOUSE_MAP[b]):
			down = true
		if down:
			any = true
		p.set_down(b, down)
	if any:
		p.using_mouse = true


func _poll_joy(p: PlayerInput, joy: int, delta: float) -> void:
	var ls := _stick(joy, JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)
	var rs := _stick(joy, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y)
	var any := ls != Vector2.ZERO or rs != Vector2.ZERO
	var mv := Vector2(ls.x, -ls.y)
	if mv.length() > p.move.length():
		p.move = mv
	p.look += Vector2(rs.x, -rs.y * _invert()) * STICK_LOOK_SPEED * Settings.look_sensitivity * delta
	# Either stick moves the inspect cursor; left is the natural one, right feels like a mouse.
	var cur := ls if ls.length() >= rs.length() else rs
	p.cursor += cur * STICK_CURSOR_SPEED * delta
	for b in JOY_MAP:
		var down := false
		for btn in JOY_MAP[b]:
			if Input.is_joy_button_pressed(joy, btn):
				down = true
		if down:
			any = true
		p.set_down(b, down)
	if any:
		p.using_mouse = false


func _invert() -> float:
	return -1.0 if Settings.invert_y else 1.0


func _finish_nudge(p: PlayerInput, wheel: int) -> void:
	p.nudge = wheel
	if p.just_pressed(&"nudge_right"):
		p.nudge += 1
	if p.just_pressed(&"nudge_left"):
		p.nudge -= 1


func _stick(joy: int, ax: JoyAxis, ay: JoyAxis) -> Vector2:
	var v := Vector2(Input.get_joy_axis(joy, ax), Input.get_joy_axis(joy, ay))
	var l := v.length()
	if l < DEADZONE:
		return Vector2.ZERO
	return v / l * minf(1.0, (l - DEADZONE) / (1.0 - DEADZONE))
