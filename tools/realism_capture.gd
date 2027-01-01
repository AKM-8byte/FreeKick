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
	assert(frame.save_png(folder + label + ".png") == OK)

func run() -> void:
	seed(42)
	root.size = Vector2i(1920,1080)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	folder = "res://test-output/" + OS.get_cmdline_user_args()[0] + "/"
	DirAccess.make_dir_recursive_absolute(folder)
	game = load("res://scenes/detailed_training.tscn").instantiate()
	root.add_child(game)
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
	quit()
