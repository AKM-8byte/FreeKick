extends SceneTree

const Quality = preload("res://scripts/quality_settings.gd")
var game

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	Engine.time_scale = 4
	Engine.physics_ticks_per_second = 480
	Engine.max_physics_steps_per_frame = 64
	game = load("res://scenes/detailed_training.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var world = game.get_node("World")
	for level in [0, 1, 2]:
		if not Quality.apply(game, Quality.factory_profile(level)).is_empty():
			return fail("Invalid quality profile")
		if world.blades.visible != (level > 0):
			return fail("Unexpected blade visibility")
		if level > 0 and world.blades.multimesh.visible_instance_count != [0,64,196][level]:
			return fail("Unexpected blade budget")
	game.target = Vector3(1.4, 1.3, 0)
	game.hud.picker.point = Vector2.ZERO
	game.power = 0.55
	# Same controlled goal fixture as cinematic_tests. Live keeper exercised separately.
	game.defenders.keeper_body.collision_layer = 0
	game.defenders.keeper_body.collision_mask = 0
	game.start_kick()
	for step in 1200:
		await physics_frame
		if game.phase == game.Phase.RESULT: break
	if not game.goal_scored or not game.replay.available():
		return fail("Goal or replay missing")
	game.start_replay()
	game.replay.play_time = game.replay.strike_time
	game.replay.apply_frame(game)
	if not game.replay.playing or not game.replay.visual_ball.visible:
		return fail("Recorded ball not displayed")
	print("PASS: profiles, detailed training goal, replay at contact")
	game.end_replay()
	game.sound.stop_effects()
	game.sound.ambience.stop()
	game.queue_free()
	await process_frame
	await create_timer(0.5, true, false, true).timeout
	quit()

func fail(message: String) -> void:
	push_error(message)
	quit(1)
