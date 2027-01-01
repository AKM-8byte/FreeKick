extends Control
## Developer-source desktop wrapper. No network or external publishing.
const ROOT := "user://studio-runs"
var seed_input: SpinBox
var trials_input: SpinBox
var folder_input: LineEdit
var start_button: Button
var cancel_button: Button
var load_button: Button
var camera_button: Button
var back_button: Button
var results: ItemList
var status: Label
var path_label: Label
var pid := -1
var operation := ""
var run_dir := ""
var report: Dictionary = {}
var supported := false

func _ready() -> void:
	supported = not OS.has_feature("web") and OS.has_feature("editor") and FileAccess.file_exists("res://project.godot")
	build()
	if not supported:
		set_status("Stüdyo işçileri yalnızca kaynak projede Godot masaüstü ile çalışır.")
	else:
		set_status("Gerçek fizik denemelerine hazır. Önce küçük bir seri çalıştır.")
	refresh_controls()

func build() -> void:
	var bg := ColorRect.new()
	bg.color = Color("122b28")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(680, 0)
	column.add_theme_constant_override("separation", 12)
	center.add_child(column)
	var title := Label.new()
	title.text = tr("STÜDYO")
	title.add_theme_font_size_override("font_size", 34)
	column.add_child(title)
	var description := Label.new()
	description.text = tr("Otomatik şut serisi · gerçek gol sıralaması · geometrik 9:16 kamera planı")
	column.add_child(description)
	seed_input = number(column, "Seed", 0, 2147483647, 2027)
	trials_input = number(column, "Şut sayısı", 1, 500, 16)
	var row := HBoxContainer.new()
	column.add_child(row)
	var folder_caption := Label.new()
	folder_caption.text = tr("Seri klasörü")
	row.add_child(folder_caption)
	folder_input = LineEdit.new()
	folder_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	folder_input.max_length = 64
	folder_input.text = "run-%d" % int(Time.get_unix_time_from_system())
	row.add_child(folder_input)
	folder_input.text_changed.connect(folder_changed)
	path_label = Label.new()
	path_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(path_label)
	var actions := HBoxContainer.new()
	column.add_child(actions)
	start_button = button(actions, "BAŞLAT", start_batch)
	cancel_button = button(actions, "İPTAL", cancel_worker)
	load_button = button(actions, "SERİYİ AÇ", load_existing)
	camera_button = button(actions, "KAMERA PLANI", plan_cameras)
	status = Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size.y = 52
	column.add_child(status)
	results = ItemList.new()
	results.custom_minimum_size.y = 220
	column.add_child(results)
	var detail := Label.new()
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.text = tr("Puan fizik tabanlıdır; görüntü kalitesi ölçülmez. Kamera planı video değildir. Video işçisi kaynak projede ayrı komutla çalışır; GPU/FFmpeg gerekir. Sosyal medya paylaşımı yapılmaz.")
	column.add_child(detail)
	back_button = button(column, "ANA MENÜ  [Esc]", go_back)

func number(parent: Control, label: String, minimum: int, maximum: int, initial: int) -> SpinBox:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var caption := Label.new()
	caption.text = tr(label)
	row.add_child(caption)
	var input := SpinBox.new()
	input.min_value = minimum
	input.max_value = maximum
	input.value = initial
	input.step = 1
	input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(input)
	return input

func button(parent: Control, caption: String, action: Callable) -> Button:
	var item := Button.new()
	item.text = tr(caption)
	item.custom_minimum_size.y = 42
	parent.add_child(item)
	item.pressed.connect(action)
	return item

func directory() -> String:
	var name := folder_input.text
	if name.is_empty() or name.length() > 64:
		return ""
	for character in name:
		if not "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_".contains(character):
			return ""
	return ROOT.path_join(name)

func folder_changed(_value: String) -> void:
	if directory() != run_dir and pid <= 0:
		report.clear()
		results.clear()
	refresh_controls()

func set_status(message: String) -> void:
	status.text = tr(message)

func refresh_controls() -> void:
	if start_button == null or path_label == null: return
	var busy := pid > 0
	var dir := directory()
	path_label.text = ProjectSettings.globalize_path(dir) if not dir.is_empty() else tr("Yalnızca harf, rakam, tire ve alt çizgi.")
	start_button.disabled = not supported or busy or dir.is_empty() or DirAccess.dir_exists_absolute(dir) or FileAccess.file_exists(dir)
	cancel_button.disabled = not busy
	load_button.disabled = busy or dir.is_empty() or not FileAccess.file_exists(dir.path_join("report.json"))
	camera_button.disabled = not supported or busy or report.is_empty() or run_dir != dir or results.item_count == 0 or FileAccess.file_exists(dir.path_join("camera-plan.json"))
	folder_input.editable = not busy
	seed_input.editable = not busy
	trials_input.editable = not busy
	back_button.disabled = busy

