extends SceneTree
## Dual-Backend Visual Audit Capture Harness for v0.10.0_dev3 '诚庄村河港' (Chengzhuang Village River Port)
## Captures 12 clean first-person & hero diorama shots covering:
##   01_menu_sec01c_3tier.png      - 3D War Map with SEC-01C selected & 3-Tier Deploy Drawer (20m/30m/45m Extreme!)
##   02_south_ferry_zhou.png       - South Old Water-Town Street, moored black-awning sampan & grounded Boatman Zhou
##   03_south_bridge_canal.png     - Central Stone Arch Bridge crossing reflective emerald South Canal toward Granary
##   04_central_granary.png        - Iconic Walkable 诚庄大粮仓 courtyard & Poly Haven dockyard cranes/barges
##   05_granary_interior.png       - Inside Walkable Granary looking through open archway & grain sacks
##   06_west_waterwheel_paddy.png  - West Mirror-Water Rice Paddies, Lotus Pond & Spinning Wooden Waterwheel Mill
##   07_east_boatyard_lock.png     - East Boatyard, Teahouse & Ancient Timber Canal Lock-Gate
##   08_north_bridge_dragon.png    - Looking north across 盘龙九曲古桥 toward North Dragon Harbor & lurking ripples
##   09_dragon_emergence.png       - 3.2s Water-Eruption Emergence Cutscene (14m waterspout + rising 26m Dragon + 1:1 portrait!)
##   10_dragon_orbit_words.png     - Live Dragon Boss Combat with Orbiting Jade-Gold English Word Orbs around its coils!
##   11_dragon_lantern_shelter.png - Phase 3 Octagonal Dragon Lantern Pavilions lit with protective domes & English words
##   12_dragon_extreme_p5.png      - Extreme Mode Exclusive Phase 5 '沧澜天劫' (Golden Storm Sky + 6 Orbiting Word Orbs!)

var out_dir := ""


func _init():
	call_deferred("_run")


func _frames(n: int = 4):
	for _i in n:
		await process_frame


func _snap(fname: String):
	await _frames(4)
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	if img != null:
		var p := out_dir.path_join(fname)
		img.save_png(p)
		print("CAPTURED ", p)


func _look_from(game, pos: Vector3, target: Vector3):
	var ground_y := float(game.active_layout.height_at(pos.x, pos.z))
	var safe_pos := Vector3(pos.x, maxf(pos.y, ground_y + 0.08), pos.z)
	game.player.position = safe_pos
	game.player.velocity = Vector3.ZERO
	var d := target - (safe_pos + Vector3(0.0, 1.58, 0.0))
	game.player.yaw = atan2(-d.x, -d.z)
	game.player.pitch = clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.1, 1.1)
	game.player.rotation.y = game.player.yaw
	if is_instance_valid(game.player.camera):
		game.player.camera.rotation.x = game.player.pitch


