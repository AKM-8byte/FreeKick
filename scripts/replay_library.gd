extends RefCounted
## Local, explicitly saved native goal replays. No untrusted import or objects.
const ROOT := "user://manual-replays"
const MAX_SIZE := 32 * 1024 * 1024

static func valid_id(id: String) -> bool:
	if id.is_empty() or id.length() > 64: return false
	for c in id:
		if not "0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ-_".contains(c): return false
	return true

static func new_id() -> String:
	return "%d-%d" % [int(Time.get_unix_time_from_system()), Time.get_ticks_usec()]

static func capture(game: Node3D) -> Dictionary:
	if game.phase != game.Phase.RESULT or not game.goal_scored or not game.replay.available(): return {}
	return {"schema": 1, "created": Time.get_datetime_string_from_system(true), "engine": Engine.get_version_info().string,
		"depth": game.origin.z, "lateral": game.origin.x, "wall_count": game.defenders.wall.size(), "difficulty": game.hud.difficulty_select.selected,
		"frames": game.replay.frames.duplicate(true), "sound_events": game.replay.sound_events.duplicate(true),
		"strike_time": game.replay.strike_time, "goal_time": game.replay.goal_time,
		"launch_velocity": game.replay.launch_velocity, "launch_spin": game.replay.launch_spin,
		"shot_power": game.replay.shot_power, "shot_contact": game.replay.shot_contact, "shot_knuckle": game.replay.shot_knuckle}

static func store_goal(game: Node3D, id: String = "") -> String:
	var data := capture(game)
	if data.is_empty(): return ""
	if id.is_empty(): id = new_id()
	if not valid_id(id): return ""
	if DirAccess.make_dir_recursive_absolute(ROOT) != OK: return ""
	var folder := ROOT.path_join(id)
	if DirAccess.dir_exists_absolute(folder) or FileAccess.file_exists(folder): return ""
	if DirAccess.make_dir_absolute(folder) != OK: return ""
	var output := FileAccess.open(folder.path_join("goal.bin"), FileAccess.WRITE)
	if output == null: return ""
	output.store_var(data, false)
	output.close()
	return id if not load_goal(id).is_empty() else ""

static func numeric(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value))

static func valid_pose(p: Variant) -> bool:
	if not p is Dictionary: return false
	for key in ["transform", "pelvis", "feet", "hands", "lean", "twist", "support_shoe", "shoe", "head", "visible"]:
		if not p.has(key): return false
	if not p.transform is Transform3D or not p.pelvis is Vector3 or not p.feet is Array or not p.hands is Array or p.feet.size() != 2 or p.hands.size() != 2: return false
	for i in range(2):
		if not p.feet[i] is Vector3 or not p.hands[i] is Vector3: return false
	return numeric(p.lean) and numeric(p.twist) and p.support_shoe is Quaternion and p.shoe is Quaternion and p.head is Quaternion and p.visible is bool

static func load_goal(id: String) -> Dictionary:
	if not valid_id(id): return {}
	var f := FileAccess.open(ROOT.path_join(id).path_join("goal.bin"), FileAccess.READ)
	if f == null or f.get_length() <= 0 or f.get_length() > MAX_SIZE: return {}
	var a: Variant = f.get_var(false)
	f.close()
	if not a is Dictionary or a.get("schema") != 1 or a.get("engine") != Engine.get_version_info().string: return {}
	for key in ["depth", "lateral", "wall_count", "difficulty", "strike_time", "goal_time", "shot_power", "shot_knuckle"]:
		if not numeric(a.get(key)): return {}
	if a.depth < 17 or a.depth > 30 or absf(a.lateral) > 25 or a.wall_count not in range(1, 6) or a.difficulty not in range(3): return {}
	if not a.get("launch_velocity") is Vector3 or not a.get("launch_spin") is Vector3 or not a.get("shot_contact") is Vector2: return {}
	if not a.get("frames") is Array or a.frames.size() < 3 or a.frames.size() > 650 or not a.get("sound_events") is Array: return {}
	var previous := -1.0
	for frame in a.frames:
		if not frame is Dictionary or not numeric(frame.get("time")) or frame.time < previous or frame.time > 10.1: return {}
		previous = frame.time
		if not frame.get("ball") is Transform3D or not frame.get("velocity") is Vector3 or not frame.get("spin") is Vector3: return {}
		if not valid_pose(frame.get("player")) or not valid_pose(frame.get("keeper")) or not frame.get("wall") is Array or frame.wall.size() != a.wall_count: return {}
		for pose in frame.wall:
			if not valid_pose(pose): return {}
		if not numeric(frame.get("net_time")) or not frame.get("cloth") is PackedVector3Array or not frame.get("wraps") is Array or not frame.get("normals") is Array or frame.wraps.size() != 4 or frame.normals.size() != 4: return {}
		for i in range(4):
			if not frame.wraps[i] is Vector4 or not frame.normals[i] is Vector3: return {}
	if a.strike_time < a.frames[0].time or a.goal_time < a.strike_time or a.goal_time > previous: return {}
	return a