func launch(script: String, args: Array[String], kind: String) -> void:
	var arguments := PackedStringArray(["--headless", "--fixed-fps", "120", "--path", ProjectSettings.globalize_path("res://"), "--script", script, "--"])
	arguments.append_array(args)
	pid = OS.create_process(OS.get_executable_path(), arguments, false)
	operation = kind if pid > 0 else ""
	if pid <= 0:
		set_status("İşçi başlatılamadı.")
	else:
		set_status("İşçi çalışıyor. Bu pencere kullanılabilir; işlem süresi şut sayısına bağlı.")
	refresh_controls()

func start_batch() -> void:
	refresh_controls()
	if start_button.disabled: return
	run_dir = directory()
	report.clear()
	results.clear()
	launch("res://scripts/studio/run_batch.gd", ["--seed", str(int(seed_input.value)), "--trials", str(int(trials_input.value)), "--top", "3", "--out", ProjectSettings.globalize_path(run_dir)], "batch")

func plan_cameras() -> void:
	refresh_controls()
	if camera_button.disabled: return
	launch("res://scripts/studio/plan_cameras.gd", [ProjectSettings.globalize_path(run_dir)], "camera")

func load_existing() -> void:
	if pid > 0 or directory().is_empty(): return
	run_dir = directory()
	read_report()

func numeric(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value))

func read_report() -> bool:
	report.clear()
	results.clear()
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(run_dir.path_join("report.json")))
	if not data is Dictionary or data.get("schema") != 1 or not data.get("selected") is Array or not data.get("trials") is Array or not numeric(data.get("goal_count")) or not numeric(data.get("trial_count")) or data.trial_count != data.trials.size():
		set_status("Geçerli, tamamlanmış seri raporu bulunamadı.")
		refresh_controls()
		return false
	var seen: Array[int] = []
	for pick in data.selected:
		if not pick is Dictionary or not numeric(pick.get("id")) or not numeric(pick.get("score")): return invalid_report()
		var id := int(pick.id)
		if id < 1 or id > data.trials.size() or id != pick.id or id in seen: return invalid_report()
		seen.append(id)
		var trial: Variant = data.trials[id - 1]
		if not trial is Dictionary or trial.get("engine_goal") != true or trial.get("replay_ready") != true or trial.get("score") != pick.score or pick.score < 0 or pick.score > 100: return invalid_report()
		var filename := "replay-%03d.bin" % id
		if pick.get("replay") != filename or not FileAccess.file_exists(run_dir.path_join(filename)): return invalid_report()
		results.add_item(tr("Şut %d · %.1f/100 · %s") % [id, pick.score, filename])
		results.set_item_metadata(results.item_count - 1, id)
	report = data
	set_status(tr("%d/%d gol · %d kayıtlı aday") % [data.goal_count, data.trial_count, results.item_count])
	refresh_controls()
	return true

func invalid_report() -> bool:
	report.clear()
	results.clear()
	set_status("Geçerli, tamamlanmış seri raporu bulunamadı.")
	refresh_controls()
	return false

func cancel_worker() -> void:
	if pid <= 0: return
	if OS.is_process_running(pid) and OS.kill(pid) != OK:
		set_status("İptal başarısız; işçi durmadı.")
		return
	pid = -1
	operation = ""
	report.clear()
	results.clear()
	set_status("İptal edildi. Kısmi dosyalar saklandı; yeni klasör seç.")
	refresh_controls()

func _process(_delta: float) -> void:
	if pid <= 0 or OS.is_process_running(pid): return
	var exit_code := OS.get_process_exit_code(pid)
	var finished := operation
	pid = -1
	operation = ""
	if exit_code != 0:
		set_status(tr("İşçi başarısız oldu (kod %d).") % exit_code)
	elif finished == "batch":
		read_report()
	elif finished == "camera":
		var plan: Variant = JSON.parse_string(FileAccess.get_file_as_string(run_dir.path_join("camera-plan.json")))
		if plan is Dictionary and plan.get("schema") == 1 and plan.get("rendered") == false and plan.get("seed") == report.get("seed") and plan.get("plans") is Array:
			set_status(tr("Kamera planı hazır: %d aday. Video üretilmedi.") % plan.plans.size())
		else:
			set_status("Kamera planı doğrulanamadı.")
	refresh_controls()

func go_back() -> void:
	if pid <= 0: get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"): go_back()

func _exit_tree() -> void:
	if pid > 0 and OS.is_process_running(pid): OS.kill(pid)
