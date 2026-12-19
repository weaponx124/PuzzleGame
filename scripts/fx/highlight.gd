class_name Highlight
extends RefCounted
## Rim glow on what each player is aiming at: the interactable under the centre dot while
## walking, or the part under the cursor in a close-up. Tinted with the player's colour, and
## visible to both players, which doubles as a "this is what I'm on" cue for the partner.

static var _materials := {}  ## player index -> ShaderMaterial
static var _lit := {}  ## player index -> Array of GeometryInstance3D we lit
static var _targets := {}  ## player index -> Node


static func show_on(player_index: int, target: Node) -> void:
	if _targets.get(player_index) == target and (target == null or is_instance_valid(target)):
		return
	clear(player_index)
	_targets[player_index] = target
	if target == null or not is_instance_valid(target):
		return
	var mat := _material(player_index)
	var lit: Array = []
	_collect(target, lit, true)
	for g: GeometryInstance3D in lit:
		g.set_meta(&"overlay_before_glow", g.material_overlay)  # the ink outline, if any
		g.material_overlay = mat
	_lit[player_index] = lit


static func clear(player_index: int) -> void:
	var mat: Material = _materials.get(player_index)
	for g: Variant in _lit.get(player_index, []):
		if is_instance_valid(g) and (g as GeometryInstance3D).material_overlay == mat:
			var gi := g as GeometryInstance3D
			gi.material_overlay = gi.get_meta(&"overlay_before_glow", null)
	_lit.erase(player_index)
	_targets.erase(player_index)


static func _collect(n: Node, out: Array, root: bool) -> void:
	# Don't light the inside of a nested interactable (a lockbox's lid button, say) or anything
	# already carrying another overlay (the other player's glow wins until they look away).
	if not root and n is PuzzlePart:
		return
	var flat := n is MeshInstance3D and ((n as MeshInstance3D).mesh is PlaneMesh or (n as MeshInstance3D).mesh is QuadMesh)
	if n is SpriteBase3D or n is Label3D or flat:
		pass  # text, sprites and printed decals (clock dial) would glow as solid rectangles
	elif n is GeometryInstance3D and _free(n as GeometryInstance3D) and (n as Node3D).visible:
		out.append(n)
	for c in n.get_children():
		_collect(c, out, false)


## No overlay, or only the cartoon ink outline (which the glow replaces while it's on).
static func _free(g: GeometryInstance3D) -> bool:
	return g.material_overlay == null or g.material_overlay == Level.outline_material()


static func _material(player_index: int) -> ShaderMaterial:
	if not _materials.has(player_index):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/highlight.gdshader")
		var c: Color = Player.PLAYER_COLORS[player_index % Player.PLAYER_COLORS.size()]
		m.set_shader_parameter(&"tint", c.lightened(0.35))
		_materials[player_index] = m
	return _materials[player_index]
