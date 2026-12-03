extends Node3D
## Yanshan Force v0.10.0_dev2 — Jingtang Primary School 7-Star Campus Storyline, NPCs,
## Stairwell -> Separately Loaded 2F Classroom Interior, Listening Drill, Shooting Race & Ambushes!
##
## Complete 7-Star Campus Quest Chain (every completed star grants tangible Boss Raid buffs!):
##   1) Q1 热心星徽 — Gatehouse Guard Uncle Zhang (1.72m): Find 3 English-labeled Lost Items on Front Street & Plaza
##   2) Q2 博学星徽 — Standalone 2F Classroom Monitor Xiaolin (1.34m): 3-Round Interactive Green Chalkboard
##   3) Q3 聪耳星徽 — Standalone 2F Classroom English Rep Xiaomei (1.32m): 5-Word Pure Listening Lightning Drill
##   4) Q4 疾风星徽 — West Playground Classmate Aming (1.36m): 60s Head-to-Head Word Shooting Race
##   5) Q5 护校星徽 — Campus Security Patrol: Repel all 3 Aggressive Confidential Mistbound Ambush Squads
##   6) Q6 探索星徽 — Bilingual Campus & Streetfront Lore: Solve all 4 Campus/Street English Clues
##   7) Q7 圣辉金星 — Flagpole Plaza Miss Han (1.74m): Giant Female Mecha Boss「天空圣斗士」4-Phase Raid!

const JingtangLayout = preload("res://scripts/jingtang_layout.gd")
const ChalkboardUI = preload("res://scripts/chalkboard_ui.gd")
const ClassroomInterior = preload("res://scripts/jingtang_classroom_interior.gd")

const HIT_LAYER := 128  # Dedicated bit 7 for Playground Shooting Race Targets!
const RACE_DURATION := 60.0
const RACE_WIN_GOAL := 8
const LISTENING_GOAL := 5

const NPC_GUARD_ZHANG_GLB := "res://assets/slice/npc_guard_zhang.glb"
const NPC_MISS_HAN_GLB := "res://assets/slice/npc_miss_han.glb"
const NPC_AMING_GLB := "res://assets/slice/npc_student_aming.glb"
const CAMPUS_GLB := "res://assets/slice/v010_jingtang_campus.glb"

var game
var map_enabled: bool = false
var rng := RandomNumberGenerator.new()

# Separately Loaded Standalone 2F Classroom Space Manager!
var classroom_interior: ClassroomInterior = null
var in_classroom: bool = false

# 7-Star Campus Storyline Quest State
var quest_lost_found: bool = false     # Q1: 热心星徽 (Uncle Zhang 3 lost school items on Front Street & Plaza)
var lost_items_found: Dictionary = {}  # id -> bool
var badge_chalkboard: bool = false     # Q2: 博学星徽 (2F Classroom Xiaolin Chalkboard)
var quest_listening: bool = false      # Q3: 聪耳星徽 (2F Classroom Xiaomei 5-Word Pure Listening Drill)
var badge_race: bool = false           # Q4: 疾风星徽 (West Playground Aming 60s Shooting Race)
var badge_ambush: bool = false         # Q5: 护校星徽 (3 Aggressive Confidential Mistbound Ambush Squads)
var ambush_crates_claimed: Dictionary = {}  # z_idx -> bool
var quest_lore: bool = false           # Q6: 探索星徽 (4 Campus/Streetfront Bilingual Clues)
var lore_solved_ids: Dictionary = {}   # explore_id -> bool

# 3D NPCs & Interactables
var npc_nodes: Dictionary = {}         # id -> {root, inst, anim, pos, label}
var interact_anchors: Array = []       # Outdoor campus anchors
var lost_item_nodes: Dictionary = {}   # id -> Node3D
var stolen_crate_nodes: Array = []     # Glowing Mistbound stolen supply crates at 3 ambush zones

# Playground Shooting Race State
var race_active: bool = false
var race_time_left: float = 0.0
var race_player_score: int = 0
var race_aming_score: int = 0
var race_streak: int = 0
var race_aming_cd: float = 4.0
var race_question: Dictionary = {}
var race_choices: Array = []
var race_correct_idx: int = 0
var race_targets: Array = []           # [{root, area, label, mat, x}]
var race_target_root: Node3D = null
var race_tracer_fx: Array = []

# Xiaomei 5-Question Pure Listening Lightning Drill UI State
var listen_overlay: Control = null
var listen_title_lbl: Label = null
var listen_progress_lbl: Label = null
var listen_status_lbl: Label = null
var listen_btns: Array = []
var listen_active: bool = false
var listen_round: int = 0
var listen_correct_cnt: int = 0
var listen_word: Dictionary = {}
var listen_choices: Array = []
var listen_correct_idx: int = 0

# Detailed [J] 7-Star Quest Log Modal
var quest_log_overlay: Control = null
var quest_log_body: Label = null

# UI Overlays (owned cleanly on game.ui / game.hud)
var chalkboard_ui: ChalkboardUI = null
var quest_panel: PanelContainer = null
var quest_lbl: Label = null
var race_hud: PanelContainer = null
var race_score_lbl: Label = null
var race_prompt_lbl: Label = null
var dialogue_overlay: Control = null
var dialogue_title_lbl: Label = null
var dialogue_body_lbl: Label = null
var dialogue_btn_primary: Button = null
var dialogue_btn_secondary: Button = null
var dialogue_mode: String = ""
var transition_veil: ColorRect = null
var transition_lbl: Label = null
var transition_tween: Tween = null

func setup(main_game):
	game = main_game
	rng.randomize()
	classroom_interior = ClassroomInterior.new()
	classroom_interior.name = "JingtangClassroomInteriorHost"
	classroom_interior.setup(game, self)
	add_child(classroom_interior)
	_build_hud_and_dialogues()
	set_map_enabled(false)

func is_in_classroom() -> bool:
	return map_enabled and in_classroom and is_instance_valid(classroom_interior) and classroom_interior.is_loaded()

func set_map_enabled(on: bool):
	map_enabled = on
	visible = on
	if not on:
		_stop_race(false)
		close_dialogue()
		close_listening_drill()
		close_quest_log()
		if is_instance_valid(chalkboard_ui) and chalkboard_ui.is_open():
			chalkboard_ui.close_board()
		if is_instance_valid(classroom_interior):
			classroom_interior.unload_interior()
		in_classroom = false
		_clear_3d_props()
		if is_instance_valid(quest_panel):
			quest_panel.visible = false
		return
	_rebuild_3d_campus_entities()
	reset_for_run()

func reset_for_run():
	quest_lost_found = false
	lost_items_found.clear()
	badge_chalkboard = false
	quest_listening = false
	badge_race = false
	badge_ambush = false
	ambush_crates_claimed.clear()
	quest_lore = false
	lore_solved_ids.clear()
	in_classroom = false
	if is_instance_valid(classroom_interior):
		classroom_interior.unload_interior()
	_stop_race(false)
	close_dialogue()
	close_listening_drill()
	close_quest_log()
	if is_instance_valid(chalkboard_ui) and chalkboard_ui.is_open():
		chalkboard_ui.close_board()
	for lid in lost_item_nodes:
		var ln: Node3D = lost_item_nodes[lid]
		if is_instance_valid(ln):
			ln.visible = true
	for sc in stolen_crate_nodes:
		if is_instance_valid(sc):
			sc.visible = true
	_refresh_quest_hud()

func star_count() -> int:
	var boss_done: bool = is_instance_valid(game.sky_saintess) and game.sky_saintess.raid_victory
	return (
		(1 if quest_lost_found else 0)
		+ (1 if badge_chalkboard else 0)
		+ (1 if quest_listening else 0)
		+ (1 if badge_race else 0)
		+ (1 if badge_ambush else 0)
		+ (1 if quest_lore else 0)
		+ (1 if boss_done else 0)
	)

func badge_count() -> int:
	# Backwards-compatible helper used by tests & Miss Han's blessing summary
	return mini(3, (1 if badge_chalkboard else 0) + (1 if badge_race else 0) + (1 if badge_ambush else 0) + (1 if quest_lost_found else 0) + (1 if quest_listening else 0) + (1 if quest_lore else 0))

