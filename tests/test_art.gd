extends TestCase
## Feedback visuals: aim highlight and loot glint.


func _lit(n: Node) -> int:
	var count := 0
	if n is GeometryInstance3D and (n as GeometryInstance3D).material_overlay != null:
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


func test_loot_has_glint() -> void:
	check(node("Snuffbox").get_node_or_null("Glint") is Glint, "loot sparkles")
