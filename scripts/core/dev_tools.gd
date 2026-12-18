extends Node
## Command-line hooks for automation (all after `--` on the godot command line):
##   --solo               skip the lobby, start solo on your real devices
##   --players=N          skip the lobby, start with N scripted players
##   --run-tests          run every res://tests/test_*.gd and exit (code 1 on failure)
##   --capture=PATH       run --scenario=NAME, save a screenshot to PATH and exit
##   --frames=N           frames to wait before capturing (default 45)

var args: Dictionary = {}
var requested_players := 0
var solo := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv := a.substr(2).split("=", true, 1)
			args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	requested_players = int(args.get("players", "0"))
	solo = args.has("solo")
	if args.has("run-tests"):
		requested_players = 2
		_run_tests.call_deferred()
	elif args.has("capture"):
		if requested_players == 0:
			requested_players = 2
		_run_capture.call_deferred()


func is_scripted() -> bool:
	return args.has("run-tests") or args.has("capture")


func _run_tests() -> void:
	var runner: Node = load("res://tests/test_runner.gd").new()
	add_child(runner)
	await get_tree().process_frame
	await runner.run_all()


func _run_capture() -> void:
	await get_tree().process_frame
	var scenarios: RefCounted = load("res://tests/scenarios.gd").new()
	var scenario: String = args.get("scenario", "overview")
	await scenarios.run(scenario, get_tree())
	var frames := int(args.get("frames", "45"))
	for i in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path: String = args["capture"]
	var err := img.save_png(path)
	print("capture '%s' -> %s (%s)" % [scenario, path, error_string(err)])
	get_tree().quit(0 if err == OK else 1)