func _run():
	out_dir = OS.get_environment("DRZ_SCREENSHOT_DIR")
	if out_dir == "":
		out_dir = ProjectSettings.globalize_path("user://screenshots")
	DirAccess.make_dir_recursive_absolute(out_dir)

	var game = load("res://main.tscn").instantiate()
	game.profile_path_override = "user://qa-capture-cz.json"
	root.add_child(game)
	await _frames(8)

	# 01: 3D Strategic War Map with SEC-01C selected & 3-Tier Extreme Deploy Drawer!
	game._select_nav_theater("yanshan")
	await _frames(3)
	game.war_map.select_landmark("chengzhuang_port")
	await _frames(8)
	await _snap("01_menu_sec01c_3tier.png")

	# Launch Chengzhuang Normal Action for scenic daytime water-town walkthrough!
	game.start_action(true, "normal")
	await _frames(6)
	if is_instance_valid(game.wildlife):
		game.wildlife.frozen_for_capture = true
	if is_instance_valid(game.combat):
		game.combat.set_event_isolation(true)

	# 02: South Ferry Spawn looking at grounded Boatman Zhou, whitewashed shops & moored sampan!
	_look_from(game, Vector3(0.0, 1.10, 62.5), Vector3(5.6, 2.2, 54.5))
	await _snap("02_south_ferry_zhou.png")

	# 03: Central Stone Bridge looking across South Canal toward moored sampans & Central Granary!
	_look_from(game, Vector3(-6.0, 1.10, 41.0), Vector3(0.0, 3.0, 14.0))
	await _snap("03_south_bridge_canal.png")

	# 04: Central Port Courtyard framing iconic walkable 诚庄大粮仓 & dockyard props!
	_look_from(game, Vector3(-8.5, 1.10, 4.5), Vector3(0.0, 4.2, -14.0))
	await _snap("04_central_granary.png")

	# 05: Inside Walkable Granary looking through open doorway & stacked grain sacks!
	_look_from(game, Vector3(-3.5, 1.38, -10.5), Vector3(1.5, 2.6, -18.0))
	await _snap("05_granary_interior.png")

	# 06: West Mirror-Water Rice Paddies, Blooming Lotus Pond & Spinning Wooden Waterwheel Mill!
	_look_from(game, Vector3(-56.0, 1.10, -28.0), Vector3(-71.0, 3.6, -16.0))
	await _snap("06_west_waterwheel_paddy.png")

	# 07: East Boatyard, Teahouse & Ancient Timber Canal Lock-Gate!
	_look_from(game, Vector3(58.0, 1.10, -52.0), Vector3(68.0, 4.5, -72.0))
	await _snap("07_east_boatyard_lock.png")

	# 08: Looking North across 盘龙九曲古桥 toward North Dragon Harbor & Dragon Lantern Pavilions!
	_look_from(game, Vector3(0.0, 2.15, -96.0), Vector3(0.0, 4.5, -142.0))
	await _snap("08_north_bridge_dragon.png")

	# 09: 3.2s Full-Screen Water-Eruption Emergence Cutscene (mid-explosion at t = 1.6s)!
	game.combat.set_event_isolation(false)
	game.player.position = game.active_layout.BOSS_PLAYER_ENTRY
	game.dragon_boss.start_dragon_encounter(false)
	game.dragon_boss.cine_elapsed = 1.65
	game.dragon_boss._update_cinematic(0.016)
	await _snap("09_dragon_emergence.png")

	# 10: Live Boss Fight — 26m Jade-Gold Eastern River Dragon + 4 Orbiting Jade-Gold English Word Orbs!
	game.dragon_boss.finish_cinematic_for_test()
	_look_from(game, Vector3(0.0, 1.15, -118.5), Vector3(0.0, 7.2, -142.0))
	await _snap("10_dragon_orbit_words.png")

	# 11: Phase 3 Octagonal Dragon Lantern Pavilions with Glowing Shelter Domes & English Words!
	game.dragon_boss._start_shelter_event(false)
	_look_from(game, Vector3(0.0, 1.15, -116.5), Vector3(-16.0, 4.2, -132.0))
	await _snap("11_dragon_lantern_shelter.png")

	# 12: Extreme Mode Exclusive Phase 5 '沧澜天劫' (Golden Storm Sky + 6 Orbiting English Word Orbs!)
	game._end_run(false, "切换极限拍摄")
	await _frames(4)
	game.start_action(true, "extreme")
	await _frames(5)
	game.player.position = Vector3(0.0, 1.15, -118.5)
	game.dragon_boss.trigger_emergence_for_test(true)
	game.dragon_boss.phase = 5
	game.dragon_boss.hp = 2200
	game.chengzhuang_world.set_dragon_storm_active(true, true)
	game.dragon_boss._spawn_word_orb_round()
	_look_from(game, Vector3(-11.0, 1.15, -120.0), Vector3(0.0, 7.2, -142.0))
	await _snap("12_dragon_extreme_p5.png")

	print("CAPTURE_V010_CHENGZHUANG_DONE")
	quit(0)
