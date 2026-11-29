extends SceneTree
## v0.10.0_dev1 Dual-Backend Visual Audit Capture Suite (1280x720 — Forward+ & GL Compatibility):
## Captures Multi-Ranger UI, Settings, Lore Codex 1:1 Zhuying Portrait, Qinghe & Zhuying 3P/1P rigs & [V] VFX,
## and upgraded Yanshan scenery/ecology props (wood lantern posts, mossy stone lanterns, Smithsonian orchid & camp blade).

const MainScene = preload("res://main.tscn")

func wait_frames(n: int = 8):
	for _i in n:
		await process_frame
		await physics_frame

func grab(out_dir: String, fname: String):
	await wait_frames(10)
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img != null:
		var path := out_dir.path_join(fname)
		var err := img.save_png(path)
		print("CAPTURE_V010 ", fname, " ok=", (err == OK), " size=", img.get_size())

func _aim(cam: Camera3D, from: Vector3, to: Vector3):
	cam.current = true
	cam.global_position = from
	cam.look_at(to, Vector3.UP)

func _initialize():
	call_deferred("_run")

func _run():
	var out_dir := OS.get_environment("TEMP").path_join("v010_shots")
	var tag := ""
	var uargs := OS.get_cmdline_user_args()
	for idx in uargs.size():
		if uargs[idx] == "--out-dir" and idx + 1 < uargs.size():
			out_dir = uargs[idx + 1]
		elif uargs[idx] == "--backend-tag" and idx + 1 < uargs.size():
			tag = uargs[idx + 1]
	DirAccess.make_dir_recursive_absolute(out_dir)
	var pfx := (tag + "_") if tag != "" else ""

	var game = MainScene.instantiate()
	game.qa_mode = true
	game.profile_path_override = "user://qa-v010-cap.json"
	if FileAccess.file_exists(game.profile_path_override):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(game.profile_path_override))
	root.add_child(game)
	await wait_frames(14)

	# Unlock rangers preview + 900 rep for complete UI/Codex visual inspection
	game.rules.profile["reputation"] = 900
	game.rules.set_setting("unlock_rangers_preview", true)
	game.rangers.select_ranger("qinghe", false)
	game._sync_settings_ui()
	game._refresh_menu()
	await wait_frames(8)

	# 01) Main Menu with new floating Ranger Deployment Selector Bar
	await grab(out_dir, pfx + "01_menu_ranger_bar.png")

	# 02) Settings Panel verifying new Ranger Preview Toggle + 3-Slot Save layout (zero overlap)
	game.settings_panel.show()
	game._sync_settings_ui()
	await grab(out_dir, pfx + "02_settings_rangers_toggle.png")
	game.settings_panel.hide()

	# 03) Lore Codex open on Zhuying showing 1:1 Cycles portrait & updated bio
	if is_instance_valid(game.lore_codex):
		game.lore_codex.open("zhuying")
		await wait_frames(6)
		await grab(out_dir, pfx + "03_lore_codex_zhuying.png")
		game.lore_codex.close()

	# Enter Yanshan Normal Action for 3D character & world prop shots
	game.switch_map("yanshan")
	game.start_action(true, "normal")
	await wait_frames(14)
	game.wildlife.frozen_for_capture = true
	game.paused = false

	var cam := Camera3D.new()
	cam.fov = 46.0
	cam.near = 0.08
	cam.far = 900.0
	game.add_child(cam)

	var sp := Vector3(13.8, float(game.Layout.fast_height(13.8, 24.4)), 24.4)
	var yaw_f := PI - 0.28
	var fwd := Vector3(-sin(yaw_f), 0.0, -cos(yaw_f)).normalized()
	var rgt := Vector3(fwd.z, 0.0, -fwd.x).normalized()

	# 04) Su Qinghe 3P Front-3/4 Rifle Aim + [V] Qingnang Pulse emerald aura ring!
	game.rangers.select_ranger("qinghe", false)
	game.player.global_position = sp
	game.player.yaw = yaw_f
	game.player.rotation = Vector3(0.0, yaw_f, 0.0)
	game.player.stance = 0
	game.player.set_third_person(true, true)
	game.player.select_weapon(0)
	game.player.aiming = true
	await wait_frames(12)
	game.hud.hide()
	game.use_ranger_skill()
	await wait_frames(4)
	_aim(cam, sp + fwd * 2.15 + rgt * 1.15 + Vector3(0.0, 1.24, 0.0), sp + Vector3(0.0, 0.96, 0.0))
	await grab(out_dir, pfx + "04_qinghe_3p_aim_vfx.png")
	game.player.aiming = false

	# 05) Su Qinghe 1P Pearl-White/Emerald Tactical Arms + Live HUD buff tag
	cam.current = false
	game.player.camera.current = true
	game.hud.show()
	game.player.set_third_person(false, true)
	game.player.pitch = -0.05
	await wait_frames(10)
	await grab(out_dir, pfx + "05_qinghe_1p_arms_hud.png")

	# 06) Zhuying 3P Front-3/4 Rifle Aim + [V] Bamboo Stealth jade-cyan aura (verifying charcoal undershirt & ponytail!)
	game.rangers.select_ranger("zhuying", false)
	game.player.global_position = sp
	game.player.yaw = yaw_f
	game.player.rotation = Vector3(0.0, yaw_f, 0.0)
	game.player.stance = 0
	game.player.set_third_person(true, true)
	game.player.select_weapon(0)
	game.player.aiming = true
	await wait_frames(12)
	game.hud.hide()
	game.use_ranger_skill()
	await wait_frames(4)
	_aim(cam, sp + fwd * 2.15 + rgt * 1.15 + Vector3(0.0, 1.24, 0.0), sp + Vector3(0.0, 0.96, 0.0))
	await grab(out_dir, pfx + "06_zhuying_3p_aim_vfx.png")
	game.player.aiming = false

	# 07) Zhuying 3P Kneeling Crouch Mocap
	game.player.stance = 1
	await wait_frames(16)
	_aim(cam, sp + fwd * 2.05 + rgt * 1.25 + Vector3(0.0, 0.92, 0.0), sp + Vector3(0.0, 0.56, 0.0))
	await grab(out_dir, pfx + "07_zhuying_3p_crouch.png")

	# 08) Zhuying 1P Look-Down (verifying clean obsidian tactical legs/boots, ZERO leaked upper torso!)
	game.player.stance = 0
	cam.current = false
	game.player.camera.current = true
	game.player.set_third_person(false, true)
	game.player.pitch = -1.25
	await wait_frames(12)
	await grab(out_dir, pfx + "08_zhuying_1p_lookdown.png")

	# 09) Base Camp Scenery: Wood Eaves Lantern Post + Low Garden Lantern + Workbench Field Blade
	game.hud.hide()
	var wb_p := Vector3(11.6, float(game.Layout.fast_height(11.6, 16.0)), 16.0)
	_aim(cam, Vector3(6.0, wb_p.y + 2.35, 11.4), Vector3(9.6, wb_p.y + 1.05, 15.8))
	await grab(out_dir, pfx + "09_yanshan_camp_lanterns_blade.png")

	# 10) Smithsonian CC0 Angraecum Orchid close-up (interactive flora specimen)
	var orch_pos := Vector3(14.0, float(game.Layout.fast_height(14.0, 24.0)), 24.0)
	for fl in game.wildlife.flora_nodes:
		if is_instance_valid(fl) and (fl as Node).find_child("flora_angraecum_orchid", true, false) != null:
			orch_pos = (fl as Node3D).global_position
			break
	_aim(cam, orch_pos + Vector3(-0.95, 0.72, 1.15), orch_pos + Vector3(0.0, 0.34, 0.0))
	await grab(out_dir, pfx + "10_yanshan_angraecum_orchid.png")

	# 11) Upgraded Mossy Tall Stone Lantern + Wood Post at Base Camp North Gate
	var lan_pos := Vector3(8.0, float(game.Layout.fast_height(8.0, 17.6)), 17.6)
	_aim(cam, lan_pos + Vector3(-2.6, 1.65, -2.9), lan_pos + Vector3(0.0, 0.95, 0.0))
	await grab(out_dir, pfx + "11_yanshan_stone_and_wood_lanterns.png")

	game.queue_free()
	await process_frame
	quit(0)
