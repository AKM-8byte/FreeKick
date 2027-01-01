extends SceneTree

const Game = preload("res://game.gd")
const Shot = preload("res://shot_model.gd")
const Menu = preload("res://scenes/main_menu.tscn")
var failures := 0
var checks := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, title: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error("MODES FAIL: " + title)

func wait_scene(path: String) -> Node:
	for i in range(600):
		await process_frame
		if current_scene != null and current_scene.scene_file_path == path:
			return current_scene
	return null

func aim_and_shoot(game: Game, aiming: Vector3, contact_point: Vector2, strength: float, rng_seed: int) -> bool:
	game.target = aiming
	game.hud.picker.point = contact_point
	game.power = strength
	seed(rng_seed)
	game.start_kick()
	for i in range(1250):
		await physics_frame
		if game.phase == Game.Phase.RESULT:
			break
	return game.goal_scored and game.phase == Game.Phase.RESULT

func play_later_stage(game: Game, sign_x: float) -> bool:
	var base: int = game.challenge.stage
	for sample in [
		[Vector3(sign_x * 3.17, 1.97, 0), Vector2.ZERO, 0.90],
		[Vector3(-sign_x * 3.17, 2.0, 0), Vector2.ZERO, 0.92],
		[Vector3(sign_x * 3.08, 1.75, 0), Vector2.ZERO, 0.94],
		[Vector3(-sign_x * 3.05, 0.85, 0), Vector2(0, -0.2), 0.80],
		[Vector3(sign_x * 3.14, 0.85, 0), Vector2(0, -0.2), 0.78],
	]:
		await physics_frame
		await physics_frame
		var scored := await aim_and_shoot(game, sample[0], sample[1], sample[2], 1145)
		print("STAGE ",base+1," goal ",scored," shot ",sample," hits=",game.ball.hit_kinds)
		if scored: return true
		game.request_next_attempt()
	return false

func run() -> void:
	root.get_node("Locale").set_language("en")
	var menu := Menu.instantiate()
	root.add_child(menu)
	current_scene = menu
	check(menu.play_button.text == "FREE TRAINING" and menu.challenge_button.text == "CHALLENGE" and menu.studio_button.text == "STUDIO" and menu.editor_button.text == "REPLAY EDITOR", "all four modes in English")
	menu.studio_button.pressed.emit()
	check(menu.mode_notice.text.contains("not available"), "studio honestly not available")
	menu.editor_button.pressed.emit()
	check(menu.mode_notice.text.contains("after scoring"), "editor points to existing replay")
	menu.change_language(1)
	check(menu.challenge_button.text == "MEYDAN OKUMA", "Turkish menu live retranslation")
	menu.change_language(2)
	menu.challenge_button.pressed.emit()
	var game: Game = await wait_scene("res://scenes/detailed_training.tscn")
	check(game != null and game.challenge != null, "menu routing loads actual challenge")
	if game == null or game.challenge == null:
		quit(1)
		return
	check(game.origin.z == 21 and game.defenders.wall.size() == 2, "first stage scenario")
	check(not game.hud.distance_slider.editable and game.hud.difficulty_select.disabled and game.hud.defaults_button.disabled, "challenge setup controls are locked")
	check(game.hud.picker.visible and not game.hud.picker.locked and not game.hud.fire_button.disabled, "normal shot controls available")
	check(not game.hud.physical_contact_toggle.button_pressed, "legacy timing remains default")
	await physics_frame
	await physics_frame
	game.hud.physical_contact_toggle.button_pressed = true
	var goals_verified := 0
	for trial in [
		[Vector3(-3.05, 0.92, 0), Vector2(-0.0257, -0.2), 0.6967672, 2838303684],
		[Vector3(-3.17, 2.0, 0), Vector2.ZERO, 0.88, 1069805587],
		[Vector3(3.2, 2.02, 0), Vector2.ZERO, 0.90, 3007758501],
		[Vector3(-2.9, 0.48, 0), Vector2(0.014, -0.61), 0.39, 1625099320],
	]:
		game.target = trial[0]
		game.hud.picker.point = trial[1]
		game.power = trial[2]
		seed(trial[3])
		game.start_kick()
		check(game.physical_contact_shot and not game.hud.timing_bar.visible, "physical contact disables timing prompt")
		game.register_timing()
		check(not game.timing_locked and game.timing_rating.is_empty(), "timing button ignored in physical mode")
		var expected := Shot.impact(game.foot_velocity, game.contact, game.forward)
		game.timing_rating = "perfect" # Even stale rating cannot alter the elected physical shot.
		for tick in range(1250):
			await physics_frame
			if game.phase == Game.Phase.RESULT:
				break
		check(game.replay.launch_velocity.distance_to(expected.impulse / game.ball.mass) < 0.0001 and game.replay.launch_spin.distance_to(expected.spin) < 0.0001, "physical launch matches exact contact impulse and spin")
		print("RESULT: ",game.phase," hits=",game.ball.hit_kinds," attempts=",game.attempts," goals=",game.goals," origin=",game.origin," contact=",game.contact," speed=",game.launch_speed)
		if game.goal_scored:
			goals_verified += 1
			break
		game.request_next_attempt()
		await physics_frame
		await physics_frame
	check(game.phase == Game.Phase.RESULT and game.goal_scored and game.challenge.cleared, "actual first-stage goal with active keeper/wall")
	check(game.attempts > 0 and goals_verified == 1 and game.goals == 1, "real goal counted once")
	game.start_replay()
	check(game.phase == Game.Phase.REPLAY, "goal replay preserved in challenge")
	game.end_replay()
	game.request_next_attempt()
	check(game.phase == Game.Phase.PREPARE and game.challenge.stage == 1 and game.origin.z == 23 and game.origin.x == -7, "real goal advances to second scenario")
	game.request_next_attempt()
	check(game.challenge.stage == 1, "retry without goal does not skip")
	check(await play_later_stage(game, 1.0), "real second stage goal")
	game.request_next_attempt()
	check(game.challenge.stage == 2 and game.origin.z == 27, "third scenario distance")
	check(await play_later_stage(game, -1.0), "real third stage goal")
	check(game.challenge.complete and not game.challenge.next_attempt(), "terminal stage completion")
	check(game.hud.reset_button.disabled and not game.hud.challenge_restart.disabled, "completed goal permits restart, not advance")
	game.restart_challenge()
	check(game.challenge.stage == 0 and not game.challenge.complete and game.attempts == 0, "restart resets challenge and scores")
	game.open_menu()
	menu = await wait_scene("res://scenes/main_menu.tscn")
	check(menu != null, "challenge exits to menu")
	if menu != null:
		menu.play_button.pressed.emit()
		game = await wait_scene("res://scenes/detailed_training.tscn")
		check(game != null and game.challenge == null and game.hud.distance_slider.editable, "training unaffected and independent")
	print("GAMEPLAY MODES CHECKS: %d, FAILURES: %d" % [checks, failures])
	quit(1 if failures else 0)
