extends SceneTree

const Flight = preload("res://flight_model.gd")
const Shot = preload("res://shot_model.gd")
const Knuckle = preload("res://scripts/knuckle_flight.gd")
const Settings = preload("res://scripts/physics_settings.gd")
const BallScene = preload("res://scenes/ball.tscn")
const Arcade = preload("res://settings/arcade_physics.tres")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var profile := Arcade.duplicate()
	Settings.configure(profile)
	print("BASELINE %s engine=%s ticks=%s" % [profile.profile_name, Engine.get_version_info().string, Engine.physics_ticks_per_second])
	var rho := 1.225
	var area: float = PI * profile.radius * profile.radius
	for speed in [10.0, 20.0, 30.0]:
		var vector: Vector3 = Vector3.FORWARD * speed
		var force := Flight.force(vector, Vector3.ZERO, profile)
		print("drag %.0f m/s: %.4f N; implied Cd: %.4f" % [speed, force.length(), force.length() / (0.5 * rho * area * speed * speed)])
	var peak := 0.0
	for seed_value in range(100):
		var phase := Knuckle.phases(seed_value)
		for i in range(48, 168):
			peak = maxf(peak, Knuckle.force(Vector3.FORWARD * 28.0, Vector3.ZERO, i / 120.0, 1.0, phase).length() * profile.knuckle)
	print("default effective wake force sampled peak: %.4f N" % peak)
	for radius in [0.080, 0.110, 0.150]:
		profile.radius = radius
		Settings.configure(profile)
		var offset := Shot.contact_offset(Vector2(0.50, 0), Vector3.FORWARD)
		var result := Shot.impact(Vector3(0, 0, -16), offset, Vector3.FORWARD)
		print("r=%.3f normalized x=.50, spin=%.4f rad/s, offset=%.4f m" % [radius, result.spin.length(), offset.length()])
	profile.radius = 0.110
	Settings.configure(profile)
	for turn_spin in [0.0, 40.0, 80.0]:
		await trace_120hz(profile, turn_spin)
	quit()

func trace_120hz(profile: Resource, turn_spin: float) -> void:
	var ball := BallScene.instantiate()
	ball.physics_profile = profile
	root.add_child(ball)
	var start := Vector3(0, 10, 21)
	var velocity := Vector3(0, 2, -26)
	var spin := Vector3(0, turn_spin, 0)
	var predicted := Flight.crossing_at_z(start, velocity, spin, 0.0)
	ball.reset_at(start)
	for _i in range(3):
		await physics_frame
	ball.strike(Vector3.ZERO, velocity * profile.mass, spin, 0.0, 31415)
	var prev: Vector3 = ball.position
	for i in range(300):
		await physics_frame
		var pos: Vector3 = ball.position
		if pos.z <= 0 and prev.z > 0:
			var t: float = prev.z / (prev.z - pos.z)
			var actual: Vector3 = prev.lerp(pos, t)
			print("120Hz Jolt crossing: spin=%.0f, predicted=%s actual=%s error=%.4f m flight=%.4f s end_speed=%.4f m/s" % [turn_spin, predicted.position, actual, actual.distance_to(predicted.position), (i + t) / 120.0, ball.linear_velocity.length()])
			break
		prev = pos
	ball.queue_free()
	await process_frame
