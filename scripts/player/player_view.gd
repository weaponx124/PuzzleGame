class_name PlayerView
extends Control
## One player's half of the split screen: a SubViewport with its own camera, plus HUD.
## Both SubViewports share the root World3D, so they render the same level.

const TRANSITION_SEC := 0.35

var index := 0
var player: Player
var container: SubViewportContainer
var viewport: SubViewport
var camera: Camera3D
var hud: PlayerHud

var _from := Transform3D.IDENTITY
var _from_fov := 70.0
var _t := 1.0
var _last_state := -1
## Close-ups get a soft key light (the thief's lantern) that fades in and out with them.
## (Depth of field was tried and dropped: it blurred the whole close-up, object included.)
const CLOSEUP_LIGHT := 0.35
var key_light := OmniLight3D.new()
var _closeup := 0.0


func _init(player_index: int) -> void:
	index = player_index
	name = "View%d" % (player_index + 1)
	process_priority = 10  # after the player has updated its look for this frame
	clip_contents = true

	container = SubViewportContainer.new()
	container.stretch = true
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(container)

	viewport = SubViewport.new()
	viewport.msaa_3d = Viewport.MSAA_2X
	viewport.audio_listener_enable_3d = true  # each player hears from their own camera
	container.add_child(viewport)

	camera = Camera3D.new()
	camera.fov = 70.0
	camera.near = 0.03
	camera.cull_mask = 0xFFFFF & ~(1 << (10 + player_index))
	viewport.add_child(camera)
	key_light.name = "KeyLight"
	key_light.light_color = Color(1.0, 0.95, 0.86)
	key_light.light_energy = 0.0
	key_light.light_specular = 0.05
	key_light.omni_range = 1.6
	key_light.omni_attenuation = 1.5
	key_light.shadow_enabled = false
	key_light.position = Vector3(0.18, 0.22, 0.05)
	key_light.visible = false
	camera.add_child(key_light)

	hud = PlayerHud.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud)



func attach(p: Player) -> void:
	player = p
	p.view = self
	hud.player = p
	_last_state = p.state
	snap_camera()


## Jump the camera to its target with no transition (spawn, tests, screenshots).
func snap_camera() -> void:
	_t = 1.0
	if player:
		camera.global_transform = player.get_camera_transform()
		camera.fov = player.get_camera_fov()


func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	var target := player.get_camera_transform()
	var fov := player.get_camera_fov()
	if player.state != _last_state:
		_last_state = player.state
		_from = camera.global_transform
		_from_fov = camera.fov
		_t = 0.0
	if _t < 1.0:
		_t = minf(1.0, _t + delta / TRANSITION_SEC)
		var k := smoothstep(0.0, 1.0, _t)
		camera.global_transform = _from.interpolate_with(target, k)
		camera.fov = lerpf(_from_fov, fov, k)
	else:
		camera.global_transform = target
		camera.fov = fov
	_update_closeup(delta)


## Eases the key light in or out. A zoomed view (the telescope) gets no lantern.
func _update_closeup(delta: float) -> void:
	var ins := player.inspecting if player.state == Player.State.INSPECT else null
	var on := ins != null and ins.view_fov <= 0.0
	_closeup = move_toward(_closeup, 1.0 if on else 0.0, delta / TRANSITION_SEC)
	key_light.light_energy = CLOSEUP_LIGHT * _closeup
	key_light.visible = _closeup > 0.001
