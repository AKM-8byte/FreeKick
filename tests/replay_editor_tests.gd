extends SceneTree

const Game := preload("res://game.gd")
const Training := preload("res://scenes/detailed_training.tscn")
const Editor := preload("res://scripts/replay_editor.gd")
const Library := preload("res://scripts/replay_library.gd")
var failures := 0
var checks := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, title: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error("REPLAY FAIL: " + title)

func shot(game: Game, aim: Vector3, point: Vector2, power: float, rng: int) -> void:
	game.target = aim
	game.hud.picker.point = point
	game.power = power
	seed(rng)
	game.start_kick()
	for _i in range(1250):
		await physics_frame
		if game.phase == Game.Phase.RESULT: break

func run() -> void:
	root.get_node("Locale").set_language("en")
	var game: Game = Training.instantiate()
	root.add_child(game)
	current_scene = game
	game.hud.set_slider_value(game.hud.distance_slider, 21)
	game.hud.set_slider_value(game.hud.wall_slider, 2)
	game.hud.difficulty_select.select(0)
	game.reset_attempt()
	check(game.defenders.wall.size() == 2 and game.defenders.keeper.visible, "Active wall and keeper")
	check(Library.store_goal(game).is_empty() and game.hud.save_replay_button.disabled, "Unsaved preparation cannot create archive")
	game.hud.physical_contact_toggle.button_pressed = true
	await physics_frame
	await physics_frame
	await shot(game, Vector3(-3.05, 0.92, 0), Vector2(-0.0257, -0.2), 0.6967672, 2838303684)
	check(not game.goal_scored and Library.store_goal(game).is_empty(), "Actual blocked shot cannot create archive")
	game.request_next_attempt()
	await physics_frame
	await physics_frame
	await shot(game, Vector3(-3.17, 2, 0), Vector2.ZERO, 0.88, 1069805587)
	check(game.goal_scored and game.replay.available(), "Actual goal and native frame record")
	if not game.goal_scored or not game.replay.available(): quit(1); return
	var before := Library.list_goals().size()
	check(not game.hud.save_replay_button.disabled, "Save action available after goal")
	game.hud.save_replay_button.pressed.emit()
	check(game.hud.replay_saved and game.hud.save_replay_button.disabled, "Explicit save succeeded")
	var ids := Library.list_goals()
	check(ids.size() == before + 1, "One local saved archive")
	if ids.is_empty(): quit(1); return
	var id := ids[0]
	var a := Library.load_goal(id)
	check(not a.is_empty() and a.get("frames", []).size() == game.replay.frames.size(), "Archive restored genuine native frames")
	if a.is_empty(): quit(1); return
	check(Library.store_goal(game, id).is_empty() and Library.store_goal(game, "../bad").is_empty(), "Overwrite/traversal rejected")
	check(Library.load_goal("../bad").is_empty(), "Unsafe archive id rejected")
	var final_camera := game.camera.global_transform
	game.start_replay()
	game.end_replay()
	check(game.camera.global_transform == final_camera and game.hud.replay_saved, "Native replay restores original gameplay state")
	game.open_menu()
	for i in range(600):
		await process_frame
		if current_scene != null and current_scene.scene_file_path == "res://scenes/main_menu.tscn": break
	check(current_scene != null and current_scene.scene_file_path == "res://scenes/main_menu.tscn", "Return game to menu")
	current_scene.editor_button.pressed.emit()
	await process_frame
	await process_frame
	var editor := current_scene as Editor
	check(editor != null, "Real editor menu route")
	if editor == null: quit(1); return
	check(not editor.open_goal("../bad"), "Invalid replay handled")
	check(editor.open_goal(id), "Native preview opened saved manual goal")
	if editor.game == null: quit(1); return
	check(editor.game.replay.playing and editor.game.replay.frames.size() == a.frames.size(), "Actual replay poses active")
	editor.timeline.value = a.goal_time
	editor.apply_sample()
	var first_camera := editor.game.camera.global_position
	var ball_position := editor.game.replay.visual_ball.global_position
	editor.angle.select(3)
	editor.apply_sample()
	check(first_camera.distance_to(editor.game.camera.global_position) > 1 and ball_position.distance_to(editor.game.replay.visual_ball.global_position) < 0.0001, "Angle changes camera but not recorded ball")
	editor.speed.select(1)
	editor.trim_start.value = a.strike_time
	editor.trim_end.value = a.goal_time
	editor.timeline.value = editor.trim_start.value
	editor.toggle_play()
	var initial := editor.timeline.value
	editor._process(0.1)
	check(absf(editor.timeline.value - initial - 0.05) < 0.005, "Half-speed preview")
	editor.toggle_play()
	var cut := editor.save_cut()
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(cut))
	check(data is Dictionary and data.get("rendered") == false and data.get("angle_index") == 3 and data.get("speed") == 0.5, "Real cut recipe saved without video claim")
	var cut_id := cut.get_base_dir().get_file().trim_prefix("cut-")
	check(Library.save_cut(id, a, 3, 0.5, editor.trim_start.value, editor.trim_end.value, cut_id).is_empty(), "Cut overwrite rejected")
	editor.angle.select(1)
	editor.speed.select(3)
	check(editor.open_cut(cut_id) and editor.angle.selected == 3 and editor.speed.selected == 1, "Saved cut restores camera and speed")
	check(not editor.open_cut("../bad"), "Invalid cut id rejected")
	check(Library.save_cut(id, a, 9, 0.5, 0, 1).is_empty(), "Invalid cut rejected")
	editor.close_preview()
	check(editor.game == null and editor.list_panel.visible, "Preview disposed safely")
	editor.go_menu()
	await process_frame
	await process_frame
	check(current_scene != null and current_scene.scene_file_path == "res://scenes/main_menu.tscn", "Editor returns to menu")
	print("REPLAY EDITOR: %d/%d" % [checks-failures, checks])
	quit(0 if failures == 0 else 1)