func _clear_3d_props():
	for ch in get_children():
		if ch == classroom_interior:
			continue
		ch.queue_free()
	npc_nodes.clear()
	interact_anchors.clear()
	lost_item_nodes.clear()
	stolen_crate_nodes.clear()
	race_targets.clear()
	race_target_root = null
	race_tracer_fx.clear()

func _auto_ground_npc_instance(inst: Node3D):
	## Runtime Double-Lock Grounding: ensures every instanced NPC's shoe soles sit strictly at local Y=0.000m!
	if not is_instance_valid(inst):
		return
	var skels := inst.find_children("*", "Skeleton3D", true, false)
	if not skels.is_empty():
		var sk := skels[0] as Skeleton3D
		if sk != null:
			var min_foot_y := 999.0
			for bi in sk.get_bone_count():
				var bn := sk.get_bone_name(bi).to_lower()
				if "toe" in bn or "foot" in bn:
					var bp: Vector3 = sk.transform * sk.get_bone_global_pose(bi).origin
					min_foot_y = minf(min_foot_y, bp.y)
			# Shoe sole is ~0.045m below toe/ankle joint; only shift if abnormally lifted (>0.15m) or buried (<-0.05m)
			if min_foot_y < 900.0 and (min_foot_y > 0.16 or min_foot_y < -0.04):
				inst.position.y -= (min_foot_y - 0.045)

func _spawn_skeletal_npc(npc_id: String, glb_path: String, world_pos: Vector3, title: String, sub: String, col: Color, default_anim: String = "Idle", label_y: float = 2.08) -> Node3D:
	var root := Node3D.new()
	root.name = "NPC_" + npc_id
	root.position = world_pos
	root.set_meta("jingtang_interact", npc_id)
	root.set_meta("jingtang_title", title)
	add_child(root)

	var packed = load(glb_path)
	var anim_p: AnimationPlayer = null
	var inst: Node3D = null
	if packed != null:
		inst = packed.instantiate() as Node3D
		if inst != null:
			root.add_child(inst)
			var aps := inst.find_children("*", "AnimationPlayer", true, false)
			if not aps.is_empty():
				anim_p = aps[0] as AnimationPlayer
				_play_npc_anim(anim_p, default_anim)
			_auto_ground_npc_instance(inst)

	var ring := MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 0.62
	rm.outer_radius = 0.72
	ring.mesh = rm
	ring.position = Vector3(0, 0.03, 0)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = col
	rmat.emission_enabled = true
	rmat.emission = col
	rmat.emission_energy_multiplier = 1.25
	ring.material_override = rmat
	root.add_child(ring)

	var lbl := Label3D.new()
	lbl.text = "%s\n%s" % [title, sub]
	lbl.font = game.font
	lbl.font_size = 34
	lbl.pixel_size = 0.0054
	lbl.modulate = col
	lbl.outline_size = 6
	lbl.outline_modulate = Color("101820")
	lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	lbl.position = Vector3(0, label_y, 0)
	lbl.visibility_range_end = 36.0
	root.add_child(lbl)

	# Solid capsule on LAYER_BULLET_PASS (2048): prevents player clipping while bullets pass cleanly through friendly campus NPCs!
	var npc_body := StaticBody3D.new()
	npc_body.name = "FriendlyCampusNPC_" + npc_id
	npc_body.collision_layer = 2048
	npc_body.add_to_group("solid_props")
	npc_body.add_to_group("friendly_npcs")
	var npc_col := CollisionShape3D.new()
	var npc_cap := CapsuleShape3D.new()
	npc_cap.radius = 0.34
	npc_cap.height = 1.36 if npc_id == "aming" else 1.68
	npc_col.shape = npc_cap
	npc_col.position = Vector3(0.0, npc_cap.height * 0.5, 0.0)
	npc_body.add_child(npc_col)
	root.add_child(npc_body)

	npc_nodes[npc_id] = {"root": root, "inst": inst, "anim": anim_p, "pos": world_pos, "label": lbl, "body": npc_body}
	interact_anchors.append(root)
	return root

func _play_npc_anim(ap: AnimationPlayer, anim_name: String):
	if not is_instance_valid(ap):
		return
	var chosen := ""
	for a in ap.get_animation_list():
		if a == anim_name or a.ends_with("/" + anim_name):
			chosen = a
			break
	if chosen == "" and not ap.get_animation_list().is_empty():
		chosen = ap.get_animation_list()[0]
	if chosen != "":
		var an := ap.get_animation(chosen)
		if an != null:
			an.loop_mode = Animation.LOOP_LINEAR
		if ap.current_animation != chosen:
			ap.play(chosen)

func _rebuild_3d_campus_entities():
	_clear_3d_props()

	# 1) Three Grounded Outdoor Campus NPCs (Adults ~1.72-1.74m vs 5th-Grader Aming 1.36m!)
	_spawn_skeletal_npc(
		"guard_zhang", NPC_GUARD_ZHANG_GLB, JingtangLayout.NPC_GUARD_ZHANG_POS,
		"门卫 · 张大叔", "按 [F] 接取【校门失物招领】任务（去校前街找失物）", Color("72dcff"), "Idle", 2.08
	)
	_spawn_skeletal_npc(
		"miss_han", NPC_MISS_HAN_GLB, JingtangLayout.NPC_MISS_HAN_POS,
		"★ 班主任 · 韩老师", "按 [F] 对话 / 开启【天空圣斗士】单词派对副本", Color("ffd86b"), "Wave", 2.12
	)
	_spawn_skeletal_npc(
		"aming", NPC_AMING_GLB, JingtangLayout.NPC_AMING_POS,
		"同学 · 阿明（五年级）", "按 [F] 参加【60秒操场单词射击比赛】", Color("6ce6ff"), "Idle", 1.72
	)

	# 2) Main Building 1F Left & Right Stairwell Portal Anchors (Enter Separately Loaded 2F Classroom!)
	for sw_spec in [
		["stairwell_west", "西楼梯间 · 前往二楼【五年级（1）班教室】", JingtangLayout.STAIRWELL_WEST_POS],
		["stairwell_east", "东楼梯间 · 前往二楼【五年级（1）班教室】", JingtangLayout.STAIRWELL_EAST_POS],
	]:
		var sw := Node3D.new()
		sw.name = str(sw_spec[0])
		sw.position = sw_spec[2]
		sw.set_meta("jingtang_interact", "stairwell_2f")
		sw.set_meta("jingtang_title", str(sw_spec[1]))
		add_child(sw)

		var ring := MeshInstance3D.new()
		var rm := TorusMesh.new()
		rm.inner_radius = 0.72
		rm.outer_radius = 0.84
		ring.mesh = rm
		ring.position = Vector3(0, 0.04, 0)
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = Color("5ef2b6")
		rmat.emission_enabled = true
		rmat.emission = Color("42e6a4")
		rmat.emission_energy_multiplier = 1.4
		ring.material_override = rmat
		sw.add_child(ring)

		var lbl := Label3D.new()
		lbl.text = "↑ 楼梯间入口 · 二楼五年级（1）班教室\n按 [F] 选择上楼进入独立教室空间"
		lbl.font = game.font
		lbl.font_size = 32
		lbl.pixel_size = 0.0052
		lbl.modulate = Color("8ef5c8")
		lbl.outline_size = 6
		lbl.outline_modulate = Color("0c2018")
		lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		lbl.position = Vector3(0, 2.25, 0)
		lbl.visibility_range_end = 22.0
		sw.add_child(lbl)
		interact_anchors.append(sw)

	# 3) Quest 1: 3 Glowing English-Labeled Lost School Items (on Front Street across crosswalk & Flagpole Plaza!)
	for item_d in JingtangLayout.LOST_ITEM_SPOTS:
		var lid := str(item_d.id)
		var lnode := Node3D.new()
		lnode.name = "LostItem_" + lid
		lnode.position = item_d.pos
		lnode.set_meta("jingtang_interact", "lost_item:" + lid)
		lnode.set_meta("jingtang_title", "拾取遗落物品 · %s（%s）" % [str(item_d.en), str(item_d.zh)])
		add_child(lnode)

		var bx := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.54, 0.34, 0.40) if lid == "lost_schoolbag" else Vector3(0.42, 0.16, 0.26)
		bx.mesh = bm
		bx.position = Vector3(0, bm.size.y * 0.5 + 0.04, 0)
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = Color("ffd454") if lid == "lost_pencilcase" else (Color("56d8ff") if lid == "lost_storybook" else Color("ff7854"))
		bmat.emission_enabled = true
		bmat.emission = bmat.albedo_color
		bmat.emission_energy_multiplier = 0.9
		bx.material_override = bmat
		lnode.add_child(bx)

		var ring := MeshInstance3D.new()
		var rm := TorusMesh.new()
		rm.inner_radius = 0.44
		rm.outer_radius = 0.52
		ring.mesh = rm
		ring.position = Vector3(0, 0.03, 0)
		ring.material_override = bmat
		lnode.add_child(ring)

		var lbl := Label3D.new()
		lbl.text = "🔎 同学失物：%s (%s)\n按 [F] 拾取归还张大叔" % [str(item_d.en), str(item_d.zh)]
		lbl.font = game.font
		lbl.font_size = 30
		lbl.pixel_size = 0.0050
		lbl.modulate = Color("fff2a8")
		lbl.outline_size = 6
		lbl.outline_modulate = Color("1e1808")
		lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		lbl.position = Vector3(0, 1.15, 0)
		lbl.visibility_range_end = 28.0
		lnode.add_child(lbl)

		lost_item_nodes[lid] = lnode
		interact_anchors.append(lnode)

	# 4) 3 Glowing Mistbound Stolen Party Supply Crates across East Court + Rear Lab + Rear Sports Annex
	var stolen_specs := [
		["失窃的篮球场派对饮料箱", Vector3(31.0, 0.0, 14.5)],
		["失窃的实验楼英语教具箱", Vector3(-16.0, 0.0, -25.8)],
		["失窃的东角器材室金杯箱", Vector3(26.5, 0.0, -21.5)],
	]
	for i in stolen_specs.size():
		var sc := Node3D.new()
		sc.name = "StolenPartyBox_%d" % i
		sc.position = stolen_specs[i][1]
		add_child(sc)
		var bx := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.15, 0.78, 0.85)
		bx.mesh = bm
		bx.position = Vector3(0, 0.39, 0)
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = Color("e87836")
		bmat.emission_enabled = true
		bmat.emission = Color("ff9238")
		bmat.emission_energy_multiplier = 0.65
		bx.material_override = bmat
		sc.add_child(bx)
		var lbl := Label3D.new()
		lbl.text = "⚠ 雾隐帮正试图抢夺：%s" % str(stolen_specs[i][0])
		lbl.font = game.font
		lbl.font_size = 28
		lbl.pixel_size = 0.0052
		lbl.modulate = Color("ffb86b")
		lbl.outline_size = 5
		lbl.outline_modulate = Color("281008")
		lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		lbl.position = Vector3(0, 1.45, 0)
		lbl.visibility_range_end = 34.0
		sc.add_child(lbl)
		stolen_crate_nodes.append(sc)

	# 5) Playground Shooting Race 4 Target Stands
	_build_race_target_stands()

