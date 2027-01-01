extends Node
## A single-camera cut preview over native replay frames, not a video renderer.
const Library = preload("res://scripts/replay_library.gd")
const Training = preload("res://scenes/detailed_training.tscn")
const Game = preload("res://game.gd")
var game: Game
var archive: Dictionary = {}
var selected_id := ""
var list: ItemList
var status: Label
var preview_status: Label
var list_panel: PanelContainer
var controls: PanelContainer
var angle: OptionButton
var speed: OptionButton
var cut_select: OptionButton
var trim_start: SpinBox
var trim_end: SpinBox
var timeline: HSlider
var play_button: Button
var playing := false
var speeds := [0.25, 0.5, 0.75, 1.0]

func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	var ui := Control.new()
	layer.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list_panel = PanelContainer.new()
	ui.add_child(list_panel)
	list_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	list_panel.offset_left = -340
	list_panel.offset_right = 340
	list_panel.offset_top = -240
	list_panel.offset_bottom = 240
	var column := VBoxContainer.new()
	list_panel.add_child(column)
	var title := Label.new()
	title.text = tr("TEKRAR EDİTÖRÜ")
	title.add_theme_font_size_override("font_size", 30)
	column.add_child(title)
	var hint := Label.new()
	hint.text = tr("Yalnızca gol kartında açıkça kaydettiğin goller görünür.")
	column.add_child(hint)
	list = ItemList.new()
	list.custom_minimum_size = Vector2(600, 220)
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(list)
	for id in Library.list_goals(): list.add_item(id)
	status = Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.text = tr("Kayıt bulunamadı. Antrenmanda gol attıktan sonra kaydet.") if list.item_count == 0 else tr("Bir gol seç.")
	column.add_child(status)
	button(column, "ÖNİZLE", open_selected)
	button(column, "ANA MENÜ  [Esc]", go_menu)
	controls = PanelContainer.new()
	ui.add_child(controls)
	controls.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	controls.offset_top = -196
	controls.offset_left = 16
	controls.offset_right = -16
	controls.offset_bottom = -12
	var tools := VBoxContainer.new()
	controls.add_child(tools)
	var row := HBoxContainer.new()
	tools.add_child(row)
	angle = OptionButton.new()
	for title_text in preload("res://scripts/cinematic_replay.gd").ANGLES: angle.add_item(tr(title_text))
	row.add_child(angle)
	angle.item_selected.connect(func(_index): apply_sample())
	speed = OptionButton.new()
	for value in speeds: speed.add_item("×%.2f" % value)
	speed.select(0)
	row.add_child(speed)
	trim_start = spin(row, "Başlangıç")
	trim_end = spin(row, "Bitiş")
	trim_start.value_changed.connect(func(_v): trim_changed())
	trim_end.value_changed.connect(func(_v): trim_changed())
	timeline = HSlider.new()
	timeline.step = 0.001
	timeline.custom_minimum_size.y = 24
	tools.add_child(timeline)
	timeline.value_changed.connect(func(_v): apply_sample())
	var buttons := HBoxContainer.new()
	tools.add_child(buttons)
	play_button = button(buttons, "OYNAT", toggle_play)
	button(buttons, "KESİMİ KAYDET", save_cut)
	cut_select = OptionButton.new()
	cut_select.custom_minimum_size.x = 170
	buttons.add_child(cut_select)
	cut_select.item_selected.connect(func(index):
		if index > 0: open_cut(cut_select.get_item_metadata(index)))
	button(buttons, "GOL LİSTESİ", close_preview)
	button(buttons, "ANA MENÜ  [Esc]", go_menu)
	preview_status = Label.new()
	tools.add_child(preview_status)
	var note := Label.new()
	note.text = tr("Tek kamera · yerel zaman aralığı ve hız tarifi. Video çıktısı değildir.")
	tools.add_child(note)
	controls.hide()

