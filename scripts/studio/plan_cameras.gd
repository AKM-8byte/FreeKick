extends SceneTree
## Geometry-only 9:16 preview using the seven production replay cameras.
const Game = preload("res://game.gd")
const Training = preload("res://scenes/detailed_training.tscn")
const ASPECT := 9.0 / 16.0
const STEPS := 11
const SAFE := 0.88 # normalized coordinates, reserves 6% per side
const GOAL_PROBES := [Vector3(-3.66, 0.12, 0), Vector3(-3.66, 2.44, 0),
	Vector3(3.66, 0.12, 0), Vector3(3.66, 2.44, 0), Vector3(0, 1.22, 0)]
var game: Game

func _initialize() -> void:
	call_deferred("run")

func error_exit(message: String) -> void:
	push_error(message)
	quit(2)

func project_point(p: Vector3) -> Vector2:
	var local := game.camera.to_local(p)
	var depth := -local.z
	if depth <= game.camera.near or depth >= game.camera.far:
		return Vector2.INF
	var fov_tangent := tan(deg_to_rad(game.camera.fov * 0.5))
	var half_width := depth * fov_tangent
	var half_height := half_width / ASPECT
	if game.camera.keep_aspect == Camera3D.KEEP_HEIGHT:
		half_height = half_width
		half_width = half_height * ASPECT
	return Vector2(local.x / half_width, local.y / half_height)

func in_frame(p: Vector2, margin := 1.0) -> bool:
	return p.is_finite() and absf(p.x) <= margin and absf(p.y) <= margin

func evaluate_angle(index: int, segment: Dictionary) -> Dictionary:
	game.replay.angle_index = index
	game.replay.sample_index = 0
	var ball_safe := 0
	var ball_visible := 0
	var goal_visible := 0
	var goal_center_visible := 0
	var actor_visible := 0
	var actor_size_reward := 0.0
	var ball_size_reward := 0.0
	for step in range(STEPS):
		game.replay.play_time = lerpf(segment.from, segment.to, float(step) / (STEPS - 1))
		game.replay.apply_frame(game)
		var ball_pos := game.replay.visual_ball.global_position
		var ball_ndc := project_point(ball_pos)
		if in_frame(ball_ndc):
			ball_visible += 1
			var edge := project_point(ball_pos + game.camera.global_basis.x.normalized() * game.ball.radius_value())
			var radius_ndc := absf(edge.x - ball_ndc.x)
			if edge.is_finite():
				if maxf(absf(ball_ndc.x), absf(ball_ndc.y)) + radius_ndc <= SAFE:
					ball_safe += 1
				# Prefer a visibly sized ball without overfilling the frame.
				ball_size_reward += clampf(radius_ndc / 0.025, 0, 1) * (1 - clampf((radius_ndc - 0.09) / 0.20, 0, 1))
		for point in GOAL_PROBES:
			if in_frame(project_point(point)):
				goal_visible += 1
		if in_frame(project_point(GOAL_PROBES[-1])):
			goal_center_visible += 1
		var actor := game.player if segment.kind == "strike" else game.defenders.keeper
		var actor_top := project_point(actor.global_position + Vector3.UP * 1.58)
		var actor_bottom := project_point(actor.global_position + Vector3.UP * 0.12)
		if actor.visible and in_frame(actor_top) and in_frame(actor_bottom):
			actor_visible += 1
			actor_size_reward += clampf(actor_top.distance_to(actor_bottom) / 0.85, 0, 1)
	var safe_rate := float(ball_safe) / STEPS
	var visible_rate := float(ball_visible) / STEPS
	var goal_rate := float(goal_visible) / (STEPS * GOAL_PROBES.size())
	var goal_center_rate := float(goal_center_visible) / STEPS
	var actor_rate := float(actor_visible) / STEPS
	var actor_size := actor_size_reward / STEPS
	var goal_weight := 33.0 if segment.kind == "finish" else (12.0 if segment.kind == "strike" else 23.0)
	var actor_weight := 25.0 if segment.kind == "strike" else (15.0 if segment.kind == "finish" else 8.0)
	var ball_weight := 100 - goal_weight - actor_weight
	return {"angle_index": index, "angle": game.replay.ANGLES[index],
		"ball_safe": safe_rate, "ball_visible": visible_rate, "goal_probes_visible": goal_rate,
		"goal_center_visible": goal_center_rate, "actor_head_and_feet_visible": actor_rate,
		"actor_size": actor_size, "ball_size": ball_size_reward / STEPS,
		"score": ball_weight * (0.7 * safe_rate + 0.2 * visible_rate + 0.1 * ball_size_reward / STEPS) + goal_weight * (0.65 * goal_rate + 0.35 * goal_center_rate) + actor_weight * (0.60 * actor_rate + 0.40 * actor_size)}

