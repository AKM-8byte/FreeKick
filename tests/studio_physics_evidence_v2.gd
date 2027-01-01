extends SceneTree
# Research-only experiment. No production resource writes or gameplay changes.
const Shot = preload("res://shot_model.gd")
const Settings = preload("res://scripts/physics_settings.gd")
const Timing = preload("res://scripts/shot_timing.gd")
const Flight = preload("res://flight_model.gd")
const Knuckle = preload("res://scripts/knuckle_flight.gd")
const Arcade = preload("res://settings/arcade_physics.tres")
const BallScene = preload("res://scenes/ball.tscn")
const Geo = preload("res://geometry.gd")
const RHO := 1.225
const MU := 1.81e-5
const R := .11
const DAMP := log(5.8/5.7)/.8

func _initialize() -> void:
	call_deferred("run")

static func interpolate(x: float, points: Array) -> float:
	if x <= points[0].x: return points[0].y
	for i in range(1,points.size()):
		if x <= points[i].x:
			return lerpf(points[i-1].y,points[i].y,(x-points[i-1].x)/(points[i].x-points[i-1].x))
	return points.back().y

static func candidate_force(v: Vector3, omega: Vector3) -> Vector3:
	var u := v.length()
	if u < .001: return Vector3.ZERO
	var orthogonal_spin := omega - v.normalized() * omega.dot(v.normalized())
	var sp := R * orthogonal_spin.length() / u
	var re := RHO * u * 2.0 * R / MU
	var cd_nonspin := interpolate(re,[Vector2(124000,.45),Vector2(267000,.15),Vector2(282000,.18)])
	# Spin increment from CFD values, not measured drag. At low Re especially,
	# additive combination is only a sensitivity case; no verified reverse Magnus.
	var delta_cd := interpolate(sp,[Vector2(0,0),Vector2(.1,.10),Vector2(.2,.16),Vector2(.3,.18)])
	# Free-flight VICON time-average Cs points; interpolate and anchor zero spin.
	var cs := interpolate(sp,[Vector2(0,0),Vector2(.18,.21),Vector2(.22,.24),Vector2(.34,.29)])
	var q := .5*RHO*PI*R*R*u*u
	return -v.normalized()*q*(cd_nonspin+delta_cd)+orthogonal_spin.cross(v).normalized()*q*cs

class ResearchBall extends RigidBody3D:
	var force_model: Callable
	func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
		state.apply_central_force(force_model.call(state.linear_velocity,state.angular_velocity))

func source_compare(profile: Resource) -> void:
	for sp in [.18,.22,.34]:
		var v := Vector3.FORWARD*22.0
		var omega: Vector3 = Vector3.UP*sp*22.0/R
		var q := .5*RHO*PI*R*R*22.0*22.0
		var a := Flight.force(v,omega,profile)
		var c := candidate_force(v,omega)
		print("COEFF ",JSON.stringify({"sp":sp,"Re":RHO*22*2*R/MU,"arcade_cd":-a.dot(v.normalized())/q,"candidate_cd":-c.dot(v.normalized())/q,"arcade_cs":a.dot(omega.cross(v).normalized())/q,"candidate_cs":c.dot(omega.cross(v).normalized())/q}))
	var peak_a := 0.0
	var peak_b := 0.0
	var rms_a := 0.0
	var rms_b := 0.0
	var n := 0
	var velocity := Vector3.FORWARD*28
	var omega := Vector3.ZERO
	for seed_value in range(100):
		for i in range(48,168):
			var value := Knuckle.force(velocity,omega,i/120.0,1.0,Knuckle.phases(seed_value))*float(profile.knuckle)
			var limited := value.limit_length(2.0)
			peak_a=maxf(peak_a,value.length()); peak_b=maxf(peak_b,limited.length())
			rms_a+=value.length_squared(); rms_b+=limited.length_squared();n+=1
	print("KNUCKLE ",JSON.stringify({"samples":n,"arcade_peak_N":peak_a,"candidate_cap_peak_N":peak_b,"arcade_rms_N":sqrt(rms_a/n),"candidate_rms_N":sqrt(rms_b/n)}))

func flight_1s(profile: Resource, is_candidate: bool) -> Dictionary:
	var ball: RigidBody3D
	if not is_candidate:
		ball=BallScene.instantiate()
		ball.physics_profile=profile
	else:
		ball=ResearchBall.new()
		ball.force_model=candidate_force
		var collision := CollisionShape3D.new()
		var sphere := SphereShape3D.new();sphere.radius=R;collision.shape=sphere
		ball.add_child(collision)
		ball.mass=.43;ball.angular_damp=DAMP;ball.angular_damp_mode=RigidBody3D.DAMP_MODE_REPLACE
		ball.linear_damp=0.0;ball.linear_damp_mode=RigidBody3D.DAMP_MODE_REPLACE
		ball.gravity_scale=1.0
	root.add_child(ball)
	var start := Vector3(0,10,25)
	var initial := Vector3.FORWARD*18.8
	var initial_spin := Vector3.UP*5.8*TAU
	if not is_candidate:
		ball.reset_at(start)
		for i in range(3): await physics_frame
		ball.strike(Vector3.ZERO,initial*float(profile.mass),initial_spin,0,101)
	else:
		ball.position=start
		ball.linear_velocity=initial
		ball.angular_velocity=initial_spin
	var spin_08 := 0.0
	for i in range(120):
		await physics_frame
		if i==95: spin_08=ball.angular_velocity.length()/TAU
	var pos := ball.position
	var speed := ball.linear_velocity.length()
	var horizontal := Vector2(ball.linear_velocity.x,ball.linear_velocity.z).length()
	var r := {"speed_mps":speed,"horizontal_mps":horizontal,"lateral_m":pos.x-start.x,"forward_m":start.z-pos.z,"spin_08_rps":spin_08,"spin_1s_rps":ball.angular_velocity.length()/TAU}
	ball.queue_free();await process_frame
	return r

