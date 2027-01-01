extends SceneTree
const Game = preload("res://game.gd")
const D = preload("res://defenders.gd")
const Training = preload("res://scenes/detailed_training.tscn")
const PreviewA = preload("res://scenes/motion_stage1_preview.tscn")
const PreviewB = preload("res://scenes/motion_stage2_preview.tscn")
const CASES := [
	[Vector3(-3.1, 0.4, 0), Vector2.ZERO, 0.65, 1, false],
	[Vector3(3.1, 1.9, 0), Vector2.ZERO, 0.65, 1, false],
	[Vector3(0, 2.1, 0), Vector2.ZERO, 0.65, 1, false],
	[Vector3(-2, 0.2, 0), Vector2(0, 0.65), 0.55, 2, false],
	[Vector3(2, 0.2, 0), Vector2(0, 0.65), 0.55, 0, false],
	[Vector3(1.5, 1.1, 0), Vector2(0.75, 0), 0.55, 2, false],
	[Vector3(-3.35, 2.15, 0), Vector2.ZERO, 0.85, 0, true],
	[Vector3(-5.1, 0.8, 0), Vector2(-0.82, 0), 0.55, 1, true],
]
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("STAGE2 FAIL: " + message)

func run() -> void:
	Engine.time_scale = 4
	Engine.physics_ticks_per_second = 480
	Engine.max_physics_steps_per_frame = 64
	var normal: Game = Training.instantiate()
	check(not normal.experimental_shooter_weight_transfer and not normal.get_node("Defenders").experimental_shuffle_planting,
		"both Stage 2 flags are off in normal training")
	normal.free()
	var game: Game = PreviewA.instantiate()
	root.add_child(game)
	await process_frame
	check(game.experimental_shooter_motion and not game.experimental_shooter_weight_transfer and game.defenders.experimental_hand_continuity
		and game.defenders.experimental_ready_stance and not game.defenders.experimental_shuffle_planting, "F6 baseline scene has only Stage 1 enabled")
	var old: Array = await measure(game, false)
	game.sound.stop_effects()
	game.sound.ambience.stop()
	game.queue_free()
	await process_frame
	game = PreviewB.instantiate()
	root.add_child(game)
	await process_frame
	check(game.experimental_shooter_motion and game.experimental_shooter_weight_transfer and game.defenders.experimental_hand_continuity
		and game.defenders.experimental_ready_stance and game.defenders.experimental_shuffle_planting, "F6 candidate scene enables both Stage 2 flags")
	var candidate: Array = await measure(game, true)
	var old_slide := 0.0
	var candidate_slide := 0.0
	var outcome_matches := 0
	for i in range(CASES.size()):
		var a: Dictionary = old[i]
		var b: Dictionary = candidate[i]
		var movement := 0.0
		var full_drift := 0.0
		for j in range(mini(a.trajectory.size(), b.trajectory.size())):
			full_drift = maxf(full_drift, a.trajectory[j].distance_to(b.trajectory[j]))
		for j in range(mini(a.flight.size(), b.flight.size())):
			movement = maxf(movement, a.flight[j].distance_to(b.flight[j]))
		old_slide += a.slide
		candidate_slide += b.slide
		outcome_matches += int(a.goal == b.goal and a.hits == b.hits and a.save == b.save)
		print("PAIR %d ground_slide_m %.6f -> %.6f strict %.6f -> %.6f weight_cm %.2f -> %.2f pre_contact_drift %.8f outcome %s -> %s" %
			[i, a.slide, b.slide, a.strict_slide, b.strict_slide, a.load_x * 100, b.load_x * 100, movement, a.result, b.result])
		print("FULL FLIGHT %d drift %.8f m (%d/%d ticks), read-to-set boot step %.2f -> %.2f cm" % [i, full_drift, a.trajectory.size(), b.trajectory.size(), a.set_boot_step * 100, b.set_boot_step * 100])
		print("DIAG %d supported_fraction %.3f boot_min_y %.6f min_stance_width %.3f glove_error %.8f exact_toe %.8f support_error %.8f replay_pose_error %.8f"
			% [i, b.supported_fraction, b.min_boot_y, b.min_width, b.glove_error, b.contact_error, b.support_error, b.replay_error])
		check(a.complete and b.complete and a.flight.size() > 10 and b.flight.size() > 10, "both production shots recorded")
		check(a.launch_tick == b.launch_tick and is_equal_approx(a.speed, b.speed) and a.spin.is_equal_approx(b.spin), "same launch tick, speed and spin")
		check(movement < 0.001, "same sampled ball path within 1 mm before keeper contact")
		# A planted dive changes the real pose of a collidable keeper. Do not
		# assume a deflection's resulting path must be bitwise identical.
		check(a.trajectory.size() == b.trajectory.size() and full_drift < 0.20,
			"same flight length; post-contact divergence below 20 cm in these fixtures")
		check(b.set_boot_step < 0.065, "observed reading-to-set foot displacement below 6.5 cm per 1/120 s tick")
		check(b.glove_error < 0.001, "global glove collider follows actual hand within 1 mm")
		check(b.contact_error >= 0 and b.contact_error < 0.002 and b.support_error < 0.002, "exact recorded toe impact and support anchor remain under 2 mm")
		check(b.load_x >= 0.06 and b.load_x <= 0.09 and b.replay_checked and b.replay_error < 0.002, "weight transfer remains bounded and replay restores boot and torso poses")
		check(b.min_boot_y >= 0.050 and b.min_width >= 0.22 and b.supported_fraction > 0.95, "no reading foot crossing or sinking; at least one boot grounded")
	check(old_slide > 0.4 and candidate_slide < old_slide * 0.40, "aggregate near-ground boot drift reduced by at least 60%")
	check(outcome_matches == CASES.size(), "same goal, save class and collision kinds in all fixed pairs")
	print("STUDIO MOTION STAGE2 CHECKS: %d, FAILURES: %d. Near-ground travel: %.6f -> %.6f metres; same outcomes: %d/%d" %
		[checks, failures, old_slide, candidate_slide, outcome_matches, CASES.size()])
	game.sound.stop_effects()
	game.sound.ambience.stop()
	game.queue_free()
	await process_frame
	await create_timer(0.5).timeout
	quit(1 if failures else 0)