func _build_race_target_stands():
	race_target_root = Node3D.new()
	race_target_root.name = "PlaygroundRaceTargets"
	add_child(race_target_root)
	race_targets.clear()

	var stand_mesh: Mesh = null
	if is_instance_valid(game.landscape) and game.landscape.has_method("_extract_mesh"):
		stand_mesh = game.landscape._extract_mesh(CAMPUS_GLB, "jt_word_target_stand")

	for i in JingtangLayout.SHOOTING_TARGETS_X.size():
		var tx: float = float(JingtangLayout.SHOOTING_TARGETS_X[i])
		var tnode := Node3D.new()
		tnode.position = Vector3(tx, 0.0, JingtangLayout.SHOOTING_TARGETS_Z)
		race_target_root.add_child(tnode)

		if stand_mesh != null:
			var sm := MeshInstance3D.new()
			sm.mesh = stand_mesh
			tnode.add_child(sm)

		var board := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.66, 1.14, 0.14)
		board.mesh = bm
		board.position = Vector3(0, 1.42, 0.06)
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = Color("194058")
		bmat.emission_enabled = true
		bmat.emission = Color("1a4c6b")
		bmat.emission_energy_multiplier = 0.45
		board.material_override = bmat
		tnode.add_child(board)

		var lbl := Label3D.new()
		lbl.text = "WORD %d" % (i + 1)
		lbl.font = game.font
		lbl.font_size = 54
		lbl.pixel_size = 0.0068
		lbl.modulate = Color("fff8dc")
		lbl.outline_size = 8
		lbl.outline_modulate = Color("0c1c2c")
		lbl.position = Vector3(0, 1.44, 0.15)
		tnode.add_child(lbl)

		var area := Area3D.new()
		area.collision_layer = 0
		area.collision_mask = 0
		area.set_meta("jingtang_race_target", i)
		var cs := CollisionShape3D.new()
		var shp := BoxShape3D.new()
		shp.size = Vector3(1.85, 1.35, 0.45)
		cs.shape = shp
		cs.position = Vector3(0, 1.42, 0.06)
		area.add_child(cs)
		tnode.add_child(area)

		race_targets.append({"root": tnode, "area": area, "label": lbl, "mat": bmat, "x": tx})

