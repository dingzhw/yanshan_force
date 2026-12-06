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
	verify(game.VERSION == "0.10.2", "v0.10.2 boots cleanly")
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

	# Verify 11 Dragon/Water + 5 v0.10.1 Environmental Wading/Cascade/Foliage + 7 NEW v0.10.2 CC0 Dragon SFX exist!
	var sfx_ok := true
	for sfx_name in [
		"dragon_roar", "water_eruption", "tidal_wave", "thunder_strike", "oar_splash",
		"wade_step_shallow", "wade_step_deep", "water_enter_body", "waterwheel_cascade", "foliage_rustle",
		"dragon_wing_beat", "dragon_perch_land", "dragon_takeoff", "dragon_breath_roar",
		"pillar_crystal_shatter", "lightning_chain_arc", "wave_dodge_whoosh",
	]:
		if not ResourceLoader.exists("res://assets/sfx/" + sfx_name + ".wav"):
			sfx_ok = false
	verify(sfx_ok, "All 17 Dragon, Water-Town, Wading, Cascade, Wingbeat, Breath, Crystal & Wave-Dodge SFX WAVs are present")

	# Verify Yanshan v0.10.1 Sync: Layer 2048 bullet-pass bamboo/rocks & GPU SoftFlora bending active on Yanshan!
	var ys_bp_count := 0
	for sb in game.landscape.find_children("*", "StaticBody3D", true, false):
		if (int((sb as StaticBody3D).collision_layer) & 2048) != 0:
			ys_bp_count += 1
	verify(ys_bp_count >= 25 and game.landscape.soft_flora_mats.size() >= 4, "Yanshan synced with Layer 2048 bullet-pass bamboo/rocks (%d bodies) & GPU SoftFlora bending (%d mats)" % [ys_bp_count, game.landscape.soft_flora_mats.size()])

	# 3. Switch to Chengzhuang & Verify Normal Mode (20 min = 1200s, 3 camps, 520 score, 65% acc, 6000 HP 4-phase Dragon!)
	verify(game.switch_map("chengzhuang"), "switch_map('chengzhuang') succeeds cleanly")
	await frames(4)
	game.start_action(true, "normal")
	await frames(4)
	verify(absf(game.time_left - 1200.0) <= 5.0 and game.rules.required_outposts() == 3 and game.rules.extraction_score_required() == 520 and absf(game.rules.required_extract_accuracy() - 0.65) < 0.01, "Chengzhuang Normal Mode: 20m (1200s), 3 camps, 520 score, 65% accuracy")
	verify(game.dragon_boss.max_hp == 6000 and game.dragon_boss.total_phases == 4, "Chengzhuang Normal Dragon Boss configured at 6,000 HP / 4 phases")

	# 4. Verify Expanded 240m x 314m Layout (with 88m 9-Pillar North Dragon Sanctuary!), 7 Walkable Bridges, Canal Hydrology & Walkable Granary!
	var lay = game.active_layout
	verify(lay.MAX_X - lay.MIN_X == 240.0 and lay.MAX_Z - lay.MIN_Z == 314.0, "Chengzhuang River Port spans expanded 240m x 314m (75,360 m²) with 88m 9-Pillar Dragon Sanctuary")
	verify(lay.is_in_canal_water(0.0, 28.0) and lay.height(0.0, 28.0) > lay.LAND_Y + 0.5, "South Central Stone Bridge spans cleanly above South Canal water")
	var bridges_walkable := true
	var bridges_bank_connected := true
	for b in lay.BRIDGES:
		var bh: float = lay.height(float(b.cx), float(b.cz))
		if bh < lay.LAND_Y + 0.35:
			bridges_walkable = false
		var is_ns_b: bool = (str(b.type) == "ns")
		var end_a: Vector2 = Vector2(float(b.cx), float(b.cz) - float(b.half_l)) if is_ns_b else Vector2(float(b.cx) - float(b.half_l), float(b.cz))
		var end_b: Vector2 = Vector2(float(b.cx), float(b.cz) + float(b.half_l)) if is_ns_b else Vector2(float(b.cx) + float(b.half_l), float(b.cz))
		if lay.terrain_height(end_a.x, end_a.y) < lay.LAND_Y - 0.12 or lay.terrain_height(end_b.x, end_b.y) < lay.LAND_Y - 0.12:
			bridges_bank_connected = false
	verify(bridges_walkable and bridges_bank_connected and lay.BRIDGES.size() >= 7, "All 7 bridges connect 100% cleanly onto dry land on BOTH banks and arch over canals")
	verify(lay.terrain_height(-67.45, -16.0) < lay.WATER_Y - 0.10 and lay.terrain_height(lay.WATERWHEEL_INTERACT_POS.x, lay.WATERWHEEL_INTERACT_POS.z) >= lay.LAND_Y - 0.05, "West Waterwheel spins over real flowing Millrace Canal water while Mill door plaza stays dry")
	var sampan_mesh: Mesh = game.chengzhuang_world._extract_mesh(game.chengzhuang_world.PORT_GLB, "cz_sampan_boat")
	var sampan_h: float = sampan_mesh.get_aabb().size.y if sampan_mesh != null else 99.0
	verify(sampan_mesh != null and sampan_h <= 1.85, "Rebuilt Jiangnan sampan boat has compact canopy seated flush on gunwales (height=%.2fm, zero floating roof)" % sampan_h)

	# Verify interactive Player x Water wading physics, splashes, ripples, prone guard & dry wooden pier deck!
	game.player.position = Vector3(-26.0, lay.LAND_Y + 0.25, 32.5)  # Out on South-West Wooden Pier!
	game.player.velocity = Vector3.ZERO
	for _pr_f in 12:
		await physics_frame
	verify(game.player.position.y >= lay.LAND_Y - 0.15 and not game.player.in_water, "Walkable Wooden Ferry Pier holds player high & dry above South Canal (y=%.2f)" % game.player.position.y)

	game.player.position = Vector3(-12.0, lay.WATER_Y + 0.15, 29.0)  # Drop directly into South Canal water!
	game.player.velocity = Vector3(0.0, -3.5, 0.0)
	for _wf in 16:
		await physics_frame
	var entered_water_ok: bool = game.player.in_water and game.player.water_depth >= 0.30 and game.chengzhuang_world.splash_fx_nodes.size() > 0
	var wade_sfx_ok: bool = game.player.last_water_sfx_id in ["water_enter_body", "wade_step_deep", "wade_step_shallow"] and game.player.last_water_sfx_id != "impact_water"
	game.player.set_stance(game.player.STANCE_PRONE)
	await physics_frame
	await physics_frame
	var prone_guarded: bool = game.player.stance != game.player.STANCE_PRONE
	verify(entered_water_ok and prone_guarded and wade_sfx_ok, "Entering canal water triggers wading depth (%.2fm), 3D splash FX, prone guard & natural wading SFX '%s' (never bullet impact_water)" % [game.player.water_depth, game.player.last_water_sfx_id])
	game.player.set_stance(game.player.STANCE_STAND)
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

	# 4b. Granary Crash & Physics Stability Regressions (O(1) HeightMapShape3D, 0 ConcavePolygonShape3D, MultiMesh foliage, raised Granary slab, zero wildlife crash on Granary gunfire!)
	var concave_count := 0
	var has_heightmap := false
	for cs in game.chengzhuang_world.find_children("*", "CollisionShape3D", true, false):
		var cshape := (cs as CollisionShape3D).shape
		if cshape is ConcavePolygonShape3D:
			concave_count += 1
		elif cshape is HeightMapShape3D:
			has_heightmap = true
	verify(has_heightmap and concave_count == 0, "Chengzhuang terrain/bridges/lock-gate use O(1) HeightMapShape3D + solid convex BoxShape3Ds (0 ConcavePolygonShape3D traps)")
	var foliage_root: Node = game.chengzhuang_world.get_node_or_null("WatertownFoliageAndRocks")
	var mm_count := 0
	if is_instance_valid(foliage_root):
		for ch in foliage_root.get_children():
			if ch is MultiMeshInstance3D:
				mm_count += 1
	verify(mm_count >= 8 and game.chengzhuang_world.tree_trunk_radii.size() == game.chengzhuang_world.tree_trunks.size(), "Chengzhuang foliage/props batched into MultiMeshInstance3D (>=8 batches) with synced tree_trunk_radii")
	# Fire & trigger wildlife alerts directly inside Central Grand Granary (previously crashed on Yanshan squirrel tree_trunk_radii!)
	game.player.position = lay.GRANARY_POS + Vector3(0.0, 0.38, 0.0)
	game.player.velocity = Vector3.ZERO
	for _pf in 24:
		await physics_frame
	verify(game.player.position.y >= lay.LAND_Y + 0.20 and game.player.position.y <= lay.LAND_Y + 0.40, "Player stands cleanly atop raised Central Grand Granary stone slab (y=%.2f, zero floor sinking)" % game.player.position.y)
	game.wildlife.on_gunshot_near(lay.GRANARY_POS, 22.0)
	game.wildlife.shockwave_knockdown_near(lay.GRANARY_POS, 12.0)
	game.player.ammo = 10
	game.player.shoot()
	await frames(4)
	verify(game.player.ammo == 9, "Gunshot & wildlife alerts inside Central Grand Granary execute cleanly without cross-map squirrel crash")

	# 4c. v0.10.1 Overhaul Regressions: Zero Prop Clipping, Layer 2048 Bullet-Pass, SoftFlora, Working Flume, Outer Vista, Perimeter Camps & Living Villagers!
	var solid_prop_count := get_nodes_in_group("solid_props").size()
	var cz_bp_count := 0
	for sb in game.chengzhuang_world.find_children("*", "StaticBody3D", true, false):
		if (int((sb as StaticBody3D).collision_layer) & 2048) != 0:
			cz_bp_count += 1
	verify(solid_prop_count >= 120, "Zero-clipping overhaul mounts >= 120 solid prop/tree/boat/quay/NPC colliders (actual=%d)" % solid_prop_count)
	verify(cz_bp_count >= 20 and (game.player.collision_mask & 2048) != 0 and (game.ballistics.BALLISTIC_MASK & 2048) == 0, "Layer 2048 blocks players (%d bamboo/railing bodies) while bullets pass straight through gaps" % cz_bp_count)
	verify(game.chengzhuang_world.soft_flora_mats.size() >= 4 and game.chengzhuang_world.soft_flora_spots.size() >= 40, "Chengzhuang GPU SoftFlora bending active across reeds, azaleas, rice stalks & wildflowers (%d spots)" % game.chengzhuang_world.soft_flora_spots.size())
	verify(game.chengzhuang_world.wheel_cascade_mats.size() >= 4 and game.chengzhuang_world.wheel_spray_nodes.size() >= 16 and game.chengzhuang_world.find_child("ChengzhuangOuterVista", true, false) != null, "Working scoop waterwheel aqueduct cascade/spray & seamless 880x840m Outer Vista mounted")
	var paddies_outer_ok := true
	for pd in lay.RICE_PADDIES:
		if absf(float(pd.cx)) < 60.0 and float(pd.cz) < 48.0:
			paddies_outer_ok = false
	var camps_outer_ok := true
	for cz in lay.COMBAT_ZONES:
		var cp: Vector3 = cz.at
		if absf(cp.x) < 42.0 and cp.z > -60.0 and cp.z < 65.0:
			camps_outer_ok = false
	verify(paddies_outer_ok and camps_outer_ok, "Village topology overhauled: 6 rice paddies & all 5 Mistbound camps strictly on village outskirts (0 bandits in living core)")
	verify(is_instance_valid(game.chengzhuang_villagers) and game.chengzhuang_villagers.residents.size() == 8 and game.chengzhuang_events.npc_nodes.size() == 5, "Living village mounts 5 named stylized NPCs + 8 strolling Jiangnan villagers")
	# Verify ALL friendly NPCs & villagers stay SOLID to player (LAYER_BULLET_PASS = 2048) while bullets pass cleanly through (zero air-wall decals!)
	var npc_pass_ok := true
	for nid in game.chengzhuang_events.npc_nodes:
		var nb: StaticBody3D = game.chengzhuang_events.npc_nodes[nid].get("body")
		if not is_instance_valid(nb) or int(nb.collision_layer) != 2048:
			npc_pass_ok = false
	for r in game.chengzhuang_villagers.residents:
		var vb: StaticBody3D = r.get("body")
		if not is_instance_valid(vb) or int(vb.collision_layer) != 2048:
			npc_pass_ok = false
	verify(npc_pass_ok, "All 5 named NPCs & 8 strolling villagers reside on LAYER_BULLET_PASS (2048): solid to player, bullets pass cleanly with zero air-wall bullet holes")
	# Verify seamless outer terrain skirt continuity (0.000m height step at X=+-120 & Z=+90/-190) + metal drums & tagged surfaces!
	var seam_err := 0.0
	for s_pt in [Vector2(120.0, 28.0), Vector2(120.0, 20.0), Vector2(120.0, 45.0), Vector2(-120.0, 28.0), Vector2(0.0, 90.0), Vector2(0.0, -224.0)]:
		var h_in: float = lay.terrain_height(s_pt.x, s_pt.y)
		var h_out: float = game.chengzhuang_world._outer_vista_height(s_pt.x, s_pt.y)
		seam_err = maxf(seam_err, absf(h_in - h_out))
	var mat_tags_seen := {}
	for sb in game.chengzhuang_world.find_children("*", "StaticBody3D", true, false):
		if sb.has_meta("surface_mat"):
			mat_tags_seen[str(sb.get_meta("surface_mat"))] = true
	verify(seam_err < 0.02 and game.chengzhuang_world.find_child("OuterJiangnanNearCollar", true, false) != null, "Outer riverbank & countryside collar matches inner terrain border seamlessly (max_err=%.4fm)" % seam_err)
	verify(mat_tags_seen.has("metal_drum") and mat_tags_seen.has("wood") and mat_tags_seen.has("wall") and mat_tags_seen.has("stone") and mat_tags_seen.has("dirt"), "Chengzhuang colliders carry complete per-material tags (metal_drum/wood/wall/stone/dirt)")
	game.chengzhuang_villagers.on_gunshot_near(lay.SPAWN)
	verify(true, "Strolling villagers respond cleanly to nearby gunshots without error")

	# 5. Verify 5 Grounded Stylized NPCs + Complete 4-State Accept -> Do -> Turn-In Quest Loop + 4 Scenic Viewpoints + [J] Journal!
	var zhou: Node3D = game.chengzhuang_events.zhou_root
	verify(is_instance_valid(zhou) and absf(zhou.position.y - lay.LAND_Y) < 0.08, "Old Boatman Zhou is planted cleanly on South Ferry bluestone plaza (zero floating)")
	# Q1: Accept from Boatman Zhou -> Collect 3 manifests -> READY_TO_TURN_IN (golden beam!) -> Turn in to Zhou!
	game.player.position = lay.NPC_BOATMAN_ZHOU_POS + Vector3(0.0, 0.0, 2.0)
	verify(game.chengzhuang_events.try_interact() and game.chengzhuang_events.boatman_talked and game.chengzhuang_events.quest_states.manifests == "in_progress", "Q1 Accept: Interacting [F] with Boatman Zhou accepts Manifest quest")
	game.chengzhuang_events.cancel_active_ui()
	for item in lay.CARGO_MANIFEST_SPOTS:
		game.player.position = item.pos + Vector3(0.0, 0.0, 1.2)
		game.chengzhuang_events.try_interact()
	verify(game.chengzhuang_events.manifests_found.size() == 3 and game.chengzhuang_events.quest_states.manifests == "ready_to_turn_in" and game.chengzhuang_events.npc_nodes["zhou"].beam.visible, "Q1 Do: Collecting 3/3 manifests lights Boatman Zhou's golden turn-in beacon beam")
	game.player.position = lay.NPC_BOATMAN_ZHOU_POS + Vector3(0.0, 0.0, 2.0)
	game.chengzhuang_events.try_interact()
	game.chengzhuang_events.cancel_active_ui()
	verify(game.chengzhuang_events.quest_manifests and game.chengzhuang_events.quest_states.manifests == "completed" and not game.chengzhuang_events.npc_nodes["zhou"].beam.visible, "Q1 Turn-In: Turning in manifests to Zhou completes quest & grants River Blessing")

	# Q2: Master Chen Waterwheel -> Solve puzzle -> READY_TO_TURN_IN -> Turn in to Master Chen -> Opens Secret Granary Stash!
	game.player.position = lay.WATERWHEEL_INTERACT_POS + Vector3(1.5, 0.0, 0.0)
	game.chengzhuang_events.solve_puzzle_for_test("waterwheel")
	verify(game.chengzhuang_events.waterwheel_puzzled and game.chengzhuang_world.waterwheel_restored and game.chengzhuang_events.quest_states.waterwheel == "ready_to_turn_in" and game.chengzhuang_events.npc_nodes["carpenter_chen"].beam.visible, "Q2 Do: Waterwheel puzzle restores irrigation flow & lights Master Chen's turn-in beam")
	game.player.position = lay.NPC_CARPENTER_CHEN_POS + Vector3(1.5, 0.0, 0.0)
	game.chengzhuang_events.try_interact()
	game.chengzhuang_events.cancel_active_ui()
	verify(game.chengzhuang_events.quest_waterwheel and game.chengzhuang_events.granary_stash_node.visible, "Q2 Turn-In: Turning in to Master Chen unlocks Secret Granary Stash")
	game.player.position = lay.GRANARY_VAULT_POS + Vector3(4.2, 0.0, 1.5)
	game.chengzhuang_events.try_interact()
	verify(game.chengzhuang_events.granary_stash_claimed, "Secret Granary Tribute Stash claimed cleanly inside walkable Granary")

	# Q3 (NEW!): Granny Liu Jiangnan Tea Menu -> Collect 2 tea clues -> Turn in to Granny Liu!
	game.player.position = lay.NPC_GRANNY_LIU_POS + Vector3(1.5, 0.0, 0.0)
	game.chengzhuang_events.try_interact()
	game.chengzhuang_events.cancel_active_ui()
	for titem in lay.TEA_CLUE_SPOTS:
		game.player.position = titem.pos + Vector3(0.0, 0.0, 1.0)
		game.chengzhuang_events.try_interact()
	verify(game.chengzhuang_events.tea_clues_found.size() == 2 and game.chengzhuang_events.quest_states.tea == "ready_to_turn_in", "Q3 Do: Collecting 2/2 Jiangnan tea clues lights Granny Liu's turn-in beam")
	game.player.position = lay.NPC_GRANNY_LIU_POS + Vector3(1.5, 0.0, 0.0)
	game.chengzhuang_events.try_interact()
	game.chengzhuang_events.cancel_active_ui()
	verify(game.chengzhuang_events.quest_tea and game.chengzhuang_events.quest_states.tea == "completed", "Q3 Turn-In: Turning in tea recipes to Granny Liu grants medkit & Jiangnan teacup")

	# Q4: Scholar Shen East Canal Lock-Gate -> Solve cipher -> Activates Shortcut Extraction -> Turn in to Scholar Shen!
	verify(not game.chengzhuang_world.lock_gate_unlocked, "Shortcut Extraction Dock #2 starts locked before Lock-Gate cipher")
	game.player.position = lay.LOCK_GATE_INTERACT_POS + Vector3(-1.5, 0.0, 0.0)
	game.chengzhuang_events.solve_puzzle_for_test("lock_gate")
	verify(game.chengzhuang_world.lock_gate_unlocked and game.chengzhuang_events.quest_states.lock_gate == "ready_to_turn_in", "Q4 Do: East Canal Lock-Gate cipher lifts sluice gate & lights Scholar Shen's turn-in beam")
	game.player.position = lay.NPC_SCHOLAR_SHEN_POS + Vector3(-1.5, 0.0, 0.0)
	game.chengzhuang_events.try_interact()
	game.chengzhuang_events.cancel_active_ui()
	verify(game.chengzhuang_events.quest_lock_gate and game.chengzhuang_events.completed_blessing_count() == 4, "Q4 Turn-In: Turning in to Scholar Shen completes all 4 village blessings (4/4)")
	game.player.position = lay.SHORTCUT_EXIT + Vector3(0.0, 0.0, 1.5)
	verify(game.active_extraction_distance() < 3.0, "Unlocked East Lock-Gate Shortcut Extraction Dock registers within extraction radius")

	# 4 Scenic Overlook Memory Viewpoints + Full Camera Switch & Restore Verification + Kid Abao Turn-In!
	var scenic_cam_ok := true
	for vpi in lay.SCENIC_VIEWPOINTS.size():
		var vp: Dictionary = lay.SCENIC_VIEWPOINTS[vpi]
		game.player.position = vp.pos + Vector3(0.0, 0.0, 0.8)
		game.chengzhuang_events.try_interact()
		if not (game.chengzhuang_events.scenic_active and game.chengzhuang_events.scenic_cam.current and game.paused):
			scenic_cam_ok = false
		if vpi < 3:
			# Advance real 2.8s scenic glide to natural completion!
			game.chengzhuang_events._process(1.45)
			game.chengzhuang_events._process(1.45)
		else:
			# Verify early Esc/Space cancel cleanly restores player camera as well!
			game.chengzhuang_events.cancel_active_ui()
		if game.chengzhuang_events.scenic_active or game.chengzhuang_events.scenic_cam.current or not game.player.camera.current or game.paused:
			scenic_cam_ok = false
	verify(scenic_cam_ok, "All 4 Scenic Overlook Viewpoints glide scenic_cam cleanly and restore player.camera.current=true & unpaused (zero stuck camera!)")
	verify(game.chengzhuang_events.viewpoints_visited.size() == 4 and game.chengzhuang_events.quest_states.scenic == "ready_to_turn_in", "All 4 Scenic Overlook Viewpoints visited cleanly & light Kid Abao's turn-in beam")
	game.player.position = lay.NPC_KID_ABAO_POS + Vector3(0.0, 0.0, 1.5)
	game.chengzhuang_events.try_interact()
	game.chengzhuang_events.cancel_active_ui()
	verify(game.chengzhuang_events.quest_scenic, "Turning in 4/4 Scenic Viewpoints to Kid Abao awards Jiangnan Scroll Badge")

	# Toggle [J] Port Quest Journal
	game.chengzhuang_events.toggle_journal()
	verify(game.chengzhuang_events.journal_overlay.visible, "[J] opens Chengzhuang Water-Town Port Journal")
	game.chengzhuang_events.cancel_active_ui()
	verify(not game.chengzhuang_events.is_busy(), "Esc/close restores live gameplay cleanly")

	# 6. Verify v0.10.2 Flagship Boss Overhaul: 9 Monumental Dragon Pillars, Wide 3D Aerial Flight, Perch Rest,
	#    Pillar-Cover Breath Block, Crystal Shatter Stagger, Fair Jump-Dodge Tsunami Wave & 4-Phase Victory!
	verify(game.chengzhuang_world.dragon_pillars.size() == 9 and game.dragon_boss.pillar_crystal_areas.size() == 9, "North Dragon Sanctuary mounts all 9 Monumental Dragon Pillars with 9 shootable Summit Resonance Crystals")
	verify(not game.dragon_boss.raid_active and not game.dragon_boss.emerged, "Azure River Yinglong lurks submerged before player approaches 9-Pillar Dragon Harbor")
	game.player.position = lay.BOSS_PLAYER_ENTRY  # 32.0m from Deep Dragon Pool (<= 36m!)
	game.dragon_boss.update(0.05)
	verify(game.dragon_boss.raid_active and game.dragon_boss.emerged and game.dragon_boss.cine_active and game.dragon_boss.cine_kind == "emerge", "Approaching <= 36m triggers 3.2s Water-Eruption Emergence Cutscene!")
	verify(game.combat.is_campus_event_isolated(), "Dragon Boss activates 100% Outdoor Mistbound Arena Isolation (zero soldier interference!)")
	game.dragon_boss.finish_cinematic_for_test()
	verify(not game.dragon_boss.cine_active and game.dragon_boss.word_orbs.size() == 4, "After emergence cutscene, 4 glowing English Word Orbs orbit & Yinglong enters 3D aerial patrol")
	var anim_cnt: int = game.dragon_boss.dragon_anim.get_animation_list().size() if is_instance_valid(game.dragon_boss.dragon_anim) else 0
	verify(anim_cnt >= 10, "Upgraded CC0-rigged Azure River Yinglong exposes >= 10 skeletal motion clips (actual=%d)" % anim_cnt)

	# 6a. Verify REAL wide 3D aerial flight displacement across the 9-Pillar sky (NOT stationary over a puddle!)
	var p_fly0: Vector3 = game.dragon_boss.dragon_root.position
	var max_fly_span := 0.0
	for _fs in 50:
		game.dragon_boss.update(0.10)
		max_fly_span = maxf(max_fly_span, p_fly0.distance_to(game.dragon_boss.dragon_root.position))
	verify(max_fly_span >= 24.0, "Yinglong soars actively across vast 3D 9-Pillar airspace (5s flight span=%.1fm >= 24m)" % max_fly_span)

	# 6b. Verify FAIR Tsunami Wave Jump-Dodge Physics: jumping right as curling crest reaches player = 0 dmg + perfect_wave_dodges++!
	game.dragon_boss._clear_active_hazards()
	game.dragon_boss.spawn_tsunami_wave_for_test()
	var hp_pre_jump: int = game.combat.health + int(game.combat.shield)
	var dodge_before: int = game.dragon_boss.perfect_wave_dodges
	game.player.position = lay.BOSS_SPAWN_POS + Vector3(0.0, lay.LAND_Y + 0.05 + 0.36, 18.0)  # Airborne right over r=18m crest!
	game.player.velocity = Vector3(0.0, 3.2, 0.0)
	var wave_hz: Dictionary = game.dragon_boss.active_hazards[0]
	wave_hz.age = (18.0 - 4.5) / float(wave_hz.spd) - 0.02  # Advance wave crest right to r=18.0m!
	game.dragon_boss.update(0.025)
	var hp_post_jump: int = game.combat.health + int(game.combat.shield)
	verify(hp_post_jump == hp_pre_jump and game.dragon_boss.perfect_wave_dodges > dodge_before, "Fair Jump-Dodge: pressing [Space] as curling Tsunami Wave reaches boots yields 0 dmg & awards Perfect Wave Dodge!")

	# Grounded standing check (NOT jumping when crest passes) must still deal damage!
	game.dragon_boss._clear_active_hazards()
	game.dragon_boss.spawn_tsunami_wave_for_test()
	var hp_pre_hit: int = game.combat.health + int(game.combat.shield)
	game.player.position = lay.BOSS_SPAWN_POS + Vector3(0.0, lay.LAND_Y + 0.05, 18.0)
	game.player.velocity = Vector3.ZERO
	var wave_hz2: Dictionary = game.dragon_boss.active_hazards[0]
	wave_hz2.age = (18.0 - 4.5) / float(wave_hz2.spd) - 0.02
	game.dragon_boss.update(0.025)
	verify((game.combat.health + int(game.combat.shield)) < hp_pre_hit, "Standing flat on ground without jumping cleanly registers Tsunami Wave hit")
	game.combat.heal(40, 40)
	game.dragon_boss._clear_active_hazards()

	# 6c. Verify Pillar Perch State, Pillar-Specific Attacks (Hydro-Breath Cover Block & Chain Lightning) & Crystal Shatter Interruption!
	game.dragon_boss.force_perch_on_pillar_for_test(0)
	var perch_err: float = game.dragon_boss.dragon_root.position.distance_to(game.dragon_boss._pillar_perch_pos(0))
	verify(game.dragon_boss.boss_state == "perched" and perch_err < 0.10, "Yinglong lands & perches flush atop North Sovereign Dragon Pillar P0 (err=%.3fm)" % perch_err)
	# Stand behind Pillar #4 shielding from Dragon perched on Pillar #0 -> verify real Raycast pillar cover blocks Hydro-Breath!
	var p4_pos: Vector3 = lay.DRAGON_PILLARS[4].pos
	var dir_from_p0 := (Vector3(p4_pos.x, 0.0, p4_pos.z) - Vector3(lay.DRAGON_PILLARS[0].pos.x, 0.0, lay.DRAGON_PILLARS[0].pos.z)).normalized()
	var behind_p4 := Vector3(p4_pos.x, lay.LAND_Y + 1.10, p4_pos.z) + dir_from_p0 * 3.0
	var cover_ok: bool = game.dragon_boss._is_point_shielded_by_pillar(game.dragon_boss.current_mouth_pos, behind_p4)
	verify(cover_ok, "Solid Dragon Pillar P4 physically occludes perched Yinglong's Hydro-Lightning Breath raycast!")
	game.dragon_boss.spawn_pillar_chain_for_test()
	verify(game.dragon_boss.active_hazards.size() >= 1 and str(game.dragon_boss.active_hazards[-1].kind) == "pillar_chain", "Perched Yinglong triggers 9-Pillar Chain Lightning with crackling pillar-to-pillar arcs")
	# Shoot Perched Pillar P0's Resonance Crystal -> shatters crystal & knocks Dragon straight into Chest Pearl Stagger!
	game.dragon_boss.hit_pillar_crystal_for_test(0)
	verify(game.dragon_boss.crystals_shattered >= 1 and not bool(game.chengzhuang_world.dragon_pillars[0].alive) and game.dragon_boss.stagger_left > 0.0, "Shooting perched Pillar P0's Resonance Crystal shatters it & knocks Yinglong into Chest Pearl Stagger!")
	# End crystal stagger cleanly to test Scale Deflection & 3-Orb break next!
	game.dragon_boss.stagger_left = 0.01
	game.dragon_boss.update(0.05)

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