func make_plan(saved: Dictionary, row: Dictionary) -> Dictionary:
	game.new_position_pending = false
	game.difficulty_offer_pending = false
	game.hud.set_slider_value(game.hud.distance_slider, row.inputs.depth)
	game.hud.set_slider_value(game.hud.lateral_slider, row.inputs.lateral)
	game.hud.set_slider_value(game.hud.wall_slider, row.inputs.wall_count)
	game.hud.difficulty_select.select(row.inputs.difficulty)
	game.reset_attempt()
	game.replay.frames.assign(saved.frames)
	game.replay.strike_time = saved.strike_time
	game.replay.goal_time = saved.goal_time
	if not game.replay.start(game):
		return {}
	var start := maxf(game.replay.frames[0].time, saved.strike_time - 0.36)
	var strike_to := minf(saved.strike_time + 0.09, (saved.strike_time + saved.goal_time) * 0.5)
	var finish_from := maxf(strike_to, saved.goal_time - 0.18)
	var finish_to := minf(game.replay.frames[-1].time, saved.goal_time + 0.30)
	var windows := [
		{"kind": "strike", "from": start, "to": strike_to, "speed": 0.75},
		{"kind": "flight", "from": strike_to, "to": finish_from, "speed": 0.45},
		{"kind": "finish", "from": finish_from, "to": finish_to, "speed": 0.25}]
	var plan := {"shot_id": row.id, "segments": [], "ready_for_visual_review": true, "duration_s": 0.0}
	for window in windows:
		if window.to - window.from < 0.03:
			continue
		var candidates: Array[Dictionary] = []
		for index in range(game.replay.ANGLES.size()):
			candidates.append(evaluate_angle(index, window))
		candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return a.angle_index < b.angle_index if a.score == b.score else a.score > b.score)
		# Prioritize center-safe framing, then the weighted scene score. Retain
		# fallback for review, but never call a visibly poor window passed.
		var best := candidates[0]
		for candidate in candidates:
			if candidate.ball_safe >= 9.0 / STEPS:
				best = candidate
				break
		var needs_reframe: bool = best.ball_safe < 9.0 / STEPS
		if needs_reframe: plan.ready_for_visual_review = false
		plan.duration_s += (window.to - window.from) / window.speed
		plan.segments.append({"kind": window.kind, "from_s": window.from, "to_s": window.to,
			"speed": window.speed, "selected": best, "candidates": candidates, "needs_reframe": needs_reframe})
	game.replay.stop(game)
	return plan

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		error_exit("Usage: godot --headless --path . --script scripts/studio/plan_cameras.gd -- user://studio-batch")
		return
	var input_dir := args[0]
	var report: Variant = JSON.parse_string(FileAccess.get_file_as_string(input_dir.path_join("report.json")))
	var output := input_dir.path_join("camera-plan.json")
	if not report is Dictionary or report.get("schema") != 1 or FileAccess.file_exists(output):
		error_exit("Expected schema-1 Studio report and a new camera-plan.json destination")
		return
	game = Training.instantiate()
	root.add_child(game)
	await process_frame
	var plans: Array = []
	for pick in report.selected:
		var filename: String = pick.replay
		if filename != filename.get_file() or not filename.begins_with("replay-") or not filename.ends_with(".bin"):
			error_exit("Invalid Studio replay filename")
			return
		var file := FileAccess.open(input_dir.path_join(filename), FileAccess.READ)
		if file == null:
			error_exit("Replay missing: " + filename)
			return
		var archive: Variant = file.get_var(false)
		file.close()
		if not archive is Dictionary or archive.get("schema") != 1:
			error_exit("Invalid Studio replay archive: " + filename)
			return
		var plan := make_plan(archive, report.trials[int(pick.id) - 1])
		if plan.is_empty():
			error_exit("Replay could not start: " + filename)
			return
		plans.append(plan)
	var out := FileAccess.open(output, FileAccess.WRITE)
	if out == null:
		error_exit("Could not write " + output)
		return
	out.store_string(JSON.stringify({"schema": 1, "seed": report.seed, "aspect": "9:16",
		"target_width": 1080, "target_height": 1920, "target_fps": 60, "rendered": false,
		"method": "geometric_projection_only_no_occlusion", "plans": plans}, "\t", true, true))
	out.close()
	print("STUDIO camera plans: %d; geometric only; %s" % [plans.size(), output])
	game.queue_free()
	await process_frame
	quit(0)