func _style_box(bg: Color, border: Color, bw: int = 2, r: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(r)
	return sb

func _build_hud_and_dialogues():
	# 1) Classroom 3-Round Chalkboard UI
	chalkboard_ui = ChalkboardUI.new()
	chalkboard_ui.setup(game)
	chalkboard_ui.board_completed.connect(_on_chalkboard_completed)
	game.ui.add_child(chalkboard_ui)

	# 2) Compact Uncluttered 7-Star Campus Quest Tracker (top-left below radar)
	quest_panel = PanelContainer.new()
	quest_panel.position = Vector2(18, 226)
	quest_panel.custom_minimum_size = Vector2(296, 0)
	var qsb := _style_box(Color(0.08, 0.12, 0.16, 0.84), Color("f08c46"), 1, 8)
	qsb.border_width_left = 4
	qsb.content_margin_left = 12
	qsb.content_margin_right = 12
	qsb.content_margin_top = 8
	qsb.content_margin_bottom = 8
	quest_panel.add_theme_stylebox_override("panel", qsb)
	quest_panel.visible = false
	game.hud.add_child(quest_panel)

	quest_lbl = Label.new()
	quest_lbl.add_theme_font_override("font", game.font)
	quest_lbl.add_theme_font_size_override("font_size", 13)
	quest_lbl.add_theme_color_override("font_color", Color("fff4e0"))
	quest_panel.add_child(quest_lbl)

	# 3) Playground Shooting Race Live Scoreboard HUD
	race_hud = PanelContainer.new()
	race_hud.anchor_left = 0.28
	race_hud.anchor_right = 0.72
	race_hud.anchor_top = 0.02
	race_hud.anchor_bottom = 0.02
	race_hud.offset_top = 6
	race_hud.offset_bottom = 112
	var rsb := _style_box(Color(0.06, 0.13, 0.22, 0.98), Color("52d4ff"), 3, 10)
	rsb.content_margin_left = 16
	rsb.content_margin_right = 16
	rsb.content_margin_top = 8
	rsb.content_margin_bottom = 8
	race_hud.add_theme_stylebox_override("panel", rsb)
	race_hud.visible = false
	game.hud.add_child(race_hud)

	var rv := VBoxContainer.new()
	rv.alignment = BoxContainer.ALIGNMENT_CENTER
	rv.add_theme_constant_override("separation", 4)
	race_hud.add_child(rv)

	race_score_lbl = Label.new()
	race_score_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	race_score_lbl.add_theme_font_override("font", game.font)
	race_score_lbl.add_theme_font_size_override("font_size", 18)
	race_score_lbl.add_theme_color_override("font_color", Color("ffd86b"))
	rv.add_child(race_score_lbl)

	race_prompt_lbl = Label.new()
	race_prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	race_prompt_lbl.add_theme_font_override("font", game.font)
	race_prompt_lbl.add_theme_font_size_override("font_size", 24)
	race_prompt_lbl.add_theme_color_override("font_color", Color("ffffff"))
	rv.add_child(race_prompt_lbl)

	# 4) Campus Dialogue / Stairwell Floor-Selector Modal
	dialogue_overlay = Control.new()
	dialogue_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	dialogue_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	dialogue_overlay.visible = false
	game.ui.add_child(dialogue_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.05, 0.09, 0.70)
	dialogue_overlay.add_child(dim)

	var box := PanelContainer.new()
	box.anchor_left = 0.20
	box.anchor_right = 0.80
	box.anchor_top = 0.22
	box.anchor_bottom = 0.78
	var dsb := _style_box(Color(0.09, 0.13, 0.19, 0.96), Color("f4b850"), 3, 12)
	dsb.content_margin_left = 26
	dsb.content_margin_right = 26
	dsb.content_margin_top = 22
	dsb.content_margin_bottom = 22
	box.add_theme_stylebox_override("panel", dsb)
	dialogue_overlay.add_child(box)

	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 14)
	box.add_child(dv)

	dialogue_title_lbl = Label.new()
	dialogue_title_lbl.add_theme_font_override("font", game.font)
	dialogue_title_lbl.add_theme_font_size_override("font_size", 25)
	dialogue_title_lbl.add_theme_color_override("font_color", Color("ffd86b"))
	dv.add_child(dialogue_title_lbl)

	dialogue_body_lbl = Label.new()
	dialogue_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dialogue_body_lbl.add_theme_font_override("font", game.font)
	dialogue_body_lbl.add_theme_font_size_override("font_size", 17)
	dialogue_body_lbl.add_theme_color_override("font_color", Color("e8f2f8"))
	dv.add_child(dialogue_body_lbl)

	var bh := HBoxContainer.new()
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	bh.add_theme_constant_override("separation", 18)
	dv.add_child(bh)

	dialogue_btn_primary = Button.new()
	dialogue_btn_primary.custom_minimum_size = Vector2(310, 48)
	dialogue_btn_primary.add_theme_font_override("font", game.font)
	dialogue_btn_primary.add_theme_font_size_override("font_size", 17)
	dialogue_btn_primary.add_theme_stylebox_override("normal", _style_box(Color("1f5d42"), Color("6ae3a8"), 2, 8))
	dialogue_btn_primary.pressed.connect(_on_dialogue_primary)
	bh.add_child(dialogue_btn_primary)

	dialogue_btn_secondary = Button.new()
	dialogue_btn_secondary.custom_minimum_size = Vector2(200, 48)
	dialogue_btn_secondary.add_theme_font_override("font", game.font)
	dialogue_btn_secondary.add_theme_font_size_override("font_size", 17)
	dialogue_btn_secondary.add_theme_stylebox_override("normal", _style_box(Color("1e2c3a"), Color("7092a8"), 2, 8))
	dialogue_btn_secondary.pressed.connect(close_dialogue)
	bh.add_child(dialogue_btn_secondary)

	# 5) English Rep Xiaomei 5-Word Pure Listening Lightning Drill Modal (Quest 3!)
	listen_overlay = Control.new()
	listen_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	listen_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	listen_overlay.visible = false
	game.ui.add_child(listen_overlay)

	var ldim := ColorRect.new()
	ldim.set_anchors_preset(Control.PRESET_FULL_RECT)
	ldim.color = Color(0.03, 0.07, 0.11, 0.78)
	listen_overlay.add_child(ldim)

	var lbox := PanelContainer.new()
	lbox.anchor_left = 0.22
	lbox.anchor_right = 0.78
	lbox.anchor_top = 0.18
	lbox.anchor_bottom = 0.82
	var lsb := _style_box(Color(0.08, 0.16, 0.24, 0.98), Color("62dcff"), 3, 14)
	lsb.content_margin_left = 28
	lsb.content_margin_right = 28
	lsb.content_margin_top = 22
	lsb.content_margin_bottom = 22
	lbox.add_theme_stylebox_override("panel", lsb)
	listen_overlay.add_child(lbox)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 12)
	lbox.add_child(lv)

	listen_title_lbl = Label.new()
	listen_title_lbl.text = "🎧 英语课代表小美 · 教室听音闪电战"
	listen_title_lbl.add_theme_font_override("font", game.font)
	listen_title_lbl.add_theme_font_size_override("font_size", 24)
	listen_title_lbl.add_theme_color_override("font_color", Color("7ce8ff"))
	lv.add_child(listen_title_lbl)

	listen_progress_lbl = Label.new()
	listen_progress_lbl.add_theme_font_override("font", game.font)
	listen_progress_lbl.add_theme_font_size_override("font_size", 17)
	listen_progress_lbl.add_theme_color_override("font_color", Color("ffe082"))
	lv.add_child(listen_progress_lbl)

	var speak_btn := Button.new()
	speak_btn.text = "🔊 点击重播标准英语读音"
	speak_btn.custom_minimum_size = Vector2(260, 42)
	speak_btn.add_theme_font_override("font", game.font)
	speak_btn.add_theme_font_size_override("font_size", 16)
	speak_btn.add_theme_stylebox_override("normal", _style_box(Color("1c4c6a"), Color("6ce6ff"), 2, 8))
	speak_btn.pressed.connect(func():
		if listen_word.has("english"):
			game.speak_english(str(listen_word.english))
	)
	lv.add_child(speak_btn)

	listen_btns.clear()
	for i in 4:
		var ob := Button.new()
		ob.custom_minimum_size = Vector2(0, 44)
		ob.add_theme_font_override("font", game.font)
		ob.add_theme_font_size_override("font_size", 18)
		ob.add_theme_stylebox_override("normal", _style_box(Color("142a3a"), Color("5ea8cc"), 2, 8))
		ob.pressed.connect(_on_listening_choice.bind(i))
		lv.add_child(ob)
		listen_btns.append(ob)

	listen_status_lbl = Label.new()
	listen_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	listen_status_lbl.add_theme_font_override("font", game.font)
	listen_status_lbl.add_theme_font_size_override("font_size", 15)
	listen_status_lbl.add_theme_color_override("font_color", Color("d2f0e6"))
	lv.add_child(listen_status_lbl)

	var lclose := Button.new()
	lclose.text = "退出听音挑战 [Esc]"
	lclose.custom_minimum_size = Vector2(180, 38)
	lclose.add_theme_font_override("font", game.font)
	lclose.add_theme_font_size_override("font_size", 15)
	lclose.add_theme_stylebox_override("normal", _style_box(Color("26323e"), Color("7a94a8"), 1, 8))
	lclose.pressed.connect(close_listening_drill)
	lv.add_child(lclose)

	# 6) Detailed [J] 7-Star Campus Quest Log Modal
	quest_log_overlay = Control.new()
	quest_log_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	quest_log_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	quest_log_overlay.visible = false
	game.ui.add_child(quest_log_overlay)

	var qdim := ColorRect.new()
	qdim.set_anchors_preset(Control.PRESET_FULL_RECT)
	qdim.color = Color(0.03, 0.05, 0.09, 0.72)
	quest_log_overlay.add_child(qdim)

	var qlbox := PanelContainer.new()
	qlbox.anchor_left = 0.18
	qlbox.anchor_right = 0.82
	qlbox.anchor_top = 0.14
	qlbox.anchor_bottom = 0.86
	var qlsb := _style_box(Color(0.08, 0.13, 0.18, 0.97), Color("f09c46"), 3, 14)
	qlsb.content_margin_left = 26
	qlsb.content_margin_right = 26
	qlsb.content_margin_top = 20
	qlsb.content_margin_bottom = 20
	qlbox.add_theme_stylebox_override("panel", qlsb)
	quest_log_overlay.add_child(qlbox)

	var qlv := VBoxContainer.new()
	qlv.add_theme_constant_override("separation", 12)
	qlbox.add_child(qlv)

	var qlt := Label.new()
	qlt.text = "🏫 鲸塘中心小学 · 校园七星任务手账（按 [J] 或 [Esc] 关闭）"
	qlt.add_theme_font_override("font", game.font)
	qlt.add_theme_font_size_override("font_size", 22)
	qlt.add_theme_color_override("font_color", Color("ffd86b"))
	qlv.add_child(qlt)

	quest_log_body = Label.new()
	quest_log_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quest_log_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	quest_log_body.add_theme_font_override("font", game.font)
	quest_log_body.add_theme_font_size_override("font_size", 16)
	quest_log_body.add_theme_color_override("font_color", Color("edf4f8"))
	qlv.add_child(quest_log_body)

	var qclose := Button.new()
	qclose.text = "返回校园探索 [Esc / J]"
	qclose.custom_minimum_size = Vector2(220, 42)
	qclose.add_theme_font_override("font", game.font)
	qclose.add_theme_font_size_override("font_size", 16)
	qclose.add_theme_stylebox_override("normal", _style_box(Color("1f5d42"), Color("6ae3a8"), 2, 8))
	qclose.pressed.connect(close_quest_log)
	qlv.add_child(qclose)

	# 7) Smooth Transition Veil when loading/unloading Standalone 2F Classroom Space!
	transition_veil = ColorRect.new()
	transition_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	transition_veil.color = Color(0.04, 0.06, 0.09, 0.90)
	transition_veil.modulate.a = 0.0
	transition_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	transition_veil.visible = false
	game.ui.add_child(transition_veil)

	transition_lbl = Label.new()
	transition_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	transition_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	transition_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	transition_lbl.add_theme_font_override("font", game.font)
	transition_lbl.add_theme_font_size_override("font_size", 24)
	transition_lbl.add_theme_color_override("font_color", Color("fff4d4"))
	transition_veil.add_child(transition_lbl)

