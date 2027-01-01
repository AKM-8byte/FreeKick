extends SceneTree

const Game = preload("res://game.gd")
const Training = preload("res://scenes/detailed_training.tscn")
var failures := 0
var checks := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error("STUDIO FAIL: " + label)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2:
		push_error("Supply two different output paths from the same Studio seed and settings")
		quit(2)
		return
	var content := FileAccess.get_file_as_string(args[0].path_join("report.json"))
	var report: Variant = JSON.parse_string(content)
	if not report is Dictionary:
		push_error("Report missing or invalid")
		quit(2)
		return
	var repeat: Variant = JSON.parse_string(FileAccess.get_file_as_string(args[1].path_join("report.json")))
	# Check numerical repeatability at a practical tolerance. Binary equality
	# across platforms/engine versions is not promised by Jolt.
	check(repeat is Dictionary and report.trial_count == repeat.trial_count, "repeat completed the same run")
	if not repeat is Dictionary or report.trial_count != repeat.trial_count:
		quit(1)
		return
	var cases: Array = report.trials
	check(int(report.physics_hz) == 120 and report.keeper_collision_layer > 0 and report.keeper_collision_mask > 0,
		"existing fixed-step physics and active keeper")
	check(report.goal_count > 0 and report.goal_count < report.trial_count, "smoke seed produced goals and non-goals")
	check(not report.selected.is_empty(), "at least one real replay selected")
	for i in range(cases.size()):
		var row: Dictionary = cases[i]
		var other: Dictionary = repeat.trials[i]
		check(row.inputs == other.inputs and row.outcome == other.outcome and row.knuckle_seed == other.knuckle_seed, "seeded inputs and outcome")
		check(absf(row.launch_mps - other.launch_mps) < 0.0001, "repeat launch speed")
		check((row.score == null) == (not row.engine_goal or not row.replay_ready or row.goal_crossing_m == null), "score gate")
		if row.score != null:
			check(other.score != null and row.score >= 0 and row.score <= 100.001 and absf(row.score - other.score) < 0.05, "bounded repeat score")
	var previous := INF
	var game: Game = Training.instantiate()
	root.add_child(game)
	await process_frame
	for pick in report.selected:
		var row: Dictionary = cases[int(pick.id) - 1]
		check(row.engine_goal and pick.score <= previous and pick.score == row.score, "descending valid goal ranking")
		previous = pick.score
		var file := FileAccess.open(args[0].path_join(pick.replay), FileAccess.READ)
		check(file != null, "ranked replay archive exists")
		if file == null: continue
		var saved: Variant = file.get_var(false)
		check(saved is Dictionary and saved.schema == 1 and saved.frames.size() == row.replay_frames and saved.goal_time > saved.strike_time, "archive frame count and event timings")
		if not saved is Dictionary: continue
		game.new_position_pending = false
		game.hud.set_slider_value(game.hud.distance_slider, row.inputs.depth)
		game.hud.set_slider_value(game.hud.lateral_slider, row.inputs.lateral)
		game.hud.set_slider_value(game.hud.wall_slider, row.inputs.wall_count)
		game.hud.difficulty_select.select(row.inputs.difficulty)
		game.reset_attempt()
		game.replay.frames.assign(saved.frames)
		game.replay.goal_time = saved.goal_time
		game.replay.strike_time = saved.strike_time
		if game.replay.start(game):
			var sample: Dictionary = saved.frames[saved.frames.size() / 2]
			game.replay.play_time = sample.time
			game.replay.sample_index = 0
			game.replay.apply_frame(game)
			check(game.replay.visual_ball.global_transform.origin.distance_to(sample.ball.origin) < 0.001, "native replay reproduces archived ball position")
			check(game.goal_net.cloth.positions == sample.cloth, "native replay restores archived net")
			game.replay.stop(game)
		else:
			check(false, "native replay can start from the archive")
	print("STUDIO CHECKS: %d, FAILURES: %d" % [checks, failures])
	game.queue_free()
	await process_frame
	quit(1 if failures else 0)
