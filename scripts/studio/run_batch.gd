extends SceneTree
## Standalone Studio v0: run the playable scene without changing gameplay.
const Game = preload("res://game.gd")
const Training = preload("res://scenes/detailed_training.tscn")
const PhysicsSettings = preload("res://scripts/physics_settings.gd")
const MAX_STEPS := 1440 # 12 s at the existing 120 Hz; native flight cap is 8 s.
const SCORE_VERSION := 1

var game: Game
var rng := RandomNumberGenerator.new()
var options := {"seed": 2027, "trials": 16, "top": 3, "out": "user://studio-batch"}

func _initialize() -> void:
	call_deferred("run")

func vec2(v: Vector2) -> Array:
	return [v.x, v.y]

func vec3(v: Vector3) -> Array:
	return [v.x, v.y, v.z]

func parse_args() -> bool:
	var args := OS.get_cmdline_user_args()
	if args.size() % 2:
		return false
	for i in range(0, args.size(), 2):
		var key := args[i].trim_prefix("--")
		if not args[i].begins_with("--") or not options.has(key):
			return false
		if key == "out":
			options[key] = args[i + 1]
		else:
			if not args[i + 1].is_valid_int():
				return false
			options[key] = args[i + 1].to_int()
	return options.seed >= 0 and options.seed <= 2147483647 and options.trials in range(1, 501) and options.top in range(1, 11) and not options.out.is_empty()

func make_trial(index: int) -> Dictionary:
	# Start near playable presets, vary aim and contact instead of teleporting
	# the ball or predicting a "goal" with a separate physics model.
	var sign_x := -1.0 if rng.randf() < 0.5 else 1.0
	var style := index % 4
	var t := {"depth": rng.randi_range(20, 23), "lateral": rng.randi_range(-2, 2),
		"wall_count": rng.randi_range(2, 4), "difficulty": rng.randi_range(0, 1),
		"physics_seed": rng.randi(), "style": ["top_corner", "loft", "curl", "knuckle"][style]}
	match style:
		0:
			t.target = Vector3(sign_x * rng.randf_range(3.1, 3.45), rng.randf_range(1.90, 2.15), 0)
			t.contact = Vector2.ZERO
			t.power = rng.randf_range(0.75, 0.91)
		1:
			t.target = Vector3(sign_x * rng.randf_range(2.8, 3.35), rng.randf_range(0.30, 0.55), 0)
			t.contact = Vector2(rng.randf_range(-0.05, 0.05), -rng.randf_range(0.60, 0.70))
			t.power = clampf(0.39 + (t.depth - 21) * 0.045 + rng.randf_range(-0.025, 0.025), 0.2, 0.65)
		2:
			t.target = Vector3(sign_x * rng.randf_range(4.8, 5.1), rng.randf_range(0.60, 1.0), 0)
			t.contact = Vector2(sign_x * rng.randf_range(0.75, 0.90), rng.randf_range(-0.06, 0.03))
			t.power = rng.randf_range(0.50, 0.68)
		3:
			t.target = Vector3(sign_x * rng.randf_range(2.7, 3.3), rng.randf_range(0.75, 1.2), 0)
			t.contact = Vector2(rng.randf_range(-0.04, 0.04), -0.20)
			t.power = rng.randf_range(0.68, 0.85)
	return t

func play_trial(index: int, t: Dictionary) -> Dictionary:
	game.new_position_pending = false
	game.difficulty_offer_pending = false
	game.hud.set_slider_value(game.hud.distance_slider, t.depth)
	game.hud.set_slider_value(game.hud.lateral_slider, t.lateral)
	game.hud.set_slider_value(game.hud.wall_slider, t.wall_count)
	game.hud.difficulty_select.select(t.difficulty)
	game.reset_attempt()
	# Let the existing Jolt body reset integrate before firing.
	await physics_frame
	await physics_frame
	game.target = t.target
	game.hud.picker.point = t.contact
	game.power = t.power
	# ball.strike uses Godot's global RNG for its knuckle phase. This is an
	# isolated CLI process; no manual game's random state is affected.
	seed(t.physics_seed)
	game.start_kick()
	var previous := game.ball.position
	var crossing := Vector3.INF
	var positions := PackedVector3Array()
	for _tick in range(MAX_STEPS):
		await physics_frame
		var p := game.ball.position
		if game.ball.is_shot_taken and not crossing.is_finite():
			positions.push_back(p)
			if Game.goal_crossing(previous, p, game.ball.radius_value()):
				var plane := -game.ball.radius_value()
				crossing = previous.lerp(p, (plane - previous.z) / (p.z - previous.z))
		previous = p
		if game.phase == Game.Phase.RESULT:
			break
	var finished := game.phase == Game.Phase.RESULT
	var goal := finished and game.goal_scored
	var replay_ok := goal and game.replay.available()
	var outcome := "timeout"
	if finished:
		if goal: outcome = "goal"
		elif "keeper" in game.ball.hit_kinds: outcome = "save"
		elif "wall" in game.ball.hit_kinds: outcome = "wall"
		elif "post" in game.ball.hit_kinds: outcome = "post"
		else: outcome = "miss"
	var trial := t.duplicate()
	trial.target = vec3(t.target)
	trial.contact = vec2(t.contact)
	var row := {"id": index + 1, "inputs": trial,
		"origin_m": vec3(game.origin), "outcome": outcome, "engine_goal": goal,
		"goal_crossing_m": vec3(crossing) if crossing.is_finite() else null,
		"launch_mps": game.launch_speed, "spin_rad_s": game.replay.launch_spin.length(),
		"knuckle_strength": game.replay.shot_knuckle,
		"knuckle_seed": game.ball.knuckle_seed, "collisions": Array(game.ball.hit_kinds),
		"replay_frames": game.replay.frames.size(), "replay_ready": replay_ok,
		"score": null, "score_components": null}
	if replay_ok and crossing.is_finite():
		var curve := 0.0
		var origin := game.origin
		for p in positions:
			var fraction := clampf((origin.z - p.z) / (origin.z - crossing.z), 0.0, 1.0)
			curve = maxf(curve, absf(p.x - lerpf(origin.x, crossing.x, fraction)))
		var radius := game.ball.radius_value()
		var corner_x := Game.GOAL_HALF_WIDTH - 0.06 - radius
		var corner_y := Game.GOAL_HEIGHT - 0.06 - radius
		var corner_distance := Vector2((corner_x - absf(crossing.x)) / corner_x,
			(corner_y - crossing.y) / corner_y).length()
		var components := {"upper_corner": 40 * (1 - clampf(corner_distance, 0, 1)),
			"lateral_curve": 30 * clampf(curve / 1.2, 0, 1),
			"launch_pace": 20 * clampf((game.launch_speed - 15.0) / 17.0, 0, 1),
			"net_contact": 10.0 if "net" in game.ball.hit_kinds else 0.0}
		row.score_components = components
		row.lateral_deviation_m = curve
		row.score = components.upper_corner + components.lateral_curve + components.launch_pace + components.net_contact
	return row