static func list_goals() -> PackedStringArray:
	var ids := PackedStringArray()
	var folder := DirAccess.open(ROOT)
	if folder == null: return ids
	for id in folder.get_directories():
		if valid_id(id) and FileAccess.file_exists(ROOT.path_join(id).path_join("goal.bin")):
			ids.append(id)
	ids.sort()
	ids.reverse()
	return ids

static func save_cut(id: String, a: Dictionary, angle: int, speed: float, start: float, finish: float, cut_id: String = "") -> String:
	if not valid_id(id) or a.is_empty() or angle not in range(7) or not numeric(speed) or speed < 0.1 or speed > 1.0 or not numeric(start) or not numeric(finish) or start < a.frames[0].time or finish > a.frames[-1].time or finish - start < 0.05: return ""
	if cut_id.is_empty(): cut_id = new_id()
	if not valid_id(cut_id): return ""
	var folder := ROOT.path_join(id).path_join("cut-" + cut_id)
	if DirAccess.dir_exists_absolute(folder) or FileAccess.file_exists(folder) or DirAccess.make_dir_absolute(folder) != OK: return ""
	var f := FileAccess.open(folder.path_join("cut.json"), FileAccess.WRITE)
	if f == null: return ""
	f.store_string(JSON.stringify({"schema": 1, "goal": id, "angle_index": angle, "speed": speed, "from_s": start, "to_s": finish, "rendered": false}, "\t"))
	f.close()
	return folder.path_join("cut.json")

static func list_cuts(id: String) -> PackedStringArray:
	var cuts := PackedStringArray()
	if not valid_id(id): return cuts
	var folder := DirAccess.open(ROOT.path_join(id))
	if folder == null: return cuts
	for name in folder.get_directories():
		if name.begins_with("cut-") and valid_id(name.trim_prefix("cut-")) and FileAccess.file_exists(ROOT.path_join(id).path_join(name).path_join("cut.json")):
			cuts.append(name.trim_prefix("cut-"))
	cuts.sort()
	return cuts

static func load_cut(id: String, cut_id: String, a: Dictionary) -> Dictionary:
	if not valid_id(id) or not valid_id(cut_id) or a.is_empty(): return {}
	var f := FileAccess.open(ROOT.path_join(id).path_join("cut-" + cut_id).path_join("cut.json"), FileAccess.READ)
	if f == null or f.get_length() <= 0 or f.get_length() > 4096: return {}
	var d: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not d is Dictionary or d.get("schema") != 1 or d.get("goal") != id or d.get("rendered") != false: return {}
	for key in ["angle_index", "speed", "from_s", "to_s"]:
		if not numeric(d.get(key)): return {}
	if d.angle_index != int(d.angle_index) or d.angle_index < 0 or d.angle_index >= 7 or d.speed not in [0.25, 0.5, 0.75, 1.0] or d.from_s < a.frames[0].time or d.to_s > a.frames[-1].time or d.to_s - d.from_s < 0.05: return {}
	return d