func bounce(profile: Resource, e: float) -> Dictionary:
	var p: Resource=profile.duplicate(true);p.bounce=e
	var ball: RigidBody3D=BallScene.instantiate();ball.physics_profile=p
	root.add_child(ball);ball.reset_at(Vector3(0,3+R,0))
	for i in range(3):await physics_frame
	ball.strike(Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,0,101)
	var contact:=false
	var upward:=false
	var apex:=0.0
	var vy_in:=0.0
	var vy_out:=0.0
	var prev_y:=ball.linear_velocity.y
	for i in range(480):
		await physics_frame
		var vy:=ball.linear_velocity.y
		if not contact and ("ground" in ball.hit_kinds or (prev_y<-.5 and vy>0)):
			contact=true;vy_in=absf(prev_y);vy_out=vy
		if contact:
			apex=maxf(apex,ball.position.y-R)
			if vy>0:upward=true
			if upward and vy<=0:break
		prev_y=vy
	var out: Dictionary={"bounce_input":e,"hit":contact,"apex_m":apex,"rebound_fraction":apex/3.0,"apparent_e_from_heights":sqrt(apex/3.0),"before_v_y_mps":vy_in,"after_v_y_mps":vy_out}
	ball.queue_free();await process_frame
	return out

func trace_contact(profile: Resource, point: Vector2) -> Dictionary:
	Settings.configure(profile)
	var ball: RigidBody3D=BallScene.instantiate()
	ball.physics_profile=profile
	root.add_child(ball)
	var start:=Vector3(0,5,21)
	ball.reset_at(start)
	for i in range(3): await physics_frame
	var offset:=Shot.contact_offset(point,Vector3.FORWARD)
	var impact:=Shot.impact(Vector3(0,3,-16),offset,Vector3.FORWARD)
	ball.strike(offset,impact.impulse,impact.spin,impact.knuckle,101)
	var previous:=start
	var result: Dictionary={"crossed":false}
	for i in range(240):
		await physics_frame
		var position:=ball.position
		if position.z<=0 and previous.z>0:
			var fraction:=previous.z/(previous.z-position.z)
			var hit:=previous.lerp(position,fraction)
			result={"crossed":true,"x_m":hit.x,"y_m":hit.y,"time_s":(i+fraction)/120.0}
			break
		previous=position
	result["point"]=str(point);result["launch_velocity"]=str(impact.impulse/float(profile.mass));result["spin"]=str(impact.spin);result["knuckle"]=impact.knuckle
	ball.queue_free();await process_frame
	return result

func run() -> void:
	var profile: Resource=Arcade.duplicate(true)
	source_compare(profile)
	var original:=await flight_1s(profile,false)
	var experimental:=await flight_1s(profile,true)
	print("JOLT_FLIGHT ",JSON.stringify({"arcade":original,"candidate":experimental,"method":"isolated free-flight; 18.8m/s horizontal,5.8rev/s upright axis, start y=10, not reproduction of VICON trial"}))
	var world:=Node3D.new()
	root.add_child(world)
	var ground:=Geo.collider(world,Vector3(80,.2,76),Vector3(0,-.1,0),"ground")
	for e in [.32,.40,.50,.5882,.65]:
		print("JOLT_DROP ",JSON.stringify(await bounce(profile,e)))
	ground.queue_free()
	var contact_results: Array=[]
	for point in [Vector2.ZERO,Vector2(-.60,0),Vector2(.60,0),Vector2(0,-.65),Vector2(0,.65)]:
		var result:=await trace_contact(profile,point)
		contact_results.append(result)
		print("JOLT_CONTACT ",JSON.stringify(result))
	var contact_pass: bool = contact_results.all(func(r):return r.crossed)
	contact_pass=contact_pass and contact_results[1].x_m*contact_results[2].x_m < 0 and absf(contact_results[1].x_m + contact_results[2].x_m) < .03
	contact_pass=contact_pass and contact_results[3].y_m > contact_results[0].y_m and contact_results[4].y_m < contact_results[0].y_m
	var origin:=Vector3(0,.12,21)
	var point:=Vector2(.6,0)
	var impact:=Shot.impact(Vector3(0,3,-16),Shot.contact_offset(point,Vector3.FORWARD),Vector3.FORWARD)
	var target:=Vector3(3,2,0)
	var assisted:=Timing.apply(impact,"perfect",origin,target,profile.mass,101,1.08,.35)
	var physical:=Timing.apply(impact,"perfect",origin,target,profile.mass,101,1.0,0.0)
	var before:=Flight.crossing_at_z(origin,impact.impulse/float(profile.mass),impact.spin,0)
	var after:=Flight.crossing_at_z(origin,assisted.impulse/float(profile.mass),assisted.spin,0)
	var no_assist_delta:float = impact.impulse.distance_to(physical.impulse)
	print("TIMING_ASSIST ",JSON.stringify({"default_perfect_impulse_delta_Ns":impact.impulse.distance_to(assisted.impulse),"zero_bonus_zero_assist_impulse_delta_Ns":no_assist_delta,"bare_crossing":str(before.position),"assisted_crossing":str(after.position),"target":str(target)}))
	contact_pass=contact_pass and no_assist_delta < 1e-5
	print("CONTACT_RESPONSE_PASS ",contact_pass)
	quit(0 if contact_pass else 1)
