extends SceneTree
## Native planned replay worker. Dry-run samples real archives but never writes video.
const Game = preload("res://game.gd")
const Training = preload("res://scenes/detailed_training.tscn")
const FPS := 60
const SIZE := Vector2i(1080, 1920)
var game: Game
var marker: ColorRect

func _initialize() -> void:
	call_deferred("run")

func fail(message: String) -> void:
	push_error(message)
	quit(2)

func numeric(v: Variant) -> bool:
	return (v is int or v is float) and is_finite(float(v))

func valid_segments(plan: Dictionary, archive: Dictionary) -> bool:
	var segments: Variant = plan.get("segments")
	if not segments is Array or segments.is_empty() or segments.size() > 16:
		return false
	var previous := -INF
	var duration := 0.0
	for s in segments:
		if not s is Dictionary or not s.get("selected") is Dictionary:
			return false
		for k in ["from_s", "to_s", "speed"]:
			if not numeric(s.get(k)): return false
		var angle: Variant = s.selected.get("angle_index")
		if not numeric(angle) or angle != int(angle) or angle < 0 or angle >= 7:
			return false
		if s.from_s < archive.frames[0].time - 0.0001 or s.to_s > archive.frames[-1].time + 0.0001 or s.to_s <= s.from_s or s.speed < 0.1 or s.speed > 1:
			return false
		if previous != -INF and absf(previous - float(s.from_s)) > 0.04:
			return false
		if s.get("needs_reframe", true): return false
		previous = s.to_s
		duration += (s.to_s - s.from_s) / s.speed
	return duration > 0 and duration <= 60 and numeric(plan.get("duration_s")) and absf(plan.duration_s - duration) < 0.001