func is_dialogue_open() -> bool:
	return is_instance_valid(dialogue_overlay) and dialogue_overlay.visible

func is_listening_open() -> bool:
	return listen_active and is_instance_valid(listen_overlay) and listen_overlay.visible

func is_quest_log_open() -> bool:
	return is_instance_valid(quest_log_overlay) and quest_log_overlay.visible

func is_any_modal_open() -> bool:
	return is_dialogue_open() or is_listening_open() or is_quest_log_open() or (is_instance_valid(chalkboard_ui) and chalkboard_ui.is_open())

func close_dialogue():
	if not is_instance_valid(dialogue_overlay) or not dialogue_overlay.visible:
		return
	dialogue_overlay.visible = false
	dialogue_mode = ""
	game.paused = false
	if game.rules.phase in ["active", "extracting"] and not game.menu.visible:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func toggle_quest_log():
	if not map_enabled:
		return
	if is_quest_log_open():
		close_quest_log()
		return
	if is_any_modal_open() or game.paused:
		return
	_clear_transition_veil()
	_refresh_quest_log_body()
	quest_log_overlay.visible = true
	game.paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	game.play_sfx("weapon_change", -12)

func close_quest_log():
	if not is_instance_valid(quest_log_overlay) or not quest_log_overlay.visible:
		return
	quest_log_overlay.visible = false
	game.paused = false
	if game.rules.phase in ["active", "extracting"] and not game.menu.visible:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _refresh_quest_log_body():
	var boss_done: bool = is_instance_valid(game.sky_saintess) and game.sky_saintess.raid_victory
	var lines := [
		"当前点亮校园星徽：%d / 7 ★  （每完成 1 项非首领任务，开启天空圣斗士副本额外获 +10 护盾 + 备弹补给！）\n" % star_count(),
		"【任务 1 · 校门失物招领】 %s" % ("★ 已完成（热心星徽 · 医疗包+1）" if quest_lost_found else ("○ 进行中 %d/3 — 找门卫张大叔，去校门外校前街商铺斑马线与升旗台寻回 3 件英文失物" % lost_items_found.size())),
		"【任务 2 · 二楼教室黑板三关】 %s" % ("★ 已完成（博学星徽 · 护盾增益）" if badge_chalkboard else "○ 进教学主楼 1F 大厅 → 左右楼梯间按 [F] 上二楼五年级（1）班找班长小林"),
		"【任务 3 · 教室听音闪电战】 %s" % ("★ 已完成（聪耳星徽 · 备弹+8 EMP+1）" if quest_listening else "○ 二楼五年级（1）班教室内，找英语课代表小美按 [F] 挑战 5 题纯听音辨词"),
		"【任务 4 · 操场单词射击赛】 %s" % ("★ 已完成（疾风星徽 · 护盾增益）" if badge_race else "○ 前往西侧红色跑道操场，找同学阿明按 [F] 比试 60 秒英语射击大赛"),
		"【任务 5 · 击退校园机密窃贼】 %s" % ("★ 已完成（护校星徽 · 医疗包+1）" if badge_ambush else ("○ 进行中 %d/3 — 肃清东侧篮球场、后院实验楼与东角器材室的 3 伙雾隐机密突袭队" % ambush_crates_claimed.size())),
		"【任务 6 · 校园与街景双语探索】 %s" % ("★ 已完成（探索星徽 · 护盾增益）" if quest_lore else ("○ 进行中 %d/4 — 探访校前街、一楼荣誉墙、后院香樟廊、西操场看台 4 处线索" % lore_solved_ids.size())),
		"【任务 7 · 单词派对大副本】 %s" % ("🏆 已击败 6 米巨型女性机甲【天空圣斗士】→ 前往校门广场撤离点按 [F] 凯旋！" if boss_done else "⚡ 升旗台找班主任韩老师按 [F] 开启【天空圣斗士】四阶段全屏大招副本！"),
	]
	quest_log_body.text = "\n".join(lines)

func _open_dialogue(mode: String, title: String, body: String, primary_txt: String, secondary_txt: String = "稍后再来"):
	_clear_transition_veil()
	dialogue_mode = mode
	dialogue_title_lbl.text = title
	dialogue_body_lbl.text = body
	dialogue_btn_primary.text = primary_txt
	dialogue_btn_secondary.text = secondary_txt
	dialogue_overlay.visible = true
	game.paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	game.play_sfx("weapon_change", -12)

func _on_dialogue_primary():
	var m := dialogue_mode
	close_dialogue()
	if m == "miss_han":
		_trigger_sky_saintess_raid()
	elif m == "aming":
		start_shooting_race()
	elif m == "xiaolin":
		if is_instance_valid(chalkboard_ui):
			chalkboard_ui.open_board()
	elif m == "xiaomei":
		start_listening_drill()
	elif m == "stairwell_2f":
		enter_standalone_classroom()
	elif m == "guard_zhang":
		game._notice("🔎 张大叔提示：走出校门斑马线去对面的【文博书店】与【菜鸟驿站】前看看，再巡查升旗广场西花坛！", Color("7ce8ff"))

func _clear_transition_veil():
	if is_instance_valid(transition_tween) and transition_tween.is_valid():
		transition_tween.kill()
	transition_tween = null
	if is_instance_valid(transition_veil):
		transition_veil.visible = false
		transition_veil.modulate.a = 0.0

func _play_transition_flash(msg: String):
	if not is_instance_valid(transition_veil) or DisplayServer.get_name() == "headless":
		return
	_clear_transition_veil()
	transition_lbl.text = msg
	transition_veil.modulate.a = 1.0
	transition_veil.visible = true
	transition_tween = transition_veil.create_tween()
	transition_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	transition_tween.tween_interval(0.14)
	transition_tween.tween_property(transition_veil, "modulate:a", 0.0, 0.24)
	transition_tween.tween_callback(func():
		if is_instance_valid(transition_veil):
			transition_veil.visible = false
	)

func enter_standalone_classroom() -> bool:
	## Dynamically loads the isolated Standalone 2F Grade-5(1) Classroom space and teleports the student upstairs!
	if not map_enabled or not is_instance_valid(classroom_interior):
		return false
	classroom_interior.load_interior()
	in_classroom = true
	if is_instance_valid(game.combat) and game.combat.has_method("set_event_isolation"):
		game.combat.set_event_isolation(true)
	if is_instance_valid(game.player):
		game.player.position = JingtangLayout.CLASSROOM_INTERIOR_ORIGIN + JingtangLayout.CLASSROOM_ENTRY_LOCAL
		game.player.yaw = -PI * 0.5  # Face +X directly toward the bright green East-wall chalkboard & desks!
		game.player.pitch = 0.0
	_play_transition_flash("🏫 正在进入独立空间：二楼 · 五年级（1）班教室…")
	game.play_sfx("cipher_unlock", -12)
	game._notice("🏫 已上楼进入【二楼 · 五年级（1）班教室】！找班长小林闯黑板三关，或找课代表小美听音闪电战！", Color("8ef5c8"))
	_refresh_quest_hud()
	return true

