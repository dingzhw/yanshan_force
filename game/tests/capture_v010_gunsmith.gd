extends SceneTree
## Hardware GPU Visual Verification Capture for v0.10.0_dev4 (Gunsmith Overhaul & Ballistics)
## Captures 8 crisp real-rendered frames: Menu entry, 3D Gunsmith (YS-04 kitted, LS-12 optic closeup,
## TH-87 shotgun), Live Shooting Range (20m bullet-hole grouping wall, 6x sniper scope overlay,
## 12G shotgun muzzle flash/tracers), and Chengzhuang 3P hero with sidearm + back-slung DMR.

const WeaponCatalog = preload("res://scripts/weapon_catalog.gd")

var game
var out_dir := ""

func _initialize():
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out_dir = args[i + 1]
	if out_dir == "":
		out_dir = ProjectSettings.globalize_path("res://../docs/media")
	DirAccess.make_dir_recursive_absolute(out_dir)
	call_deferred("run")

func _snap(fname: String, wait_frames: int = 6):
	for _i in wait_frames:
		await process_frame
	var img := root.get_texture().get_image()
	var p := out_dir.path_join(fname)
	img.save_png(p)
	print("CAPTURED:", p, " FPS=", Engine.get_frames_per_second())

func run():
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	for _i in 20:
		await process_frame

	# Give test profile coins so all weapons & parts can be cleanly showcased
	game.rules.profile.coins = 12000
	for wid in WeaponCatalog.WEAPON_ORDER:
		game.rules.unlock_weapon_free(wid)
	for pid in WeaponCatalog.PARTS.keys():
		game.rules.unlock_part_free(str(pid))

	# 1. Main Menu showing 3D Gunsmith entry button
	await _snap("v010_dev4_01_menu_gunsmith_entry.png")

	# 2. Full-screen 3D Gunsmith — YS-04 fully kitted + hover delta preview!
	game.rules.set_weapon_part("ys04_carbine", "optic", "optic_holo")
	game.rules.set_weapon_part("ys04_carbine", "muzzle", "muzzle_suppressor")
	game.rules.set_weapon_part("ys04_carbine", "barrel", "barrel_match")
	game.rules.set_weapon_part("ys04_carbine", "grip", "grip_angled")
	game.rules.set_weapon_part("ys04_carbine", "magazine", "mag_drum")
	game.rules.set_weapon_part("ys04_carbine", "stock", "stock_ergo")
	game.rules.set_weapon_part("ys04_carbine", "tactical", "tac_laser_green")
	game.rules.set_weapon_part("ys04_carbine", "finish", "finish_porcelain")
	game.gunsmith_ui.open_workbench("ys04_carbine")
	game.gunsmith_ui._select_slot("overview")
	for _i in 18:
		await process_frame
	game.gunsmith_ui._on_part_hover("optic_sniper_6x")
	for _i in 10:
		await process_frame
	await _snap("v010_dev4_02_gunsmith_ys04_kitted.png")

	# 3. 3D Gunsmith — LS-12 Walnut Marksman DMR zoomed onto 6x Sniper Optic!
	game.rules.set_weapon_part("ls12_dmr", "optic", "optic_sniper_6x")
	game.rules.set_weapon_part("ls12_dmr", "muzzle", "muzzle_brake")
	game.rules.set_weapon_part("ls12_dmr", "grip", "grip_bipod")
	game.rules.set_weapon_part("ls12_dmr", "stock", "stock_precision")
	game.rules.set_weapon_part("ls12_dmr", "finish", "finish_gunmetal")
	game.gunsmith_ui._select_weapon("ls12_dmr")
	game.gunsmith_ui._select_slot("optic")
	for _i in 24:
		await process_frame
	await _snap("v010_dev4_03_gunsmith_ls12_optic_zoom.png")

	# 4. 3D Gunsmith — TH-87 Walnut Pump Shotgun full overview
	game.rules.set_weapon_part("th87_shotgun", "optic", "optic_prism_2x")
	game.rules.set_weapon_part("th87_shotgun", "muzzle", "muzzle_choke")
	game.rules.set_weapon_part("th87_shotgun", "tactical", "tac_flashlight")
	game.gunsmith_ui._select_weapon("th87_shotgun")
	game.gunsmith_ui._select_slot("overview")
	for _i in 24:
		await process_frame
	await _snap("v010_dev4_04_gunsmith_th87_shotgun.png")

	# 5. Live Shooting Range — 1P firing YS-04 kitted burst into 20m Paper Grouping Wall!
	var ys_ld: Dictionary = game.rules.get_weapon_loadout("ys04_carbine")
	game.start_shooting_range("ys04_carbine", ys_ld)
	for _i in 10:
		await physics_frame
	var to_paper: Vector3 = (game.shooting_range.RANGE_ORIGIN + game.shooting_range.paper_wall_pos) - game.player.get_eye_world_position()
	game.player.yaw = atan2(-to_paper.x, -to_paper.z)
	game.player.pitch = atan2(to_paper.y, Vector2(to_paper.x, to_paper.z).length())
	game.player.aiming = false
	for _s in 6:
		game.player.cooldown = 0.0
		game.player.shoot()
		for _f in 4:
			await physics_frame
	await _snap("v010_dev4_05_range_ballistic_paper.png")

	# 6. Live Shooting Range — LS-12 6.0x Optical Sniper Scope ADS aimed at unobstructed 100m steel sniper target!
	game.start_shooting_range("ls12_dmr", game.rules.get_weapon_loadout("ls12_dmr"))
	for _i in 8:
		await physics_frame
	var t100: Vector3 = game.shooting_range.RANGE_ORIGIN + Vector3(-4.2, 2.05, -100.0)
	var to_100: Vector3 = t100 - game.player.get_eye_world_position()
	game.player.yaw = atan2(-to_100.x, -to_100.z)
	game.player.pitch = atan2(to_100.y, Vector2(to_100.x, to_100.z).length())
	game.player.aiming = true
	game.player._cycle_optic_zoom(1)  # Switch 3.0x -> 6.0x!
	game.player.holding_breath = true
	for _i in 22:
		await physics_frame
	await _snap("v010_dev4_06_range_scope_6x_ads.png")

	# 7. Live Shooting Range — TH-87 12G Shotgun blast mid-muzzle-flash + glowing multi-pellet tracers!
	game.player.aiming = false
	game.start_shooting_range("th87_shotgun", game.rules.get_weapon_loadout("th87_shotgun"))
	for _i in 8:
		await physics_frame
	var t15: Vector3 = game.shooting_range.RANGE_ORIGIN + Vector3(3.6, 1.72, -15.0)
	var to_15: Vector3 = t15 - game.player.get_eye_world_position()
	game.player.yaw = atan2(-to_15.x, -to_15.z)
	game.player.pitch = atan2(to_15.y, Vector2(to_15.x, to_15.z).length())
	await physics_frame
	game.player.shoot()
	await _snap("v010_dev4_07_range_shotgun_tracer.png", 2)

	# 8. Chengzhuang River Port Live 3P — Hero holding Suppressed QSZ-92 Pistol with LS-12 slung on back!
	game.exit_shooting_range_to_gunsmith()
	game.gunsmith_ui.close()
	game.rules.set_active_primary("ls12_dmr")
	game.rules.set_weapon_part("qsz92_pistol", "optic", "optic_red_dot")
	game.rules.set_weapon_part("qsz92_pistol", "muzzle", "muzzle_suppressor")
	game.rules.set_weapon_part("qsz92_pistol", "tactical", "tac_laser_red")
	game.switch_map("chengzhuang")
	game.start_action(true, "normal")
	for _i in 12:
		await physics_frame
	game.player.set_third_person(true, true)
	game.player.select_weapon(2)  # Equip QSZ-92 Sidearm -> LS-12 slings onto Weapon_Back!
	for _i in 15:
		await physics_frame
	await _snap("v010_dev4_08_chengzhuang_3p_sidearm.png")

	print("ALL 8 GUNSMITH VISUAL AUDIT CAPTURES COMPLETE")
	quit(0)
