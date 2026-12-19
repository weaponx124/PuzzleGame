extends TestCase
## Feedback visuals: aim highlight and loot glint.


func _lit(n: Node) -> int:
	var count := 0
	var o: Material = (n as GeometryInstance3D).material_overlay if n is GeometryInstance3D else null
	if o != null and o != Level.outline_material():
		count += 1
	for c in n.get_children():
		count += _lit(c)
	return count


func test_highlight_follows_aim() -> void:
	var p := player(0)
	var box: Node3D = node("Lockbox")
	await stand_before(p, box)
	await frames(2)
	check(_lit(box) > 0, "lockbox glows while aimed at")
	p.face_point(box.global_position + Vector3(0, 0, 4))
	await physics_frames(2)
	await frames(2)
	check_eq(_lit(box), 0, "glow clears when looking away")
	await stand_before(p, box)
	await tap(p, &"interact")
	await aim_cursor_at(p, box.get_node("Dial2"))
	await frames(2)
	check(_lit(box.get_node("Dial2")) > 0, "hovered dial glows in the close-up")
	check_eq(_lit(box) - _lit(box.get_node("Dial2")), 0, "only the hovered part glows")


func test_outlines_come_back_after_the_glow() -> void:
	var p := player(0)
	var box: Node3D = node("Lockbox")
	var body: MeshInstance3D = box.get_node("Body")
	check_eq(body.material_overlay, Level.outline_material(), "the lockbox has an ink outline")
	await stand_before(p, box)
	await frames(2)
	check(body.material_overlay != Level.outline_material(), "aiming at it swaps in the glow")
	p.face_point(box.global_position + Vector3(0, 0, 4))
	await physics_frames(2)
	await frames(2)
	check_eq(body.material_overlay, Level.outline_material(), "looking away puts the outline back")


func test_loot_has_glint() -> void:
	check(node("Snuffbox").get_node_or_null("Glint") is Glint, "loot sparkles")
