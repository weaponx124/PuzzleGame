class_name Level
extends Node3D
## Base for playable rooms. Provides spawn points: Spawns/Spawn1, Spawns/Spawn2.

@export var title := ""  ## Shown in the pause menu's Restart page.
## Where the room sits on the difficulty curve (1 = the Study, rising through the heist). Later
## rooms allow fewer free wrong tries before a mechanism jams (GuessGuard).
@export var tier := 1


## The cartoon grade applied to every room's WorldEnvironment: brighter, warmer, more colour.
const STYLE_SATURATION := 1.25
const STYLE_BRIGHTNESS := 1.1
const STYLE_CONTRAST := 1.1
const STYLE_EXPOSURE := 1.15

var celebration: Celebration
var puzzle_lights: PuzzleLights


func _ready() -> void:
	add_to_group(&"level")
	celebration = Celebration.new()
	celebration.name = "Celebration"
	add_child(celebration)
	puzzle_lights = PuzzleLights.new()
	puzzle_lights.name = "PuzzleLights"
	add_child(puzzle_lights)
	_apply_style()
	_add_outlines.call_deferred()
	_tune_labels()


## Cartoon ink lines (shaders/toon_outline.gdshader) round every solid mesh in the room.
## Flat things (quads, planes, paper, labels) and see-through materials are left alone.
static var _outline: ShaderMaterial


static func outline_material() -> ShaderMaterial:
	if _outline == null:
		_outline = ShaderMaterial.new()
		_outline.shader = preload("res://shaders/toon_outline.gdshader")
	return _outline


func _add_outlines() -> void:
	for n in find_children("*", "MeshInstance3D", true, false):
		outline(n as MeshInstance3D)


static func outline(mi: MeshInstance3D) -> void:
	if mi.mesh == null or mi.material_overlay != null or mi.mesh is QuadMesh or mi.mesh is PlaneMesh:
		return
	var size := mi.mesh.get_aabb().size * mi.global_basis.get_scale().abs()
	if minf(size.x, minf(size.y, size.z)) < 0.003 or size.length() > 12.0:
		return
	for i in mi.mesh.get_surface_count():
		var m := mi.get_active_material(i) as BaseMaterial3D
		if m and m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			return
	mi.material_overlay = outline_material()


## Small in-world text is easier to read slightly emboldened (an outline in its own colour;
## fonts are imported as MSDF so this stays crisp) and filtered for oblique views. The
## handwriting font's strokes are thin, so it gets more.
func _tune_labels() -> void:
	for n in find_children("*", "Label3D", true, false):
		var l := n as Label3D
		l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if l.outline_size == 0:
			var hand := l.font != null and l.font.resource_path.contains("NothingYouCouldDo")
			l.outline_modulate = l.modulate
			l.outline_size = 7 if hand else 3


func _apply_style() -> void:
	for n in find_children("*", "WorldEnvironment", true, false):
		var we := n as WorldEnvironment
		if we.environment == null:
			continue
		var env := we.environment.duplicate() as Environment
		env.adjustment_enabled = true
		env.adjustment_saturation = maxf(env.adjustment_saturation, 1.0) * STYLE_SATURATION
		env.adjustment_brightness = STYLE_BRIGHTNESS
		env.adjustment_contrast = STYLE_CONTRAST
		env.tonemap_exposure *= STYLE_EXPOSURE
		env.ambient_light_energy *= 1.25
		we.environment = env


func get_spawn(player_index: int) -> Transform3D:
	var m := get_node_or_null("Spawns/Spawn%d" % (player_index + 1)) as Node3D
	return m.global_transform if m else Transform3D.IDENTITY
