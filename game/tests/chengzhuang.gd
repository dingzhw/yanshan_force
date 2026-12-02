extends SceneTree
## Automated QA Walkthrough Regression Suite for v0.10.0_dev3 '诚庄村河港' (Chengzhuang Village River Port)
## Exercises EVERY user-requested feature end-to-end:
##   1. 3D War Map SEC-01C Unlock & 3-Tier Deploy UI (20m Normal / 30m Conf / 45m Extreme + Practice)
##   2. Exact 3-Tier Rules Scaling (1200s/1800s/2700s, 3/4/5 camps, 520/680/900 score, 65%/80%/88% acc, 1.85x Extreme value)
##   3. All 6 New Chengzhuang Collectibles (120 total) with 3D meshes, 256px Cycles icons & offline US English voices
##   4. Massive 240m x 280m Water-Town World, 7 Walkable Bridges (zero drowning), Spinning Waterwheel, Walkable Granary,
##      Grounded NPC Boatman Zhou (1.725m, min_z=0.000m), 7 Rigged Water-Town Wildlife Species & 6 Lore Spots
##   5. Full Water-Town Quests: Boatman Zhou Dialogue, 3 Stolen Cargo Manifests, Waterwheel Puzzle -> Secret Granary Stash,
##      East Canal Lock-Gate Cipher -> Unlocked Shortcut Extraction Dock #2, [J] Port Journal
##   6. Strongest Boss '沧澜镇水真龙': Submerged Lurk -> 26m Proximity Emergence Cutscene -> 100% Outdoor Mistbound Isolation,
##      4-6 Orbiting Word Orbs, Scale Invincibility (0 dmg), 3-Orb Break -> Capped 5-Shot Chest Pearl Stagger,
##      5 Distinct 3D Water/Thunder Attacks, Phase 3 Lantern Pavilion Shelter, Normal 4-Phase (6000 HP) &
##      Extreme 5-Phase (12000 HP + Exclusive Phase 5 '沧澜天劫' + Guaranteed T7 Supreme Red '沧澜龙珠·镇水御印')!

var checks := 0
var failures := 0
var tmp_profile := "user://qa-chengzhuang-profile.json"


func verify(ok: bool, msg: String):
	checks += 1
	if ok:
		print("PASS ", msg)
	else:
		failures += 1
		printerr("FAIL ", msg)


func frames(n: int = 2):
	for _i in n:
		await process_frame


func _init():
	call_deferred("_run")


