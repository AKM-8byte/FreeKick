extends SceneTree

var game
var folder: String

func _initialize() -> void:
	call_deferred("run")

func capture(label: String, eye: Vector3, focus: Vector3, fov: float) -> void:
	game.camera.fov = fov
	game.camera.position = eye
	game.camera.look_at(focus)
	await process_frame
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	print(label, frame.get_size(), " draws ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	assert(frame.get_size() == Vector2i(1920,1080))
	var result := frame.save_png(folder + label + ".png")
	assert(result == OK)

func run() -> void:
	seed(42)
	root.size = Vector2i(1920,1080)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	folder = "res://test-output/" + OS.get_cmdline_user_args()[0] + "/"
	DirAccess.make_dir_recursive_absolute(folder)
	game = load("res://scenes/detailed_training.tscn").instantiate()
	root.add_child(game)
	if "matched" in OS.get_cmdline_user_args():
		var world: Node = game.get_node("World")
		world.get_node("Sun").light_energy = 1.35
		world.get_node("Sun").directional_shadow_max_distance = 65
		world.get_node("Sun").shadow_bias = 0.1
		world.get_node("Sun").shadow_normal_bias = 2.0
		world.get_node("Sun").shadow_blur = 1.0
		world.get_node("SkyBounce").hide()
		var env: Environment = world.get_node("SkyEnvironment").environment
		env.ambient_light_energy = 0.65
		env.fog_enabled = false
	game.set_process(false)
	game.set_physics_process(false)
	game.hud.root.hide()
	game.player.visible = true
	game.aim_guide.visible = false
	var p: Vector3 = game.player.position
	var b: Vector3 = game.origin
	print(p,b)
	await capture("pitch",b+Vector3(0.4,0.28,2.2),Vector3(0,1,0),38)
	await capture("player",p+Vector3(0.65,1.55,-2.0),p+Vector3(0,1.46,0),26)
	await capture("keeper",Vector3(1,1.3,4),Vector3(0,1,0),36)
	await capture("wide",b+Vector3(-4,2.1,6),Vector3(0,1,0),44)
	if "bench" in OS.get_cmdline_user_args(): await benchmark()
	game.sound.stop_effects()
	game.sound.ambience.stop()
	game.queue_free()
	await process_frame
	await create_timer(0.5).timeout
	quit()

func benchmark() -> void:
	const Quality = preload("res://scripts/quality_settings.gd")
	for level in [0,1,2]:
		Quality.apply(game, Quality.factory_profile(level))
		for warmup in 3: await RenderingServer.frame_post_draw
		var start := Time.get_ticks_usec()
		for sample in 12: await RenderingServer.frame_post_draw
		var seconds := (Time.get_ticks_usec() - start) / 1000000.0
		print("Static wide, level %d, 12 frames, %.3f s, %.2f FPS" % [level,seconds,12.0/seconds])