func measure(game: Game, option: bool) -> Array:
	var results := []
	game.experimental_shooter_weight_transfer = option
	game.defenders.experimental_shuffle_planting = option
	for i in range(CASES.size()):
		var fixture: Array = CASES[i]
		game.hud.difficulty_select.select(fixture[3])
		game.new_position_pending = false
		game.reset_attempt()
		if not fixture[4]:
			for actor in game.defenders.wall:
				var body := actor.get_child(actor.get_child_count() - 1) as CollisionObject3D
				body.collision_layer = 0
				body.collision_mask = 0
		await physics_frame
		await physics_frame
		game.target = fixture[0]
		game.hud.picker.point = fixture[1]
		game.power = fixture[2]
		game.position_rng.seed = 2027 + i
		seed(9000 + i)
		game.start_kick()
		var keeper := game.defenders.keeper
		var previous: Array[Vector3] = [keeper.boots[0].global_position, keeper.boots[1].global_position]
		var previous_phase := -1
		var slide := 0.0
		var strict_slide := 0.0
		var supported := 0
		var reading_ticks := 0
		var min_boot_y := INF
		var min_width := INF
		var glove_error := 0.0
		var support_error := 0.0
		var load_x := 0.0
		var flight := PackedVector3Array()
		var launch_tick := -1
		var trajectory := PackedVector3Array()
		var replay_pose := {}
		var replay_parts := {}
		var replay_reading_motion := false
		var set_boot_step := 0.0
		for tick in range(1320):
			await physics_frame
			var d := game.defenders
			var boots: Array[Vector3] = [keeper.boots[0].global_position, keeper.boots[1].global_position]
			for side in range(2):
				glove_error = maxf(glove_error, d.glove_shapes[side].global_position.distance_to(keeper.hands[side].global_position))
				if d.keeper_phase == D.KeeperPhase.READING and previous_phase == D.KeeperPhase.READING:
					var travel := Vector2(boots[side].x - previous[side].x, boots[side].z - previous[side].z).length()
					if maxf(boots[side].y, previous[side].y) < 0.075:
						slide += travel
					if maxf(boots[side].y, previous[side].y) < 0.057:
						strict_slide += travel
			if d.keeper_phase == D.KeeperPhase.READING:
				reading_ticks += 1
				supported += int(minf(boots[0].y, boots[1].y) < 0.057)
				min_boot_y = minf(min_boot_y, minf(boots[0].y, boots[1].y))
				min_width = minf(min_width, boots[0].x - boots[1].x)
			if previous_phase == D.KeeperPhase.READING and d.keeper_phase == D.KeeperPhase.SET:
				set_boot_step = maxf(boots[0].distance_to(previous[0]), boots[1].distance_to(previous[1]))
			if d.keeper_phase == D.KeeperPhase.READING and (replay_pose.is_empty() or (d.reacted and not replay_reading_motion)):
				replay_pose = game.replay.actor_pose(keeper)
				replay_parts = {"boot": keeper.boots[0].global_position, "torso": keeper.torso.global_position}
				replay_reading_motion = d.reacted
			previous = boots
			previous_phase = d.keeper_phase
			if game.phase == Game.Phase.KICK and game.kick_elapsed >= game.runup_seconds:
				support_error = maxf(support_error, game.player.boots[0].to_global(Vector3(0, 0.015, 0.025)).distance_to(game.support_world))
				load_x = maxf(load_x, -game.player.hips.position.x)
			if game.ball.is_shot_taken:
				if launch_tick == -1:
					launch_tick = tick
				trajectory.append(game.ball.position)
				if "keeper" not in game.ball.hit_kinds:
					flight.append(game.ball.position)
			if game.phase == Game.Phase.RESULT:
				break
		var contact_error := -1.0
		if not game.replay.strike_pose.is_empty():
			contact_error = game.replay.strike_pose.toe_world.distance_to(game.replay.strike_pose.contact_world)
		# Native replay interpolation consumes original per-frame pelvis and foot targets.
		var replay_error := 0.0
		var shooter_pose: Dictionary = game.replay.strike_pose.get("player", {})
		var live_shooter_pose: Dictionary = game.replay.actor_pose(game.player)
		var replay_checked := not shooter_pose.is_empty() and not replay_pose.is_empty()
		if replay_checked:
			var live_keeper_pose: Dictionary = game.replay.actor_pose(keeper)
			game.replay.blend_actor(keeper, replay_pose, replay_pose, 0.5)
			replay_error = maxf(replay_parts.boot.distance_to(keeper.boots[0].global_position), replay_parts.torso.distance_to(keeper.torso.global_position))
			game.replay.blend_actor(keeper, live_keeper_pose, live_keeper_pose, 0.5)
			game.replay.blend_actor(game.player, shooter_pose, shooter_pose, 0.5)
			replay_error = maxf(replay_error, game.replay.strike_pose.toe_world.distance_to(game.player.boots[1].to_global(Vector3(0, -0.05, -0.12))))
			game.replay.blend_actor(game.player, live_shooter_pose, live_shooter_pose, 0.5)
		var shot_result := str(game.goal_scored) + "/" + game.defenders.save_kind + "/" + str(game.ball.hit_kinds)
		results.append({"complete": game.phase == Game.Phase.RESULT, "flight": flight, "launch_tick": launch_tick,
			"goal": game.goal_scored, "hits": game.ball.hit_kinds.duplicate(), "save": game.defenders.save_kind,
			"speed": game.launch_speed, "spin": game.replay.launch_spin, "slide": slide, "strict_slide": strict_slide,
			"supported_fraction": float(supported) / maxi(1, reading_ticks), "min_boot_y": min_boot_y,
			"min_width": min_width, "glove_error": glove_error, "load_x": load_x, "contact_error": contact_error,
			"replay_error": replay_error, "replay_checked": replay_checked, "trajectory": trajectory,
			"set_boot_step": set_boot_step, "support_error": support_error, "result": shot_result})
	return results
