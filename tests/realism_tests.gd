extends SceneTree

const Quality = preload("res://scripts/quality_settings.gd")
var game

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var render := "capture" in OS.get_cmdline_user_args()
	if render:
		root.size = Vector2i(1920,1080)
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		RenderingServer.render_loop_enabled = false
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
		if world.stands.people[0].visible != (level >= 1) or world.stands.detail[0].visible != (level == 2):
			return fail("Unexpected crowd detail")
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
	if render:
		game.set_process(false)
		game.set_physics_process(false)
		game.hud.cinema_root.hide()
		RenderingServer.render_loop_enabled = true
		Engine.time_scale = 1
		Engine.physics_ticks_per_second = 120
		DirAccess.make_dir_recursive_absolute("res://test-output/replay")
		for view in ["contact","broadcast"]:
			if view == "contact":
				game.camera.position = game.origin + Vector3(2.7,0.65,-1.3)
				game.camera.look_at(game.origin + Vector3(0,0.75,0))
				game.camera.fov = 39
			else:
				game.replay.angle_index = 4
				game.replay.play_time = game.replay.goal_time - 0.09
				game.replay.apply_frame(game)
			await process_frame
			await RenderingServer.frame_post_draw
			var frame := root.get_texture().get_image()
			if frame.save_png("res://test-output/replay/" + view + ".png") != OK:
				return fail("Replay image failed")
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
