extends SceneTree

const Menu := preload("res://scenes/main_menu.tscn")
const Studio := preload("res://scripts/studio/studio_screen.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, title: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(title)

func wait_worker(screen: Studio) -> bool:
	var deadline := Time.get_ticks_msec() + 120000
	while screen.pid > 0 and Time.get_ticks_msec() < deadline:
		await create_timer(0.1).timeout
	return screen.pid <= 0

func run() -> void:
	root.get_node("Locale").set_language("en")
	var menu := Menu.instantiate()
	root.add_child(menu)
	current_scene = menu
	menu.studio_button.pressed.emit()
	await process_frame
	await process_frame
	var studio := current_scene as Studio
	check(studio != null, "Studio opens from menu")
	if studio == null: quit(1); return
	check(studio.supported, "Source desktop worker supported")
	studio.folder_input.text = "../unsafe"
	studio.refresh_controls()
	check(studio.start_button.disabled, "Traversal rejected")
	studio.folder_input.text = "ui-test-%d" % Time.get_ticks_usec()
	studio.trials_input.value = 4
	studio.start_button.pressed.emit()
	check(studio.pid > 0 and studio.find_child("*", true, false) != null, "Started actual worker")
	check(studio.cancel_button.disabled == false and studio.back_button.disabled, "Busy controls")
	check(await wait_worker(studio), "Worker finished")
	check(studio.report.get("trial_count") == 4, "Real report loaded")
	check(studio.report.get("goal_count", 0) > 0 and studio.results.item_count > 0, "Actual goal candidates populated")
	check(studio.start_button.disabled, "Existing output protected")
	studio.camera_button.pressed.emit()
	check(studio.pid > 0, "Camera planner started")
	check(await wait_worker(studio), "Camera planner finished")
	check(studio.status.text.contains("No video was rendered"), "Camera plan accurately described")
	var dir := studio.run_dir
	var report: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join("camera-plan.json")))
	check(report is Dictionary and report.get("rendered") == false and report.get("plans", []).size() == studio.results.item_count, "Camera plans match listed candidates")
	studio.folder_input.text = "cancel-test-%d" % Time.get_ticks_usec()
	studio.trials_input.value = 100
	studio.start_button.pressed.emit()
	studio.cancel_button.pressed.emit()
	check(studio.pid <= 0 and studio.results.item_count == 0, "Worker cancelled")
	studio.folder_input.text = dir.get_file()
	studio.load_button.pressed.emit()
	check(studio.results.item_count > 0 and studio.report.get("trial_count") == 4, "Existing real report reopened")
	studio.back_button.pressed.emit()
	await process_frame
	await process_frame
	check(current_scene != null and current_scene.scene_file_path == "res://scenes/main_menu.tscn", "Return to main menu")
	print("STUDIO UI: %d/%d passed" % [checks-failures, checks])
	quit(0 if failures == 0 else 1)
