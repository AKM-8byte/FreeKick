extends RefCounted

const STAGES := [
	{"title": "MERKEZDEN BAŞLA", "depth": 21, "lateral": 0, "wall": 2, "keeper": 0},
	{"title": "SOL AÇI", "depth": 23, "lateral": -7, "wall": 3, "keeper": 0},
	{"title": "UZAK MESAFE", "depth": 27, "lateral": 4, "wall": 4, "keeper": 1},
]

var stage := 0
var cleared := false
var complete := false

func record_result(goal: bool) -> void:
	if goal and not complete:
		cleared = true
		complete = stage == STAGES.size() - 1

func next_attempt() -> bool:
	if complete:
		return false
	if cleared:
		stage += 1
		cleared = false
	return true

func setup(hud: CanvasLayer) -> void:
	var scenario: Dictionary = STAGES[stage]
	hud.set_slider_value(hud.distance_slider, scenario.depth)
	hud.set_slider_value(hud.lateral_slider, scenario.lateral)
	hud.set_slider_value(hud.wall_slider, scenario.wall)
	hud.difficulty_select.select(scenario.keeper)
	hud.show_challenge_stage(stage, STAGES.size(), scenario, complete)
