extends SceneTree
# Isolated research probe. No production scripts or profile resources are modified.
const Flight = preload("res://flight_model.gd")
const Shot = preload("res://shot_model.gd")
const Settings = preload("res://scripts/physics_settings.gd")
const Arcade = preload("res://settings/arcade_physics.tres")
const RHO := 1.225
const MU := 1.81e-5
const REF_R := 0.11
const REF_BODY_MASS := 0.46
const REF_IMPULSE_MASS := 0.43
const DT := 1.0 / 120.0

func _initialize() -> void:
	call_deferred("run")

func candidate_impact(foot_velocity: Vector3, offset: Vector3, forward: Vector3, radius: float, mass: float) -> Dictionary:
	var right := forward.cross(Vector3.UP).normalized()
	var lateral := offset.dot(right) / radius
	var vertical := offset.y / radius
	var velocity := foot_velocity * 1.7
	velocity += right * lateral * foot_velocity.length() * 0.035
	velocity += Vector3.UP * -vertical * foot_velocity.length() * 0.16
	# Keep legacy impulse transfer; shell moment replaces solid-sphere assumption
	# with coupling rescaled to match the exact baseline r=.11, m=.46.
	var impulse := velocity * REF_IMPULSE_MASS
	var inertia := (2.0 / 3.0) * mass * radius * radius
	var coupling := ((2.0 / 3.0) * REF_BODY_MASS) / (0.4 * REF_IMPULSE_MASS)
	var spin := ((right * lateral * radius).cross(impulse) * 0.16 + (Vector3.UP * vertical * radius).cross(impulse) * 0.01925) * coupling / inertia
	var knuckle = Shot.knuckle_contact(Vector2(lateral, vertical)) * smoothstep(21, 26, velocity.length() * REF_IMPULSE_MASS / mass)
	spin *= 1 - knuckle * .96
	return {"impulse": impulse, "spin": spin.limit_length(Shot.MAX_SPIN), "knuckle": knuckle}

# Piecewise-linear candidate from the specific non-spinning soccer ball
# reported in Asai et al. 2020 wind-tunnel tests.
# Clamp outside the measured anchors; this is a proposed curve, not raw data.
func cd_of_re(reynolds: float) -> float:
	if reynolds <= 124000.0:
		return .45
	if reynolds <= 267000.0:
		return lerpf(.45, .15, (reynolds - 124000.0) / 143000.0)
	if reynolds < 282000.0:
		return lerpf(.15, .18, (reynolds - 267000.0) / 15000.0)
	return .18

func force_drag(velocity: Vector3, radius: float) -> Vector3:
	var speed := velocity.length()
	var reynolds := RHO * speed * radius * 2.0 / MU
	return -velocity * speed * (0.5 * RHO * PI * radius * radius * cd_of_re(reynolds))

func simulate(profile: Resource, mass: float, spin_input: float, use_candidate: bool, dt: float = DT) -> Dictionary:
	var position := Vector3(0, 0.12, 21.0)
	var velocity := Vector3(0, sin(deg_to_rad(15.0)), -cos(deg_to_rad(15.0))) * 26.0
	var spin := Vector3.UP * spin_input
	var elapsed := 0.0
	for i in range(ceili(4.0 / dt)):
		var previous_position := position
		var previous_velocity := velocity
		var force := Flight.force(velocity, spin, profile)
		if use_candidate:
			# Keep the identical legacy Magnus term, changing only drag. This
			# isolates the candidate, does not imply validated spinning-ball Cd.
			force -= Flight.force(velocity, Vector3.ZERO, profile)
			force += force_drag(velocity, float(profile.radius))
		velocity += (force / mass + Vector3.DOWN * float(profile.gravity)) * dt
		spin = Flight.decay_spin(spin, dt, profile)
		position += velocity * dt
		if position.z <= 0.0 and previous_position.z > 0.0:
			var w := previous_position.z / (previous_position.z - position.z)
			position = previous_position.lerp(position, w)
			velocity = previous_velocity.lerp(velocity, w)
			elapsed += w * dt
			return {"time_s": elapsed, "speed_mps": velocity.length(), "x_m": position.x, "y_m": position.y, "crossed": true}
		if position.y < float(profile.radius):
			return {"crossed": false, "ground_time_s": elapsed + dt}
		elapsed += dt
	return {"crossed": false, "timeout_s": elapsed}

