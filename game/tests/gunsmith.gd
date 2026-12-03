extends SceneTree
## Automated Test Suite: 5-Firearm Modular Arsenal, Save v4 Migration, 3D Gunsmith Workbench & Live Shooting Range (v0.10.0_dev4)

const WeaponCatalog = preload("res://scripts/weapon_catalog.gd")

var game
var checks := 0
var failures := 0

func _initialize():
	call_deferred("run")

func verify(ok: bool, text: String):
	checks += 1
	if not ok:
		failures += 1
	print(("PASS " if ok else "FAIL ") + text)

func run():
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await process_frame

	# 1. Verify all 5 firearms & 24 modular attachment GLBs exist on disk
	var all_weps_ok := true
	for wid in WeaponCatalog.WEAPON_ORDER:
		var mp := str(WeaponCatalog.get_weapon(wid).get("model_path", ""))
		if not ResourceLoader.exists(mp):
			all_weps_ok = false
			print("  MISSING WEAPON GLB:", mp)
	verify(all_weps_ok and WeaponCatalog.WEAPON_ORDER.size() == 5, "all 5 firearm GLB models exist and are registered")

	var att_count := 0
	var all_atts_ok := true
	for pid in WeaponCatalog.PARTS.keys():
		var mf := str(WeaponCatalog.PARTS[pid].get("mesh", ""))
		if mf != "":
			att_count += 1
			var ap := "res://assets/weapons/attachments/" + mf
			if not ResourceLoader.exists(ap):
				all_atts_ok = false
				print("  MISSING ATTACHMENT GLB:", ap)
	verify(all_atts_ok and att_count == 24, "all 24 modular attachment GLB meshes exist (%d checked)" % att_count)

	# 2. Verify real-recorded CC0 firearm SFX bank exists
	var sfx_ok := true
	for sf in [
		"shot_carbine_1.wav", "shot_smg_1.wav", "shot_dmr_1.wav", "shot_shotgun_1.wav", "shot_pistol_1.wav",
		"shot_suppressed_rifle.wav", "shot_suppressed_smg.wav", "shot_suppressed_pistol.wav",
		"reload_ar_full.wav", "reload_pistol_full.wav", "shotgun_pump.wav",
		"attach_equip.wav", "impact_metal.wav", "impact_stone.wav", "impact_water.wav",
	]:
		if not ResourceLoader.exists("res://assets/sfx/weapons/" + sf):
			sfx_ok = false
			print("  MISSING WEAPON SFX:", sf)
	verify(sfx_ok, "real-recorded CC0 firearm SFX & mechanical Foley bank complete")

	# 3. Verify real stat physics deltas across all 8 attachment slots
	var base_st := WeaponCatalog.compute_stats("ys04_carbine", WeaponCatalog.default_loadout("ys04_carbine"))
	var sup_ld := WeaponCatalog.default_loadout("ys04_carbine")
	sup_ld["muzzle"] = "muzzle_suppressor"
	var sup_st := WeaponCatalog.compute_stats("ys04_carbine", sup_ld)
	verify(sup_st["suppressed"] and sup_st["noise_radius"] < base_st["noise_radius"] * 0.40 and sup_st["scores"]["stealth"] > base_st["scores"]["stealth"] + 25, "titanium suppressor cuts noise_radius by 68% and raises stealth rating")

	var match_ld := WeaponCatalog.default_loadout("ys04_carbine")
	match_ld["barrel"] = "barrel_match"
	match_ld["optic"] = "optic_sniper_6x"
	match_ld["stock"] = "stock_precision"
	var match_st := WeaponCatalog.compute_stats("ys04_carbine", match_ld)
	verify(match_st["muzzle_velocity"] > base_st["muzzle_velocity"] * 1.25 and match_st["ads_spread_deg"] < base_st["ads_spread_deg"] * 0.35 and match_st["sway_amp"] < base_st["sway_amp"] * 0.50, "heavy match barrel + 6x optic + precision stock dramatically raise velocity & precision while cutting sway")

	var comp_ld := WeaponCatalog.default_loadout("ys04_carbine")
	comp_ld["muzzle"] = "muzzle_comp"
	comp_ld["grip"] = "grip_vertical"
	var comp_st := WeaponCatalog.compute_stats("ys04_carbine", comp_ld)
	verify(comp_st["recoil_v"] < base_st["recoil_v"] * 0.62 and comp_st["recoil_h"] < base_st["recoil_h"] * 0.68, "compensator + vertical grip drastically cut both vertical & horizontal recoil")

	var fast_ld := WeaponCatalog.default_loadout("ys04_carbine")
	fast_ld["magazine"] = "mag_fast"
	var fast_st := WeaponCatalog.compute_stats("ys04_carbine", fast_ld)
	var drum_ld := WeaponCatalog.default_loadout("ys04_carbine")
	drum_ld["magazine"] = "mag_drum"
	var drum_st := WeaponCatalog.compute_stats("ys04_carbine", drum_ld)
	verify(fast_st["reload_time"] < base_st["reload_time"] * 0.78 and drum_st["mag_size"] == 20 and base_st["mag_size"] == 10, "fast-pull mag speeds reload by 28% while drum mag doubles YS-04 capacity (10->20)")

	var sg_base := WeaponCatalog.compute_stats("th87_shotgun", WeaponCatalog.default_loadout("th87_shotgun"))
	var sg_slug_ld := WeaponCatalog.default_loadout("th87_shotgun")
	sg_slug_ld["barrel"] = "barrel_slug"
	var sg_slug := WeaponCatalog.compute_stats("th87_shotgun", sg_slug_ld)
	verify(sg_base["pellet_count"] == 8 and sg_slug["pellet_count"] == 1 and sg_slug["muzzle_velocity"] > sg_base["muzzle_velocity"] * 1.45, "shotgun defaults to 8 pellets and converts to high-velocity single slug with rifled slug barrel")

	# 4. Verify v3 -> v4 save migration & weapon/part purchase + presets
	game.rules.reset_profile_to_default()
	game.rules.profile.coins = 8000
	verify(game.rules.buy_weapon("ls12_dmr") and game.rules.is_weapon_owned("ls12_dmr") and game.rules.active_weapon_id(0) == "ls12_dmr", "buying LS-12 DMR owns and activates it as primary")
	verify(game.rules.buy_part("optic_sniper_6x") and game.rules.buy_part("muzzle_brake") and game.rules.buy_part("grip_bipod"), "purchasing modular attachments unlocks them cleanly")
	verify(game.rules.set_weapon_part("ls12_dmr", "optic", "optic_sniper_6x") and game.rules.set_weapon_part("ls12_dmr", "muzzle", "muzzle_brake") and game.rules.set_weapon_part("ls12_dmr", "grip", "grip_bipod"), "equipping attachments onto LS-12 updates weapon loadout")
	verify(game.rules.save_weapon_preset("ls12_dmr", 0, "狙龙配置"), "saving preset 1 succeeds")
	game.rules.set_weapon_part("ls12_dmr", "optic", "optic_iron")
	verify(game.rules.load_weapon_preset("ls12_dmr", 0) and game.rules.get_weapon_loadout("ls12_dmr")["optic"] == "optic_sniper_6x", "loading preset 1 restores saved modular attachments")

	# 5. Open 3D Gunsmith Workbench UI, cycle weapons & slots, launch Shooting Range, shoot steel & paper wall!
	verify(is_instance_valid(game.gunsmith_ui), "GunsmithUI initialized on main scene")
	game.gunsmith_ui.open_workbench("ls12_dmr")
	await process_frame
	verify(game.gunsmith_ui.visible and is_instance_valid(game.gunsmith_ui.stage), "3D Gunsmith Workbench opens with active 3D stage")
	game.gunsmith_ui._select_slot("optic")
	await process_frame
	game.gunsmith_ui._select_weapon("qx9_smg")
	await process_frame
	verify(game.gunsmith_ui.selected_weapon == "qx9_smg", "Gunsmith switches cleanly between weapons on 3D turntable")

	# Launch Live Shooting Range directly from Gunsmith with free-trial kitted loadout!
	var trial_ld := WeaponCatalog.default_loadout("ys04_carbine")
	trial_ld["optic"] = "optic_lpvo_4x"
	trial_ld["muzzle"] = "muzzle_comp"
	trial_ld["tactical"] = "tac_laser_green"
	game.start_shooting_range("ys04_carbine", trial_ld)
	await physics_frame
	await physics_frame
	verify(game.shooting_range.active and not game.gunsmith_ui.visible and game.rules.range_trial_mode, "1-click launch transitions smoothly from Gunsmith to live Shooting Range")

	# Aim straight at 35m zeroed steel plate (x=0, z=-35, y=121.82) & shoot!
	game.player.position = game.shooting_range.RANGE_ORIGIN + Vector3(0.0, 0.25, 0.0)
	game.player.yaw = 0.0
	game.player.pitch = 0.0
	await physics_frame
	game.player.aiming = true
	await physics_frame
	game.player.shoot()
	await physics_frame
	verify(int(game.shooting_range.steel_plates[1]["hits"]) >= 1, "shot on Shooting Range hits 35m zeroed steel plate accurately")

	# Aim at 20m left paper grouping wall (x=-4.2, y=121.8, z=-20) and fire 3 rounds!
	var to_paper: Vector3 = (game.shooting_range.RANGE_ORIGIN + game.shooting_range.paper_wall_pos) - game.player.get_eye_world_position()
	game.player.yaw = atan2(-to_paper.x, -to_paper.z)
	game.player.pitch = atan2(to_paper.y, Vector2(to_paper.x, to_paper.z).length())
	await physics_frame
	for _s in 3:
		game.player.cooldown = 0.0
		game.player.shoot()
		await physics_frame
	verify(game.shooting_range.paper_hits.size() >= 2, "20m paper grouping wall records persistent bullet holes (%d hits)" % game.shooting_range.paper_hits.size())

	# Press [F] interact to reset paper wall, then return straight to Gunsmith!
	game.interact()
	verify(game.shooting_range.paper_hits.is_empty(), "[F] resets 20m paper grouping wall cleanly")
	game.exit_shooting_range_to_gunsmith()
	await process_frame
	verify(not game.shooting_range.active and game.gunsmith_ui.visible and not game.rules.range_trial_mode, "exiting Shooting Range returns cleanly to 3D Gunsmith Workbench")

	print("SUMMARY gunsmith: %d/%d passed" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)