func show_marker(color: Color) -> void:
	if marker == null:
		var layer := CanvasLayer.new()
		layer.layer = 100
		root.add_child(layer)
		marker = ColorRect.new()
		layer.add_child(marker)
		marker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	marker.color = color
	marker.visible = true

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 4 or not args[1].is_valid_int() or args[3] not in ["dry-run", "movie"]:
		fail("Usage: render_replay.gd -- BATCH_DIR SHOT_ID OUTPUT_JSON dry-run|movie")
		return
	var dry := args[3] == "dry-run"
	if not dry and DisplayServer.get_name() == "headless":
		fail("Movie capture requires a graphical display; headless is dry-run only")
		return
	if FileAccess.file_exists(args[2]):
		fail("Output manifest already exists")
		return
	var batch := args[0]
	var id := args[1].to_int()
	var report: Variant = JSON.parse_string(FileAccess.get_file_as_string(batch.path_join("report.json")))
	var cut: Variant = JSON.parse_string(FileAccess.get_file_as_string(batch.path_join("camera-plan.json")))
	if not report is Dictionary or not cut is Dictionary or report.get("schema") != 1 or cut.get("schema") != 1 or cut.get("seed") != report.get("seed") or cut.get("target_width") != SIZE.x or cut.get("target_height") != SIZE.y or cut.get("target_fps") != FPS:
		fail("Expected matching schema-1 report and 1080x1920 60 FPS camera plan")
		return
	var pick := {}
	var plan := {}
	for item in report.selected:
		if item.id == id: pick = item
	for item in cut.plans:
		if item.shot_id == id: plan = item
	if pick.is_empty() or plan.is_empty() or not plan.get("ready_for_visual_review", false) or id < 1 or id > report.trials.size():
		fail("Shot is not selected and ready for geometry review")
		return
	var filename: String = pick.replay
	if filename != filename.get_file() or not filename.begins_with("replay-") or not filename.ends_with(".bin"):
		fail("Invalid archive path")
		return
	var file := FileAccess.open(batch.path_join(filename), FileAccess.READ)
	if file == null:
		fail("Replay archive does not exist")
		return
	var archive: Variant = file.get_var(false)
	file.close()
	var row: Dictionary = report.trials[id - 1]
	if not archive is Dictionary or archive.get("schema") != 1 or not archive.get("frames") is Array or archive.frames.size() < 3 or archive.frames.size() != row.replay_frames or not row.engine_goal or not valid_segments(plan, archive):
		fail("Invalid or mismatched replay or camera segments")
		return
	if not dry:
		root.min_size = Vector2i.ONE
		root.size = SIZE
		root.content_scale_size = SIZE
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		await process_frame
		if root.size != SIZE:
			fail("Display cannot provide native 1080x1920 viewport")
			return
	game = Training.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.set_physics_process(false)
	game.hud.set_process(false)
	game.new_position_pending = false
	game.difficulty_offer_pending = false
	game.hud.set_slider_value(game.hud.distance_slider, row.inputs.depth)
	game.hud.set_slider_value(game.hud.lateral_slider, row.inputs.lateral)
	game.hud.set_slider_value(game.hud.wall_slider, row.inputs.wall_count)
	game.hud.difficulty_select.select(row.inputs.difficulty)
	game.reset_attempt()
	game.ball.freeze = true
	game.replay.frames.assign(archive.frames)
	game.replay.goal_time = archive.goal_time
	game.replay.strike_time = archive.strike_time
	game.replay.launch_velocity = archive.launch_velocity
	game.replay.launch_spin = archive.launch_spin
	game.replay.shot_knuckle = archive.shot_knuckle
	game.replay.shot_power = archive.shot_power
	if not game.replay.start(game):
		fail("Native replay could not start")
		return
	game.hud.root.hide()
	game.hud.cinema_root.hide()
	game.target_marker.hide()
	game.aim_guide.hide()
	game.trace_root.hide()
	game.sound.stop_effects()
	if game.sound.ambience != null: game.sound.ambience.stop()
	if not dry:
		root.scaling_3d_scale = 1.0
		# Unique full-frame markers are removed and verified by the encoder.
		show_marker(Color(1, 0, 1))
		await RenderingServer.frame_post_draw
		marker.hide()
	var frame_count := ceili(plan.duration_s * FPS)
	var sampled: Array = []
	var previous_index := -1
	for frame in range(frame_count):
		var output_time := float(frame) / FPS
		var offset := 0.0
		var segment_index := 0
		while segment_index < plan.segments.size() - 1:
			var window: Dictionary = plan.segments[segment_index]
			var duration: float = (window.to_s - window.from_s) / window.speed
			if output_time < offset + duration - 0.0000001: break
			offset += duration
			segment_index += 1
		var segment: Dictionary = plan.segments[segment_index]
		var source := clampf(segment.from_s + (output_time - offset) * segment.speed, segment.from_s, segment.to_s)
		if segment_index != previous_index:
			game.replay.sample_index = 0
			previous_index = segment_index
		game.replay.angle_index = int(segment.selected.angle_index)
		game.replay.play_time = source
		game.replay.apply_frame(game)
		if not game.camera.global_position.is_finite() or not game.replay.visual_ball.global_position.is_finite():
			fail("Invalid camera or ball pose at output frame %d" % frame)
			return
		sampled.append({"frame": frame, "time_s": output_time, "source_s": source,
			"camera": game.replay.angle_index, "segment": segment_index,
			"ball": [game.replay.visual_ball.global_position.x, game.replay.visual_ball.global_position.y, game.replay.visual_ball.global_position.z]})
		if not dry: await RenderingServer.frame_post_draw
	if not dry:
		show_marker(Color(0, 1, 1))
		await RenderingServer.frame_post_draw
	var manifest := {"schema": 1, "shot_id": id, "dry_run": dry, "capture_attempted": not dry,
		"target_size": [SIZE.x, SIZE.y], "fps": FPS, "expected_frames": frame_count,
		"timeline_seconds": plan.duration_s, "output_seconds": float(frame_count) / FPS,
		"render_verified": false, "audio": "silent prototype", "samples": sampled}
	var out := FileAccess.open(args[2], FileAccess.WRITE)
	if out == null:
		fail("Could not write playback manifest")
		return
	out.store_string(JSON.stringify(manifest, "\t", true, true))
	out.close()
	game.replay.stop(game)
	game.queue_free()
	await process_frame
	print("STUDIO playback dry-run=%s frames=%d" % [str(dry), frame_count])
	quit(0)