func exit_standalone_classroom() -> bool:
	## Teleports the student smoothly back down to the Main Building 1F Lobby and frees the standalone 2F Classroom!
	if not in_classroom:
		return false
	in_classroom = false
	if is_instance_valid(classroom_interior):
		classroom_interior.unload_interior()
	if is_instance_valid(game.combat) and game.combat.has_method("set_event_isolation"):
		game.combat.set_event_isolation(false)
	if is_instance_valid(game.player):
		game.player.position = JingtangLayout.LOBBY_RETURN_POS + Vector3.UP * 0.08
		game.player.yaw = PI  # Face South out of Main Building Lobby toward sunny Flagpole Plaza!
		game.player.pitch = 0.0
	_play_transition_flash("🚶 正在下楼返回：教学主楼一楼大厅…")
	game.play_sfx("weapon_change", -12)
	game._notice("已走出教室下楼回到教学楼一楼门厅！", Color("fff2b8"))
	_refresh_quest_hud()
	return true

func _trigger_sky_saintess_raid():
	if is_instance_valid(game.sky_saintess):
		var prep_stars := star_count() - (1 if game.sky_saintess.raid_victory else 0)
		game.sky_saintess.start_raid(prep_stars >= 3, prep_stars)

func interact(interact_id: String) -> bool:
	if not map_enabled:
		return false
	if interact_id.begins_with("lost_item:"):
		var lid := interact_id.substr("lost_item:".length())
		_pickup_lost_item(lid)
		return true
	if interact_id == "stairwell_2f":
		_open_dialogue(
			"stairwell_2f",
			"教学主楼楼梯间 · 请选择前往楼层",
			"一楼大厅通往教学楼上层教室。五年级（1）班教室位于独立加载的二楼室内空间：\n\n• 班长小林（五年级）：主持东墙 3D 黑板三关互动单词\n• 英语课代表小美（五年级）：主持 5 题纯听音辨词闪电战\n\n是否现在上楼进入二楼【五年级（1）班教室】？",
			"🚪 上二楼 · 进入五年级（1）班教室",
			"留在教学楼一楼大厅"
		)
		return true
	if interact_id == "classroom_exit":
		exit_standalone_classroom()
		return true
	if interact_id == "chalkboard":
		if is_instance_valid(chalkboard_ui):
			chalkboard_ui.open_board()
		return true
	if interact_id == "guard_zhang":
		var f_cnt := lost_items_found.size()
		var body_z := ""
		if quest_lost_found:
			body_z = "「小同学真热心！三件同学遗落的英文物品全归还到位了，门卫室给你记了一大功【热心星徽 ★】！对面校前街那排小店铺——文博书店、老周五金、菜鸟驿站、阿香包子铺、康泰大药房可热闹了，欢迎常逛逛！」"
		else:
			body_z = "「同学你好！今天早上上学太匆忙，有三个同学把东西落在了校门外校前街和升旗广场：\n1. pencil box（文具盒）— 校门外斑马线对面文博书店旁\n2. storybook（故事书）— 菜鸟驿站快递门前\n3. schoolbag（书包）— 升旗广场西侧香樟树旁\n\n当前已寻回 %d / 3 件！全部帮我捡回来，大叔送你【热心星徽 ★】和急救医疗包！」" % f_cnt
		_open_dialogue("guard_zhang", "门卫张大叔 · 校门失物招领", body_z, "🔎 明白！我去校前街与广场找找", "稍后再去")
		return true
	if interact_id == "xiaolin":
		var done_str := "（已获【博学星徽 ★】✓ 可随时再练习）" if badge_chalkboard else "（通关即点亮【博学星徽 ★】！）"
		_open_dialogue(
			"xiaolin",
			"班长小林 · 二楼教室黑板互动课堂",
			"「欢迎来到二楼五年级（1）班教室！英语单词派对开始前，韩老师安排我在东墙黑板主持三关互动挑战：句型填空 → 词义连线 → 听音拼写！」\n\n%s" % done_str,
			"✏ 走上讲台 · 开始黑板互动",
			"先在教室逛逛"
		)
		return true
	if interact_id == "xiaomei":
		var done_str := "（已获【聪耳星徽 ★】✓ 可随时复练！）" if quest_listening else "（答对 4/5 题即点亮【聪耳星徽 ★】并获备弹+8 & EMP+1！）"
		_open_dialogue(
			"xiaomei",
			"英语课代表小美 · 听音辨词闪电战",
			"「嗨！我是五年级（1）班英语课代表小美～等会儿在操场对抗韩老师的【天空圣斗士】时，第二阶段要听清英文发音才能躲进安全穹顶！先跟我练一轮 5 题纯听力闪电战热热耳朵吧！」\n\n%s" % done_str,
			"🎧 开始 5 题听音闪电战！",
			"等会儿再来练"
		)
		return true
	if interact_id == "aming":
		var done_str := "（已获【疾风星徽 ★】✓ 可再次比试！）" if badge_race else "（获胜即点亮【疾风星徽 ★】！）"
		_open_dialogue(
			"aming",
			"同学阿明 · 操场英语单词射击比赛",
			"「嘿！敢不敢在操场上跟我比一局 60 秒英语单词射击比赛？听发音看中文，谁先打中 8 个正确单词靶子、或倒计时结束得分更高谁就是操场神枪手！」\n\n%s" % done_str,
			"🎯 接受挑战 · 立刻开赛！",
			"等会儿再来比"
		)
		return true
	if interact_id == "miss_han":
		var s_cnt := star_count()
		var boss_done: bool = is_instance_valid(game.sky_saintess) and game.sky_saintess.raid_victory
		if boss_done:
			_open_dialogue(
				"miss_han",
				"★ 班主任韩老师 · 单词派对凯旋庆典",
				"「太棒了！你已集齐 %d / 7 颗校园星徽并攻克了天空圣斗士全部四阶段与三大全屏大招！快去校门广场撤离点按 [F] 满载凯旋吧——也可以再挑战一次天空圣斗士！」" % s_cnt,
				"⚡ 再战【天空圣斗士】大副本",
				"去校门凯旋撤离！"
			)
		else:
			var bless := "✦ 当前已完成 %d / 6 项校园预热任务（每亮 1 星皆为副本提供 +10 护盾与备弹祝福，≥3 星额外满血满弹！也可按 [J] 查看七星任务手账）。" % s_cnt
			_open_dialogue(
				"miss_han",
				"★ 班主任韩老师 · 英语单词派对大型副本邀请",
				"「欢迎来到鲸塘中心小学！校门张大叔、二楼教室小林和小美、西操场阿明都有精彩任务等你体验；同时东侧篮球场和后院矮楼混进了三伙极具威胁的雾隐帮机密窃贼！\n\n今天的终极重头戏是西侧操场「天穹圣殿」大型副本——老师将亲自化身 6 米巨型女性机甲【天空圣斗士】，四阶段血条 + 三大全屏演示大招等你挑战！」\n\n%s" % bless,
				"⚡ 进入【天空圣斗士】单词派对副本！",
				"先在校园与校前街探索"
			)
		return true
	return false

func _pickup_lost_item(lid: String):
	if lost_items_found.has(lid):
		return
	var found_spec: Dictionary = {}
	for d in JingtangLayout.LOST_ITEM_SPOTS:
		if str(d.id) == lid:
			found_spec = d
			break
	if found_spec.is_empty():
		return
	lost_items_found[lid] = true
	if lost_item_nodes.has(lid) and is_instance_valid(lost_item_nodes[lid]):
		(lost_item_nodes[lid] as Node3D).visible = false
	game.rules.score += 40
	game.speak_english(str(found_spec.en))
	game.play_sfx("ammo_pickup", -9)
	if lost_items_found.size() >= JingtangLayout.LOST_ITEM_SPOTS.size() and not quest_lost_found:
		quest_lost_found = true
		game.player.medkits += 1
		if game.rules.can_loot():
			game.rules.add_loot("鲸塘失物招领热心奖状", 160, 4)
		game.play_sfx("loot_epic", -8)
		game._notice("★ 寻回全部 3 件失物【%s (%s)】！点亮【热心星徽 ★】· 医疗包 +1 · 积分 +40！" % [str(found_spec.en), str(found_spec.zh)], Color("ffd86b"))
	else:
		game._notice("🔎 拾取失物：%s（%s）· 进度 %d/3 · +40 分！" % [str(found_spec.en), str(found_spec.zh), lost_items_found.size()], Color("8ef5c8"))
	_refresh_quest_hud()

