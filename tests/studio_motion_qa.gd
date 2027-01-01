extends SceneTree
const Game = preload("res://game.gd")
const D = preload("res://defenders.gd")
func _initialize():
	call_deferred("run")
func run():
	Engine.time_scale = 4
	Engine.physics_ticks_per_second = 480
	Engine.max_physics_steps_per_frame = 64
	var game = Game.new()
	root.add_child(game)
	await process_frame
	game.defenders.experimental_hand_continuity = OS.get_environment("FK_EXPERIMENT_MOTION") == "1"
	game.defenders.experimental_ready_stance = OS.get_environment("FK_EXPERIMENT_READY") == "1"
	game.experimental_shooter_motion = OS.get_environment("FK_EXPERIMENT_SHOOTER") == "1"
	game.hud.difficulty_select.select(1)
	for target in [Vector3(-3.1,0.4,0),Vector3(3.1,1.9,0),Vector3(0,2.1,0)]:
		game.new_position_pending=false
		game.reset_attempt()
		for actor in game.defenders.wall:
			var body = actor.get_child(actor.get_child_count()-1)
			body.collision_layer=0
			body.collision_mask=0
		game.target=target
		game.hud.picker.point=Vector2.ZERO
		game.power=0.65
		game.start_kick()
		var p=game.player
		var d=game.defenders
		var k=d.keeper
		var t0=game.runup_seconds+game.backswing_seconds+game.swing_duration
		var last_p=p.boots[1].global_position
		var last_torso=p.torso.global_position
		var last_k=k.hips.global_position
		var last_h=k.hands[0].global_position
		var last_phase=-1
		var last_p_phase=-1
		var support_error=0.0
		var glove_error=0.0
		var max_torso_step=0.0
		var max_foot_step=0.0
		var max_recovery_step=0.0
		var max_keeper_hand_step=0.0
		var max_right_hand_step=0.0
		var last_right=k.hands[1].global_position
		var reading_slide=0.0
		var previous_boots=[k.boots[0].global_position,k.boots[1].global_position]
		var strike_reported=false
		var closest_contact=INF
		var step_count=0
		for i in range(600):
			await physics_frame
			var elapsed=game.kick_elapsed
			var toe=p.boots[1].to_global(Vector3(0,-0.05,-0.12))
			if absf(elapsed-t0)<0.025:
				closest_contact=minf(closest_contact,toe.distance_to(game.origin+game.contact))
			if elapsed>=game.runup_seconds and game.phase==game.Phase.KICK:
				var ankle=p.boots[0].to_global(Vector3(0,0.015,0.025))
				support_error=maxf(support_error,ankle.distance_to(game.support_world))
			if game.phase!=last_p_phase:
				if last_p_phase>=0:
					print("striker boundary ",last_p_phase,"->",game.phase," elapsed=",elapsed," boot step=",p.boots[1].global_position.distance_to(last_p))
				last_p_phase=game.phase
			if game.phase==game.Phase.KICK:
				if p.torso.global_position.distance_to(last_torso)>0.04: print("torso spike elapsed=",elapsed," step=",p.torso.global_position.distance_to(last_torso))
				max_foot_step=maxf(max_foot_step,p.boots[1].global_position.distance_to(last_p))
				max_torso_step=maxf(max_torso_step,p.torso.global_position.distance_to(last_torso))
			if game.ball.is_shot_taken and not strike_reported:
				strike_reported=true
				print("strike t=",elapsed," intended=",t0," sampled toe error=",toe.distance_to(game.origin+game.contact)," raw foot vel=",game.foot_velocity.length())
			if d.keeper_phase!=last_phase:
				print("keeper boundary ",last_phase,"->",d.keeper_phase," time=",d.elapsed," hip_step=",k.hips.global_position.distance_to(last_k)," hand_step=",k.hands[0].global_position.distance_to(last_h))
				last_phase=d.keeper_phase
			for side in range(2):
				glove_error=maxf(glove_error,d.glove_shapes[side].global_position.distance_to(k.hands[side].global_position))
				var boot=k.boots[side].global_position
				if d.keeper_phase==d.KeeperPhase.READING and boot.y<0.075 and previous_boots[side].y<0.075:
					var delta=boot-previous_boots[side]
					reading_slide+=Vector2(delta.x,delta.z).length()
				previous_boots[side]=boot
			if d.keeper_phase==d.KeeperPhase.RECOVER:
				max_recovery_step=maxf(max_recovery_step,k.hips.global_position.distance_to(last_k))
			if d.elapsed>=0:
				if k.hands[0].global_position.distance_to(last_h)>0.15: print("hand spike phase=",d.keeper_phase," time=",d.elapsed," step=",k.hands[0].global_position.distance_to(last_h))
				max_keeper_hand_step=maxf(max_keeper_hand_step,k.hands[0].global_position.distance_to(last_h))
			last_p=p.boots[1].global_position
			last_torso=p.torso.global_position
			last_k=k.hips.global_position
			max_right_hand_step=maxf(max_right_hand_step,k.hands[1].global_position.distance_to(last_right))
			last_right=k.hands[1].global_position
			last_h=k.hands[0].global_position
			step_count+=1
		print("CASE target=",target," support_error_m=",support_error," closest_sampled_contact_m=",closest_contact," max_torso_step_m=",max_torso_step," max_boot_step_m=",max_foot_step," glove_world_error_m=",glove_error," reading_ground_slide_m=",reading_slide," max_recovery_hip_step_m=",max_recovery_step," max_keeper_hand_step_m=",max_keeper_hand_step," max_right_hand_step_m=",max_right_hand_step," goal=",game.goal_scored," save=",d.save_kind," hit=",game.ball.hit_kinds," samples=",step_count)
	# Evaluate exact analytic endpoint through production animator (no frame overshoot).
	game.set_physics_process(false)
	for point in [Vector2.ZERO, Vector2(0.6,0), Vector2(0,-0.6), Vector2(0,0.6)]:
		game.new_position_pending=false
		game.reset_attempt()
		game.target=Vector3(2.0,1.0,0)
		game.hud.picker.point=point
		game.power=0.65
		game.start_kick()
		var exact_t=game.runup_seconds+game.backswing_seconds+game.swing_duration
		game.kick_elapsed=0.0
		game.animate_kick(exact_t)
		var exact_toe=game.player.boots[1].to_global(Vector3(0,-0.05,-0.12))
		print("EXACT_CONTACT point=",point," error_m=",exact_toe.distance_to(game.origin+game.contact)," launched=",game.ball.is_shot_taken)
	game.sound.stop_effects()
	game.sound.ambience.stop()
	game.queue_free()
	await process_frame
	quit()
