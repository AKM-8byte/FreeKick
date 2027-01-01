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
		push_error("SHOOTER FAIL: " + label)

func measure(opt: bool) -> Array:
	var game: Game = Training.instantiate()
	game.experimental_shooter_motion = opt
	root.add_child(game)
	await process_frame
	var results := []
	var cases := [
		[Vector3(-3.1, 0.4, 0), Vector2.ZERO, 0.65],
		[Vector3(3.1, 1.9, 0), Vector2.ZERO, 0.65],
		[Vector3(0, 2.1, 0), Vector2.ZERO, 0.65],
		[Vector3(-3.35, 0.5, 0), Vector2(0, -0.65), 0.40],
		[Vector3(-5.1, 0.8, 0), Vector2(-0.82, 0), 0.55]]
	for i in range(cases.size()):
		game.hud.difficulty_select.select(1)
		game.new_position_pending = false
		game.reset_attempt()
		# First three replicate the numerical motion QA (wall disabled).
		# Last two keep active wall and keeper.
		if i < 3:
			for actor in game.defenders.wall:
				var body := actor.get_child(actor.get_child_count() - 1) as CollisionObject3D
				body.collision_layer = 0
				body.collision_mask = 0
		await physics_frame
		await physics_frame
		game.target = cases[i][0]
		game.hud.picker.point = cases[i][1]
		game.power = cases[i][2]
		game.position_rng.seed = 2027 + i
		seed(9000 + i)
		game.start_kick()
		var previous_torso := game.player.torso.global_position
		var previous_boot := game.player.boots[1].global_position
		var first_step := -1.0
		var max_torso := 0.0
		var support_error := 0.0
		var settle_step := -1.0
		var support_release_error := 0.0
		var trajectory := PackedVector3Array()
		var launch_tick := -1
		for tick in range(1440):
			await physics_frame
			var torso_step := game.player.torso.global_position.distance_to(previous_torso)
			if first_step < 0 and game.kick_elapsed > 0:
				first_step = torso_step
			if game.phase == Game.Phase.KICK:
				max_torso = maxf(max_torso, torso_step)
				if game.kick_elapsed >= game.runup_seconds:
					support_error = maxf(support_error, game.player.boots[0].to_global(Vector3(0, 0.015, 0.025)).distance_to(game.support_world))
			if game.exit_elapsed > 0 and settle_step < 0:
				settle_step = game.player.boots[1].global_position.distance_to(previous_boot)
			if game.exit_elapsed > 0 and game.exit_elapsed <= 0.025:
				support_release_error = maxf(support_release_error, game.player.boots[0].to_global(Vector3(0, 0.015, 0.025)).distance_to(game.support_world))
			if game.ball.is_shot_taken:
				if launch_tick < 0: launch_tick = tick
				trajectory.append(game.ball.position)
			previous_torso = game.player.torso.global_position
			previous_boot = game.player.boots[1].global_position
			if game.phase == Game.Phase.RESULT: break
		var contact_error := -1.0
		if not game.replay.strike_pose.is_empty():
			contact_error = game.replay.strike_pose.toe_world.distance_to(game.replay.strike_pose.contact_world)
		var result := {"first_step": first_step, "max_torso": max_torso, "support_error": support_error,
			"settle_step": settle_step, "support_release_error": support_release_error, "contact_error": contact_error,
			"goal": game.goal_scored, "hits": game.ball.hit_kinds.duplicate(), "trajectory": trajectory,
			"launch_tick": launch_tick, "speed": game.launch_speed, "spin": game.replay.launch_spin,
			"replay_frames": game.replay.frames.size(), "completed": game.phase == Game.Phase.RESULT}
		results.append(result)
		print("SHOOTER opt=%s case=%d first_torso=%.5f max_torso=%.5f support=%.8f first_settle_boot=%.5f release=%.8f strike_toe=%.8f goal=%s hits=%s frames=%d" %
			[str(opt), i, first_step, max_torso, support_error, settle_step, support_release_error, contact_error,
			str(result.goal), str(result.hits), result.replay_frames])
	if opt:
		for point in [Vector2.ZERO, Vector2(0.6, 0), Vector2(0, -0.6), Vector2(0, 0.6)]:
			game.set_physics_process(false)
			game.new_position_pending = false
			game.reset_attempt()
			check(game.replay.strike_pose.is_empty(), "reset clears contact metadata")
			game.target = Vector3(2, 1, 0)
			game.hud.picker.point = point
			game.power = 0.65
			game.start_kick()
			game.animate_kick(game.runup_seconds + game.backswing_seconds + game.swing_duration)
			check(game.ball.is_shot_taken and not game.replay.strike_pose.is_empty(), "analytic contact captured")
			if not game.replay.strike_pose.is_empty():
				check(game.replay.strike_pose.toe_world.distance_to(game.replay.strike_pose.contact_world) < 0.002,
					"exact toe endpoint under 2 mm")
	game.sound.stop_effects()
	game.sound.ambience.stop()
	game.queue_free()
	await process_frame
	return results

func run() -> void:
	Engine.time_scale = 4
	Engine.physics_ticks_per_second = 480
	Engine.max_physics_steps_per_frame = 64
	var baseline: Array = await measure(false)
	var changed: Array = await measure(true)
	for i in range(baseline.size()):
		var a: Dictionary = baseline[i]
		var b: Dictionary = changed[i]
		check(a.completed and b.completed and a.launch_tick >= 0 and a.launch_tick == b.launch_tick, "native shot completes on same tick")
		check(a.goal == b.goal and a.hits == b.hits, "same physical outcome")
		check(is_equal_approx(a.speed, b.speed) and a.spin.is_equal_approx(b.spin), "same launch and spin")
		check(a.replay_frames == b.replay_frames and a.trajectory.size() == b.trajectory.size(), "same sampled trajectory length")
		var max_drift := 0.0
		for j in range(mini(a.trajectory.size(), b.trajectory.size())):
			max_drift = maxf(max_drift, a.trajectory[j].distance_to(b.trajectory[j]))
		print("SHOOTER DRIFT case=%d %.8f m" % [i, max_drift])
		check(max_drift < 0.001, "ball trajectory unchanged within 1 mm")
		check(b.first_step <= 0.03 and b.first_step <= a.first_step * 0.5, "idle-to-runup torso discontinuity reduced")
		check(b.support_error < 0.002 and b.support_release_error < 0.02, "planted foot anchor preserved and release continuous")
		check(b.contact_error >= 0 and b.contact_error < 0.002, "recorded actual procedural contact under 2 mm")
		check(a.settle_step < 0 or (b.settle_step >= 0 and b.settle_step < a.settle_step), "smoother first follow-through step")
	print("SHOOTER MOTION CHECKS: %d, FAILURES: %d" % [checks, failures])
	quit(1 if failures else 0)
