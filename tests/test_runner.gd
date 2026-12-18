extends Node
## Runs every res://tests/test_*.gd. Invoked by DevTools with --run-tests.


func run_all() -> void:
	var files: Array[String] = []
	for f in DirAccess.get_files_at("res://tests"):
		if f.begins_with("test_") and f.ends_with(".gd") and f != "test_runner.gd" and f != "test_case.gd":
			files.append(f)
	files.sort()
	var total := 0
	var failed := 0
	var all_failures: Array[String] = []
	for f in files:
		var tc: TestCase = load("res://tests/" + f).new()
		tc.tree = get_tree()
		var names: Array[String] = []
		for m in tc.get_method_list():
			if String(m.name).begins_with("test_"):
				names.append(m.name)
		names.sort()
		var only: String = DevTools.args.get("test", "")
		for n in names:
			if only != "" and not (only in f or only in n):
				continue
			await _reset_world()
			tc.current = "%s::%s" % [f, n]
			var before := tc.failures.size()
			await tc.call(n)
			total += 1
			if tc.failures.size() > before:
				failed += 1
				print("FAIL ", tc.current)
				for i in range(before, tc.failures.size()):
					print("    ", tc.failures[i])
					all_failures.append(tc.failures[i])
			else:
				print("ok   ", tc.current)
	print("\n%d tests, %d failed" % [total, failed])
	get_tree().quit(1 if failed > 0 else 0)


func _reset_world() -> void:
	get_tree().paused = false
	GameState.reset()
	Settings.reset_defaults()
	SaveSystem.erase()
	InputRouter.reset()
	get_tree().reload_current_scene()
	for i in 4:
		await get_tree().process_frame
	await get_tree().physics_frame
