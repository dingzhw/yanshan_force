extends SceneTree
## Automated QA Walkthrough Regression Suite for v0.10.0_dev2 '鲸塘中心小学' (Jingtang Primary School)
## Verifies ALL 7 real-playtest overhaul requirements with strict runtime invariants:
##   1) SEC-01B War Map entry & strict Confidential-Only gating (NO Normal Mode / NO Practice Mode)
##   2) REAL Godot Runtime Foot Grounding (ZERO floating NPCs!) & >=0.30m Adult-vs-5th-Grader Height Contrast!
##   3) Authentic Front Township Street + 8 Side-by-Side Shops walkable right outside the School Gate!
##   4) Main Building 1F Lobby -> Stairwell Floor Selector -> Separately Loaded Standalone 2F Classroom -> Clean Unload!
##   5) Full 7-Star Campus Quest Chain (Q1 Uncle Zhang Lost & Found, Q2 Xiaolin Chalkboard, Q3 Xiaomei Listening Drill,
##      Q4 Aming Shooting Race, Q5 Live Aggressive Mistbound Ambushes, Q6 4 Campus/Street Lore Clues, Q7 Sky Saintess!)
##   6) Live Confidential Mistbound AI Proof: Soldiers ACTUALLY engage, move > 2.0m flanking, AND shoot back!
##   7) Giant Female Mecha Boss '天空圣斗士' 4 Locked-HP Phases + 3 Full-Screen Cinematic Ultimates + Extraction!

const MainScene = preload("res://main.tscn")
const JingtangLayout = preload("res://scripts/jingtang_layout.gd")

var failures: Array[String] = []
var passed: int = 0

func verify(cond: bool, msg: String):
	if cond:
		passed += 1
		print("PASS: ", msg)
	else:
		failures.append(msg)
		print("FAIL: ", msg)

func _measure_npc_bounds(npc_root: Node3D) -> Dictionary:
	var min_y := 999.0
	var max_y := -999.0
	var foot_y := 999.0
	for sk in npc_root.find_children("*", "Skeleton3D", true, false):
		var s := sk as Skeleton3D
		if s == null:
			continue
		for bi in s.get_bone_count():
			var wp: Vector3 = s.global_transform * s.get_bone_global_pose(bi).origin
			min_y = minf(min_y, wp.y)
			max_y = maxf(max_y, wp.y)
			var bn := s.get_bone_name(bi).to_lower()
			if "toe" in bn or "foot" in bn:
				foot_y = minf(foot_y, wp.y)
	var base_y := npc_root.global_position.y
	return {
		"foot_rel": (foot_y - base_y) if foot_y < 900.0 else (min_y - base_y),
		"head_rel": (max_y - base_y) if max_y > -900.0 else 0.0,
	}

func _init():
	call_deferred("_run")

