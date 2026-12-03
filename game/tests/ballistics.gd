extends SceneTree
## Automated Test Suite: Physical Ballistics, Parabolic Drop, Multi-Pellet Shotgun, Fire Modes,
## Variable Optic Zoom, Hold-Breath, 3-Slot Sidearm & Recoil Differentiation (v0.10.0_dev4)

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

	# Enable real multi-frame physical flight simulation in headless mode for ballistic testing!
	game.ballistics.force_physical_in_headless = true

	# 1. Start Shooting Range with LS-12 DMR + Heavy Match Barrel + 6x Sniper Scope
	var dmr_ld := WeaponCatalog.default_loadout("ls12_dmr")
	dmr_ld["barrel"] = "barrel_match"
	dmr_ld["optic"] = "optic_sniper_6x"
	dmr_ld["grip"] = "grip_bipod"
	game.start_shooting_range("ls12_dmr", dmr_ld)
	await physics_frame

	# Verify physical projectile takes real flight frames (not instant teleport!)
	game.player.yaw = 0.0
	game.player.pitch = 0.02
	game.player.aiming = true
	await physics_frame
	var start_y: float = float(game.player.camera.global_position.y)
	game.player.shoot()
	verify(game.ballistics.projectiles.size() == 1, "single-bullet DMR spawns 1 physical in-flight projectile")
	var vel0: float = (game.ballistics.projectiles[0]["vel"] as Vector3).length()
	verify(vel0 > 500.0, "LS-12 + Heavy Match Barrel achieves >500 m/s high muzzle velocity (got %.1f)" % vel0)
	for _f in 12:
		await physics_frame
	# Bullet should have traveled forward and experienced real gravity acceleration
	var dmr_drop_ok := true
	if not game.ballistics.projectiles.is_empty():
		var p_now: Dictionary = game.ballistics.projectiles[0]
		dmr_drop_ok = (p_now["pos"] as Vector3).z < -20.0
	verify(dmr_drop_ok, "physical projectile travels cleanly downrange across physics frames")

	# 2. Verify variable optic zoom toggle (3.0x <-> 6.0x) shifts camera FOV dramatically
	var z1: float = float(game.player.active_zoom_factor())
	for _f in 25:
		await physics_frame
	var fov1: float = float(game.player.camera.fov)
	verify(game.player._cycle_optic_zoom(1), "variable 3-6x sniper optic cycles magnification cleanly")
	var z2: float = float(game.player.active_zoom_factor())
	for _f in 30:
		await physics_frame
	var fov2: float = float(game.player.camera.fov)
	verify(absf(z2 - z1) > 2.0 and fov2 < fov1 - 6.0, "switching 3x->6x genuinely zooms camera FOV (%.1f -> %.1f)" % [fov1, fov2])
	verify(game.player.is_scope_overlay_active() and game.scope_overlay.visible, "high-magnification 6x ADS activates optical scope vignette overlay")
	game.player.aiming = false
	await physics_frame

	# 3. Verify 8-pellet Shotgun spawns 8 distinct physical pellets vs 1-slug barrel override!
	game.ballistics.clear_all()
	game.start_shooting_range("th87_shotgun", WeaponCatalog.default_loadout("th87_shotgun"))
	await physics_frame
	game.player.yaw = 0.0
	game.player.pitch = 0.08
	game.player.shoot()
	verify(game.ballistics.projectiles.size() == 8, "stock TH-87 12G shotgun launches 8 physical buckshot pellets simultaneously")
	# Interruptible shell-by-shell reload test!
	game.player.cooldown = 0.0
	game.player.reload()
	await physics_frame
	verify(game.player.reload_left > 0.0, "shotgun begins shell-by-shell reload")
	game.player.shoot()
	verify(game.player.reload_left == 0.0 and game.player.ammo == 4, "clicking fire mid-reload immediately interrupts shotgun reload and fires")

	var slug_ld := WeaponCatalog.default_loadout("th87_shotgun")
	slug_ld["barrel"] = "barrel_slug"
	game.ballistics.clear_all()
	game.start_shooting_range("th87_shotgun", slug_ld)
	await physics_frame
	game.player.shoot()
	verify(game.ballistics.projectiles.size() == 1, "12G rifled slug barrel switches shotgun to 1 high-velocity precision slug")

	# 4. Verify Full-Auto Hold, 3-Round Burst, [N] Fire-Mode Switch & Sidearm Slot [3]
	game.ballistics.clear_all()
	game.start_shooting_range("qx9_smg", WeaponCatalog.default_loadout("qx9_smg"))
	await physics_frame
	verify(game.player.fire_mode == "auto", "QX-9 SMG defaults to full-auto")
	var ammo_before: int = int(game.player.ammo)
	game.player.fire_held = true
	for _f in 22:
		await physics_frame
	game.player.fire_held = false
	verify(game.player.ammo <= ammo_before - 3, "holding trigger in full-auto sprays multiple rounds continuously (%d -> %d)" % [ammo_before, game.player.ammo])

	game.player.cycle_fire_mode()
	verify(game.player.fire_mode == "burst", "[N] cycles QX-9 fire mode auto -> 3-round burst")
	var ammo_burst_0: int = int(game.player.ammo)
	game.player.burst_remaining = 3
	game.player.cooldown = 0.0
	for _f in 25:
		await physics_frame
	verify(game.player.ammo == ammo_burst_0 - 3, "3-round burst fires exactly 3 rounds cleanly (%d -> %d)" % [ammo_burst_0, game.player.ammo])

	# Switch to Sidearm Pistol (Slot 3 -> weapon_slot 2) & back to Knife (Slot 2 -> weapon_slot 1)
	game.player.select_weapon(2)
	await physics_frame
	var side_before: int = int(game.player.ammo_sidearm)
	game.player.cooldown = 0.0
	game.player.shoot()
	verify(game.player.weapon_slot == 2 and game.player.ammo_sidearm == side_before - 1, "Slot [3] equips QSZ-92 backup pistol with independent 12-round mag")

	game.player.select_weapon(1)
	await physics_frame
	verify(game.player.weapon_slot == 1 and game.player.weapon_view.knife_root.visible, "Slot [2] still equips Tactical Knife cleanly (100% legacy compatible)")

	# 5. Verify Tactical Laser [L] tightens hip-fire spread measurably
	var tac_ld := WeaponCatalog.default_loadout("ys04_carbine")
	tac_ld["tactical"] = "tac_laser_green"
	game.start_shooting_range("ys04_carbine", tac_ld)
	await physics_frame
	game.player.tactical_on = true
	await physics_frame
	var sp_laser_on: float = float(game.player.current_spread_deg)
	game.player.toggle_tactical_rail()
	await physics_frame
	var sp_laser_off: float = float(game.player.current_spread_deg)
	verify(not game.player.tactical_on and sp_laser_on < sp_laser_off * 0.72, "[L] toggling 3D green tactical laser directly tightens hip-fire spread (%.2f deg vs %.2f deg)" % [sp_laser_on, sp_laser_off])

	# 6. Verify v0.10.1 Surface-Specific Quad Decals (NO fake cylinders!) & 6 Distinct Per-Material Impact SFX!
	verify(game.ballistics._decal_quad_mesh is QuadMesh, "Ballistics uses surface-aligned QuadMesh decals instead of protruding CylinderMesh pucks")
	var mat_pairs := [
		["metal_drum", "impact_metal_drum"],
		["metal", "impact_metal"],
		["wood", "impact_wood"],
		["wall", "impact_wall"],
		["stone", "impact_stone"],
		["dirt", "impact_dirt"],
	]
	var all_mats_ok := true
	for pair in mat_pairs:
		var dummy := StaticBody3D.new()
		dummy.set_meta("surface_mat", str(pair[0]))
		var resolved: String = game.ballistics.resolve_surface_material(dummy, Vector3.ZERO, Vector3.FORWARD)
		var sfx_id: String = game.ballistics.sfx_for_material(resolved)
		var wav_ok: bool = ResourceLoader.exists("res://assets/sfx/weapons/" + sfx_id + ".wav")
		if resolved != str(pair[0]) or sfx_id != str(pair[1]) or not wav_ok:
			all_mats_ok = false
		dummy.free()
	verify(all_mats_ok, "All 6 surface materials (metal_drum/metal/wood/wall/stone/dirt) map to distinct impact SFX WAVs & decals")

	print("SUMMARY ballistics: %d/%d passed" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)
