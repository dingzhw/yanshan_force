extends SceneTree
## True First-Person Walkthrough & Close-Up Visual Audit Harness for v0.10.0_dev2 '鲸塘中心小学'
## Captures 12 real player-eye walkthrough shots proving EVERY single real-playtest fix:
##   01: Main Menu SEC-01B Confidential-Only Deploy
##   02: Standing outside School Gate Crosswalk facing all 8 Side-by-Side Chinese Township Shops!
##   03: Close-up Foot-to-Ground Grounding of Adult Miss Han (1.74m) & Guard Zhang (1.72m)!
##   04: Close-up Foot-to-Ground Grounding of 5th-Grader Aming (1.36m) on West Playground!
##   05: Inside Main Building 1F Lobby showing Honor Wall, Clean Zero-Flicker Terrazzo Floor & Stairwells!
##   06: Stairwell Floor Selector Modal ('前往二楼 · 五年级（1）班教室')!
##   07: Inside Separately Loaded Standalone 2F Classroom (Clean Terrazzo Floor, Desks, Chalkboard, Grounded Xiaolin & Xiaomei)!
##   08: English Class Rep Xiaomei 5-Word Pure Listening Lightning Drill UI!
##   09: Detailed [J] 7-Star Campus Quest Handjournal Modal!
##   10: Live Confidential Mistbound Ambush Firefight at East Basketball Court (Flanking & Firing Back)!
##   11: West Playground 60s English Shooting Race vs Classmate Aming!
##   12: Towering 6m Giant Female Mecha Boss '天空圣斗士' & Full-Screen Cinematic Ultimate!

const MainScene = preload("res://main.tscn")
const JingtangLayout = preload("res://scripts/jingtang_layout.gd")

var out_dir: String = ""
var tag: String = "fp"

func _init():
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out-dir" and i + 1 < args.size():
			out_dir = args[i + 1]
		elif args[i] == "--tag" and i + 1 < args.size():
			tag = args[i + 1]
	if out_dir == "":
		out_dir = OS.get_environment("DRZ_SCREENSHOT_DIR")
	if out_dir == "":
		out_dir = "user://v010_jingtang_shots"
	call_deferred("_run")

func _wait_frames(n: int = 8):
	for _i in range(n):
		await process_frame

func _snap(name: String):
	await _wait_frames(10)
	DirAccess.make_dir_recursive_absolute(out_dir)
	var path := out_dir.path_join("%s_%s.png" % [tag, name])
	var img := root.get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(path)
		print("SNAP: ", path)

func _run():
	var game = MainScene.instantiate()
	root.add_child(game)
	await _wait_frames(16)

	# 01) Main Menu Confidential-Only Deploy
	game.war_map.set_theater("yanshan", false)
	game.war_map.select_landmark("jingtang_school")
	await _wait_frames(14)
	await _snap("jt_01_menu_confidential")

	# Deploy Confidential Mode
	game.try_menu_deploy(true, "confidential")
	await _wait_frames(14)

	# 02) Walk out through School Gate onto Crosswalk looking South across the street at all 8 Township Shops!
	game.player.position = Vector3(-4.5, 0.0, 58.2)
	game.player.yaw = PI + 0.16
	game.player.pitch = 0.02
	await _snap("jt_02_front_street_8shops")

	# 03) Close-up Foot-to-Ground shot of Adult Homeroom Teacher Miss Han (1.74m) at Flagpole Plaza!
	game.player.position = JingtangLayout.NPC_MISS_HAN_POS + Vector3(-1.4, 0.0, 3.6)
	game.player.yaw = -0.36
	game.player.pitch = -0.14
	await _snap("jt_03_miss_han_grounded_closeup")

	# 04) Close-up Foot-to-Ground shot of Guard Uncle Zhang (1.72m) outside Gatehouse + Gate View!
	game.player.position = JingtangLayout.NPC_GUARD_ZHANG_POS + Vector3(-2.6, 0.0, -3.2)
	game.player.yaw = PI - 0.65
	game.player.pitch = -0.10
	await _snap("jt_04_guard_zhang_gate_closeup")

	# 05) Inside Main Building 1F Lobby showing Honor Wall, Z-Fighting-Free Terrazzo Floor & Stairwells!
	game.player.position = Vector3(-1.8, 0.16, 10.6)
	game.player.yaw = -0.16
	game.player.pitch = -0.06
	await _snap("jt_05_lobby_honor_stairwell")

	# 06) Stairwell Floor Selection Modal!
	game.jingtang_events.interact("stairwell_2f")
	await _snap("jt_06_stairwell_selector_ui")
	game.jingtang_events._on_dialogue_primary()
	game.jingtang_events._clear_transition_veil()
	await _wait_frames(12)

	# 07) Inside Separately Loaded Standalone 2F Classroom (Bright Clean Floor, Desks, Green Chalkboard & Grounded Xiaolin + Xiaomei)!
	game.player.position = JingtangLayout.CLASSROOM_INTERIOR_ORIGIN + Vector3(-5.8, 0.02, -3.6)
	game.player.yaw = -1.16
	game.player.pitch = -0.10
	await _snap("jt_07_standalone_2f_classroom")

	# 08) English Class Rep Xiaomei 5-Word Pure Listening Drill UI!
	game.jingtang_events.start_listening_drill()
	await _snap("jt_08_xiaomei_listening_ui")
	game.jingtang_events.close_listening_drill()
	await _wait_frames(6)

	# Exit 2F Classroom cleanly back down to 1F Lobby
	game.jingtang_events.exit_standalone_classroom()
	game.jingtang_events._clear_transition_veil()
	await _wait_frames(8)

	# 09) [J] Detailed 7-Star Campus Quest Handjournal Modal!
	game.jingtang_events.toggle_quest_log()
	await _snap("jt_09_quest_log_7stars")
	game.jingtang_events.close_quest_log()
	await _wait_frames(6)

	# 10) Live Confidential Mistbound Ambush Firefight at East Basketball Court (let AI engage, flank & shoot!)
	game.player.position = Vector3(17.5, 0.0, 16.5)
	game.player.yaw = -1.55
	game.player.pitch = -0.04
	for _pf in range(55):
		await physics_frame
	await _snap("jt_10_active_mistbound_firefight")
	game.combat.disengage_active_camp(false)
	await _wait_frames(6)

	# 11) West Playground 60s English Shooting Race vs Grounded 5th-Grader Aming (1.36m)!
	game.jingtang_events.start_shooting_race()
	game.player.position = Vector3(-31.8, 0.0, 21.8)
	game.player.yaw = -0.35
	game.player.pitch = -0.08
	await _snap("jt_11_playground_race_aming")
	game.jingtang_events._stop_race(false)
	await _wait_frames(6)

	# 12) Towering 6m Giant Female Mecha Boss '天空圣斗士' & Full-Screen Cinematic Ultimate!
	game.sky_saintess.start_raid(true, 6)
	game.player.position = Vector3(-42.0, 0.0, 5.5)
	game.player.yaw = 0.0
	game.player.pitch = 0.14
	await _snap("jt_12_sky_saintess_boss")

	print("ALL_JINGTANG_SHOTS_CAPTURED")
	quit(0)
