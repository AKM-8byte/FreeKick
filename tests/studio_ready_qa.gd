extends SceneTree
const Game = preload("res://game.gd")
func _initialize():
	call_deferred("run")

func joint_metrics(k: Node3D, side: int) -> Dictionary:
	var sign_x: float = -1.0 if side == 0 else 1.0
	var hip: Vector3 = k.hips.position+Vector3(sign_x*0.14,0,0)
	var knee: Vector3 = k.knee_positions[side]
	var ankle: Vector3 = k.boots[side].position+Vector3(0,0.015,0.025)
	var shoulder: Vector3 = k.torso.position + Basis(Vector3.UP,k.twist)*Vector3(sign_x*0.26,0.15,0)
	var elbow: Vector3 = k.elbows[side].position
	var hand: Vector3 = k.hands[side].position
	return {"hip":hip,"knee":knee,"ankle":ankle,"shoulder":shoulder,"elbow":elbow,"hand":hand,
	"knee_flex":180.0-rad_to_deg((hip-knee).angle_to(ankle-knee)),
	"elbow_flex":180.0-rad_to_deg((shoulder-elbow).angle_to(hand-elbow)),
	"elbow_flare":absf(elbow.x)-absf(shoulder.x),
	"elbow_drop":shoulder.y-elbow.y,
	"hand_forward":shoulder.z-hand.z,
	"hand_below_shoulder":shoulder.y-hand.y,
	"hand_below_chest":k.torso.position.y-hand.y}

func rig_point_error(k: Node3D,key: String,point: Vector3) -> float:
	var rig: Skeleton3D = k.visual_skeleton
	var bone: int = k.rig_bones[key]
	var rest_part: Transform3D = k.rig_rest_parts[key]
	var rest_to_skeleton: Transform3D = rig.global_transform.affine_inverse()*k.global_transform
	var bind_point: Vector3 = rest_to_skeleton*rest_part*point
	var visual_point: Vector3 = rig.global_transform*rig.get_bone_global_pose(bone)*rig.get_bone_global_rest(bone).affine_inverse()*bind_point
	return visual_point.distance_to(k.body_parts()[key].to_global(point))

func run():
	var game=Game.new()
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	game.set_process(false)
	var d=game.defenders
	d.experimental_hand_continuity=OS.get_environment("FK_EXPERIMENT_MOTION")=="1"
	d.experimental_ready_stance=OS.get_environment("FK_EXPERIMENT_READY")=="1"
	game.reset_attempt()
	var k=d.keeper
	var initial=[k.boots[0].global_position,k.boots[1].global_position]
	var max_foot_drift=0.0
	var min_proxy_floor=INF
	var min_mesh_bounds_floor=INF
	var max_glove_error=0.0
	var min_support_margin=INF
	var min_elbow_drop=INF
	var max_elbow_flare=0.0
	var min_knee=INF
	var max_knee=0.0
	var max_rig_distance=0.0
	var max_idle_reaction_step=0.0
	var min_hand_below_chest=INF
	var min_hand_forward=INF
	var min_support_margin_z=INF
	for i in range(720):
		d.idle_step(1.0/120.0)
		for side in range(2):
			var boot=k.boots[side]
			max_foot_drift=maxf(max_foot_drift,boot.global_position.distance_to(initial[side]))
			max_glove_error=maxf(max_glove_error,d.glove_shapes[side].global_position.distance_to(k.hands[side].global_position))
			var metrics=joint_metrics(k,side)
			min_hand_below_chest=minf(min_hand_below_chest,metrics.hand_below_chest)
			min_hand_forward=minf(min_hand_forward,metrics.hand_forward)
			min_elbow_drop=minf(min_elbow_drop,metrics.elbow_drop)
			max_elbow_flare=maxf(max_elbow_flare,metrics.elbow_flare)
			min_knee=minf(min_knee,metrics.knee_flex)
			max_knee=maxf(max_knee,metrics.knee_flex)
			var bounds: AABB=boot.mesh.get_aabb()
			for x in [-0.06,0.06]:
				for z in [-0.12,0.12]:
					min_proxy_floor=minf(min_proxy_floor,boot.to_global(Vector3(x,-0.05,z)).y)
			for j in range(8):
				min_mesh_bounds_floor=minf(min_mesh_bounds_floor,boot.to_global(bounds.get_endpoint(j)).y)
		# Pelvis projection relative to footprint bounding box (not a measured COM).
		var local_hip: Vector3=k.hips.position
		var left: Vector3=k.boots[0].position
		var right: Vector3=k.boots[1].position
		min_support_margin=minf(min_support_margin,minf(local_hip.x-left.x,right.x-local_hip.x))
		var rear=maxf(left.z,right.z)+0.12
		var front=minf(left.z,right.z)-0.12
		min_support_margin_z=minf(min_support_margin_z,minf(local_hip.z-front,rear-local_hip.z))
		if i==0 or i==179 or i==359 or i==719:
			k.sync_rig()
			await process_frame
			for key in ["hand_l","hand_r","boot_l","boot_r"]:
				max_rig_distance=maxf(max_rig_distance,rig_point_error(k,key,Vector3.ZERO))
			if i==0:
				print("READY local left=",joint_metrics(k,0)," right=",joint_metrics(k,1))
				for side in range(2):
					var m=joint_metrics(k,side)
					print("WORLD joints side=",side," knee=",k.to_global(m.knee)," elbow=",k.to_global(m.elbow)," shoulder=",k.to_global(m.shoulder))
				print("WORLD hips=",k.hips.global_position," hands=",k.hands[0].global_position,",",k.hands[1].global_position," feet=",k.boots[0].global_position,",",k.boots[1].global_position," rig_ik_weight=",k.rig_ik_weight," tilt_deg=",rad_to_deg(absf(k.torso.rotation.x)))
	var previous=[k.hands[0].global_position,k.hands[1].global_position]
	d.start_reaction(7)
	d.step(1.0/120.0,game.ball)
	for side in range(2):
		max_idle_reaction_step=maxf(max_idle_reaction_step,k.hands[side].global_position.distance_to(previous[side]))
	print("READY_QA flag=",d.experimental_ready_stance," foot_drift=",max_foot_drift," proxy_floor=",min_proxy_floor," boot_bounds_floor=",min_mesh_bounds_floor," glove_error=",max_glove_error," support_margin_x=",min_support_margin," knee_flex=",min_knee,"..",max_knee," elbow_flare=",max_elbow_flare," elbow_drop=",min_elbow_drop," rig_center_error=",max_rig_distance," support_margin_z=",min_support_margin_z," hand_below_chest_min=",min_hand_below_chest," hand_forward_min=",min_hand_forward," idle_reaction_hand_step=",max_idle_reaction_step)
	var passes=true
	if d.experimental_ready_stance:
		passes=max_foot_drift<0.02 and min_proxy_floor>=-0.002 and min_mesh_bounds_floor>=-0.002 and max_glove_error<0.002 and min_support_margin>0.1 and min_support_margin_z>0.03 and max_rig_distance<0.002 and min_hand_below_chest>0.15 and min_hand_forward>0.20 and max_elbow_flare<0.22 and min_elbow_drop>0.15 and max_idle_reaction_step<0.10
	print("READY_QA_PASS=",passes)
	game.sound.stop_effects()
	game.sound.ambience.stop()
	game.queue_free()
	await process_frame
	quit(0 if passes else 1)