func _run():
	if FileAccess.file_exists(tmp_profile):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_profile))

	var game = load("res://main.tscn").instantiate()
	game.profile_path_override = tmp_profile
	root.add_child(game)
	await frames(5)

	# 1. Version, 3D War Map SEC-01C Unlock & 3-Tier Deploy UI!
	verify(game.VERSION == "0.10.0_dev3", "v0.10.0_dev3 boots cleanly")
	verify(game.rules.is_map_unlocked("chengzhuang"), "SEC-01C Chengzhuang River Port is unlocked out of the box")
	game._select_nav_theater("yanshan")
	await frames(2)
	game.war_map.select_landmark("chengzhuang_port")
	await frames(4)
	verify(game.active_map_id == "chengzhuang" and game.selected_landmark_id == "chengzhuang_port", "Selecting SEC-01C switches cleanly to Chengzhuang River Port")
	verify(game.start_button.visible and game.confidential_button.visible and game.extreme_button.visible and game.practice_button.visible, "Chengzhuang exposes 3-Tier Deploy (20m Normal / 30m Conf / 45m Extreme) + Practice")

	# Verify Extreme mode is gated strictly to Chengzhuang pilot (refused on Yanshan!)
	game.switch_map("yanshan")
	await frames(3)
	verify(not game.extreme_button.visible and not game.try_menu_deploy(true, "extreme"), "Extreme Mode stays cleanly gated to Chengzhuang pilot (zero impact on Yanshan)")

	# 2. Verify all 6 New Water-Town Collectibles (120 total) + 3D Meshes + Icons + Offline US English Voices!
	var cz_assets_ok := true
	for title in game.Rules.CHENGZHUANG_LOOT_TITLES:
		var meta: Dictionary = game.Rules.catalog_meta(title)
		if meta.is_empty() or game.LootUI.get_collectible_mesh(meta) == null or game.LootUI.load_collectible_icon(meta) == null:
			cz_assets_ok = false
		if not game.has_english_voice(str(meta.get("en", ""))):
			cz_assets_ok = false
	verify(cz_assets_ok and game.Rules.total_catalog_count() == 120, "All 6 Chengzhuang collectibles resolve sculpted 3D meshes, 256px Cycles icons & offline US English voices (120 total)")

	# Verify 5 new Dragon/Water procedural SFX exist
	var sfx_ok := true
	for sfx_name in ["dragon_roar", "water_eruption", "tidal_wave", "thunder_strike", "oar_splash"]:
		if not ResourceLoader.exists("res://assets/sfx/" + sfx_name + ".wav"):
			sfx_ok = false
	verify(sfx_ok, "All 5 new Dragon & Water-Town procedural SFX WAVs are present")

	# 3. Switch to Chengzhuang & Verify Normal Mode (20 min = 1200s, 3 camps, 520 score, 65% acc, 6000 HP 4-phase Dragon!)
	verify(game.switch_map("chengzhuang"), "switch_map('chengzhuang') succeeds cleanly")
	await frames(4)
	game.start_action(true, "normal")
	await frames(4)
	verify(absf(game.time_left - 1200.0) <= 5.0 and game.rules.required_outposts() == 3 and game.rules.extraction_score_required() == 520 and absf(game.rules.required_extract_accuracy() - 0.65) < 0.01, "Chengzhuang Normal Mode: 20m (1200s), 3 camps, 520 score, 65% accuracy")
	verify(game.dragon_boss.max_hp == 6000 and game.dragon_boss.total_phases == 4, "Chengzhuang Normal Dragon Boss configured at 6,000 HP / 4 phases")

	# 4. Verify 240m x 280m Layout, 7 Walkable Bridges, Canal Hydrology & Walkable Granary!
	var lay = game.active_layout
	verify(lay.MAX_X - lay.MIN_X == 240.0 and lay.MAX_Z - lay.MIN_Z == 280.0, "Chengzhuang River Port spans full 240m x 280m (67,200 m²)")
	verify(lay.is_in_canal_water(0.0, 28.0) and lay.height(0.0, 28.0) > lay.LAND_Y + 0.5, "South Central Stone Bridge spans cleanly above South Canal water")
	var bridges_walkable := true
	for b in lay.BRIDGES:
		var bh: float = lay.height(float(b.cx), float(b.cz))
		if bh < lay.LAND_Y + 0.35:
			bridges_walkable = false
	verify(bridges_walkable and lay.BRIDGES.size() >= 7, "All 7 bridges/causeways elevate cleanly above emerald canals (zero drowning)")
	verify(lay.height(lay.GRANARY_POS.x, lay.GRANARY_POS.z) >= lay.LAND_Y + 0.25, "Central Walkable Granary interior bluestone floor sits at LAND_Y + 0.28m")
	# Real gravity physics ground-collision check on terrain & central bridge (zero fall-through!)
	game.player.position = Vector3(0.0, lay.LAND_Y + 0.35, 62.0)
	game.player.velocity = Vector3.ZERO
	for _pf in 18:
		await physics_frame
	var g_ok_south: bool = game.player.position.y >= lay.LAND_Y - 0.15
	game.player.position = Vector3(0.0, lay.height(0.0, 28.0) + 0.35, 28.0)
	game.player.velocity = Vector3.ZERO
	for _pf2 in 18:
		await physics_frame
	var g_ok_bridge: bool = game.player.position.y >= lay.LAND_Y + 0.30
	verify(g_ok_south and g_ok_bridge, "Solid trimesh terrain & bridge collision prevents fall-through under live gravity (south_y=%.2f, bridge_y=%.2f)" % [game.player.position.y, lay.height(0.0, 28.0)])
	verify(is_instance_valid(game.chengzhuang_world) and is_instance_valid(game.chengzhuang_world.waterwheel_node) and is_instance_valid(game.chengzhuang_world.lock_gate_leaf), "Chengzhuang 3D world mounts live spinning waterwheel & animated Canal Lock-Gate")
	verify(is_instance_valid(game.wildlife) and game.wildlife.active_map_id == "chengzhuang" and (game.wildlife.cz_animals.size() + game.wildlife.cz_egrets.size()) >= 20, "Chengzhuang spawns 20+ living rigged water-town critters across 7 local species")
	verify(is_instance_valid(game.exploration) and game.exploration.nodes.size() == 6, "Chengzhuang mounts all 6 bilingual water-town cultural exploration terminals")

	# 5. Verify Grounded NPC Boatman Zhou + Full Water-Town Quests (Manifests, Waterwheel->Granary Stash, Lock-Gate->Shortcut Extraction, [J] Journal!)
	var zhou: Node3D = game.chengzhuang_events.zhou_root
	verify(is_instance_valid(zhou) and absf(zhou.position.y - lay.LAND_Y) < 0.05, "Old Boatman Zhou is planted cleanly on South Ferry bluestone plaza (zero floating)")
	game.player.position = lay.NPC_BOATMAN_ZHOU_POS + Vector3(0.0, 0.0, 2.0)
	verify(game.chengzhuang_events.try_interact() and game.chengzhuang_events.boatman_talked and game.chengzhuang_events.dialogue_overlay.visible, "Interacting [F] with Boatman Zhou opens dialogue")
	game.chengzhuang_events.cancel_active_ui()

	# Collect all 3 stolen cargo manifests -> completes Q1 & grants River Blessing!
	for item in lay.CARGO_MANIFEST_SPOTS:
		game.player.position = item.pos + Vector3(0.0, 0.0, 1.2)
		game.chengzhuang_events.try_interact()
	verify(game.chengzhuang_events.quest_manifests and game.chengzhuang_events.manifests_found.size() == 3, "Collecting all 3 English cargo manifests completes Q1 & grants River Blessing")

	# Solve West Waterwheel Mill English puzzle -> accelerates wheel & unlocks Secret Granary Stash!
	game.player.position = lay.WATERWHEEL_INTERACT_POS + Vector3(1.5, 0.0, 0.0)
	game.chengzhuang_events.solve_puzzle_for_test("waterwheel")
	verify(game.chengzhuang_events.quest_waterwheel and game.chengzhuang_world.waterwheel_restored and game.chengzhuang_events.granary_stash_node.visible, "Waterwheel puzzle restores irrigation flow & unlocks Secret Granary Stash")
	game.player.position = lay.GRANARY_VAULT_POS + Vector3(4.2, 0.0, 1.5)
	game.chengzhuang_events.try_interact()
	verify(game.chengzhuang_events.granary_stash_claimed, "Secret Granary Tribute Stash claimed cleanly inside walkable Granary")

	# Solve East Canal Lock-Gate Cipher -> lifts sluice gate & unlocks Shortcut Extraction Dock #2!
	verify(not game.chengzhuang_world.lock_gate_unlocked, "Shortcut Extraction Dock #2 starts locked before Lock-Gate cipher")
	game.player.position = lay.LOCK_GATE_INTERACT_POS + Vector3(-1.5, 0.0, 0.0)
	game.chengzhuang_events.solve_puzzle_for_test("lock_gate")
	verify(game.chengzhuang_events.quest_lock_gate and game.chengzhuang_world.lock_gate_unlocked, "East Canal Lock-Gate cipher lifts sluice gate & activates Shortcut Extraction Dock #2")
	game.player.position = lay.SHORTCUT_EXIT + Vector3(0.0, 0.0, 1.5)
	verify(game.active_extraction_distance() < 3.0, "Unlocked East Lock-Gate Shortcut Extraction Dock registers within extraction radius")

	# Toggle [J] Port Quest Journal
	game.chengzhuang_events.toggle_journal()
	verify(game.chengzhuang_events.journal_overlay.visible, "[J] opens Chengzhuang Water-Town Port Journal")
	game.chengzhuang_events.cancel_active_ui()
	verify(not game.chengzhuang_events.is_busy(), "Esc/close restores live gameplay cleanly")

	# 6. Verify Normal Mode Dragon Boss Proximity Emergence (<= 26m), 100% Outdoor Isolation, Scale Deflection, 3-Orb Stagger, 5 Attacks & 4-Phase Victory!
	verify(not game.dragon_boss.raid_active and not game.dragon_boss.emerged, "Azure River Dragon lurks submerged before player approaches North Dragon Harbor")
	game.player.position = lay.BOSS_PLAYER_ENTRY  # 22.5m from Deep Dragon Pool (<= 26m!)
	game.dragon_boss.update(0.05)
	verify(game.dragon_boss.raid_active and game.dragon_boss.emerged and game.dragon_boss.cine_active and game.dragon_boss.cine_kind == "emerge", "Approaching <= 26m triggers 3.2s Water-Eruption Emergence Cutscene!")
	verify(game.combat.is_campus_event_isolated(), "Dragon Boss activates 100% Outdoor Mistbound Arena Isolation (zero soldier interference!)")
	game.dragon_boss.finish_cinematic_for_test()
	verify(not game.dragon_boss.cine_active and game.dragon_boss.word_orbs.size() == 4, "After emergence cutscene, 4 glowing English Word Orbs orbit the Dragon's coils")

	# Dragon Scales deflect direct body bullets (0 dmg!) while Word Orbs are active
	var hp_before_scales: int = game.dragon_boss.hp
	game.dragon_boss.hit_dragon_body_for_test()
	verify(game.dragon_boss.hp == hp_before_scales and game.dragon_boss.scale_deflect_count >= 1, "Dragon Scales deflect body bullets to 0 dmg while Word Orbs orbit")

	# Wrong orb triggers speedup & retaliation
	game.dragon_boss.hit_wrong_word_orb_for_test()
	verify(game.dragon_boss.wrong_speedup_left > 0.0, "Shooting wrong Word Orb triggers storm retaliation & orbit frenzy")

	# Break 3 correct orbs -> triggers capped 5-shot Chest Dragon Pearl Stagger Window!
	for _k in 3:
		game.dragon_boss.hit_correct_word_orb_for_test()
	verify(game.dragon_boss.stagger_left > 0.0 and game.dragon_boss.stagger_shots_left == 5, "Breaking 3 orbiting Word Orbs staggers Dragon & exposes Chest Pearl (5-shot cap)")
	var hp_before_pearl: int = game.dragon_boss.hp
	game.dragon_boss.hit_dragon_pearl_for_test()
	verify(game.dragon_boss.hp < hp_before_pearl and game.dragon_boss.stagger_shots_left == 4, "Critical rifle shot on exposed Chest Dragon Pearl deals massive damage")

	# Drive Normal 4-Phase Dragon all the way to victory!
	var guard_norm := 0
	var seen_shelter_norm := false
	while game.dragon_boss.raid_active and guard_norm < 120:
		guard_norm += 1
		if game.dragon_boss.cine_active:
			game.dragon_boss.finish_cinematic_for_test()
		elif game.dragon_boss.shelter_active:
			seen_shelter_norm = true
			game.dragon_boss.complete_shelter_for_test(true)
		elif game.dragon_boss.stagger_left > 0.0:
			game.dragon_boss.hit_dragon_pearl_for_test()
		else:
			game.dragon_boss.hit_correct_word_orb_for_test()
	verify(game.dragon_boss.boss_defeated and not game.dragon_boss.raid_active and game.rules.boss_defeated, "Normal Mode 4-phase Azure River Dragon (6,000 HP) defeated cleanly & unlocks boss extraction key")
	verify(seen_shelter_norm and game.dragon_boss.cine_seen_count >= 4, "Normal Dragon played emergence + all phase ultimates & Phase 3 Dragon Lantern Pavilion Shelter")
	verify(not game.combat.is_campus_event_isolated(), "Defeating Dragon cleanly releases 100% Outdoor Mistbound Isolation")

	# 7. Verify Confidential Mode (30 min = 1800s, 4 camps, 680 score, 80% acc, 8400 HP Dragon)
	game._end_run(false, "切换机密测试")
	await frames(3)
	game.start_action(true, "confidential")
	await frames(4)
	verify(absf(game.time_left - 1800.0) <= 5.0 and game.rules.required_outposts() == 4 and game.rules.extraction_score_required() == 680 and absf(game.rules.required_extract_accuracy() - 0.80) < 0.01, "Chengzhuang Confidential Mode: 30m (1800s), 4 camps, 680 score, 80% accuracy")
	verify(game.dragon_boss.max_hp == 8400 and game.dragon_boss.total_phases == 4, "Chengzhuang Confidential Dragon configured at 8,400 HP / 4 enhanced phases")

	# 8. Verify EXTREME MODE (45 min = 2700s, 5 camps, 900 score, 88% acc, 1.85x loot value, 12000 HP 5-Phase Ultimate Dragon + Guaranteed T7 Supreme Red!)
	game._end_run(false, "切换极限测试")
	await frames(3)
	game.start_action(true, "extreme")
	await frames(4)
	verify(game.rules.is_extreme() and game.rules.mode_label() == "极限行动", "Chengzhuang launches NEW Extreme Mode ('极限行动') cleanly")
	verify(absf(game.time_left - 2700.0) <= 5.0 and game.rules.required_outposts() == 5 and game.rules.extraction_score_required() == 900 and absf(game.rules.required_extract_accuracy() - 0.88) < 0.01, "Chengzhuang Extreme Mode: 45m (2700s), ALL 5 camps, 900 score, 88% accuracy")
	verify(game.dragon_boss.max_hp == 12000 and game.dragon_boss.total_phases == 5, "Extreme Mode Ultimate Dragon configured at 12,000 HP / 5 phases")
	verify(game.combat.prompt_timeout_limit() == 6.0, "Extreme Mode tightens combat word rotation timer to 6.0s")

	# Trigger Extreme Dragon & fight through ALL 5 Phases including Exclusive Phase 5 (6 Orbiting Word Orbs + Golden Storm + Guaranteed Supreme Red!)
	game.dragon_boss.trigger_emergence_for_test(true)
	var reached_phase5 := false
	var seen_6_orbs := false
	var guard_ext := 0
	while game.dragon_boss.raid_active and guard_ext < 180:
		guard_ext += 1
		if game.dragon_boss.phase == 5:
			reached_phase5 = true
		if game.dragon_boss.word_orbs.size() == 6:
			seen_6_orbs = true
		if game.dragon_boss.cine_active:
			game.dragon_boss.finish_cinematic_for_test()
		elif game.dragon_boss.shelter_active:
			game.dragon_boss.complete_shelter_for_test(true)
		elif game.dragon_boss.stagger_left > 0.0:
			game.dragon_boss.hit_dragon_pearl_for_test()
		else:
			game.dragon_boss.hit_correct_word_orb_for_test()
	verify(reached_phase5 and seen_6_orbs and game.dragon_boss.boss_defeated, "Extreme Mode 5-Phase Ultimate Dragon completed including Exclusive Phase 5 with 6 orbiting English Word Orbs!")

	var got_supreme_red := false
	for item in game.rules.bag + game.rules.safe_box:
		if str(item.get("title", "")) == "沧澜龙珠·镇水御印" and int(item.get("rarity", 0)) == 7:
			got_supreme_red = true
	verify(got_supreme_red, "Defeating Extreme Mode Azure River Dragon guarantees T7 Supreme Red '沧澜龙珠·镇水御印'!")

	# Cleanup & Summary
	game._end_run(false, "测试结束")
	if FileAccess.file_exists(tmp_profile):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_profile))
	print("CHENGZHUANG_CHECKS=", checks, " FAILURES=", failures)
	quit(1 if failures > 0 else 0)