func find_nearest_interactable(from_pos: Vector3, max_dist: float = 4.2) -> Dictionary:
	if not map_enabled or race_active or is_any_modal_open():
		return {}
	if is_instance_valid(game.sky_saintess) and game.sky_saintess.raid_active:
		return {}
	var pool_anchors: Array = classroom_interior.interact_anchors if is_in_classroom() else interact_anchors
	var best_d := max_dist
	var best_id := ""
	var best_title := ""
	for n in pool_anchors:
		if not is_instance_valid(n) or not n.visible:
			continue
		var d := from_pos.distance_to(n.global_position)
		if d <= best_d:
			best_d = d
			best_id = str(n.get_meta("jingtang_interact", ""))
			best_title = str(n.get_meta("jingtang_title", ""))
	if best_id == "":
		return {}
	return {"id": best_id, "title": best_title, "dist": best_d}

func _on_chalkboard_completed(perfect: bool, score_gained: int):
	var first_time := not badge_chalkboard
	badge_chalkboard = true
	game.rules.score += score_gained
	game.play_sfx("loot_epic", -9)
	if first_time and game.rules.can_loot():
		game.rules.add_loot("鲸塘粉笔金星徽章", 180, 4)
	game._notice(
		"✦ 黑板三关全通！获得 +%d 分%s！班长小林竖起大拇指点赞！" % [
			score_gained, " · 点亮【博学星徽 ★】" if first_time else (" · 满分无失误！" if perfect else "")
		],
		Color("8ef5c8")
	)
	_refresh_quest_hud()

# =============================================================================
# Quest 3: English Class Rep Xiaomei 5-Word Pure Listening Lightning Drill
# =============================================================================
func start_listening_drill():
	if not map_enabled:
		return
	_clear_transition_veil()
	listen_active = true
	listen_round = 0
	listen_correct_cnt = 0
	listen_overlay.visible = true
	game.paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_next_listening_round()

func close_listening_drill():
	if not listen_active and (not is_instance_valid(listen_overlay) or not listen_overlay.visible):
		return
	listen_active = false
	if is_instance_valid(listen_overlay):
		listen_overlay.visible = false
	game.paused = false
	if game.rules.phase in ["active", "extracting"] and not game.menu.visible:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _next_listening_round():
	if listen_round >= LISTENING_GOAL:
		var passed := (listen_correct_cnt >= 4)
		close_listening_drill()
		if passed:
			var first_t := not quest_listening
			quest_listening = true
			game.rules.score += 140
			game.player.add_reserve_ammo(8)
			game.player.grenades += 1
			if first_t and game.rules.can_loot():
				game.rules.add_loot("鲸塘听力小能手金章", 190, 4)
			game.play_sfx("loot_epic", -8)
			game._notice("🎧 听音闪电战通关（%d/%d）！+140分 · 备弹+8 · EMP+1%s！" % [
				listen_correct_cnt, LISTENING_GOAL, " · 点亮【聪耳星徽 ★】" if first_t else ""
			], Color("7ce8ff"))
		else:
			game.play_sfx("hit_wrong", -10)
			game._notice("🎧 听音闪电战得分 %d/%d（需答对≥4题），随时可再找小美重练！" % [listen_correct_cnt, LISTENING_GOAL], Color("ffb882"))
		_refresh_quest_hud()
		return

	var pool: Array = game.pool if not game.pool.is_empty() else game.words
	if pool.size() < 4:
		pool = game.words
	var picks: Array = pool.duplicate()
	picks.shuffle()
	picks = picks.slice(0, mini(4, picks.size()))
	listen_correct_idx = rng.randi() % picks.size()
	listen_word = picks[listen_correct_idx]
	listen_choices = picks
	listen_progress_lbl.text = "第 %d / %d 题   |   已答对：%d 题   （纯听音选中文释义 · 过关需 ≥ 4 题）" % [
		listen_round + 1, LISTENING_GOAL, listen_correct_cnt
	]
	listen_status_lbl.text = "小美正在朗读英文单词——请仔细听音后选择下方正确中文释义！"
	for i in listen_btns.size():
		var b: Button = listen_btns[i]
		b.text = "%d.  %s" % [i + 1, str(picks[i].chinese)] if i < picks.size() else ""
	game.speak_english(str(listen_word.english))

func _on_listening_choice(idx: int):
	if not listen_active or idx < 0 or idx >= listen_choices.size():
		return
	var ok := (idx == listen_correct_idx)
	game.rules.answered += 1
	if ok:
		game.rules.correct += 1
		listen_correct_cnt += 1
		game.play_sfx("hit_correct", -10)
	else:
		game.play_sfx("hit_wrong", -11)
	var wid := str(listen_word.get("id", ""))
	if wid != "":
		game.rules.learning.record_recognition(wid, ok, listen_choices.size(), false, -1, "jingtang_listening", "audio_only")
	listen_round += 1
	_next_listening_round()

func solve_listening_drill_for_test():
	if not listen_active:
		start_listening_drill()
	while listen_active:
		_on_listening_choice(listen_correct_idx)

# =============================================================================
# Quest 4: Playground 60s English Word-Shooting Race vs Classmate Aming
# =============================================================================
func start_shooting_race():
	if not map_enabled:
		return
	race_active = true
	race_time_left = RACE_DURATION
	race_player_score = 0
	race_aming_score = 0
	race_streak = 0
	race_aming_cd = 4.2
	if is_instance_valid(game.combat) and game.combat.has_method("set_event_isolation"):
		game.combat.set_event_isolation(true)
	if game.has_method("set_top_prompt_hidden"):
		game.set_top_prompt_hidden(true)
	if is_instance_valid(game.player):
		game.player.position = JingtangLayout.on_ground(JingtangLayout.SHOOTING_LINE_POS) + Vector3.UP * 0.12
		game.player.yaw = 0.0
		game.player.pitch = 0.0
	if npc_nodes.has("aming"):
		_play_npc_anim(npc_nodes["aming"].anim, "Aim")
	for t in race_targets:
		(t.area as Area3D).collision_layer = HIT_LAYER
	if is_instance_valid(race_hud):
		race_hud.visible = true
	game.play_sfx("cipher_unlock", -10)
	_next_race_question()
	_refresh_race_hud()

func _stop_race(announce_result: bool):
	if not race_active:
		return
	race_active = false
	if is_instance_valid(game.combat) and game.combat.has_method("set_event_isolation"):
		game.combat.set_event_isolation(false)
	if game.has_method("set_top_prompt_hidden"):
		game.set_top_prompt_hidden(false)
	for t in race_targets:
		if is_instance_valid(t.area):
			(t.area as Area3D).collision_layer = 0
	if npc_nodes.has("aming"):
		_play_npc_anim(npc_nodes["aming"].anim, "Wave" if race_player_score >= race_aming_score else "Idle")
	if is_instance_valid(race_hud):
		race_hud.visible = false
	if announce_result:
		var won := (race_player_score >= race_aming_score)
		if won:
			var first_time := not badge_race
			badge_race = true
			var pts := 150 + race_player_score * 10
			game.rules.score += pts
			if first_time and game.rules.can_loot():
				game.rules.add_loot("操场神枪手冠军奖牌", 200, 4)
			game.play_sfx("loot_epic", -8)
			game._notice(
				"🏆 操场单词射击赛获胜（%d : %d）！+%d 分%s！阿明：「佩服佩服，你太准了！」" % [
					race_player_score, race_aming_score, pts, " · 点亮【疾风星徽 ★】" if first_time else ""
				],
				Color("ffd86b")
			)
		else:
			game.play_sfx("hit_wrong", -10)
			game._notice(
				"阿明以 %d : %d 险胜！随时可再找阿明按 [F] 发起复赛！" % [race_aming_score, race_player_score],
				Color("ffb882")
			)
		_refresh_quest_hud()

func _next_race_question():
	var pool: Array = game.pool if not game.pool.is_empty() else game.words
	if pool.size() < 4:
		pool = game.words
	var picks: Array = pool.duplicate()
	picks.shuffle()
	picks = picks.slice(0, mini(4, picks.size()))
	race_correct_idx = rng.randi() % picks.size()
	race_question = picks[race_correct_idx]
	race_choices = picks
	for i in race_targets.size():
		if i < picks.size():
			(race_targets[i].label as Label3D).text = str(picks[i].english)
			var m: StandardMaterial3D = race_targets[i].mat
			m.albedo_color = Color("194058")
			m.emission = Color("1a4c6b")
	game.speak_english(str(race_question.english))
	_refresh_race_hud()