func archive() -> Dictionary:
	return {"schema": 1, "frames": game.replay.frames.duplicate(true),
		"sound_events": game.replay.sound_events.duplicate(true),
		"strike_time": game.replay.strike_time, "goal_time": game.replay.goal_time,
		"launch_velocity": game.replay.launch_velocity, "launch_spin": game.replay.launch_spin,
		"shot_power": game.replay.shot_power, "shot_contact": game.replay.shot_contact,
		"shot_knuckle": game.replay.shot_knuckle, "origin": game.origin,
		"angles": game.replay.ANGLES.duplicate(), "playback_speed": game.replay.playback_speed}

func fail(message: String) -> void:
	push_error(message)
	quit(2)

func run() -> void:
	if not parse_args():
		fail("Usage: godot --headless --path . --script scripts/studio/run_batch.gd -- --seed 2027 --trials 16 --top 3 --out user://studio-batch")
		return
	var output := ProjectSettings.globalize_path(options.out)
	if DirAccess.dir_exists_absolute(output) or FileAccess.file_exists(output):
		fail("Output path exists; select a new directory: " + output)
		return
	if DirAccess.make_dir_recursive_absolute(output) != OK:
		fail("Cannot create Studio output directory: " + output)
		return
	rng.seed = options.seed
	game = Training.instantiate()
	root.add_child(game)
	game.position_rng.seed = options.seed
	await process_frame
	var results: Array[Dictionary] = []
	var selected: Array[Dictionary] = []
	var goals := 0
	# --headless uses the production fixed-step Jolt physics. Do not change
	# tick rate/time scale to speed up tests: either changes the shot.
	for index in range(options.trials):
		var row: Dictionary = await play_trial(index, make_trial(index))
		results.append(row)
		print("STUDIO trial=%d %s score=%s" % [row.id, row.outcome, str(row.score)])
		if row.engine_goal:
			goals += 1
		if row.score == null:
			continue
		if selected.size() >= options.top and row.score <= selected[-1].result.score:
			continue
		selected.append({"result": row, "replay": archive()})
		selected.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return a.result.id < b.result.id if a.result.score == b.result.score else a.result.score > b.result.score)
		if selected.size() > options.top:
			selected.pop_back()
	var picks: Array = []
	for i in range(selected.size()):
		var item := selected[i]
		var filename := "replay-%03d.bin" % item.result.id
		var file := FileAccess.open(output.path_join(filename), FileAccess.WRITE)
		if file == null:
			fail("Could not write replay: " + filename)
			return
		file.store_var(item.replay, false)
		file.close()
		picks.append({"rank": i + 1, "id": item.result.id, "score": item.result.score, "replay": filename})
	var report := {"schema": 1, "score_version": SCORE_VERSION,
		"seed": options.seed, "godot": Engine.get_version_info().string,
		"physics_hz": Engine.physics_ticks_per_second, "scene": Training.resource_path,
		"trial_count": options.trials, "goal_count": goals, "selected": picks, "trials": results}
	report["ball_physics"] = PhysicsSettings.values.duplicate(true)
	report.ball_physics["radius_m"] = PhysicsSettings.current_radius()
	report.ball_physics["magnus_enabled"] = PhysicsSettings.magnus_enabled()
	report["keeper_collision_layer"] = game.defenders.keeper_body.collision_layer
	report["keeper_collision_mask"] = game.defenders.keeper_body.collision_mask
	var summary := FileAccess.open(output.path_join("report.json"), FileAccess.WRITE)
	if summary == null:
		fail("Could not write the batch report")
		return
	summary.store_string(JSON.stringify(report, "\t", true, true))
	summary.close()
	print("STUDIO complete: %d/%d goals; %d ranked replays; %s" % [goals, options.trials, picks.size(), output])
	game.queue_free()
	await process_frame
	quit(0)