func _run():
	var game = MainScene.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame

	# 1) War Map SEC-01B & Strict Confidential-Only Mode Gating
	game.war_map.set_theater("yanshan", false)
	game.war_map.select_landmark("jingtang_school")
	await process_frame
	verify(game.active_map_id == "jingtang", "Selecting SEC-01B switches active_map_id to jingtang")
	verify(game.confidential_button.visible and not game.start_button.visible and not game.practice_button.visible, "Jingtang deploy drawer shows ONLY Confidential Mode button (zero Normal/Practice buttons)")
	verify(game.rules.is_confidential_only_map("jingtang"), "Rules flags jingtang as confidential-only map")

	var tried_norm: bool = game.try_menu_deploy(true, "normal")
	var tried_prac: bool = game.try_menu_deploy(false, "normal")
	verify(not tried_norm and not tried_prac and game.rules.phase == "camp", "Normal Mode & Practice Mode are strictly blocked on Jingtang Primary School")

	var started_conf: bool = game.try_menu_deploy(true, "confidential")
	await process_frame
	await physics_frame
	await physics_frame
	verify(started_conf and game.rules.phase == "active" and game.rules.is_confidential(), "Confidential Mode deploys cleanly into Jingtang Primary School")
	verify(not game.wildlife.visible and not game.wildlife.map_enabled, "Yanshan/Ahsarah wildlife cleanly disabled on Jingtang campus")
	verify(game.active_layout.COMBAT_ZONES.size() == 3 and not bool(game.active_layout.COMBAT_ZONES[2].get("boss", false)), "3 spread-out Mistbound ambush zones configured cleanly")
	verify(game.jingtang_events.npc_nodes.has("guard_zhang") and game.jingtang_events.npc_nodes.has("miss_han") and game.jingtang_events.npc_nodes.has("aming"), "All 3 outdoor skeletal campus NPCs (Guard Zhang, Miss Han, Aming) spawned")

	# 2) REAL Godot Runtime Foot Grounding & Adult-vs-5th-Grader Height Contrast!
	var b_han := _measure_npc_bounds(game.jingtang_events.npc_nodes["miss_han"].root)
	var b_zhang := _measure_npc_bounds(game.jingtang_events.npc_nodes["guard_zhang"].root)
	var b_aming := _measure_npc_bounds(game.jingtang_events.npc_nodes["aming"].root)
	print("NPC_BOUNDS han=", b_han, " zhang=", b_zhang, " aming=", b_aming)
	verify(b_han.foot_rel >= -0.04 and b_han.foot_rel <= 0.16, "Miss Han feet firmly grounded on pavement (foot_rel=%.3fm)" % b_han.foot_rel)
	verify(b_zhang.foot_rel >= -0.04 and b_zhang.foot_rel <= 0.16, "Guard Uncle Zhang feet firmly grounded on pavement (foot_rel=%.3fm)" % b_zhang.foot_rel)
	verify(b_aming.foot_rel >= -0.04 and b_aming.foot_rel <= 0.16, "5th-grader Aming feet firmly grounded on playground (foot_rel=%.3fm)" % b_aming.foot_rel)
	verify(b_han.head_rel - b_aming.head_rel >= 0.28, "Adult Miss Han is unmistakably >=0.28m taller than 5th-grader Aming (diff=%.2fm)" % (b_han.head_rel - b_aming.head_rel))

	# 3) Walkable Front County-Town Street + 8 Side-by-Side Shops + Q1 Uncle Zhang Lost & Found ('热心星徽')
	verify(JingtangLayout.FENCE_MAX_Z >= 70.0 and game.landscape.find_child("TownshipFrontStreet", true, false) != null, "Walkable front township street & 8 side-by-side Chinese shops built right outside School Gate")
	game.jingtang_events.interact("guard_zhang")
	await process_frame
	verify(game.jingtang_events.is_dialogue_open(), "Interacting with Gatehouse Uncle Zhang opens Lost & Found dialogue")
	game.jingtang_events._on_dialogue_primary()
	for d_item in JingtangLayout.LOST_ITEM_SPOTS:
		game.jingtang_events.interact("lost_item:" + str(d_item.id))
	verify(game.jingtang_events.quest_lost_found, "Quest 1: Finding all 3 English-labeled lost items on Front Street & Plaza awards '热心星徽'")

	# 4) Main Building 1F Lobby -> Stairwell Portal -> Separately Loaded Standalone 2F Classroom!
	verify(not game.jingtang_events.classroom_interior.is_loaded(), "Standalone 2F Classroom interior starts UNLOADED until player ascends stairwell")
	game.player.position = JingtangLayout.STAIRWELL_WEST_POS + Vector3(0.0, 0.12, 0.5)
	var near_sw: Dictionary = game.jingtang_events.find_nearest_interactable(game.player.position, 4.4)
	verify(str(near_sw.get("id", "")) == "stairwell_2f", "Approaching Main Building 1F Stairwell detects stairwell floor-selection portal")
	game.jingtang_events.interact("stairwell_2f")
	await process_frame
	verify(game.jingtang_events.is_dialogue_open(), "Stairwell opens Floor Selection modal before loading 2F Classroom")
	game.jingtang_events._on_dialogue_primary()
	await process_frame
	await physics_frame
	verify(game.jingtang_events.is_in_classroom() and game.jingtang_events.classroom_interior.is_loaded(), "Choosing 2F Classroom dynamically loads Standalone 2F Classroom Interior space")
	verify(game.player.position.y > 85.0, "Player is cleanly teleported into isolated 2F Classroom space (y=%.1fm)" % game.player.position.y)

	# Verify grounded 5th-grade indoor NPCs Xiaolin (1.34m) & Xiaomei (1.32m)!
	var ci = game.jingtang_events.classroom_interior
	verify(ci.npc_nodes.has("xiaolin") and ci.npc_nodes.has("xiaomei"), "Standalone 2F Classroom spawns both Monitor Xiaolin & English Rep Xiaomei")
	var b_lin := _measure_npc_bounds(ci.npc_nodes["xiaolin"].root)
	var b_mei := _measure_npc_bounds(ci.npc_nodes["xiaomei"].root)
	print("INDOOR_NPC_BOUNDS xiaolin=", b_lin, " xiaomei=", b_mei)
	verify(b_lin.foot_rel >= -0.04 and b_lin.foot_rel <= 0.16 and b_mei.foot_rel >= -0.04 and b_mei.foot_rel <= 0.16, "Indoor 5th-graders Xiaolin & Xiaomei feet firmly grounded on classroom terrazzo floor")
	verify(b_han.head_rel - b_lin.head_rel >= 0.30 and b_han.head_rel - b_mei.head_rel >= 0.30, "Adult Miss Han is >=0.30m taller than 5th-graders Xiaolin & Xiaomei")

	# Q2: Classroom 3-Round Green Chalkboard Quiz -> '博学星徽'
	game.jingtang_events.interact("chalkboard")
	await process_frame
	verify(game.jingtang_events.chalkboard_ui.is_open() and game.jingtang_events.chalkboard_ui.round_idx == 0, "Chalkboard UI opens cleanly on Round 1 (Cloze)")
	game.jingtang_events.chalkboard_ui.solve_current_round_for_test()
	game.jingtang_events.chalkboard_ui.solve_current_round_for_test()
	game.jingtang_events.chalkboard_ui.solve_current_round_for_test()
	verify(not game.jingtang_events.chalkboard_ui.is_open() and game.jingtang_events.badge_chalkboard, "Quest 2: Completing all 3 Chalkboard rounds awards '博学星徽'")

	# Q3: English Class Rep Xiaomei 5-Word Pure Listening Lightning Drill -> '聪耳星徽'
	game.jingtang_events.start_listening_drill()
	await process_frame
	verify(game.jingtang_events.is_listening_open(), "Xiaomei 5-Question Pure Listening Lightning Drill opens cleanly")
	game.jingtang_events.solve_listening_drill_for_test()
	verify(not game.jingtang_events.is_listening_open() and game.jingtang_events.quest_listening, "Quest 3: Completing Xiaomei's 5-Word Listening Drill awards '聪耳星徽'")

	# Exit Standalone 2F Classroom cleanly back down to 1F Main Building Lobby!
	game.jingtang_events.interact("classroom_exit")
	await process_frame
	verify(not game.jingtang_events.is_in_classroom() and not ci.is_loaded() and game.player.position.y < 1.0, "Exiting 2F Classroom returns player to 1F Lobby and unloads standalone interior cleanly")

	# 5) Quest 4: Playground 60s English Target Shooting Race vs Classmate Aming -> '疾风星徽'
	game.jingtang_events.start_shooting_race()
	await process_frame
	verify(game.jingtang_events.race_active and game.jingtang_events.race_hud.visible and game.jingtang_events.race_targets.size() == 4, "Playground shooting race starts cleanly with 4 illuminated target stands & live dual HUD")
	for _shot in range(8):
		if not game.jingtang_events.race_active:
			break
		game.jingtang_events.resolve_race_hit(game.jingtang_events.race_correct_idx)
	verify(not game.jingtang_events.race_active and game.jingtang_events.badge_race, "Quest 4: Winning playground race against Aming awards '疾风星徽'")

	# 6) Quest 5: LIVE AGGRESSIVE CONFIDENTIAL MISTBOUND AMBUSH VERIFICATION (NOT Static Targets!)
	var z0_troops: Array = game.combat.troops.get(0, [])
	verify(z0_troops.size() >= 3, "East Basketball Court Zone 0 spawns active Confidential Mistbound ambush squad (%d)" % z0_troops.size())
	var init_positions: Array = []
	for s_i in z0_troops:
		init_positions.append((s_i as Node3D).position)
	var init_hp: int = game.combat.health
	var init_sh: float = game.combat.shield
	var init_supp: int = game.combat.moving_suppression_shots
	# Walk player into open line-of-sight ~16m west of East Basketball Court (within aggro=24m!)
	game.player.position = Vector3(16.0, 0.15, 16.0)
	for _f in range(150):
		await physics_frame
	var max_moved := 0.0
	var moved_soldiers := 0
	for idx_s in z0_troops.size():
		if is_instance_valid(z0_troops[idx_s]) and not z0_troops[idx_s].defeated:
			var dm := (init_positions[idx_s] as Vector3).distance_to((z0_troops[idx_s] as Node3D).position)
			max_moved = maxf(max_moved, dm)
			if dm >= 1.5:
				moved_soldiers += 1
	var fired_back: bool = (game.combat.moving_suppression_shots > init_supp) or (game.combat.shield < init_sh) or (game.combat.health < init_hp)
	verify(game.combat.is_zone_engaged(0), "Approaching East Basketball Court pulls immediate Confidential Mistbound ambush aggro")
	verify(max_moved >= 2.5 and moved_soldiers >= 2, "Confidential Mistbound squad actively flanks/advances (max=%.2fm, active_movers=%d/%d, NOT static targets!)" % [max_moved, moved_soldiers, z0_troops.size()])
	verify(fired_back, "Confidential Mistbound ambushers actively fire back (supp=%d, sh=%.0f->%.0f, hp=%d->%d)" % [game.combat.moving_suppression_shots - init_supp, init_sh, game.combat.shield, init_hp, game.combat.health])
	game.combat.disengage_active_camp(false)
	for z_i in range(3):
		game.jingtang_events.on_ambush_zone_cleared(z_i)
	verify(game.jingtang_events.badge_ambush, "Quest 5: Clearing all 3 spread-out Mistbound ambushes awards '护校星徽'")

	# 7) Quest 6: All 4 Campus & Front Street Bilingual Lore Clues -> '探索星徽'
	for eid in ["jingtang_gate", "jingtang_classroom", "jingtang_garden", "jingtang_bleachers"]:
		game.jingtang_events.on_campus_lore_solved(eid)
	verify(game.jingtang_events.quest_lore and game.jingtang_events.star_count() == 6, "Quest 6: Completing all 4 Campus & Streetfront clues awards '探索星徽' (6/7 pre-Boss stars!)")

	# [J] Detailed 7-Star Quest Log Modal
	game.jingtang_events.toggle_quest_log()
	await process_frame
	verify(game.jingtang_events.is_quest_log_open(), "Pressing [J] opens 7-Star Campus Quest Handjournal cleanly")
	game.jingtang_events.close_quest_log()

	# 8) Quest 7: Giant Female Mecha Boss '天空圣斗士' — Airtight Raid Isolation + Challenging 4-Phase Overhaul!
	# Deliberately re-engage Zone 1 (Rear-West Lab right next to West Playground!) BEFORE starting Boss Raid
	# to prove starting the Raid 100% isolates, hides & freezes all outdoor Mistbound soldiers!
	game.combat.engage_camp(1, false)
	verify(game.combat.is_zone_engaged(1), "Pre-Raid sanity: Rear-West Lab Mistbound camp is actively engaged before entering Boss Raid")
	var pre_raid_supp: int = game.combat.moving_suppression_shots

	game.jingtang_events.interact("miss_han")
	await process_frame
	verify(game.jingtang_events.is_dialogue_open(), "Interacting with Miss Han opens Word Party Boss Raid invitation dialogue")
	game.jingtang_events._on_dialogue_primary()
	await process_frame

	var boss = game.sky_saintess
	verify(boss.raid_active and boss.phase == 1 and boss.hp == 4800, "Sky Saintess Giant Female Mecha Boss Raid launches in Phase 1 at 4,800 HP")
	verify(game.landscape.sanctuary_active, "West Playground transforms into sealed glowing '天穹圣殿' holographic arena")

	# Verify 100% Outdoor Mistbound Isolation during Boss Raid!
	var any_outdoor_vis := false
	for zk in game.combat.troops.keys():
		for s_out in game.combat.troops[zk]:
			if is_instance_valid(s_out) and not s_out.defeated and (s_out.visible or not s_out.event_suspended):
				any_outdoor_vis = true
	verify(game.combat.is_campus_event_isolated() and game.combat.zone == -1 and not any_outdoor_vis and game.top_prompt_hidden, "Starting Sky Saintess Raid 100% isolates, hides & suspends ALL outdoor Mistbound squads & outdoor HUD prompt")

	# Step 45 physics frames inside sealed Sanctuary and verify ZERO outdoor Mistbound interference!
	for _rf in range(45):
		await physics_frame
	verify(game.combat.zone == -1 and game.combat.moving_suppression_shots == pre_raid_supp, "45 physics frames inside Sky Sanctuary incur ZERO outdoor Mistbound aggro or stray gunfire")

	# Verify [R] Reload is NOT swallowed during Boss Raid & [X] routes cleanly to Sky Saintess audio
	game.player.ammo = 1
	game.player.reload()
	verify(game.player.reload_left > 0.0, "[R] rifle reload stays 100% responsive during Sky Saintess Boss Raid (never hijacked)")
	game.player.reload_left = 0.0
	game.player.ammo = game.rules.magazine()
	game.replay_question_audio()

	# Verify Invincible Celestial Aegis Rule: Shooting Boss body while Word-Shields are active DEFLECTS (0 damage!)
	var hp_pre_body: int = boss.hp
	boss.hit_bullet(boss.boss_core_area)
	verify(boss.hp == hp_pre_body, "Invincible Aegis: shooting Sky Saintess body while Word-Shields are active deals 0 damage (no bullet cheese)")

	# Verify Wrong Word-Shield triggers real deflection penalty (-20 dmg) & speedup!
	var wrong_idx: int = (boss.current_correct_idx + 1) % boss.word_orbs.size()
	var sh_pre_w: float = game.combat.shield
	var hp_pre_w: int = game.combat.health
	boss.resolve_orb_hit(wrong_idx)
	verify((game.combat.shield < sh_pre_w or game.combat.health < hp_pre_w) and boss.wrong_speedup_left > 0.0, "Wrong Word-Shield hit inflicts real -20 deflection damage & speeds up shield orbit")

	# Verify Breaking 2 Correct Shields opens Core Vulnerability Stagger where direct body shots deal critical DPS!
	boss.resolve_orb_hit(boss.current_correct_idx)
	boss.resolve_orb_hit(boss.current_correct_idx)
	verify(boss.stagger_left > 0.0, "Breaking 2 consecutive English Word-Shields shatters Aegis & opens Core Vulnerability Stagger")
	var hp_pre_crit: int = boss.hp
	boss.hit_bullet(boss.boss_core_area)
	verify(boss.hp < hp_pre_crit, "During Core Vulnerability Stagger, direct rifle fire deals critical Star-Core damage (%d->%d)" % [hp_pre_crit, boss.hp])

	# Verify All 4 Distinct 3D Arena Attack Patterns spawn cleanly (Multi-Lance, Jump Shockwave Ring, Feather Meteors, Astral Laser Grid)
	boss._spawn_multi_lance_sweep(2)
	boss._spawn_jump_shockwave_ring()
	boss._spawn_feather_meteor_salvo(3)
	boss._spawn_astral_laser_grid()
	var kinds_seen := {}
	for hz in boss.active_hazards:
		kinds_seen[str(hz.kind)] = true
	verify(kinds_seen.has("lance_beam") and kinds_seen.has("jump_ring") and kinds_seen.has("meteor_strike") and kinds_seen.has("astral_laser"), "Sky Saintess spawns all 4 distinct 3D attack patterns (Multi-Lance / Jump Ring / Feather Meteors / Astral Laser Grid)")
	boss._clear_hazards()

	# Drive all 4 Locked-HP Phases (4800 -> 3600 -> 2400 -> 1200 -> 0) & all 3 Full-Screen Cinematic Ultimates!
	var guard := 0
	while boss.phase == 1 and guard < 24:
		boss.solve_current_mechanic_for_test()
		guard += 1
	verify(boss.phase == 2 and boss.hp == 3600 and boss.cine_active and boss.cine_ult_idx == 1, "Phase 1->2 locks at 3,600 HP and plays Full-Screen Cinematic Ultimate #1 ('天穹圣羽裁决')")
	boss.finish_cinematic_for_test()
	verify(not boss.cine_active and boss.feather_event_active, "Post-Cinematic #1 activates Phase 2 Audio Safe-Dome Pillars + Feather Rain Wave #1")

	var saw_pure_audio_wave2 := false
	guard = 0
	while boss.phase == 2 and guard < 32:
		if boss.feather_event_active and boss.feather_pure_audio:
			saw_pure_audio_wave2 = true
		boss.solve_current_mechanic_for_test()
		guard += 1
	verify(saw_pure_audio_wave2 and boss.phase == 3 and boss.hp == 2400 and boss.cine_active and boss.cine_ult_idx == 2, "Phase 2 executes Pure-Audio Wave #2, locks at 2,400 HP & plays Full-Screen Cinematic Ultimate #2 ('星环圣光矩阵')")
	boss.finish_cinematic_for_test()

	guard = 0
	while boss.phase == 3 and guard < 32:
		boss.solve_current_mechanic_for_test()
		guard += 1
	verify(boss.phase == 4 and boss.hp == 1200 and boss.cine_active and boss.cine_ult_idx == 3, "Phase 3->4 locks at 1,200 HP and plays Full-Screen Cinematic Ultimate #3 ('天穹破晓·单词星河降临')")
	boss.finish_cinematic_for_test()

	guard = 0
	while boss.raid_active and guard < 32:
		boss.solve_current_mechanic_for_test()
		guard += 1
	verify(boss.raid_victory and not boss.raid_active and boss.hp == 0 and boss.cine_seen_count == 3, "Quest 7: Sky Saintess defeated cleanly after all 4 phases & all 3 full-screen cinematic ultimates")
	verify(not game.combat.is_campus_event_isolated() and not game.top_prompt_hidden, "Boss Victory cleanly lifts Raid isolation & restores standard campus HUD")
	verify(game.jingtang_events.star_count() == 7, "All 7/7 Campus Stars illuminated cleanly upon defeating Sky Saintess")
	verify(game.rules.boss_defeated and game.rules.can_extract(), "Defeating Sky Saintess satisfies extraction conditions at School Gate Plaza")

	# Switch back cleanly to Yanshan so multi-map switching leaves zero leaks
	game.switch_map("yanshan")
	await process_frame
	verify(game.active_map_id == "yanshan" and game.start_button.visible and game.wildlife.visible, "Switching back to Yanshan restores Normal Mode deploy & Yanshan wildlife cleanly")

	print("\nJINGTANG QA SUMMARY: %d passed, %d failed" % [passed, failures.size()])
	if not failures.is_empty():
		for f in failures:
			print("  [X] ", f)
	quit(0 if failures.is_empty() else 1)