func _refresh_race_hud():
	if not is_instance_valid(race_hud):
		return
	var streak_str := (" · 🔥%d连中" % race_streak) if race_streak >= 2 else ""
	race_score_lbl.text = "🎯 操场单词射击赛  |  我方 %d : %d 阿明（先满 %d 胜）  |  剩余 %ds%s" % [
		race_player_score, race_aming_score, RACE_WIN_GOAL, ceili(race_time_left), streak_str
	]
	race_prompt_lbl.text = "请击中英文靶：【%s】  （按 [X] 重听读音）" % str(race_question.get("chinese", ""))

func replay_race_audio():
	if race_active and race_question.has("english"):
		game.speak_english(str(race_question.english))

func set_race_targets_visible(vis: bool):
	for t in race_targets:
		if is_instance_valid(t.root):
			(t.root as Node3D).visible = vis

func hit_bullet(collider: Object) -> bool:
	if not map_enabled or not race_active or not (collider is Area3D):
		return false
	if not collider.has_meta("jingtang_race_target"):
		return false
	resolve_race_hit(int(collider.get_meta("jingtang_race_target")))
	return true

func resolve_race_hit(idx: int):
	if not race_active or idx < 0 or idx >= race_choices.size():
		return
	var ok := (idx == race_correct_idx)
	game.rules.answered += 1
	if ok:
		game.rules.correct += 1
	var wid := str(race_question.get("id", ""))
	if wid != "":
		game.rules.learning.record_recognition(wid, ok, race_choices.size(), false, -1, "jingtang_race", "audio_visual")
	var m: StandardMaterial3D = race_targets[idx].mat
	if ok:
		race_player_score += 1
		race_streak += 1
		m.albedo_color = Color("2e9c64")
		m.emission = Color("46e896")
		game.show_hitmarker(race_streak >= 3)
		game.play_sfx("hit_correct", -10)
		if race_player_score >= RACE_WIN_GOAL:
			_stop_race(true)
			return
		_next_race_question()
	else:
		race_streak = 0
		m.albedo_color = Color("9c3232")
		m.emission = Color("e84c4c")
		game.play_sfx("hit_wrong", -11)
		game._notice("打偏啦！正确靶是：%s（%s）" % [str(race_question.english), str(race_question.chinese)], Color("ffad94"))
		_refresh_race_hud()

func _spawn_aming_shot_fx(target_idx: int):
	if target_idx < 0 or target_idx >= race_targets.size():
		return
	var start_p := JingtangLayout.NPC_AMING_POS + Vector3(0, 1.02, -0.3)
	var end_p: Vector3 = (race_targets[target_idx].root as Node3D).global_position + Vector3(0, 1.42, 0.1)
	var mid := 0.5 * (start_p + end_p)
	var dist := start_p.distance_to(end_p)
	var beam := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.06, 0.06, dist)
	beam.mesh = bm
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color("64e2ff")
	bmat.emission_enabled = true
	bmat.emission = Color("48d4ff")
	bmat.emission_energy_multiplier = 2.6
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam.material_override = bmat
	add_child(beam)
	beam.global_position = mid
	beam.look_at(end_p, Vector3.UP)
	race_tracer_fx.append({"node": beam, "ttl": 0.22})

func on_ambush_zone_cleared(z_idx: int):
	if not map_enabled:
		return
	ambush_crates_claimed[z_idx] = true
	if z_idx >= 0 and z_idx < stolen_crate_nodes.size() and is_instance_valid(stolen_crate_nodes[z_idx]):
		stolen_crate_nodes[z_idx].visible = false
	var cleared_cnt := ambush_crates_claimed.size()
	if cleared_cnt >= 3 and not badge_ambush:
		badge_ambush = true
		game.rules.score += 160
		if game.rules.can_loot():
			game.rules.add_loot("鲸塘校园卫士金章", 220, 4)
		game.play_sfx("loot_epic", -8)
		game._notice("🛡 全部 3 伙偷窃校园物资的雾隐帮机密突袭队已被击退！+160 分 · 点亮【护校星徽 ★】！", Color("ffd86b"))
	else:
		game._notice("✦ 追回失窃派对物资箱（%d / 3 处雾隐偷袭已肃清）！" % cleared_cnt, Color("8ef5c8"))
	_refresh_quest_hud()

func on_campus_lore_solved(explore_id: String):
	if not map_enabled:
		return
	lore_solved_ids[explore_id] = true
	if lore_solved_ids.size() >= 4 and not quest_lore:
		quest_lore = true
		game.rules.score += 120
		if game.rules.can_loot():
			game.rules.add_loot("鲸塘小镇文化探索徽章", 180, 4)
		game.play_sfx("loot_epic", -8)
		game._notice("🧭 收集齐全部 4 处鲸塘校园与校前街双语线索！+120 分 · 点亮【探索星徽 ★】！", Color("ffd86b"))
	_refresh_quest_hud()

func _refresh_quest_hud():
	if not is_instance_valid(quest_panel):
		return
	var in_run: bool = map_enabled and (game.rules.phase in ["active", "extracting"])
	var boss_on: bool = is_instance_valid(game.sky_saintess) and game.sky_saintess.raid_active
	quest_panel.visible = in_run and not boss_on
	if not quest_panel.visible:
		return
	var boss_done: bool = is_instance_valid(game.sky_saintess) and game.sky_saintess.raid_victory
	var loc_tag := "📍 当前位置：二楼 五年级（1）班教室" if is_in_classroom() else "📍 按 [J] 查看完整七星任务手账"
	var lines := [
		"🏫 鲸塘校园七星任务 (%d/7 ★)" % star_count(),
		loc_tag,
		"%s 1. 校门失物招领 (%d/3)" % ["★" if quest_lost_found else "○", lost_items_found.size()],
		"%s 2. 二楼教室黑板三关   %s 3. 听音闪电战" % ["★" if badge_chalkboard else "○", "★" if quest_listening else "○"],
		"%s 4. 西操场单词射击赛   %s 5. 击退窃贼(%d/3)" % ["★" if badge_race else "○", "★" if badge_ambush else "○", ambush_crates_claimed.size()],
		"%s 6. 校园街景线索(%d/4) %s 7. 天空圣斗士" % ["★" if quest_lore else "○", lore_solved_ids.size(), "🏆" if boss_done else "⚡"],
	]
	quest_lbl.text = "\n".join(lines)

func _process(delta: float):
	if not map_enabled:
		return
	if is_instance_valid(game.player):
		var pp: Vector3 = game.player.global_position
		if is_in_classroom():
			classroom_interior.update_facing(pp, delta)
		else:
			for nid in npc_nodes:
				var info: Dictionary = npc_nodes[nid]
				var r: Node3D = info.root
				if not is_instance_valid(r):
					continue
				if nid == "aming" and race_active:
					r.rotation.y = lerp_angle(r.rotation.y, PI, clampf(delta * 5.0, 0.0, 1.0))
					continue
				var d_v := Vector3(pp.x - r.global_position.x, 0.0, pp.z - r.global_position.z)
				if d_v.length_squared() > 0.25 and d_v.length() < 16.0:
					var want_yaw := atan2(d_v.x, d_v.z)
					r.rotation.y = lerp_angle(r.rotation.y, want_yaw, clampf(delta * 4.5, 0.0, 1.0))

	for i in range(race_tracer_fx.size() - 1, -1, -1):
		race_tracer_fx[i].ttl -= delta
		if race_tracer_fx[i].ttl <= 0.0:
			if is_instance_valid(race_tracer_fx[i].node):
				race_tracer_fx[i].node.queue_free()
			race_tracer_fx.remove_at(i)

	if race_active and not game.paused:
		race_time_left = maxf(0.0, race_time_left - delta)
		race_aming_cd -= delta
		if race_aming_cd <= 0.0:
			race_aming_cd = rng.randf_range(4.2, 6.2)
			var aming_hits := (rng.randf() < 0.72)
			var shot_i := race_correct_idx if aming_hits else ((race_correct_idx + 1) % maxi(1, race_targets.size()))
			_spawn_aming_shot_fx(shot_i)
			if aming_hits:
				race_aming_score += 1
				game.play_sfx("weapon_change", -16)
				if race_aming_score >= RACE_WIN_GOAL:
					_stop_race(true)
					return
				_next_race_question()
		_refresh_race_hud()
		if race_time_left <= 0.0:
			_stop_race(true)