func run() -> void:
	var profile: Resource = Arcade.duplicate(true)
	Settings.configure(profile)
	var vector := Vector3.FORWARD
	var comparisons := 0
	var invariants_pass := true
	var max_impulse_error := 0.0
	var max_spin_error := 0.0
	var max_knuckle_error := 0.0
	for vx in [-0.7, -0.5, 0.0, 0.5, 0.7]:
		for vy in [-0.6, -0.2, 0.0, 0.6]:
			for fv in [10.0, 16.0, 20.0]:
				var offset := Shot.contact_offset(Vector2(vx, vy), vector)
				var old := Shot.impact(vector * fv, offset, vector)
				var candidate := candidate_impact(vector * fv, offset, vector, REF_R, REF_BODY_MASS)
				max_impulse_error = maxf(max_impulse_error, old.impulse.distance_to(candidate.impulse))
				max_spin_error = maxf(max_spin_error, old.spin.distance_to(candidate.spin))
				max_knuckle_error = maxf(max_knuckle_error, absf(old.knuckle - candidate.knuckle))
				comparisons += 1
	print("DEFAULT_EQUIVALENCE ", JSON.stringify({"n": comparisons,"max_impulse_error_Ns": max_impulse_error,"max_spin_error_rad_s": max_spin_error,"max_knuckle_error": max_knuckle_error}))
	for r in [.08, .11, .15]:
		profile.radius = r
		Settings.configure(profile)
		var offset := Shot.contact_offset(Vector2(.5, 0.0), vector)
		var old := Shot.impact(vector * 16, offset, vector)
		var candidate := candidate_impact(vector * 16, offset, vector, r, REF_BODY_MASS)
		invariants_pass = invariants_pass and absf(r*candidate.spin.length() - 5.44) < 1e-4
		print("RADIUS ", JSON.stringify({"radius_m": r,"old_spin_rad_s": old.spin.length(),"candidate_spin_rad_s": candidate.spin.length(),"candidate_r_times_spin": r*candidate.spin.length()}))
	profile.radius = REF_R
	Settings.configure(profile)
	for mass in [.41, .43, .45, .46]:
		var offset := Shot.contact_offset(Vector2(.5, 0.0), vector)
		var candidate := candidate_impact(vector * 16, offset, vector, REF_R, mass)
		invariants_pass = invariants_pass and absf(mass*candidate.spin.length() - 22.74909) < 1e-4
		print("MASS ", JSON.stringify({"mass_kg": mass,"candidate_spin_rad_s": candidate.spin.length(),"mass_times_spin": mass*candidate.spin.length()}))
	for speed in [10.0, 18.01, 20.0, 26.0, 30.0]:
		var reynolds = RHO * speed * 2.0 * REF_R / MU
		print("DRAG ", JSON.stringify({"speed_mps":speed,"reynolds":reynolds,"cd":cd_of_re(reynolds),"old_N":Flight.force(Vector3.FORWARD * speed,Vector3.ZERO,profile).length(),"candidate_N":force_drag(Vector3.FORWARD * speed,REF_R).length()}))
	for s in [0.0,40.0,80.0]:
		var old := simulate(profile,REF_BODY_MASS,s,false)
		var candidate := simulate(profile,REF_BODY_MASS,s,true)
		var candidate_ifab := simulate(profile,.43,s,true)
		var convergence := simulate(profile,.43,s,true,1.0/240.0)
		invariants_pass = invariants_pass and old.crossed and candidate.crossed and candidate_ifab.crossed and convergence.crossed
		if candidate_ifab.crossed and convergence.crossed:
			invariants_pass = invariants_pass and absf(candidate_ifab.time_s - convergence.time_s) < .002
			invariants_pass = invariants_pass and absf(candidate_ifab.speed_mps - convergence.speed_mps) < .02
			invariants_pass = invariants_pass and absf(candidate_ifab.x_m - convergence.x_m) < .03
			invariants_pass = invariants_pass and absf(candidate_ifab.y_m - convergence.y_m) < .03
		print("FLIGHT ", JSON.stringify({"spin_rad_s":s,"legacy":old,"drag_only":candidate,"drag_and_mass_430g":candidate_ifab,"candidate_240Hz":convergence}))
	print("INVARIANTS_PASS ", invariants_pass)
	quit(0 if invariants_pass and max_impulse_error < 1e-5 and max_spin_error < 1e-4 and max_knuckle_error < 1e-6 else 1)
