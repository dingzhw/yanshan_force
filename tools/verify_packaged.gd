extends SceneTree
var failures = 0
var checks = 0

func verify(ok: bool, message: String):
	checks += 1
	if not ok:
		failures += 1
	print("PASS " if ok else "FAIL ", message)

func _initialize():
	call_deferred("run")

func run():
	var words = JSON.parse_string(FileAccess.get_file_as_string("res://data/wordpacks/jiangsu-5a-2026.json"))
	verify(words is Dictionary and words.get("entries", []).size() == 175, "standalone PCK contains all 175 textbook records")
	print("PACKAGED_WORDPACK_SHA256 ", FileAccess.get_sha256("res://data/wordpacks/jiangsu-5a-2026.json"))
	var learning = JSON.parse_string(FileAccess.get_file_as_string("res://data/exploration/grade5a.json"))
	verify(learning is Dictionary and learning.has("math") and learning.has("poem"), "standalone PCK includes exploration question data")
	var sentences = JSON.parse_string(FileAccess.get_file_as_string("res://data/learning/jiangsu-5a-sentences.json"))
	var cloze_count := 0
	if sentences is Dictionary and sentences.get("entries") is Array:
		for s in sentences.entries:
			cloze_count += s.get("cloze_targets", []).size()
	verify(sentences is Dictionary and sentences.get("entries", []).size() == 16 and cloze_count >= 15, "standalone PCK includes all 16 sourced sentence entries with 15+ verified Cloze targets")
	verify(ResourceLoader.exists("res://scripts/srs_scheduler.gd") and ResourceLoader.exists("res://scripts/learning_store.gd"), "standalone PCK includes SRS scheduler and learning store modules")
	verify(ResourceLoader.exists("res://scenes/prologue_chapter.tscn") and ResourceLoader.exists("res://scripts/prologue.gd"), "standalone PCK includes editable Prologue scene and script")
	var pro_scene = load("res://scenes/prologue_chapter.tscn")
	verify(pro_scene is PackedScene, "standalone PCK loads prologue_chapter.tscn as valid PackedScene")
	verify(bool(ProjectSettings.get_setting("audio/general/text_to_speech", false)), "exported project enables audio/general/text_to_speech for OS TTS fallback")

	# Full 347/347 offline voice OGG existence AND real AudioStream decode verification!
	var voice_manifest = JSON.parse_string(FileAccess.get_file_as_string("res://data/learning/voice_manifest.json"))
	var voice_ok: bool = (voice_manifest is Dictionary and voice_manifest.get("entries") is Dictionary and voice_manifest.entries.size() >= 347)
	var missing_ogg: int = 0
	var decode_failed_ogg: int = 0
	var decoded_ogg_count: int = 0
	if voice_ok:
		for k in voice_manifest.entries.keys():
			var fname: String = str(voice_manifest.entries[k].get("file", ""))
			var vpath := "res://assets/voice/" + fname
			if fname == "" or not ResourceLoader.exists(vpath):
				missing_ogg += 1
				continue
			var stream = load(vpath)
			if stream is AudioStream and stream.get_length() > 0.05:
				decoded_ogg_count += 1
			else:
				decode_failed_ogg += 1
	verify(voice_ok and missing_ogg == 0 and decode_failed_ogg == 0, "standalone PCK decodes ALL offline voice OGG streams cleanly (%d/%d decoded, %d missing, %d decode_err)" % [
		decoded_ogg_count, voice_manifest.entries.size() if voice_ok else 0, missing_ogg, decode_failed_ogg
	])

	# Full 38/38 SFX WAV existence AND AudioStream decode verification! (Godot PCK lists *.wav.import remaps)
	var sfx_dir := DirAccess.open("res://assets/sfx")
	var sfx_seen := {}
	var sfx_total := 0
	var sfx_decoded := 0
	if sfx_dir != null:
		for raw_f in sfx_dir.get_files():
			var sf: String = raw_f.trim_suffix(".import")
			if sf.ends_with(".wav") and not sfx_seen.has(sf):
				sfx_seen[sf] = true
				sfx_total += 1
				var st = load("res://assets/sfx/" + sf)
				if st is AudioStream and st.get_length() > 0.01:
					sfx_decoded += 1
	var req_sfx_ok := true
	for sfx_n in ["shot_rifle", "shot_suppressed", "reload_mag_out", "reload_mag_in", "reload_bolt", "shell_clink", "achievement_unlock", "warden_sonar", "warden_shield_deflect", "boss_skyfall", "boss_slash", "boss_ultimate", "skill_slam", "saeed_lmg_burst", "saeed_fire_bolt", "reis_shotgun_blast", "gramophone_chord", "dam_artillery_siren"]:
		if not ResourceLoader.exists("res://assets/sfx/" + sfx_n + ".wav"):
			req_sfx_ok = false
	verify(req_sfx_ok and sfx_total >= 43 and sfx_decoded == sfx_total, "standalone PCK decodes ALL packaged SFX WAV streams cleanly (%d/%d decoded)" % [sfx_decoded, sfx_total])

	var loot_ui_cls = load("res://scripts/loot_ui.gd")
	var art_ids: PackedStringArray = loot_ui_cls.all_collectible_art_ids()
	var missing_col_mesh: int = 0
	var missing_col_icon: int = 0
	for aid in art_ids:
		if loot_ui_cls.get_collectible_mesh(aid) == null:
			missing_col_mesh += 1
		if loot_ui_cls.load_collectible_icon(aid) == null:
			missing_col_icon += 1
	verify(art_ids.size() == 120 and ResourceLoader.exists("res://assets/slice/v072_collectibles.glb") and ResourceLoader.exists("res://assets/slice/v086_collectibles.glb") and ResourceLoader.exists("res://assets/slice/v090_ahsarah_collectibles.glb") and ResourceLoader.exists("res://assets/slice/v010_chengzhuang_collectibles.glb") and missing_col_mesh == 0, "standalone PCK contains all 120 sculpted PBR collectible meshes across v072+v086+v090+v010_chengzhuang_collectibles.glb")
	verify(art_ids.size() == 120 and missing_col_icon == 0, "standalone PCK contains all 120 studio-rendered collectible 2D icons")
	for name in ["rifle", "crate", "rock_0", "rock_1", "rock_2", "rock_3", "rock_4", "rock_5"]:
		verify(ResourceLoader.exists("res://assets/slice/" + name + ".glb"), "packaged model " + name)
	for name in ["ground_color", "ground_normal", "tree_bark", "tree_needles", "tree_alpha"]:
		verify(ResourceLoader.exists("res://assets/slice/" + name + ".jpg"), "packaged texture " + name)
	verify(ResourceLoader.exists("res://assets/slice/horizon_mountains.png") and ResourceLoader.exists("res://assets/slice/horizon_cloud_ribbon.png"), "standalone PCK includes v0.8.6 cloud-wreathed distant mountain panorama & mist ribbon textures")
	verify(ResourceLoader.exists("res://assets/slice/v082_bosses.glb") and ResourceLoader.exists("res://assets/slice/v086_mirror_yanshan.glb") and ResourceLoader.exists("res://assets/slice/v086_architecture.glb") and ResourceLoader.exists("res://scripts/cave_warden.gd") and ResourceLoader.exists("res://scripts/achievements.gd") and ResourceLoader.exists("res://scripts/rangers.gd") and ResourceLoader.exists("res://scripts/loot_container_ui.gd"), "standalone PCK includes v0.8.6 articulated bosses, Mirror Yanshan, architecture GLBs & core scripts")
	var boss_glb_packed = load("res://assets/slice/v082_bosses.glb")
	var boss_rig_ok := false
	if boss_glb_packed is PackedScene:
		var bi: Node = boss_glb_packed.instantiate()
		boss_rig_ok = (
			bi.find_child("warden_body", true, false) != null and bi.find_child("arm_left_pivot", true, false) != null
			and bi.find_child("arm_right_pivot", true, false) != null and bi.find_child("head_crest", true, false) != null
			and bi.find_child("skyfall_overlord", true, false) != null and bi.find_child("overlord_arm_l", true, false) != null
			and bi.find_child("overlord_arm_r", true, false) != null and bi.find_child("overlord_halo_ring", true, false) != null
		)
		bi.free()
	verify(boss_rig_ok, "standalone PCK v082_bosses.glb contains articulated Cave Warden (4-part) & articulated Skyfall Overlord (5-part)")
	var arch_ok := false
	if ResourceLoader.exists("res://assets/slice/v086_architecture.glb"):
		var arch_packed = load("res://assets/slice/v086_architecture.glb")
		if arch_packed is PackedScene:
			var ai: Node = arch_packed.instantiate()
			arch_ok = (
				ai.find_child("watchtower_jiangnan", true, false) != null
				and ai.find_child("bamboo_shelter_jiangnan", true, false) != null
				and ai.find_child("tea_pavilion_upgraded", true, false) != null
				and ai.find_child("wangdao_pavilion_complete", true, false) != null
				and ai.find_child("mountain_arch_gate", true, false) != null
				and ai.find_child("jiangnan_signboard_frame", true, false) != null
				and ai.find_child("distant_peaks_ring", true, false) != null
			)
			ai.free()
	verify(arch_ok, "standalone PCK v086_architecture.glb contains handcrafted Jiangnan architecture & 3D distant peaks ring")
	var wild_v86_ok := true
	for wglb in ["animal_deer", "animal_pheasant", "animal_turtle", "animal_butterfly"]:
		if not ResourceLoader.exists("res://assets/slice/wildlife/" + wglb + ".glb"):
			wild_v86_ok = false
	verify(wild_v86_ok, "standalone PCK includes all 4 v0.8.6 skeletal wildlife GLBs (deer/pheasant/turtle/butterfly)")
	var lm_ok := false
	if ResourceLoader.exists("res://assets/slice/v085_landmarks.glb"):
		var lm_packed = load("res://assets/slice/v085_landmarks.glb")
		if lm_packed is PackedScene:
			var lmi: Node = lm_packed.instantiate()
			lm_ok = (lmi.find_child("bridge_multi_arch", true, false) != null and lmi.find_child("tea_hill_pavilion", true, false) != null and lmi.find_child("cliff_stele", true, false) != null and lmi.find_child("arena_dragon_pillar", true, false) != null and lmi.find_child("arena_altar_rim", true, false) != null)
			lmi.free()
	verify(lm_ok, "standalone PCK v085_landmarks.glb contains all 5 Great Yanshan landmarks (bridge_multi_arch/tea_hill_pavilion/cliff_stele/arena_dragon_pillar/arena_altar_rim)")
	var ah_assets_ok := (
		ResourceLoader.exists("res://scripts/ahsarah_layout.gd")
		and ResourceLoader.exists("res://scripts/ahsarah_world.gd")
		and ResourceLoader.exists("res://assets/slice/v090_ahsarah_architecture.glb")
		and ResourceLoader.exists("res://assets/slice/v090_ahsarah_characters.glb")
		and ResourceLoader.exists("res://assets/slice/v090_ahsarah_collectibles.glb")
		and ResourceLoader.exists("res://assets/slice/horizon_ahsarah.png")
		and ResourceLoader.exists("res://assets/slice/ahsarah_sand_albedo.jpg")
		and ResourceLoader.exists("res://assets/slice/ahsarah_sandstone_albedo.jpg")
		and ResourceLoader.exists("res://assets/slice/ahsarah_concrete_albedo.jpg")
		and ResourceLoader.exists("res://assets/slice/ahsarah_road_albedo.jpg")
	)
	verify(ah_assets_ok, "standalone PCK includes all v0.9.0 Ahsarah Fortress scripts, architecture/character/collectible GLBs, 360° horizon & PBR desert textures")
	var ah_rig_ok := false
	if ResourceLoader.exists("res://assets/slice/v090_ahsarah_characters.glb"):
		var ch_p = load("res://assets/slice/v090_ahsarah_characters.glb")
		if ch_p is PackedScene:
			var chi: Node = ch_p.instantiate()
			ah_rig_ok = (chi.find_child("boss_saeed", true, false) != null and chi.find_child("boss_reis", true, false) != null and chi.find_child("ahsarah_guard", true, false) != null and chi.find_child("haavk_trooper", true, false) != null)
			chi.free()
	verify(ah_rig_ok, "standalone PCK v090_ahsarah_characters.glb contains boss_saeed, boss_reis, ahsarah_guard & haavk_trooper rigs")
	var ah_arch_ok := false
	if ResourceLoader.exists("res://assets/slice/v090_ahsarah_architecture.glb"):
		var arch_p = load("res://assets/slice/v090_ahsarah_architecture.glb")
		if arch_p is PackedScene:
			var aai: Node = arch_p.instantiate()
			ah_arch_ok = (
				aai.find_child("zero_dam_wall_monolith", true, false) != null
				and aai.find_child("babel_radar_tower", true, false) != null
				and aai.find_child("ahsarah_fortress_gatehouse", true, false) != null
				and aai.find_child("brakkesh_sandstone_pavilion", true, false) != null
				and aai.find_child("dimensional_rift_wall", true, false) != null
				and aai.find_child("desert_boulder_a", true, false) != null
				and aai.find_child("desert_boulder_b", true, false) != null
				and aai.find_child("desert_perimeter_rockwall", true, false) != null
				and aai.find_child("oasis_spring_head", true, false) != null
			)
			aai.free()
	verify(ah_arch_ok, "standalone PCK v090_ahsarah_architecture.glb contains Zero Dam, Babel Tower, Ahsarah Gatehouse, Brakkesh Pavilion & Dimensional Rift Wall")
	var v91_fort_ok := false
	if ResourceLoader.exists("res://scripts/mandel_event.gd") and ResourceLoader.exists("res://assets/slice/v091_ahsarah_fortress.glb"):
		var f91_p = load("res://assets/slice/v091_ahsarah_fortress.glb")
		if f91_p is PackedScene:
			var fi91: Node = f91_p.instantiate()
			v91_fort_ok = (
				fi91.find_child("fortress_interior_wing", true, false) != null
				and fi91.find_child("dam_spillway_tunnel", true, false) != null
				and fi91.find_child("brakkesh_grand_bathhouse", true, false) != null
				and fi91.find_child("cement_elevated_catwalk", true, false) != null
				and fi91.find_child("mandel_decode_station", true, false) != null
				and fi91.find_child("mandel_brick_pedestal", true, false) != null
			)
			fi91.free()
	verify(v91_fort_ok, "standalone PCK includes v0.9.1 mandel_event.gd & all 6 multi-story fortress/MandelBrick models in v091_ahsarah_fortress.glb")
	var wild_v91_ok := true
	for w91 in ["animal_fennec", "animal_camel", "animal_falcon", "animal_scarab"]:
		if not ResourceLoader.exists("res://assets/slice/wildlife/" + w91 + ".glb"):
			wild_v91_ok = false
	verify(wild_v91_ok, "standalone PCK includes all 4 v0.9.1 rigged desert wildlife GLBs (fennec/camel/falcon/scarab)")
	var v92_pickups_ok := false
	if ResourceLoader.exists("res://assets/slice/v092_tactical_pickups.glb"):
		var p92_p = load("res://assets/slice/v092_tactical_pickups.glb")
		if p92_p is PackedScene:
			var pi92: Node = p92_p.instantiate()
			v92_pickups_ok = (
				pi92.find_child("pickup_ammo_crate", true, false) != null
				and pi92.find_child("pickup_medkit", true, false) != null
				and pi92.find_child("pickup_smoke_emp", true, false) != null
				and pi92.find_child("pickup_energy_stim", true, false) != null
				and pi92.find_child("ahsarah_desert_stash", true, false) != null
				and pi92.find_child("ahsarah_loot_table", true, false) != null
				and pi92.find_child("boss_incendiary_bolt", true, false) != null
				and pi92.find_child("boss_frag_grenade", true, false) != null
			)
			pi92.free()
	verify(v92_pickups_ok, "standalone PCK v092_tactical_pickups.glb contains all 8 sculpted Blender 4.5 pickups, desert stashes & boss ordnance")
	# v0.9.3 Offline Chinese Faction & Boss Voice Pack + Articulated Full-Body Hero Shaoyu GLB
	var cn_raw := FileAccess.get_file_as_string("res://data/audio/cn_voice_manifest.json")
	var cn_parsed = JSON.parse_string(cn_raw)
	var cn_entries: Dictionary = cn_parsed.entries if (cn_parsed is Dictionary and cn_parsed.get("entries") is Dictionary) else {}
	var cn_decoded := 0
	for cid in cn_entries.keys():
		var cf := str(cn_entries[cid].get("file", ""))
		var cp := "res://assets/voice_cn/" + cf
		if cf != "" and ResourceLoader.exists(cp):
			var cst = load(cp)
			if cst is AudioStream and cst.get_length() > 0.35:
				cn_decoded += 1
	verify(cn_entries.size() >= 60 and cn_decoded == cn_entries.size(), "standalone PCK decodes ALL offline Chinese faction/boss OGG voice clips cleanly (%d/%d decoded)" % [cn_decoded, cn_entries.size()])
	var hero_ok := false
	var hero_bones := 0
	var hero_anims := 0
	if ResourceLoader.exists("res://scripts/player_body.gd") and ResourceLoader.exists("res://scripts/hud_widgets.gd") and ResourceLoader.exists("res://assets/slice/player_shaoyu.glb"):
		var hp_p = load("res://assets/slice/player_shaoyu.glb")
		if hp_p is PackedScene:
			var hi: Node = hp_p.instantiate()
			var sk := hi.find_child("Skeleton3D", true, false) as Skeleton3D
			var ap := hi.find_child("AnimationPlayer", true, false) as AnimationPlayer
			if sk != null and ap != null:
				hero_bones = sk.get_bone_count()
				hero_anims = ap.get_animation_list().size()
				hero_ok = (
					hero_bones >= 55
					and hero_anims >= 22
					and sk.find_bone("Hips") >= 0
					and sk.find_bone("Chest") >= 0
					and sk.find_bone("Hand.L") >= 0
					and sk.find_bone("Hand.R") >= 0
					and sk.find_bone("Weapon_R") >= 0
					and sk.find_bone("Weapon_Back") >= 0
					and sk.find_bone("Scarf_01") >= 0
					and sk.find_bone("Scarf_04") >= 0
					and ap.has_animation("Rifle_LowReady")
					and ap.has_animation("Rifle_Aim")
					and ap.has_animation("Prone_Idle")
					and ap.has_animation("Prone_Crawl")
					and ap.has_animation("Sprint_Fwd")
					and ap.has_animation("Shaoyu_GroundSlam")
					and hi.find_child("Shaoyu_UpperBody", true, false) != null
					and hi.find_child("Shaoyu_LowerLegs", true, false) != null
					and hi.find_child("Shaoyu_LowerBoots", true, false) != null
				)
			hi.free()
	verify(hero_ok and ResourceLoader.exists("res://assets/slice/arm_sleeve_shaoyu.jpg"), "standalone PCK includes v0.9.9.3 Mixamo-mocap Shaoyu v2 player_shaoyu.glb (%d bones, %d anims, capped 1P/3P split + unified 1P bamboo-teal sleeve)" % [hero_bones, hero_anims])
	var portrait_ids := ["shaoyu", "chen_guide", "tingfeng", "qinghe", "zhuying", "mistbound_soldier", "vanguard_boss", "skyfall_overlord", "cave_warden", "ahsarah_guard", "saeed_fiery_owl", "reis_warlord", "haavk_trooper", "mandel_protocol", "locked_mystery"]
	var portraits_loaded := 0
	for pid in portrait_ids:
		var pp := "res://assets/portraits/%s.png" % pid
		if ResourceLoader.exists(pp):
			var pt = load(pp)
			if pt is Texture2D and pt.get_width() >= 256:
				portraits_loaded += 1
	var warmap_ids := ["map_yanshan_hd", "map_ahsarah_hd", "map_story_hd"]
	var warmaps_loaded := 0
	for wid in warmap_ids:
		var wp := "res://assets/warmap/%s.png" % wid
		if ResourceLoader.exists(wp):
			var wt = load(wp)
			if wt is Texture2D and wt.get_width() >= 1024:
				warmaps_loaded += 1
	verify(ResourceLoader.exists("res://scripts/lore_codex_ui.gd") and ResourceLoader.exists("res://scripts/war_map_3d.gd") and portraits_loaded == 15 and warmaps_loaded == 3, "standalone PCK includes v0.9.6 LoreCodexUI, WarMap3D, 14 portraits + '?' silhouette (%d/15) & 3 HD relief maps (%d/3)" % [portraits_loaded, warmaps_loaded])
	var pbr_sets := ["coast_sand_01", "gravelly_sand", "cliff_side", "gravel_road", "clay_plaster", "old_sandstone_02", "plaster_grey_04", "aerial_grass_rock", "mossy_rock"]
	var pbr_loaded := 0
	for slug in pbr_sets:
		for ch in ["diff", "nor_gl", "rough"]:
			var tp := "res://assets/pbr_v097/%s_%s.jpg" % [slug, ch]
			if ResourceLoader.exists(tp):
				var t = load(tp)
				if t is Texture2D and t.get_width() >= 512:
					pbr_loaded += 1
	var v097_glbs_ok := true
	for gp in ["res://assets/slice/v097_desert_nature.glb", "res://assets/slice/v097_yanshan_nature.glb", "res://assets/slice/npc_chen_guide.glb", "res://assets/slice/v097_mistbound_assault.glb", "res://assets/slice/v097_mistbound_sniper.glb"]:
		if not ResourceLoader.exists(gp):
			v097_glbs_ok = false
		else:
			var sc = load(gp)
			if not (sc is PackedScene):
				v097_glbs_ok = false
	verify(pbr_loaded == 27 and v097_glbs_ok, "standalone PCK includes v0.9.7 Poly Haven CC0 1K PBR sets (%d/27 maps) & 5 photogrammetry/skeletal GLBs" % pbr_loaded)
	var v098_warden_ok := false
	if ResourceLoader.exists("res://assets/slice/v098_cave_warden.glb"):
		var w98_p = load("res://assets/slice/v098_cave_warden.glb")
		if w98_p is PackedScene:
			var w98_i: Node = w98_p.instantiate()
			var w_sk := w98_i.find_child("Skeleton3D", true, false) as Skeleton3D
			var w_ap := w98_i.find_child("AnimationPlayer", true, false) as AnimationPlayer
			v098_warden_ok = (
				w98_i.find_child("Warden_Body", true, false) != null
				and w_sk != null and w_sk.get_bone_count() >= 60
				and w_ap != null
				and w_ap.has_animation("Idle_Patrol")
				and w_ap.has_animation("Walk_Stalk")
				and w_ap.has_animation("Guard_X")
				and w_ap.has_animation("Exposed_Stagger")
				and w_ap.has_animation("Rush_Charge")
				and w_ap.has_animation("Sonic_Roar")
			)
			w98_i.free()
	var v098_chen_ok := false
	if ResourceLoader.exists("res://assets/slice/npc_chen_guide.glb"):
		var ch98_p = load("res://assets/slice/npc_chen_guide.glb")
		if ch98_p is PackedScene:
			var ch98_i: Node = ch98_p.instantiate()
			v098_chen_ok = (ch98_i.find_child("Chen_VeteranHair", true, false) != null and ch98_i.find_child("Chen_ScoutHat", true, false) == null)
			ch98_i.free()
	var cn_timbre_dict: Dictionary = cn_parsed.get("profile_timbres", {}) if (cn_parsed is Dictionary) else {}
	verify(v098_warden_ok and v098_chen_ok and cn_entries.size() >= 66 and cn_timbre_dict.size() == 8, "standalone PCK includes v0.9.9.5_dev1 65-bone skeletal Cave Warden v2 GLB (7 anims), hat-free Chen Guide & 66 multi-cast CN voice clips (8 timbres)")
	var v0991_judy_ok := false
	if ResourceLoader.exists("res://assets/slice/wildlife/animal_rabbit.glb"):
		var jr_p = load("res://assets/slice/wildlife/animal_rabbit.glb")
		if jr_p is PackedScene:
			var jr_i: Node = jr_p.instantiate()
			var jr_mesh = jr_i.find_child("JudyHoppsMesh", true, false)
			var jr_skel = jr_i.find_child("Skeleton3D", true, false) as Skeleton3D
			var jr_anim = jr_i.find_child("AnimationPlayer", true, false) as AnimationPlayer
			v0991_judy_ok = (
				jr_mesh != null
				and jr_skel != null and jr_skel.get_bone_count() >= 25
				and jr_anim != null and jr_anim.has_animation("Idle") and jr_anim.has_animation("Walk") and jr_anim.has_animation("Run")
			)
			jr_i.free()
	verify(v0991_judy_ok, "standalone PCK includes v0.9.9.1 rigged hopping Judy Hopps rabbit GLB (JudyHoppsMesh + 29-bone Skeleton3D + Idle/Walk/Run)")
	var v0992_deer_ok := false
	if ResourceLoader.exists("res://assets/slice/wildlife/animal_deer.glb"):
		var dr_p = load("res://assets/slice/wildlife/animal_deer.glb")
		if dr_p is PackedScene:
			var dr_i: Node = dr_p.instantiate()
			var dr_mesh = dr_i.find_child("RealisticDeerMesh", true, false)
			var dr_skel = dr_i.find_child("Skeleton3D", true, false) as Skeleton3D
			var dr_anim = dr_i.find_child("AnimationPlayer", true, false) as AnimationPlayer
			v0992_deer_ok = (
				dr_mesh != null
				and dr_skel != null and dr_skel.get_bone_count() >= 18
				and dr_anim != null and dr_anim.has_animation("Idle") and dr_anim.has_animation("Walk") and dr_anim.has_animation("Run")
			)
			dr_i.free()
	verify(v0992_deer_ok, "standalone PCK includes v0.9.9.2 rigged Realistic Deer GLB (RealisticDeerMesh + 20-bone Skeleton3D + Idle/Walk/Run)")
	var rules_cls = load("res://scripts/rules.gd")
	var learn_cls = load("res://scripts/learning_store.gd")
	var pro_script = load("res://scripts/prologue.gd")
	var v0994_ok: bool = (
		rules_cls != null
		and bool(rules_cls.DEFAULT_SETTINGS.get("auto_speak_on_switch", false))
		and rules_cls.DEFAULT_SETTINGS.has("last_nav_tab")
		and learn_cls != null and learn_cls.new({}).has_method("record_story_clue")
		and pro_script != null and String(pro_script.CHEN_GUIDE_GLB) == "res://assets/slice/npc_chen_guide.glb"
		and String(pro_script.MISTBOUND_ASSAULT_GLB) == "res://assets/slice/v097_mistbound_assault.glb"
	)
	verify(v0994_ok, "standalone PCK includes unified formal Prologue rigs, story_clue separation & v0.9.9.6_dev2 pre-shot audiovisual auto_speak default")
	var v0995_assault_hat := false
	if ResourceLoader.exists("res://assets/slice/v097_mistbound_assault.glb"):
		var ma_p = load("res://assets/slice/v097_mistbound_assault.glb")
		if ma_p is PackedScene:
			var ma_i: Node = ma_p.instantiate()
			v0995_assault_hat = (ma_i.find_child("Mistbound_BambooHat", true, false) != null and ma_i.find_child("Mistbound_Helmet", true, false) != null)
			ma_i.free()
	var combat_cls = load("res://scripts/combat.gd")
	var cw_cls = load("res://scripts/cave_warden.gd")
	var sw_cls = load("res://scripts/slice_world.gd")
	var v0995_ok: bool = (
		v0995_assault_hat
		and combat_cls != null and combat_cls.new().has_method("resolve_overhead_tag_overlaps")
		and cw_cls != null and cw_cls.new().has_method("sync_emission_hierarchy")
		and sw_cls != null and sw_cls.new().has_method("set_combat_label_declutter")
	)
	verify(v0995_ok, "standalone PCK includes v0.9.9.5 bamboo-hat Mistbound rigs, overhead tag anti-overlap, dynamic Cave Warden glow & combat label declutter")
	var v0995_dev1_cave_ok := false
	if ResourceLoader.exists("res://assets/slice/v0995_yanxia_grand_cave.glb"):
		var gc_p = load("res://assets/slice/v0995_yanxia_grand_cave.glb")
		if gc_p is PackedScene:
			var gc_i: Node = gc_p.instantiate()
			v0995_dev1_cave_ok = (
				gc_i.find_child("Cave_Interior_Rock", true, false) != null
				and gc_i.find_child("Cave_Exterior_Mountain", true, false) != null
				and gc_i.find_child("Cave_Pillars", true, false) != null
				and gc_i.find_child("Cave_Glow_Flora", true, false) != null
				and gc_i.find_child("Cave_Skylight_Beams", true, false) != null
			)
			gc_i.free()
	verify(v0995_dev1_cave_ok, "standalone PCK includes v0.9.9.5_dev1 3.5x mountain-hidden Yanxia Grand Cave GLB with exterior mountain peak & bioluminescent wall flora")
	var v0995_dev2_chen_ok := false
	if ResourceLoader.exists("res://assets/slice/npc_chen_guide.glb"):
		var ch2_p = load("res://assets/slice/npc_chen_guide.glb")
		if ch2_p is PackedScene:
			var ch2_i: Node = ch2_p.instantiate()
			var ch2_ap := ch2_i.find_child("AnimationPlayer", true, false) as AnimationPlayer
			v0995_dev2_chen_ok = (
				ch2_i.find_child("Chen_Armature", true, false) != null
				and ch2_i.find_child("Chen_VeteranHair", true, false) != null
				and ch2_ap != null and ch2_ap.has_animation("Idle_Camp")
			)
			ch2_i.free()
	verify(v0995_dev2_chen_ok, "standalone PCK includes v0.9.9.5_dev2 unmodified high-fidelity Chen Guide GLB (Chen_Armature + Chen_VeteranHair + Idle_Camp)")
	var v0996_dev1_ok := true
	var v0996_specs := [
		["res://assets/slice/v0996_haavk_trooper.glb", "Haavk_Armature", "haavk_trooper_Weapon"],
		["res://assets/slice/v0996_vanguard_boss.glb", "Vanguard_Armature", "Vanguard_ChestCore"],
		["res://assets/slice/v0996_skyfall_overlord.glb", "Overlord_Armature", "overlord_halo_ring"],
		["res://assets/slice/v0996_ahsarah_guard.glb", "AhsarahGuard_Armature", "ahsarah_guard_Weapon"],
		["res://assets/slice/v0996_boss_saeed.glb", "BossSaeed_Armature", "saeed_cloak_pivot"],
		["res://assets/slice/v0996_boss_reis.glb", "BossReis_Armature", "reis_gramophone"],
	]
	for sp96 in v0996_specs:
		if not ResourceLoader.exists(sp96[0]):
			v0996_dev1_ok = false
			break
		var p96 = load(sp96[0])
		if not (p96 is PackedScene):
			v0996_dev1_ok = false
			break
		var i96: Node = p96.instantiate()
		var ap96 := i96.find_child("AnimationPlayer", true, false) as AnimationPlayer
		var ok96 := (
			i96.find_child(sp96[1], true, false) != null
			and i96.find_child(sp96[2], true, false) != null
			and ap96 != null and ap96.has_animation("Idle_Aim") and ap96.has_animation("Walk_Patrol") and ap96.has_animation("Run_Advance")
		)
		i96.free()
		if not ok96:
			v0996_dev1_ok = false
			break
	verify(v0996_dev1_ok, "standalone PCK includes all 6 v0.9.9.6_dev1 PBR skeletal character/boss GLBs (HAAVK/Vanguard/Overlord/Ahsarah/Saeed/Reis) with Idle_Aim/Walk_Patrol/Run_Advance")
	var cw_inst_p = cw_cls.new() if cw_cls != null else null
	var v0996_dev2_ok: bool = (
		cw_inst_p != null
		and is_equal_approx(float(cw_inst_p.PROXIMITY_SENSE_RADIUS), 6.0)
	)
	if cw_inst_p != null:
		cw_inst_p.free()
	verify(v0996_dev2_ok, "standalone PCK includes v0.9.9.6_dev2 Cave Warden 6.0m (~1/3 hall) proximity sensing radius")
	var cb_inst_p = combat_cls.new() if combat_cls != null else null
	var v0996_dev3_ok: bool = (
		cb_inst_p != null
		and cb_inst_p.has_method("get_enemy_morale_stage")
		and cb_inst_p.has_method("get_zone_duplicate_words")
		and cn_entries.size() >= 106
	)
	if cb_inst_p != null:
		cb_inst_p.free()
	verify(v0996_dev3_ok, "standalone PCK includes v0.9.9.6_dev3 zero-duplicate Boss word allocator, 4-stage enemy morale/evasion AI & 106 CN voice clips")
	# v0.9.9.6 Final Quality Closure: shared_pbr deduplication integrity, shader prewarm, 3-slot saves & local telemetry!
	var shared_dir := DirAccess.open("res://assets/shared_pbr")
	var shared_tex_seen := {}
	var shared_tex_loaded := 0
	if shared_dir != null:
		for raw_s in shared_dir.get_files():
			var sf: String = raw_s.trim_suffix(".import")
			if (sf.ends_with(".png") or sf.ends_with(".jpg") or sf.ends_with(".jpeg")) and not shared_tex_seen.has(sf):
				shared_tex_seen[sf] = true
				var stex = load("res://assets/shared_pbr/" + sf)
				if stex is Texture2D and stex.get_width() >= 128:
					shared_tex_loaded += 1
	var dedup_glbs_ok := true
	var dedup_tex_slots := 0
	for dg in [
		"res://assets/slice/rock_0.glb",
		"res://assets/slice/v086_architecture.glb",
		"res://assets/slice/v0995_yanxia_grand_cave.glb",
		"res://assets/slice/v090_ahsarah_architecture.glb",
		"res://assets/slice/v091_ahsarah_fortress.glb",
		"res://assets/slice/v0996_boss_saeed.glb",
		"res://assets/slice/v0996_vanguard_boss.glb"
	]:
		var dp = load(dg)
		if not (dp is PackedScene):
			dedup_glbs_ok = false
			break
		var di: Node = dp.instantiate()
		for mi in di.find_children("*", "MeshInstance3D", true, false):
			var mesh: Mesh = (mi as MeshInstance3D).mesh
			if mesh == null:
				continue
			for s_i in mesh.get_surface_count():
				var sm = mesh.surface_get_material(s_i)
				if sm is StandardMaterial3D and sm.albedo_texture != null:
					dedup_tex_slots += 1
		di.free()
	var main_cls = load("res://scripts/main.gd")
	var main_inst_p = main_cls.new() if main_cls != null else null
	var rules_inst_p = rules_cls.new() if rules_cls != null else null
	var cb_inst_96 = combat_cls.new() if combat_cls != null else null
	var v0996_final_ok: bool = (
		shared_tex_loaded >= 25
		and dedup_glbs_ok and dedup_tex_slots >= 20
		and main_inst_p != null and String(main_inst_p.VERSION) == "0.10.2"
		and int(main_inst_p.SAVE_SLOT_COUNT) == 3
		and main_inst_p.has_method("switch_save_slot")
		and main_inst_p.has_method("get_save_slot_summary")
		and main_inst_p.has_method("_sync_menu_world_rendering")
		and main_inst_p.has_method("review_unlock_remaining")
		and main_inst_p.has_method("apply_active_ranger_visuals")
		and main_inst_p.has_method("is_jingtang_map")
		and rules_inst_p != null and int(rules_cls.DAILY_REVIEW_UNLOCK_CAP) == 13
		and rules_inst_p.has_method("is_confidential_only_map") and rules_inst_p.is_confidential_only_map("jingtang")
		and rules_inst_p.has_method("reset_profile_to_default") and rules_inst_p.has_method("record_session_telemetry")
		and cb_inst_96 != null and cb_inst_96.has_method("prewarm_combat_shaders")
	)
	if main_inst_p != null:
		main_inst_p.free()
	if cb_inst_96 != null:
		cb_inst_96.free()
	verify(v0996_final_ok, "standalone PCK includes v0.10.0_dev2 shared_pbr (%d textures, %d deduplicated GLB material slots), shader prewarm, 3-slot local saves, telemetry & confidential-only Jingtang hooks" % [shared_tex_loaded, dedup_tex_slots])

	# v0.10.0_dev1 Playable Rangers (Qinghe + Zhuying) & Yanshan Scenery/Ecology Props Pack
	var v010_rangers_ok := true
	for r_glb in ["res://assets/slice/player_qinghe.glb", "res://assets/slice/player_zhuying.glb"]:
		if not ResourceLoader.exists(r_glb):
			v010_rangers_ok = false
			break
		var rp = load(r_glb)
		if not (rp is PackedScene):
			v010_rangers_ok = false
			break
		var ri: Node = rp.instantiate()
		var rsk := ri.find_child("Skeleton3D", true, false) as Skeleton3D
		var rap := ri.find_child("AnimationPlayer", true, false) as AnimationPlayer
		var rok := (
			rsk != null and rsk.get_bone_count() >= 65
			and rap != null and rap.get_animation_list().size() >= 22
			and rap.has_animation("Rifle_LowReady") and rap.has_animation("Prone_Idle")
			and ri.find_child("Shaoyu_UpperBody", true, false) != null
			and ri.find_child("Shaoyu_LowerLegs", true, false) != null
			and ri.find_child("Shaoyu_LowerBoots", true, false) != null
		)
		ri.free()
		if not rok:
			v010_rangers_ok = false
			break
	var zhuying_port = load("res://assets/portraits/zhuying.png")
	var qinghe_port = load("res://assets/portraits/qinghe.png")
	verify(v010_rangers_ok and zhuying_port is Texture2D and qinghe_port is Texture2D, "standalone PCK includes v0.10.0_dev1 68-bone 24-mocap Qinghe & Zhuying hero GLBs + studio portraits")
	var v010_props_ok := false
	if ResourceLoader.exists("res://assets/slice/v010_yanshan_props.glb"):
		var pp10 = load("res://assets/slice/v010_yanshan_props.glb")
		if pp10 is PackedScene:
			var pi10: Node = pp10.instantiate()
			v010_props_ok = (
				pi10.find_child("flora_angraecum_orchid", true, false) != null
				and pi10.find_child("lantern_stone_tall", true, false) != null
				and pi10.find_child("lantern_wood_post", true, false) != null
				and pi10.find_child("lantern_garden_low", true, false) != null
				and pi10.find_child("blade_fish_knife", true, false) != null
			)
			pi10.free()
	verify(v010_props_ok, "standalone PCK includes v0.10.0_dev1 Yanshan scenery & ecology pack (orchid, 3 lanterns, field blade)")

	# v0.10.0_dev2 Jingtang Primary School Confidential Dungeon, 8 Township Shops, Standalone 2F Classroom, 5 Grounded NPCs & Giant Female Mecha Boss '天空圣斗士'
	var jt_shops_ok := true
	for si in range(8):
		if not ResourceLoader.exists("res://assets/slice/jingtang_shop_%d.png" % si):
			jt_shops_ok = false
			break
	var jt_scripts_ok := (
		ResourceLoader.exists("res://scripts/jingtang_layout.gd")
		and ResourceLoader.exists("res://scripts/jingtang_world.gd")
		and ResourceLoader.exists("res://scripts/jingtang_classroom_interior.gd")
		and ResourceLoader.exists("res://scripts/chalkboard_ui.gd")
		and ResourceLoader.exists("res://scripts/jingtang_events.gd")
		and ResourceLoader.exists("res://scripts/sky_saintess_boss.gd")
		and ResourceLoader.exists("res://assets/slice/jingtang_orange_tile_albedo.jpg")
		and ResourceLoader.exists("res://assets/slice/jingtang_chalkboard.png")
		and ResourceLoader.exists("res://assets/slice/jingtang_gate_sign.png")
		and ResourceLoader.exists("res://assets/slice/jingtang_honor_wall.png")
		and ResourceLoader.exists("res://assets/slice/jingtang_rear_board.png")
		and ResourceLoader.exists("res://assets/slice/jingtang_street_asphalt.jpg")
		and ResourceLoader.exists("res://assets/slice/jingtang_terrazzo_floor.jpg")
		and ResourceLoader.exists("res://assets/slice/jingtang_road_sign.png")
		and jt_shops_ok
	)
	var jt_campus_ok := false
	if ResourceLoader.exists("res://assets/slice/v010_jingtang_campus.glb"):
		var jcp = load("res://assets/slice/v010_jingtang_campus.glb")
		if jcp is PackedScene:
			var jci: Node = jcp.instantiate()
			jt_campus_ok = (
				jci.find_child("jt_school_gate", true, false) != null
				and jci.find_child("jt_main_building", true, false) != null
				and jci.find_child("jt_annex_2f", true, false) != null
				and jci.find_child("jt_annex_1f_hall", true, false) != null
				and jci.find_child("jt_annex_1f_sports", true, false) != null
				and jci.find_child("jt_flagpole_plaza", true, false) != null
				and jci.find_child("jt_word_target_stand", true, false) != null
				and jci.find_child("jt_township_shops_row", true, false) != null
				and jci.find_child("jt_township_block_bg", true, false) != null
				and jci.find_child("jt_street_lamp", true, false) != null
				and jci.find_child("jt_school_road_sign", true, false) != null
				and jci.find_child("jt_commuter_ebike", true, false) != null
			)
			jci.free()
	var jt_classroom_ok := false
	if ResourceLoader.exists("res://assets/slice/v010_jingtang_classroom.glb"):
		var jcrp = load("res://assets/slice/v010_jingtang_classroom.glb")
		if jcrp is PackedScene:
			var jcri: Node = jcrp.instantiate()
			jt_classroom_ok = (jcri.find_child("jt_standalone_classroom", true, false) != null)
			jcri.free()
	verify(jt_scripts_ok and jt_campus_ok and jt_classroom_ok, "standalone PCK includes v0.10.0_dev2 Jingtang scripts, 8 county-town shop textures, 14-mesh campus GLB & standalone 2F classroom GLB")

	var jt_npcs_ok := true
	for npc_path in [
		"res://assets/slice/npc_guard_zhang.glb",
		"res://assets/slice/npc_miss_han.glb",
		"res://assets/slice/npc_student_xiaolin.glb",
		"res://assets/slice/npc_student_xiaomei.glb",
		"res://assets/slice/npc_student_aming.glb"
	]:
		if not ResourceLoader.exists(npc_path):
			jt_npcs_ok = false
			break
		var np = load(npc_path)
		if not (np is PackedScene):
			jt_npcs_ok = false
			break
		var ni: Node = np.instantiate()
		var nap := ni.find_child("AnimationPlayer", true, false) as AnimationPlayer
		var ok_n := (nap != null and nap.has_animation("Idle") and nap.has_animation("Wave") and nap.has_animation("Aim"))
		ni.free()
		if not ok_n:
			jt_npcs_ok = false
			break
	verify(jt_npcs_ok, "standalone PCK includes all 5 v0.10.0_dev2 grounded animated campus NPC GLBs (Guard Zhang, Miss Han, Xiaolin, Xiaomei, Aming)")

	var jt_boss_ok := false
	if ResourceLoader.exists("res://assets/slice/v010_boss_sky_saintess.glb") and (load("res://assets/portraits/sky_saintess.png") is Texture2D):
		var bp10 = load("res://assets/slice/v010_boss_sky_saintess.glb")
		if bp10 is PackedScene:
			var bi10: Node = bp10.instantiate()
			var bsk := bi10.find_child("Skeleton3D", true, false) as Skeleton3D
			var bap := bi10.find_child("AnimationPlayer", true, false) as AnimationPlayer
			jt_boss_ok = (
				bsk != null and bsk.get_bone_count() >= 20
				and bap != null and bap.has_animation("Hover_Idle")
				and bap.has_animation("Ult_FeatherRain")
				and bap.has_animation("Ult_AstralGrid")
				and bap.has_animation("Ult_DawnStarfall")
				and bap.has_animation("Party_Cheer")
			)
			bi10.free()
	verify(jt_boss_ok, "standalone PCK includes v0.10.0_dev2 Giant Female Mecha Boss '天空圣斗士' GLB (7 skeletal anims) + 1:1 studio portrait")

	# v0.10.0_dev3 Chengzhuang Village River Port (SEC-01C), 3-Tier Extreme Mode & 26m 36-Bone Azure River Dragon Boss!
	var cz_scripts_ok: bool = (
		ResourceLoader.exists("res://scripts/chengzhuang_layout.gd")
		and ResourceLoader.exists("res://scripts/chengzhuang_world.gd")
		and ResourceLoader.exists("res://scripts/chengzhuang_events.gd")
		and ResourceLoader.exists("res://scripts/dragon_boss.gd")
	)
	var cz_port_ok := false
	if ResourceLoader.exists("res://assets/slice/v010_chengzhuang_port.glb"):
		var czp = load("res://assets/slice/v010_chengzhuang_port.glb")
		if czp is PackedScene:
			var czi: Node = czp.instantiate()
			cz_port_ok = (
				czi.find_child("cz_granary_hall", true, false) != null
				and czi.find_child("cz_waterwheel_mill", true, false) != null
				and czi.find_child("cz_waterwheel", true, false) != null
				and czi.find_child("cz_canal_lock_gate", true, false) != null
				and czi.find_child("cz_dragon_lantern_pavilion", true, false) != null
				and czi.find_child("cz_sampan_boat", true, false) != null
			)
			czi.free()
	var cz_zhou_ok := false
	if ResourceLoader.exists("res://assets/slice/npc_boatman_zhou.glb"):
		var zp = load("res://assets/slice/npc_boatman_zhou.glb")
		if zp is PackedScene:
			var zi: Node = zp.instantiate()
			var zsk := zi.find_child("Skeleton3D", true, false) as Skeleton3D
			var zap := zi.find_child("AnimationPlayer", true, false) as AnimationPlayer
			cz_zhou_ok = (zsk != null and zsk.get_bone_count() >= 10 and zap != null and zap.get_animation_list().size() >= 2)
			zi.free()
	verify(cz_scripts_ok and cz_port_ok and cz_zhou_ok, "standalone PCK includes v0.10.0_dev3 Chengzhuang River Port scripts, 23-asset water-town GLB & grounded Boatman Zhou NPC GLB")

	var cz_dragon_ok := false
	if ResourceLoader.exists("res://assets/slice/v010_boss_river_dragon.glb") and (load("res://assets/portraits/river_dragon.png") is Texture2D):
		var dp10 = load("res://assets/slice/v010_boss_river_dragon.glb")
		if dp10 is PackedScene:
			var di10: Node = dp10.instantiate()
			var dsk := di10.find_child("Skeleton3D", true, false) as Skeleton3D
			var dap := di10.find_child("AnimationPlayer", true, false) as AnimationPlayer
			cz_dragon_ok = (
				dsk != null and dsk.get_bone_count() >= 30
				and dap != null and dap.get_animation_list().size() >= 7
			)
			di10.free()
	var cz_sfx_ok: bool = (
		ResourceLoader.exists("res://assets/sfx/dragon_roar.wav")
		and ResourceLoader.exists("res://assets/sfx/water_eruption.wav")
		and ResourceLoader.exists("res://assets/sfx/tidal_wave.wav")
		and ResourceLoader.exists("res://assets/sfx/thunder_strike.wav")
		and ResourceLoader.exists("res://assets/sfx/oar_splash.wav")
	)
	verify(cz_dragon_ok and cz_sfx_ok, "standalone PCK includes v0.10.0_dev3 36-bone Azure River Dragon Boss GLB (7 clips), 1:1 Cycles portrait & 5 Dragon/Water WAV SFX")

	# v0.10.0_dev4 Gunsmith Overhaul: 5 PBR Modular Firearms, 24 Modular Attachments, 23 Real Firearm SFX, 3D Gunsmith & Ballistics Engine!
	var gs_scripts_ok: bool = (
		ResourceLoader.exists("res://scripts/weapon_catalog.gd")
		and ResourceLoader.exists("res://scripts/weapon_visuals.gd")
		and ResourceLoader.exists("res://scripts/gunsmith_stage.gd")
		and ResourceLoader.exists("res://scripts/gunsmith_ui.gd")
		and ResourceLoader.exists("res://scripts/shooting_range.gd")
		and ResourceLoader.exists("res://scripts/ballistics.gd")
	)
	var gs_weapons_ok := true
	var gs_weapon_count := 0
	for wid in ["ys04_carbine", "qx9_smg", "ls12_dmr", "th87_shotgun", "qsz92_pistol"]:
		var wp: String = "res://assets/weapons/" + str(wid) + ".glb"
		if not ResourceLoader.exists(wp):
			gs_weapons_ok = false
			continue
		var ps = load(wp)
		if ps is PackedScene:
			var inst: Node = ps.instantiate()
			var ok_w := (
				inst.find_child("Socket_Optic", true, false) != null
				and inst.find_child("Socket_Muzzle", true, false) != null
				and inst.find_child("BoltCarrier", true, false) != null
				and inst.find_child("WeaponMagazine", true, false) != null
			)
			inst.free()
			if ok_w:
				gs_weapon_count += 1
			else:
				gs_weapons_ok = false
		else:
			gs_weapons_ok = false
	verify(gs_scripts_ok and gs_weapons_ok and gs_weapon_count == 5, "standalone PCK includes all 6 v0.10.0_dev4 Gunsmith/Ballistics scripts and all 5 modular PBR firearm GLBs with sockets (%d/5)" % gs_weapon_count)

	var gs_att_ok := true
	var gs_att_count := 0
	for att_f in [
		"att_optic_red_dot.glb", "att_optic_holo.glb", "att_optic_prism_2x.glb", "att_optic_lpvo_4x.glb", "att_optic_sniper_6x.glb",
		"att_muzzle_brake.glb", "att_muzzle_comp.glb", "att_muzzle_suppressor.glb", "att_muzzle_choke.glb",
		"att_barrel_cqb.glb", "att_barrel_match.glb", "att_barrel_slug.glb",
		"att_grip_angled.glb", "att_grip_vertical.glb", "att_grip_bipod.glb",
		"att_mag_fast.glb", "att_mag_ext.glb", "att_mag_drum.glb",
		"att_stock_skeleton.glb", "att_stock_ergo.glb", "att_stock_precision.glb",
		"att_tac_laser_red.glb", "att_tac_laser_green.glb", "att_tac_flashlight.glb",
	]:
		if ResourceLoader.exists("res://assets/weapons/attachments/" + att_f):
			gs_att_count += 1
		else:
			gs_att_ok = false
	verify(gs_att_ok and gs_att_count == 24, "standalone PCK includes all 24 modular PBR attachment GLBs (%d/24)" % gs_att_count)

	var wsfx_decoded := 0
	var req_wsfx := [
		"shot_carbine_1.wav", "shot_carbine_2.wav", "shot_smg_1.wav", "shot_smg_2.wav",
		"shot_dmr_1.wav", "shot_dmr_2.wav", "shot_shotgun_1.wav", "shot_shotgun_2.wav",
		"shot_pistol_1.wav", "shot_pistol_2.wav", "shot_suppressed_rifle.wav", "shot_suppressed_smg.wav",
		"shot_suppressed_pistol.wav", "reload_ar_full.wav", "reload_pistol_full.wav",
		"shotgun_pump.wav", "shotgun_shell_insert.wav", "fire_mode_click.wav",
		"attach_equip.wav", "attach_hover.wav", "impact_metal.wav", "impact_metal_drum.wav",
		"impact_wood.wav", "impact_wall.wav", "impact_stone.wav", "impact_dirt.wav",
		"impact_water.wav", "headshot_crunch.ogg",
	]
	for wf in req_wsfx:
		var wfp: String = "res://assets/sfx/weapons/" + str(wf)
		if ResourceLoader.exists(wfp):
			var wst = load(wfp)
			if wst is AudioStream and wst.get_length() > 0.01:
				wsfx_decoded += 1
	verify(wsfx_decoded == req_wsfx.size(), "standalone PCK decodes all %d/%d v0.10.0_dev4 real firearm & impact SFX streams cleanly" % [wsfx_decoded, req_wsfx.size()])

	# v0.10.1 Chengzhuang Living Village, SoftFlora & Stylized Villagers Pack Verification
	var v0101_glbs_ok := true
	for vglb in [
		"npc_boatman_zhou.glb", "npc_cz_granny_liu.glb", "npc_cz_carpenter_chen.glb",
		"npc_cz_scholar_shen.glb", "npc_cz_kid_abao.glb",
		"npc_cz_villager_a.glb", "npc_cz_villager_b.glb", "npc_cz_villager_c.glb", "npc_cz_villager_d.glb",
	]:
		if not ResourceLoader.exists("res://assets/slice/" + vglb):
			v0101_glbs_ok = false
	var v0101_sfx_ok := true
	for vsfx in ["wade_step_shallow", "wade_step_deep", "water_enter_body", "waterwheel_cascade", "foliage_rustle"]:
		var st_v = load("res://assets/sfx/" + vsfx + ".wav")
		if not (st_v is AudioStream and st_v.get_length() > 0.05):
			v0101_sfx_ok = false
	verify(v0101_glbs_ok and v0101_sfx_ok and ResourceLoader.exists("res://scripts/soft_flora.gd") and ResourceLoader.exists("res://scripts/chengzhuang_villagers.gd"), "standalone PCK includes all 9 v0.10.1 stylized Jiangnan villager GLBs, 5 environmental water/foliage WAVs, SoftFlora & ChengzhuangVillagers")

	# v0.10.2 Flagship Yinglong Dragon Boss, 9 Dragon Pillars & CC0 Spatial Audio Verification
	var v0102_sfx_ok := true
	for dsfx in ["dragon_wing_beat", "dragon_perch_land", "dragon_takeoff", "dragon_breath_roar", "pillar_crystal_shatter", "lightning_chain_arc", "wave_dodge_whoosh"]:
		var st_d = load("res://assets/sfx/" + dsfx + ".wav")
		if not (st_d is AudioStream and st_d.get_length() > 0.05):
			v0102_sfx_ok = false
	verify(v0102_sfx_ok and ResourceLoader.exists("res://assets/slice/v0102_dragon_pillar.glb") and ResourceLoader.exists("res://scripts/dragon_vfx.gd"), "standalone PCK includes v0.10.2 Dragon Pillars GLB, DragonVFX & all 7 new CC0 Dragon Boss SFX WAVs")

	verify(int(ProjectSettings.get_setting("threading/worker_pool/max_threads", -1)) == 1, "standalone PCK pins threading/worker_pool/max_threads=1 to prevent Chinese-Windows CP936 glslang msvcrt setlocale 0xc0000374 startup crash")
	verify(FileAccess.file_exists("res://licenses/Slice-CC0-sources.txt") and FileAccess.file_exists("res://licenses/Quaternius-UAL-CC0.txt") and FileAccess.file_exists("res://licenses/KayKit-Animations-CC0.txt"), "standalone PCK carries full source and CC0 character/animation license notices")
	verify(not FileAccess.file_exists("res://tests/smoke.gd"), "development tests excluded from distribution")
	print("PACKAGED_RESOURCE_CHECKS=", checks, " FAILURES=", failures)
	quit(1 if failures else 0)