func button(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = tr(text)
	b.custom_minimum_size.y = 38
	parent.add_child(b)
	b.pressed.connect(action)
	return b

func spin(parent: Control, text: String) -> SpinBox:
	var caption := Label.new()
	caption.text = tr(text)
	parent.add_child(caption)
	var s := SpinBox.new()
	s.step = 0.001
	s.suffix = " s"
	s.custom_minimum_size.x = 118
	parent.add_child(s)
	return s

func open_selected() -> void:
	var selected := list.get_selected_items()
	if selected.size() != 1: return
	open_goal(list.get_item_text(selected[0]))

func open_goal(id: String) -> bool:
	if game != null: return false
	var a := Library.load_goal(id)
	if a.is_empty():
		status.text = tr("Kayıt geçersiz veya bu motor sürümüyle uyumsuz.")
		return false
	game = Training.instantiate()
	add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game.process_mode = Node.PROCESS_MODE_DISABLED
	game.new_position_pending = false
	game.difficulty_offer_pending = false
	game.hud.set_slider_value(game.hud.distance_slider, a.depth)
	game.hud.set_slider_value(game.hud.lateral_slider, a.lateral)
	game.hud.set_slider_value(game.hud.wall_slider, a.wall_count)
	game.hud.difficulty_select.select(a.difficulty)
	game.reset_attempt()
	game.ball.freeze = true
	for frame in a.frames:
		if frame.cloth.size() != game.goal_net.cloth.positions.size() or frame.wall.size() != game.defenders.wall.size():
			discard_game()
			status.text = tr("Kayıt geçersiz veya bu motor sürümüyle uyumsuz.")
			return false
	game.replay.frames.assign(a.frames)
	game.replay.strike_time = a.strike_time
	game.replay.goal_time = a.goal_time
	game.replay.launch_velocity = a.launch_velocity
	game.replay.launch_spin = a.launch_spin
	game.replay.shot_power = a.shot_power
	game.replay.shot_knuckle = a.shot_knuckle
	if not game.replay.start(game):
		discard_game()
		status.text = tr("Kayıt geçersiz veya bu motor sürümüyle uyumsuz.")
		return false
	game.hud.root.hide()
	game.hud.cinema_root.hide()
	game.target_marker.hide()
	game.trace_root.hide()
	game.aim_guide.hide()
	game.sound.stop_effects()
	if game.sound.ambience != null: game.sound.ambience.stop()
	archive = a
	selected_id = id
	for control in [trim_start, trim_end, timeline]:
		control.min_value = a.frames[0].time
		control.max_value = a.frames[-1].time
	trim_start.set_value_no_signal(maxf(a.frames[0].time, a.strike_time - 0.4))
	trim_end.set_value_no_signal(a.frames[-1].time)
	timeline.set_value_no_signal(trim_start.value)
	angle.select(0)
	speed.select(0)
	playing = false
	preview_status.text = ""
	play_button.text = tr("OYNAT")
	list_panel.hide()
	controls.show()
	trim_changed()
	refresh_cuts()
	return true

func trim_changed() -> void:
	if game == null or archive.is_empty(): return
	if trim_end.value - trim_start.value < 0.05:
		trim_start.set_value_no_signal(maxf(trim_start.min_value, trim_end.value - 0.05))
		trim_end.set_value_no_signal(minf(trim_end.max_value, trim_start.value + 0.05))
	timeline.min_value = trim_start.value
	timeline.max_value = trim_end.value
	timeline.set_value_no_signal(clampf(timeline.value, trim_start.value, trim_end.value))
	apply_sample()

func apply_sample() -> void:
	if game == null or archive.is_empty(): return
	game.replay.angle_index = angle.selected
	game.replay.sample_index = 0
	game.replay.play_time = timeline.value
	game.replay.cut_elapsed = 1.0
	game.replay.apply_frame(game)

func toggle_play() -> void:
	if game == null: return
	playing = not playing
	if playing and timeline.value >= trim_end.value:
		timeline.value = trim_start.value
	play_button.text = tr("DURAKLAT") if playing else tr("OYNAT")

func _process(delta: float) -> void:
	if not playing or game == null: return
	timeline.value = minf(timeline.value + delta * speeds[speed.selected], trim_end.value)
	if timeline.value >= trim_end.value: toggle_play()

func save_cut() -> String:
	if game == null: return ""
	var path := Library.save_cut(selected_id, archive, angle.selected, speeds[speed.selected], trim_start.value, trim_end.value)
	if not path.is_empty():
		status.text = tr("Kesim tarifi kaydedildi; video oluşturulmadı.")
		preview_status.text = status.text
		# The list status is visible when leaving preview; show result directly too.
		play_button.tooltip_text = ProjectSettings.globalize_path(path)
		refresh_cuts()
	else:
		status.text = tr("Kesim kaydedilemedi.")
		preview_status.text = status.text
	return path

func refresh_cuts() -> void:
	cut_select.clear()
	cut_select.add_item(tr("Kayıtlı kesimler"))
	for id in Library.list_cuts(selected_id):
		cut_select.add_item(id)
		cut_select.set_item_metadata(cut_select.item_count - 1, id)
	cut_select.select(0)

func open_cut(id: String) -> bool:
	var cut := Library.load_cut(selected_id, id, archive)
	if cut.is_empty():
		preview_status.text = tr("Kesim kaydedilemedi.")
		return false
	playing = false
	play_button.text = tr("OYNAT")
	angle.select(int(cut.angle_index))
	speed.select(speeds.find(cut.speed))
	trim_start.set_value_no_signal(cut.from_s)
	trim_end.set_value_no_signal(cut.to_s)
	trim_changed()
	timeline.value = trim_start.value
	preview_status.text = tr("Kesim tarifi açıldı.")
	return true

func discard_game() -> void:
	if game == null: return
	if game.replay.playing: game.replay.stop(game)
	remove_child(game)
	game.queue_free()
	game = null

func close_preview() -> void:
	playing = false
	archive.clear()
	discard_game()
	selected_id = ""
	controls.hide()
	list_panel.show()

func go_menu() -> void:
	close_preview()
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if game != null: close_preview()
		else: go_menu()
