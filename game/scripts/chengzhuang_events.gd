extends Node3D
## Yanshan Force v0.10.1 — Living Jiangnan Village NPCs, Complete Accept -> Do -> Turn-In Quest Loop,
## 4 Scenic Overlook Viewpoints & [J] Port Journal for "诚庄村河港"!
##   • 5 Grounded Stylized NPCs (all with solid CapsuleShape3D colliders & dynamic [!]/[?]/Golden Beam beacons):
##       1) 老船工·周伯 (Boatman Zhou) — Q1: 寻回 3 份漕运运单 (Accept -> Collect 3 -> Turn-In -> 河港护佑!)
##       2) 老木匠·陈师傅 (Master Chen) — Q2: 修复古水车渡槽 (Accept -> Solve Puzzle -> Turn-In -> 开启粮仓秘库!)
##       3) 茶棚·柳阿婆 (Granny Liu)   — Q3: 寻回江南茶单 (Accept -> Collect 2 Tea Clues -> Turn-In -> 碧螺春茶盏+急救包!)
##       4) 水闸·沈先生 (Scholar Shen) — Q4: 开启东岸古船闸 (Accept -> Solve Cipher -> Turn-In -> 乌篷雕花船模+捷径撤离!)
##       5) 好奇娃·阿宝 (Kid Abao)     — 望江亭观景向导 (4 处登高打卡观景点 -> 2.8s 风景巡航 + 双语明信片!)

const ChengzhuangLayout = preload("res://scripts/chengzhuang_layout.gd")
const LAYER_BULLET_PASS := 2048

const NPC_SPECS := [
	{"id": "zhou",           "name": "老船工 · 周伯",   "role": "诚庄古渡船长",   "glb": "res://assets/slice/npc_boatman_zhou.glb",      "pos": ChengzhuangLayout.NPC_BOATMAN_ZHOU_POS,   "yaw": -28.0,  "quest": "manifests"},
	{"id": "granny_liu",     "name": "茶棚 · 柳阿婆",   "role": "临河古茶棚掌柜", "glb": "res://assets/slice/npc_cz_granny_liu.glb",     "pos": ChengzhuangLayout.NPC_GRANNY_LIU_POS,     "yaw":  125.0, "quest": "tea"},
	{"id": "carpenter_chen", "name": "老木匠 · 陈师傅", "role": "西岸水车大匠",   "glb": "res://assets/slice/npc_cz_carpenter_chen.glb", "pos": ChengzhuangLayout.NPC_CARPENTER_CHEN_POS, "yaw":  15.0,  "quest": "waterwheel"},
	{"id": "scholar_shen",   "name": "水闸 · 沈先生",   "role": "东岸古船闸司事", "glb": "res://assets/slice/npc_cz_scholar_shen.glb",   "pos": ChengzhuangLayout.NPC_SCHOLAR_SHEN_POS,   "yaw": -142.0, "quest": "lock_gate"},
	{"id": "kid_abao",       "name": "好奇娃 · 阿宝",   "role": "望江亭观景向导", "glb": "res://assets/slice/npc_cz_kid_abao.glb",       "pos": ChengzhuangLayout.NPC_KID_ABAO_POS,       "yaw": -35.0,  "quest": "scenic"},
]

var game
var map_enabled: bool = false
var rng := RandomNumberGenerator.new()
var clock_sec: float = 0.0

# Complete 4-State Accept -> Do -> Turn-In Quest Tracking!
# States: "unaccepted" | "in_progress" | "ready_to_turn_in" | "completed"
var quest_states: Dictionary = {
	"manifests": "unaccepted",
	"waterwheel": "unaccepted",
	"tea": "unaccepted",
	"lock_gate": "unaccepted",
	"scenic": "unaccepted",
}

# Backwards-compatible public flags
var boatman_talked: bool = false
var manifests_found: Dictionary = {}   # id -> bool (3 cargo manifests)
var tea_clues_found: Dictionary = {}   # id -> bool (2 Jiangnan tea clues)
var viewpoints_visited: Dictionary = {} # id -> bool (4 scenic overlooks)
var quest_manifests: bool = false      # True once turned in to Boatman Zhou!
var waterwheel_puzzled: bool = false   # True once puzzle solved (wheel spinning!)
var quest_waterwheel: bool = false     # True once turned in to Master Chen!
var granary_stash_claimed: bool = false
var quest_tea: bool = false            # True once turned in to Granny Liu!
var lock_gate_puzzled: bool = false    # True once cipher solved (sluice gate lifted!)
var quest_lock_gate: bool = false      # True once turned in to Scholar Shen!
var quest_scenic: bool = false         # True once 4/4 viewpoints turned in to Abao!
var lore_solved_ids: Dictionary = {}   # 6 water-town cultural lore clues

# 3D NPC & Interactive World Markers
var npc_nodes: Dictionary = {}         # id -> Dictionary{root, body, anim, badge, beam, beam_mat, name_lbl, spec}
var zhou_root: Node3D = null           # Compatibility alias -> npc_nodes["zhou"].root
var zhou_anim: AnimationPlayer = null
var manifest_nodes: Dictionary = {}    # id -> Node3D
var tea_nodes: Dictionary = {}         # id -> Node3D
var viewpoint_nodes: Dictionary = {}   # id -> Node3D
var waterwheel_marker: Node3D = null
var lock_gate_marker: Node3D = null
var granary_stash_node: Node3D = null

# Scenic Viewpoint 2.8s Postcard Camera Glide State
var scenic_active: bool = false
var scenic_timer: float = 0.0
var scenic_duration: float = 2.8
var scenic_cam: Camera3D = null
var scenic_start_pos: Vector3 = Vector3.ZERO
var scenic_end_pos: Vector3 = Vector3.ZERO
var scenic_look_pos: Vector3 = Vector3.ZERO
var scenic_banner: PanelContainer = null
var scenic_banner_lbl: Label = null

# Interactive UI Overlays
var quest_panel: PanelContainer = null
var quest_lbl: Label = null
var dialogue_overlay: Control = null
var dialogue_title_lbl: Label = null
var dialogue_body_lbl: Label = null
var dialogue_btn_ok: Button = null

var puzzle_overlay: Control = null
var puzzle_title_lbl: Label = null
var puzzle_progress_lbl: Label = null
var puzzle_prompt_lbl: Label = null
var puzzle_status_lbl: Label = null
var puzzle_btns: Array = []
var puzzle_active: bool = false
var puzzle_kind: String = ""           # "waterwheel" or "lock_gate"
var puzzle_round: int = 0
var puzzle_goal: int = 3
var puzzle_word: Dictionary = {}
var puzzle_choices: Array = []
var puzzle_correct_idx: int = 0

var journal_overlay: Control = null
var journal_body: Label = null


func setup(main_game):
	game = main_game
	rng.randomize()
	_spawn_named_npcs()
	_spawn_world_interactables()
	_build_hud_and_overlays()
	set_map_enabled(false)


func set_map_enabled(on: bool):
	map_enabled = on
	visible = on
	for nid in npc_nodes:
		var b: StaticBody3D = npc_nodes[nid].get("body")
		if is_instance_valid(b):
			b.collision_layer = LAYER_BULLET_PASS if on else 0
	if is_instance_valid(quest_panel):
		quest_panel.visible = on and not (is_instance_valid(game) and game.is_dragon_boss_active())
	if not on:
		cancel_active_ui()
	else:
		_refresh_npc_badges()
		_refresh_quest_hud()


func reset_for_run():
	boatman_talked = false
	for k in quest_states.keys():
		quest_states[k] = "unaccepted"
	manifests_found.clear()
	tea_clues_found.clear()
	viewpoints_visited.clear()
	quest_manifests = false
	waterwheel_puzzled = false
	quest_waterwheel = false
	granary_stash_claimed = false
	quest_tea = false
	lock_gate_puzzled = false
	quest_lock_gate = false
	quest_scenic = false
	lore_solved_ids.clear()
	cancel_active_ui()
	for mid in manifest_nodes:
		if is_instance_valid(manifest_nodes[mid]):
			manifest_nodes[mid].visible = true
	for tid in tea_nodes:
		if is_instance_valid(tea_nodes[tid]):
			tea_nodes[tid].visible = true
	for vid in viewpoint_nodes:
		if is_instance_valid(viewpoint_nodes[vid]):
			viewpoint_nodes[vid].visible = true
	if is_instance_valid(granary_stash_node):
		granary_stash_node.visible = false
	if is_instance_valid(waterwheel_marker):
		waterwheel_marker.visible = true
	if is_instance_valid(lock_gate_marker):
		lock_gate_marker.visible = true
	if is_instance_valid(game) and is_instance_valid(game.chengzhuang_world):
		game.chengzhuang_world.set_waterwheel_restored(false)
		game.chengzhuang_world.unlock_canal_lock_gate(false)
	_refresh_npc_badges()
	_refresh_quest_hud()


func is_busy() -> bool:
	if puzzle_active or scenic_active:
		return true
	if is_instance_valid(dialogue_overlay) and dialogue_overlay.visible:
		return true
	if is_instance_valid(journal_overlay) and journal_overlay.visible:
		return true
	return false


func cancel_active_ui():
	var was_open := is_busy()
	puzzle_active = false
	if scenic_active or (is_instance_valid(scenic_cam) and scenic_cam.current):
		_end_scenic_pan()
	if is_instance_valid(puzzle_overlay):
		puzzle_overlay.visible = false
	if is_instance_valid(dialogue_overlay):
		dialogue_overlay.visible = false
	if is_instance_valid(journal_overlay):
		journal_overlay.visible = false
	if was_open and is_instance_valid(game):
		game.paused = false
		if map_enabled and game.rules.phase in ["active", "extracting"] and not game.menu.visible:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if is_instance_valid(quest_panel):
		quest_panel.visible = map_enabled and not (is_instance_valid(game) and game.is_dragon_boss_active())


func set_hud_visible(on: bool):
	if is_instance_valid(quest_panel):
		quest_panel.visible = on and map_enabled and not is_busy()


func toggle_journal():
	if not map_enabled or not is_instance_valid(journal_overlay):
		return
	if puzzle_active or scenic_active or (is_instance_valid(dialogue_overlay) and dialogue_overlay.visible):
		return
	var show := not journal_overlay.visible
	journal_overlay.visible = show
	if is_instance_valid(quest_panel):
		quest_panel.visible = map_enabled and not show and not (is_instance_valid(game) and game.is_dragon_boss_active())
	if show:
		_refresh_journal_text()
		game.paused = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		game.paused = false
		if game.rules.phase in ["active", "extracting"] and not game.menu.visible:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func completed_blessing_count() -> int:
	var c := 0
	if quest_manifests:
		c += 1
	if quest_waterwheel:
		c += 1
	if quest_tea:
		c += 1
	if quest_lock_gate:
		c += 1
	return c


func on_explore_solved(explore_id: String):
	if explore_id.begins_with("cz_"):
		lore_solved_ids[explore_id] = true
		_refresh_quest_hud()


func _spawn_named_npcs():
	npc_nodes.clear()
	for spec in NPC_SPECS:
		var nid := str(spec.id)
		var root := Node3D.new()
		root.name = "NPC_" + nid
		var pos: Vector3 = spec.pos
		pos.y = ChengzhuangLayout.height(pos.x, pos.z)
		root.position = pos
		root.rotation_degrees.y = float(spec.yaw)
		add_child(root)

		var ap: AnimationPlayer = null
		var glb_path := str(spec.glb)
		if ResourceLoader.exists(glb_path):
			var packed = load(glb_path)
			if packed != null:
				var inst: Node = packed.instantiate()
				root.add_child(inst)
				ap = inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
				if ap != null:
					for an in ap.get_animation_list():
						var a := ap.get_animation(an)
						if a != null:
							a.loop_mode = Animation.LOOP_LINEAR
					_play_npc_anim_raw(ap, "Idle")

		# Solid CapsuleShape3D on LAYER_BULLET_PASS (2048): blocks player walking cleanly while bullets pass straight through!
		var body := StaticBody3D.new()
		body.name = "FriendlyNPCBody_" + nid
		body.collision_layer = LAYER_BULLET_PASS
		body.add_to_group("solid_props")
		body.add_to_group("friendly_npcs")
		var cshape := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.36
		cap.height = 1.68 if nid != "kid_abao" else 1.32
		cshape.shape = cap
		cshape.position = Vector3(0.0, cap.height * 0.5, 0.0)
		body.add_child(cshape)
		root.add_child(body)

		# Overhead Nameplate
		var lbl := Label3D.new()
		lbl.text = "%s\n[F] 对话" % str(spec.name)
		lbl.font = game.font
		lbl.font_size = 34
		lbl.pixel_size = 0.0052
		lbl.modulate = Color("ffe89a")
		lbl.outline_size = 7
		lbl.outline_modulate = Color("0c1c20")
		lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		lbl.position = Vector3(0.0, 2.02 if nid != "kid_abao" else 1.68, 0.0)
		lbl.visibility_range_end = 42.0
		root.add_child(lbl)

		# Dynamic Quest Status Badge ([ ! ] gold / [ ? ] silver / [ ? 可交任务! ] pulsing gold / [ ✓ ] emerald)
		var badge := Label3D.new()
		badge.text = "[ ! ]"
		badge.font = game.font
		badge.font_size = 64
		badge.pixel_size = 0.0072
		badge.modulate = Color("ffd85a")
		badge.outline_size = 10
		badge.outline_modulate = Color("241404")
		badge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		badge.position = Vector3(0.0, 2.52 if nid != "kid_abao" else 2.18, 0.0)
		badge.visibility_range_end = 85.0
		root.add_child(badge)

		# Tall Translucent Golden Turn-In Beacon Beam (illuminates unmistakably whenever quest is READY_TO_TURN_IN!)
		var beam := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.24
		bm.bottom_radius = 0.62
		bm.height = 14.5
		bm.radial_segments = 14
		beam.mesh = bm
		beam.position = Vector3(0.0, 7.25, 0.0)
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = Color(1.0, 0.85, 0.30, 0.28)
		bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		bmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		beam.material_override = bmat
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.visible = false
		root.add_child(beam)

		npc_nodes[nid] = {
			"root": root, "body": body, "anim": ap, "name_lbl": lbl,
			"badge": badge, "beam": beam, "beam_mat": bmat, "spec": spec,
		}
		if nid == "zhou":
			zhou_root = root
			zhou_anim = ap


func _play_npc_anim_raw(ap: AnimationPlayer, pref: String):
	if not is_instance_valid(ap):
		return
	for an in ap.get_animation_list():
		if an.to_lower().contains(pref.to_lower()):
			ap.play(an, 0.16)
			return


func _play_npc_anim(nid: String, pref: String):
	if npc_nodes.has(nid):
		_play_npc_anim_raw(npc_nodes[nid].get("anim"), pref)


func _refresh_npc_badges():
	for nid in npc_nodes:
		var rec: Dictionary = npc_nodes[nid]
		var spec: Dictionary = rec.spec
		var qid := str(spec.quest)
		var st := str(quest_states.get(qid, "unaccepted"))
		var badge: Label3D = rec.badge
		var beam: MeshInstance3D = rec.beam
		var nlbl: Label3D = rec.name_lbl
		if st == "ready_to_turn_in":
			badge.text = "[ ? ] 可交任务！"
			badge.modulate = Color("ffe64d")
			badge.visible = true
			beam.visible = true
			nlbl.text = "%s\n[F] 交付任务领取奖励！" % str(spec.name)
		elif st == "in_progress":
			badge.text = "[ ? ]"
			badge.modulate = Color("c0d6dc")
			badge.visible = true
			beam.visible = false
			nlbl.text = "%s\n[F] 查看任务线索" % str(spec.name)
		elif st == "completed":
			badge.text = "[ ✓ ]"
			badge.modulate = Color("66f5b8")
			badge.visible = true
			beam.visible = false
			nlbl.text = "%s\n[F] 闲话水乡" % str(spec.name)
		else:
			badge.text = "[ ! ]"
			badge.modulate = Color("ffd85a")
			badge.visible = true
			beam.visible = false
			nlbl.text = "%s\n[F] 接取水乡任务" % str(spec.name)


func _spawn_world_interactables():
	# 1. 3 Stolen Glowing Cargo Manifest Scrolls (Boatman Zhou Q1)
	manifest_nodes.clear()
	for item in ChengzhuangLayout.CARGO_MANIFEST_SPOTS:
		var node := Node3D.new()
		node.name = "Manifest_" + str(item.id)
		node.position = item.pos
		add_child(node)

		var scroll := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.14
		cm.bottom_radius = 0.14
		cm.height = 0.56
		scroll.mesh = cm
		scroll.rotation_degrees = Vector3(0.0, 0.0, 72.0)
		scroll.position = Vector3(0.0, 0.42, 0.0)
		var smat := StandardMaterial3D.new()
		smat.albedo_color = Color("ffd878")
		smat.emission_enabled = true
		smat.emission = Color("ffbc42")
		smat.emission_energy_multiplier = 1.65
		scroll.material_override = smat
		node.add_child(scroll)

		var lbl := Label3D.new()
		lbl.text = "失落漕运运单 · %s (%s)\n[F] 拾取运单" % [str(item.en), str(item.zh)]
		lbl.font = game.font
		lbl.font_size = 34
		lbl.pixel_size = 0.0052
		lbl.modulate = Color("ffe699")
		lbl.outline_size = 6
		lbl.outline_modulate = Color("1e1406")
		lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		lbl.position = Vector3(0.0, 1.35, 0.0)
		lbl.visibility_range_end = 36.0
		node.add_child(lbl)
		manifest_nodes[str(item.id)] = node

	# 2. 2 Fragrant Jiangnan Tea-Leaf Recipe Scrolls (Granny Liu Q3 NEW!)
	tea_nodes.clear()
	for titem in ChengzhuangLayout.TEA_CLUE_SPOTS:
		var tnode := _make_beacon(
			"TeaClue_" + str(titem.id),
			titem.pos,
			Color("7cf59b"),
			"江南香茶谱 · %s (%s)\n[F] 拾取交给柳阿婆" % [str(titem.en), str(titem.zh)]
		)
		tea_nodes[str(titem.id)] = tnode

	# 3. West Waterwheel Mill English Puzzle Beacon (Master Chen Q2)
	waterwheel_marker = _make_beacon(
		"WaterwheelPuzzleBeacon",
		ChengzhuangLayout.WATERWHEEL_INTERACT_POS,
		Color("52f2cc"),
		"古水车复流机关\n[F] 破译英语词汇修复水车（修好后找陈师傅交付）"
	)

	# 4. East Canal Lock-Gate Cipher Beacon (Scholar Shen Q4)
	lock_gate_marker = _make_beacon(
		"LockGateCipherBeacon",
		ChengzhuangLayout.LOCK_GATE_INTERACT_POS,
		Color("ffd166"),
		"东岸古船闸绞盘\n[F] 破译英语密码开启古船闸（开闸后找沈先生交付）"
	)

	# 5. Secret Granary Tribute Stash (opens once Master Chen's Q2 is turned in!)
	granary_stash_node = _make_beacon(
		"GranarySecretStash",
		ChengzhuangLayout.GRANARY_VAULT_POS + Vector3(4.2, 0.0, 0.0),
		Color("ff9e44"),
		"诚庄贡米玉匣秘库（已开启！）\n[F] 领取贡米秘藏与水乡补给"
	)
	granary_stash_node.visible = false

	# 6. 4 Scenic Overlook Memory Viewpoints ([F] 登高打卡 + 2.8s 江南水乡明信片巡航!)
	viewpoint_nodes.clear()
	for vp in ChengzhuangLayout.SCENIC_VIEWPOINTS:
		var vnode := _make_beacon(
			"Viewpoint_" + str(vp.id),
			vp.pos,
			Color("72e8ff"),
			"★ 江南观景打卡点 · %s\n[F] 远眺留影（+60 分双语明信片）" % str(vp.title)
		)
		viewpoint_nodes[str(vp.id)] = vnode


func _make_beacon(bname: String, pos: Vector3, col: Color, text: String) -> Node3D:
	var n := Node3D.new()
	n.name = bname
	n.position = pos
	add_child(n)

	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.52
	tm.outer_radius = 0.60
	ring.mesh = tm
	ring.position = Vector3(0.0, 0.12, 0.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 1.65
	ring.material_override = mat
	n.add_child(ring)

	var lbl := Label3D.new()
	lbl.text = text
	lbl.font = game.font
	lbl.font_size = 24
	lbl.pixel_size = 0.0038
	lbl.modulate = col.lightened(0.25)
	lbl.outline_size = 5
	lbl.outline_modulate = Color("0c1c1e")
	lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	lbl.position = Vector3(0.0, 1.55, 0.0)
	lbl.visibility_range_end = 22.0
	n.add_child(lbl)
	return n


func _build_hud_and_overlays():
	# 1. Right-Side Water-Town Quest & Viewpoint Tracker Card
	quest_panel = PanelContainer.new()
	quest_panel.anchor_left = 1.0
	quest_panel.anchor_right = 1.0
	quest_panel.offset_left = -316.0
	quest_panel.offset_right = -14.0
	quest_panel.offset_top = 196.0
	quest_panel.offset_bottom = 398.0
	quest_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ps := StyleBoxFlat.new()
	ps.bg_color = Color(0.04, 0.11, 0.14, 0.84)
	ps.border_color = Color("4cd6cf")
	ps.set_border_width_all(1)
	ps.set_corner_radius_all(8)
	ps.set_content_margin_all(9)
	quest_panel.add_theme_stylebox_override("panel", ps)
	game.hud.add_child(quest_panel)

	quest_lbl = Label.new()
	quest_lbl.add_theme_font_override("font", game.font)
	quest_lbl.add_theme_font_size_override("font_size", 13)
	quest_lbl.add_theme_color_override("font_color", Color("e4faf8"))
	quest_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quest_panel.add_child(quest_lbl)

	# 2. Scenic Postcard Bottom Caption Banner (visible during 2.8s scenic overlook camera glide!)
	scenic_banner = PanelContainer.new()
	scenic_banner.anchor_left = 0.5
	scenic_banner.anchor_right = 0.5
	scenic_banner.anchor_top = 1.0
	scenic_banner.anchor_bottom = 1.0
	scenic_banner.offset_left = -380.0
	scenic_banner.offset_right = 380.0
	scenic_banner.offset_top = -148.0
	scenic_banner.offset_bottom = -24.0
	scenic_banner.visible = false
	scenic_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sbs := StyleBoxFlat.new()
	sbs.bg_color = Color(0.04, 0.12, 0.15, 0.88)
	sbs.border_color = Color("76e8ff")
	sbs.set_border_width_all(2)
	sbs.set_corner_radius_all(10)
	sbs.set_content_margin_all(14)
	scenic_banner.add_theme_stylebox_override("panel", sbs)
	game.ui.add_child(scenic_banner)

	scenic_banner_lbl = Label.new()
	scenic_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	scenic_banner_lbl.add_theme_font_override("font", game.font)
	scenic_banner_lbl.add_theme_font_size_override("font_size", 17)
	scenic_banner_lbl.add_theme_color_override("font_color", Color("effcff"))
	scenic_banner_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scenic_banner.add_child(scenic_banner_lbl)

	# Dedicated Camera3D for Scenic Overlook Postcard Pan
	scenic_cam = Camera3D.new()
	scenic_cam.name = "ChengzhuangScenicCam"
	scenic_cam.fov = 62.0
	scenic_cam.far = 620.0
	scenic_cam.current = false
	add_child(scenic_cam)

	# 3. Village NPC Dialogue Modal (shared cleanly across all 5 Jiangnan NPCs!)
	dialogue_overlay = Control.new()
	dialogue_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	dialogue_overlay.visible = false
	game.ui.add_child(dialogue_overlay)

	var dcard := PanelContainer.new()
	dcard.anchor_left = 0.5
	dcard.anchor_right = 0.5
	dcard.anchor_top = 0.5
	dcard.anchor_bottom = 0.5
	dcard.offset_left = -350.0
	dcard.offset_right = 350.0
	dcard.offset_top = -185.0
	dcard.offset_bottom = 185.0
	var ds := StyleBoxFlat.new()
	ds.bg_color = Color(0.04, 0.10, 0.13, 0.96)
	ds.border_color = Color("ffd466")
	ds.set_border_width_all(2)
	ds.set_corner_radius_all(12)
	ds.set_content_margin_all(22)
	dcard.add_theme_stylebox_override("panel", ds)
	dialogue_overlay.add_child(dcard)

	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 12)
	dcard.add_child(dv)

	dialogue_title_lbl = Label.new()
	dialogue_title_lbl.add_theme_font_override("font", game.font)
	dialogue_title_lbl.add_theme_font_size_override("font_size", 22)
	dialogue_title_lbl.add_theme_color_override("font_color", Color("ffe082"))
	dv.add_child(dialogue_title_lbl)

	dialogue_body_lbl = Label.new()
	dialogue_body_lbl.add_theme_font_override("font", game.font)
	dialogue_body_lbl.add_theme_font_size_override("font_size", 16)
	dialogue_body_lbl.add_theme_color_override("font_color", Color("e8f6f4"))
	dialogue_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dv.add_child(dialogue_body_lbl)

	dialogue_btn_ok = Button.new()
	dialogue_btn_ok.text = "知道了，这就出发！（Esc / 点击关闭）"
	dialogue_btn_ok.add_theme_font_override("font", game.font)
	dialogue_btn_ok.add_theme_font_size_override("font_size", 16)
	dialogue_btn_ok.pressed.connect(cancel_active_ui)
	dv.add_child(dialogue_btn_ok)

	# 4. Interactive Waterwheel / Lock-Gate 3-Round English Cipher Modal
	puzzle_overlay = Control.new()
	puzzle_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	puzzle_overlay.visible = false
	game.ui.add_child(puzzle_overlay)

	var pcard := PanelContainer.new()
	pcard.anchor_left = 0.5
	pcard.anchor_right = 0.5
	pcard.anchor_top = 0.5
	pcard.anchor_bottom = 0.5
	pcard.offset_left = -340.0
	pcard.offset_right = 340.0
	pcard.offset_top = -205.0
	pcard.offset_bottom = 205.0
	var pstyle := StyleBoxFlat.new()
	pstyle.bg_color = Color(0.03, 0.11, 0.14, 0.96)
	pstyle.border_color = Color("4ae8d8")
	pstyle.set_border_width_all(2)
	pstyle.set_corner_radius_all(12)
	pstyle.set_content_margin_all(22)
	pcard.add_theme_stylebox_override("panel", pstyle)
	puzzle_overlay.add_child(pcard)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 10)
	pcard.add_child(pv)

	puzzle_title_lbl = Label.new()
	puzzle_title_lbl.add_theme_font_override("font", game.font)
	puzzle_title_lbl.add_theme_font_size_override("font_size", 22)
	puzzle_title_lbl.add_theme_color_override("font_color", Color("7ff5ec"))
	pv.add_child(puzzle_title_lbl)

	puzzle_progress_lbl = Label.new()
	puzzle_progress_lbl.add_theme_font_override("font", game.font)
	puzzle_progress_lbl.add_theme_font_size_override("font_size", 14)
	puzzle_progress_lbl.add_theme_color_override("font_color", Color("ffd97d"))
	pv.add_child(puzzle_progress_lbl)

	puzzle_prompt_lbl = Label.new()
	puzzle_prompt_lbl.add_theme_font_override("font", game.font)
	puzzle_prompt_lbl.add_theme_font_size_override("font_size", 20)
	puzzle_prompt_lbl.add_theme_color_override("font_color", Color("ffffff"))
	pv.add_child(puzzle_prompt_lbl)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	pv.add_child(grid)

	puzzle_btns.clear()
	for i in 4:
		var b := Button.new()
		b.custom_minimum_size = Vector2(280, 48)
		b.add_theme_font_override("font", game.font)
		b.add_theme_font_size_override("font_size", 18)
		var idx := i
		b.pressed.connect(func(): _answer_puzzle(idx))
		grid.add_child(b)
		puzzle_btns.append(b)

	puzzle_status_lbl = Label.new()
	puzzle_status_lbl.add_theme_font_override("font", game.font)
	puzzle_status_lbl.add_theme_font_size_override("font_size", 14)
	puzzle_status_lbl.add_theme_color_override("font_color", Color("a8e8e0"))
	pv.add_child(puzzle_status_lbl)

	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 10)
	pv.add_child(hrow)

	var replay_btn := Button.new()
	replay_btn.text = "重听美音 [X]"
	replay_btn.add_theme_font_override("font", game.font)
	replay_btn.pressed.connect(replay_puzzle_audio)
	hrow.add_child(replay_btn)

	var close_btn := Button.new()
	close_btn.text = "暂离机关 (Esc)"
	close_btn.add_theme_font_override("font", game.font)
	close_btn.pressed.connect(cancel_active_ui)
	hrow.add_child(close_btn)

	# 5. [J] Chengzhuang Water-Town Port Journal Overlay
	journal_overlay = Control.new()
	journal_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	journal_overlay.visible = false
	game.ui.add_child(journal_overlay)

	var jcard := PanelContainer.new()
	jcard.anchor_left = 0.5
	jcard.anchor_right = 0.5
	jcard.anchor_top = 0.5
	jcard.anchor_bottom = 0.5
	jcard.offset_left = -370.0
	jcard.offset_right = 370.0
	jcard.offset_top = -255.0
	jcard.offset_bottom = 255.0
	var js := StyleBoxFlat.new()
	js.bg_color = Color(0.04, 0.11, 0.14, 0.96)
	js.border_color = Color("5ef2d6")
	js.set_border_width_all(2)
	js.set_corner_radius_all(12)
	js.set_content_margin_all(22)
	jcard.add_theme_stylebox_override("panel", js)
	journal_overlay.add_child(jcard)

	var jv := VBoxContainer.new()
	jv.add_theme_constant_override("separation", 12)
	jcard.add_child(jv)

	var jtitle := Label.new()
	jtitle.text = "诚庄村河港 · 江南水乡特勤手账 [J]"
	jtitle.add_theme_font_override("font", game.font)
	jtitle.add_theme_font_size_override("font_size", 22)
	jtitle.add_theme_color_override("font_color", Color("8ef8e8"))
	jv.add_child(jtitle)

	journal_body = Label.new()
	journal_body.add_theme_font_override("font", game.font)
	journal_body.add_theme_font_size_override("font_size", 14)
	journal_body.add_theme_color_override("font_color", Color("e8faf8"))
	journal_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	journal_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	jv.add_child(journal_body)

	var jclose := Button.new()
	jclose.text = "合上手账 (J / Esc)"
	jclose.add_theme_font_override("font", game.font)
	jclose.pressed.connect(cancel_active_ui)
	jv.add_child(jclose)


func _input(event):
	if not map_enabled or not scenic_active:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var code = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		if code == KEY_ESCAPE or code == KEY_SPACE or (code == KEY_F and scenic_timer > 0.25):
			_end_scenic_pan()
			get_viewport().set_input_as_handled()


func _process(delta: float):
	if not map_enabled:
		return
	clock_sec += delta
	# Gentle pulse on READY_TO_TURN_IN golden beacons & overhead badges
	for nid in npc_nodes:
		var rec: Dictionary = npc_nodes[nid]
		var beam: MeshInstance3D = rec.beam
		if is_instance_valid(beam) and beam.visible:
			var bmat: StandardMaterial3D = rec.beam_mat
			if bmat != null:
				bmat.albedo_color.a = 0.22 + 0.14 * (sin(clock_sec * 3.6) * 0.5 + 0.5)
			var bdg: Label3D = rec.badge
			if is_instance_valid(bdg):
				bdg.position.y = (2.18 if nid == "kid_abao" else 2.52) + sin(clock_sec * 4.2) * 0.10

	# Advance 2.8s Scenic Overlook Camera Glide smoothly
	if scenic_active:
		scenic_timer += delta
		var t := clampf(scenic_timer / maxf(0.1, scenic_duration), 0.0, 1.0)
		var smooth := t * t * (3.0 - 2.0 * t)
		if is_instance_valid(scenic_cam):
			scenic_cam.global_position = scenic_start_pos.lerp(scenic_end_pos, smooth)
			if scenic_cam.global_position.distance_to(scenic_look_pos) > 0.15:
				scenic_cam.look_at(scenic_look_pos, Vector3.UP)
		if scenic_timer >= scenic_duration:
			_end_scenic_pan()


func get_interact_hint() -> String:
	if not map_enabled or not is_instance_valid(game) or not is_instance_valid(game.player):
		return ""
	var ppos: Vector3 = game.player.position
	# 1. Any of the 5 named NPCs (shows exact Accept / In-Progress / Turn-In hint!)
	for spec in NPC_SPECS:
		if ppos.distance_to(spec.pos) <= 4.5:
			var st := str(quest_states.get(str(spec.quest), "unaccepted"))
			if st == "ready_to_turn_in":
				return "[F] 向 %s 交付任务领取奖励！" % str(spec.name)
			elif st == "unaccepted":
				return "[F] 与 %s 对话（接取任务）" % str(spec.name)
			return "[F] 与 %s 对话" % str(spec.name)
	# 2. Cargo Manifests (Q1)
	for item in ChengzhuangLayout.CARGO_MANIFEST_SPOTS:
		var mid := str(item.id)
		if not manifests_found.get(mid, false) and ppos.distance_to(item.pos) <= 4.6:
			return "[F] 拾取失落漕运运单「%s」" % str(item.en)
	# 3. Jiangnan Tea-Leaf Clues (Q3)
	for titem in ChengzhuangLayout.TEA_CLUE_SPOTS:
		var tid := str(titem.id)
		if not tea_clues_found.get(tid, false) and ppos.distance_to(titem.pos) <= 4.6:
			return "[F] 拾取江南香茶谱「%s」（%s）" % [str(titem.en), str(titem.zh)]
	# 4. Waterwheel Puzzle (Q2)
	if not waterwheel_puzzled and ppos.distance_to(ChengzhuangLayout.WATERWHEEL_INTERACT_POS) <= 4.6:
		return "[F] 破译古水车复流英语机关"
	# 5. Secret Granary Tribute Stash
	if quest_waterwheel and not granary_stash_claimed and ppos.distance_to(ChengzhuangLayout.GRANARY_VAULT_POS + Vector3(4.2, 0.0, 0.0)) <= 4.6:
		return "[F] 开启诚庄大粮仓贡米秘库"
	# 6. Lock-Gate Cipher (Q4)
	if not lock_gate_puzzled and ppos.distance_to(ChengzhuangLayout.LOCK_GATE_INTERACT_POS) <= 4.8:
		return "[F] 破译东岸古船闸密码（激活捷径撤离点）"
	# 7. 4 Scenic Overlook Memory Viewpoints
	for vp in ChengzhuangLayout.SCENIC_VIEWPOINTS:
		if ppos.distance_to(vp.pos) <= 4.4:
			var done_s := "（再赏风景）" if viewpoints_visited.get(str(vp.id), false) else "（+60 分双语明信片）"
			return "[F] 登高打卡 · %s %s" % [str(vp.title), done_s]
	return ""


func try_interact() -> bool:
	if not map_enabled or is_busy() or not is_instance_valid(game) or not is_instance_valid(game.player):
		return false
	var ppos: Vector3 = game.player.position

	# 1. Talk to / Turn-In with any of the 5 Named Jiangnan NPCs
	for spec in NPC_SPECS:
		if ppos.distance_to(spec.pos) <= 4.6:
			_interact_npc(str(spec.id))
			return true

	# 2. Pick up Cargo Manifests (Q1)
	for item in ChengzhuangLayout.CARGO_MANIFEST_SPOTS:
		var mid := str(item.id)
		if not manifests_found.get(mid, false) and ppos.distance_to(item.pos) <= 4.6:
			_claim_manifest(item)
			return true

	# 3. Pick up Jiangnan Tea-Leaf Clues (Q3)
	for titem in ChengzhuangLayout.TEA_CLUE_SPOTS:
		var tid := str(titem.id)
		if not tea_clues_found.get(tid, false) and ppos.distance_to(titem.pos) <= 4.6:
			_claim_tea_clue(titem)
			return true

	# 4. West Waterwheel Mill English Irrigation Puzzle (Q2)
	if not waterwheel_puzzled and ppos.distance_to(ChengzhuangLayout.WATERWHEEL_INTERACT_POS) <= 4.6:
		_start_puzzle("waterwheel")
		return true

	# 5. Claim Secret Granary Tribute Stash (unlocked once Master Chen Q2 turned in!)
	if quest_waterwheel and not granary_stash_claimed and ppos.distance_to(ChengzhuangLayout.GRANARY_VAULT_POS + Vector3(4.2, 0.0, 0.0)) <= 4.6:
		_claim_granary_stash()
		return true

	# 6. East Canal Lock-Gate Cipher Puzzle (Q4)
	if not lock_gate_puzzled and ppos.distance_to(ChengzhuangLayout.LOCK_GATE_INTERACT_POS) <= 4.8:
		_start_puzzle("lock_gate")
		return true

	# 7. Trigger Scenic Overlook Viewpoint Postcard Pan
	for vp in ChengzhuangLayout.SCENIC_VIEWPOINTS:
		if ppos.distance_to(vp.pos) <= 4.5:
			trigger_scenic_viewpoint(vp)
			return true

	return false


func _interact_npc(nid: String):
	if nid == "zhou":
		boatman_talked = true
		game.play_sfx("oar_splash", -6)
		var st := str(quest_states.manifests)
		if st == "ready_to_turn_in":
			turn_in_quest("manifests")
			_show_dialogue("老船工 · 周伯（任务交付完成！）",
				"「太棒啦年轻游侠！三份英语漕运运单全都完好无损地送回来啦！\n\n"
				+ "★ 交付奖励已发放：【河港护佑】生命+25、护盾+35、备弹+24、+120 分与水乡藏品！\n\n"
				+ "北边『盘龙古渡』水下盘踞着守护诚庄百年的『沧澜镇水真龙』——靠近龙潭 26 米内它就会破水腾空，祝你破阵凯旋！」",
				"太好啦，多谢周伯！（Esc / 点击关闭）")
			return
		elif st == "completed":
			_play_npc_anim("zhou", "Wave")
			_show_dialogue("老船工 · 周伯（诚庄古渡）",
				"「运单已经妥帖入库啦！现在雾隐水匪被赶到村子外围去了，村里又恢复了往日的热闹。\n"
				+ "记得去茶棚找柳阿婆喝杯花茶，也别忘了爬上望江古亭二楼看看全村水网风景！」")
			return
		if st == "unaccepted":
			quest_states["manifests"] = "in_progress"
			_refresh_npc_badges()
		_play_npc_anim("zhou", "Wave")
		_show_dialogue("老船工 · 周伯（接取任务：寻回漕运运单）",
			("「欢迎来到诚庄村河港！雾隐水匪趁晨雾偷走了三份英语漕运运单（已寻回 %d/3）：\n"
			+ "  • 南岸东侧乌篷泊位（ferry）\n"
			+ "  • 西岸古水车稻田北头（grain）\n"
			+ "  • 东岸造船坞木吊架下（harbor）\n\n"
			+ "★ 集齐 3 份运单后，请回到这里找我【交付任务】，我立刻为你加持【河港护佑】！」") % manifests_found.size(),
			"没问题，包在我身上！（接取任务）")

	elif nid == "carpenter_chen":
		game.play_sfx("hit_correct", -10)
		var st := str(quest_states.waterwheel)
		if st == "ready_to_turn_in":
			turn_in_quest("waterwheel")
			_show_dialogue("老木匠 · 陈师傅（任务交付完成！）",
				"「哈哈，听这哗啦啦的水声！十二只竹筒车起清江水，顺着高架渡槽一路灌进了西外环稻田！\n\n"
				+ "★ 交付奖励已发放：+130 分，并且我已经帮你打开中岛『诚庄大粮仓』里的【贡米玉匣秘库】！快去粮仓东侧领取秘藏吧！」",
				"太壮观了，这就去粮仓看看！")
			return
		elif st == "completed":
			_play_npc_anim("carpenter_chen", "Wave")
			_show_dialogue("老木匠 · 陈师傅（西岸水车磨坊）",
				"「水车渡槽转得比往年还顺畅！今年西外环的六块梯田准保大丰收！粮仓秘库也为你敞开着呢。」")
			return
		if st == "unaccepted":
			quest_states["waterwheel"] = "in_progress"
			_refresh_npc_badges()
		_play_npc_anim("carpenter_chen", "Wave")
		_show_dialogue("老木匠 · 陈师傅（接取任务：修复古水车渡槽）",
			"「小游侠来得正好！古水车的齿轮卡住了，只能慢慢转，高架渡槽还没法全速把河水车进西边外环稻田！\n\n"
			+ "请按 [F] 校准我身旁的『古水车复流机关』（答对 3 轮英语单词）。\n"
			+ "★ 修好之后立刻回来找我【交付任务】，我就把『诚庄大粮仓』秘库钥匙交给你！」",
			"交给我来校准水车！（接取任务）")

	elif nid == "granny_liu":
		game.play_sfx("ammo_pickup", -10)
		var st := str(quest_states.tea)
		if st == "ready_to_turn_in":
			turn_in_quest("tea")
			_show_dialogue("茶棚 · 柳阿婆（任务交付完成！）",
				"「哎哟真是好孩子！茉莉花茶（jasmine）和荷香碧螺（lotus）两张茶谱都找齐啦，整条河街马上又要茶香四溢喽！\n\n"
				+ "★ 交付奖励已发放：急救包 +1、生命+30、护盾+30、+120 分，以及传家宝【江南碧螺春茶盏】！」",
				"谢谢柳阿婆的香茶！")
			return
		elif st == "completed":
			_play_npc_anim("granny_liu", "Wave")
			_show_dialogue("茶棚 · 柳阿婆（临河古茶棚）",
				"「茶炉上的铜壶正咕嘟咕嘟冒热气呢！随时欢迎进茶棚歇歇脚、听听对面水上古戏台的清风！」")
			return
		if st == "unaccepted":
			quest_states["tea"] = "in_progress"
			_refresh_npc_badges()
		_play_npc_anim("granny_liu", "Wave")
		_show_dialogue("茶棚 · 柳阿婆（接取任务：寻回江南香茶谱）",
			("「孩子，欢迎走进临河古茶棚！早晨一阵江风把我的两张双语香茶谱吹飞了（已寻回 %d/2）：\n"
			+ "  • 南岸早市鱼货摊旁 —— 茉莉花茶（jasmine）\n"
			+ "  • 中心水上古戏台前 —— 荷香碧螺（lotus）\n\n"
			+ "★ 帮阿婆捡回两张茶谱后，回到茶棚找我【交付任务】，阿婆送你急救包和珍藏茶盏！」") % tea_clues_found.size(),
			"好嘞，这就去帮阿婆找茶谱！（接取任务）")

	elif nid == "scholar_shen":
		game.play_sfx("hit_correct", -10)
		var st := str(quest_states.lock_gate)
		if st == "ready_to_turn_in":
			turn_in_quest("lock_gate")
			_show_dialogue("水闸 · 沈先生（任务交付完成！）",
				"「妙哉妙哉！英语闸门密码一气呵成，千年古船闸稳稳升起，东岸捷径撤离点已全面通航！\n\n"
				+ "★ 交付奖励已发放：+160 分，并赠你诚庄非遗大金【乌篷雕花船模】（估值 920）！达标后可直接从东岸船闸快速撤离！」",
				"多谢沈先生馈赠！")
			return
		elif st == "completed":
			_play_npc_anim("scholar_shen", "Wave")
			_show_dialogue("水闸 · 沈先生（东岸古船闸）",
				"「古船闸现已畅通无阻，东岸船闸捷径撤离点随时为你亮着绿灯！」")
			return
		if st == "unaccepted":
			quest_states["lock_gate"] = "in_progress"
			_refresh_npc_badges()
		_play_npc_anim("scholar_shen", "Wave")
		_show_dialogue("水闸 · 沈先生（接取任务：开启东岸古船闸）",
			"「游侠请留步！这具东岸古船闸的绞盘由三道英语水文密码锁住。\n\n"
			+ "只需在我身旁的『古船闸绞盘』按 [F] 连续答对 3 个单词，即可升起闸门、激活【东岸捷径撤离点】！\n"
			+ "★ 开闸后别忘了回来找我【交付任务】，领取传说藏品【乌篷雕花船模】！」",
			"明白，立刻破译船闸密码！（接取任务）")

	elif nid == "kid_abao":
		game.play_sfx("ammo_pickup", -8)
		var st := str(quest_states.scenic)
		if st == "ready_to_turn_in":
			turn_in_quest("scenic")
			_show_dialogue("好奇娃 · 阿宝（观景打卡全部完成！）",
				"「哇塞！你真的把诚庄最美的 4 处江南风景全都打卡集齐啦！太厉害了！\n\n"
				+ "★ 交付奖励已发放：+180 分 + 珍藏纪念【江南画卷徽章】！你现在比我还熟悉诚庄村的每一座桥和水车呢！」",
				"诚庄村的风景真美！")
			return
		elif st == "completed":
			_play_npc_anim("kid_abao", "Cheer")
			_show_dialogue("好奇娃 · 阿宝（望江亭广场）",
				"「嘿嘿，随时可以再爬上望江古亭二楼看远处的江南河道和青山哦！」")
			return
		if st == "unaccepted":
			quest_states["scenic"] = "in_progress"
			_refresh_npc_badges()
		_play_npc_anim("kid_abao", "Wave")
		_show_dialogue("好奇娃 · 阿宝（观景打卡向导：%d/4）" % viewpoints_visited.size(),
			("「大哥哥/大姐姐快看我身后！这座『望江揽胜双层古亭』的楼梯是可以直接爬上二楼看全景的哦！\n\n"
			+ "诚庄村藏着 4 处超美的双语观景打卡点（已打卡 %d/4）：\n"
			+ "  1) 望江古亭二楼全景  2) 西岸古水车飞瀑渡槽\n"
			+ "  3) 水上古戏台水榭    4) 北端盘龙古桥龙潭\n\n"
			+ "★ 每打卡一处都能收听双语诗句并得 +60 分，集齐 4 处回来找我【交付】还有神秘徽章哦！」") % viewpoints_visited.size(),
			"太酷了，这就去爬亭子打卡！")


func _show_dialogue(title: String, body: String, btn_text: String = "知道了，这就出发！（Esc / 点击关闭）"):
	dialogue_title_lbl.text = title
	dialogue_body_lbl.text = body
	dialogue_btn_ok.text = btn_text
	dialogue_overlay.visible = true
	if is_instance_valid(quest_panel):
		quest_panel.visible = false
	game.paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh_quest_hud()


func turn_in_quest(qid: String) -> bool:
	## Complete a READY_TO_TURN_IN quest and grant full NPC reward + Cheer animation!
	if str(quest_states.get(qid, "")) != "ready_to_turn_in":
		return false
	quest_states[qid] = "completed"
	if qid == "manifests":
		quest_manifests = true
		_play_npc_anim("zhou", "Cheer")
		game.rules.score += 120
		if is_instance_valid(game.combat):
			game.combat.heal(25, 35)
		game.player.add_reserve_ammo(24)
		if game.rules.can_loot():
			if game.rules.is_confidential():
				game.rules.add_loot("漕运黄铜船铃", 190, 4)
			else:
				game.rules.add_loot("水乡竹编鱼篓", 110, 3)
		game.play_sfx("loot_epic", -7)
		game._notice("★ 交付「周伯运单」完成！获得【河港护佑】生命+25 护盾+35 备弹+24 +120 分！", Color("66f5c8"))
	elif qid == "waterwheel":
		quest_waterwheel = true
		_play_npc_anim("carpenter_chen", "Cheer")
		if is_instance_valid(granary_stash_node):
			granary_stash_node.visible = true
		game.rules.score += 130
		game.play_sfx("loot_epic", -7)
		game._notice("★ 交付「修复古水车」完成！陈师傅已为你开启大粮仓【贡米玉匣秘库】（+130 分）！", Color("66f5cc"))
	elif qid == "tea":
		quest_tea = true
		_play_npc_anim("granny_liu", "Cheer")
		game.rules.score += 120
		game.player.medkits += 1
		if is_instance_valid(game.combat):
			game.combat.heal(30, 30)
		if game.rules.can_loot():
			game.rules.add_loot("江南碧螺春茶盏", 220, 4)
		game.play_sfx("loot_epic", -7)
		game._notice("★ 交付「柳阿婆香茶谱」完成！获得急救包+1、生命+30、护盾+30 与【江南碧螺春茶盏】！", Color("7cf59b"))
	elif qid == "lock_gate":
		quest_lock_gate = true
		_play_npc_anim("scholar_shen", "Cheer")
		game.rules.score += 160
		if game.rules.can_loot():
			game.rules.add_loot("乌篷雕花船模", 920, 6)
		game.play_sfx("loot_epic", -6)
		game._notice("★ 交付「东岸古船闸」完成！获得传说大金【乌篷雕花船模】+160 分！", Color("ffd866"))
	elif qid == "scenic":
		quest_scenic = true
		_play_npc_anim("kid_abao", "Cheer")
		game.rules.score += 180
		if game.rules.can_loot():
			game.rules.add_loot("江南画卷徽章", 320, 5)
		game.play_sfx("loot_epic", -6)
		game._notice("★ 交付「江南四景打卡」完成！获得【江南画卷徽章】+180 分！", Color("76e8ff"))
	_refresh_npc_badges()
	_refresh_quest_hud()
	return true


func _claim_manifest(item: Dictionary):
	var mid := str(item.id)
	manifests_found[mid] = true
	if manifest_nodes.has(mid) and is_instance_valid(manifest_nodes[mid]):
		manifest_nodes[mid].visible = false
	game.play_sfx("ammo_pickup", -8)
	game.speak_english(str(item.en))
	game.rules.score += 40
	if str(quest_states.manifests) == "unaccepted":
		quest_states["manifests"] = "in_progress"
	if manifests_found.size() >= ChengzhuangLayout.CARGO_MANIFEST_SPOTS.size() and str(quest_states.manifests) != "completed":
		quest_states["manifests"] = "ready_to_turn_in"
		game._notice("★ 3/3 运单已集齐！请回到南岸渡口【老船工·周伯】金色光柱处按 [F] 交付任务！", Color("ffe64d"))
	else:
		game._notice("寻回漕运运单：%s（%s） +40 分（%d/3）" % [str(item.en), str(item.zh), manifests_found.size()], Color("ffe288"))
	_refresh_npc_badges()
	_refresh_quest_hud()


func _claim_tea_clue(item: Dictionary):
	var tid := str(item.id)
	tea_clues_found[tid] = true
	if tea_nodes.has(tid) and is_instance_valid(tea_nodes[tid]):
		tea_nodes[tid].visible = false
	game.play_sfx("ammo_pickup", -8)
	game.speak_english(str(item.en))
	game.rules.score += 35
	if str(quest_states.tea) == "unaccepted":
		quest_states["tea"] = "in_progress"
	if tea_clues_found.size() >= ChengzhuangLayout.TEA_CLUE_SPOTS.size() and str(quest_states.tea) != "completed":
		quest_states["tea"] = "ready_to_turn_in"
		game._notice("★ 2/2 江南香茶谱已集齐！请回到临河古茶棚【柳阿婆】金色光柱处按 [F] 交付任务！", Color("ffe64d"))
	else:
		game._notice("寻回香茶谱：%s（%s） +35 分（%d/2）" % [str(item.en), str(item.zh), tea_clues_found.size()], Color("7cf59b"))
	_refresh_npc_badges()
	_refresh_quest_hud()


func trigger_scenic_viewpoint(vp: Dictionary):
	var vid := str(vp.id)
	var first_time := not bool(viewpoints_visited.get(vid, false))
	viewpoints_visited[vid] = true
	if first_time:
		game.rules.score += 60
		if str(quest_states.scenic) == "unaccepted":
			quest_states["scenic"] = "in_progress"
		if viewpoints_visited.size() >= ChengzhuangLayout.SCENIC_VIEWPOINTS.size() and str(quest_states.scenic) != "completed":
			quest_states["scenic"] = "ready_to_turn_in"
			game._notice("★ 4/4 诚庄风景全部打卡完成！去找望江亭广场【阿宝】金色光柱处交付领奖！", Color("76e8ff"))
		else:
			game._notice("★ 风景打卡：%s（+60 分 · %d/4）" % [str(vp.title), viewpoints_visited.size()], Color("76e8ff"))
	game.play_sfx("cipher_unlock", -9)
	game.speak_english(str(vp.get("tts", "river")))
	_refresh_npc_badges()
	_refresh_quest_hud()

	# Smooth 2.8s scenic camera glide (runs full real camera switch & restore lifecycle in both live play & QA!)
	scenic_active = true
	scenic_timer = 0.0
	scenic_duration = 2.8
	if is_instance_valid(game.player) and game.player.has_method("clear_movement_input"):
		game.player.clear_movement_input()
	var p_cam: Camera3D = game.player.camera if is_instance_valid(game.player) else null
	scenic_start_pos = p_cam.global_position if is_instance_valid(p_cam) else Vector3(vp.cam_pos)
	scenic_end_pos = Vector3(vp.cam_pos)
	scenic_look_pos = Vector3(vp.cam_look)
	if is_instance_valid(scenic_cam):
		scenic_cam.global_position = scenic_start_pos
		if scenic_start_pos.distance_to(scenic_look_pos) > 0.15:
			scenic_cam.look_at(scenic_look_pos, Vector3.UP)
		scenic_cam.current = true
	if is_instance_valid(scenic_banner) and is_instance_valid(scenic_banner_lbl):
		scenic_banner_lbl.text = "【%s】\n%s\n%s\n（2.8 秒后自动返回 · 按 [Space] / [Esc] 可随时提前返回）" % [str(vp.title), str(vp.zh), str(vp.en)]
		scenic_banner.visible = true
	if is_instance_valid(quest_panel):
		quest_panel.visible = false
	game.paused = true


func _end_scenic_pan():
	scenic_active = false
	if is_instance_valid(scenic_cam):
		scenic_cam.current = false
	if is_instance_valid(scenic_banner):
		scenic_banner.visible = false
	if is_instance_valid(game) and is_instance_valid(game.player):
		if is_instance_valid(game.player.camera):
			game.player.camera.current = true
		game.player.set_third_person(game.player.third_person, true)
		game.paused = false
		if map_enabled and game.rules.phase in ["active", "extracting"] and not game.menu.visible:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if is_instance_valid(quest_panel):
		quest_panel.visible = map_enabled and not (is_instance_valid(game) and game.is_dragon_boss_active())


func _claim_granary_stash():
	granary_stash_claimed = true
	if is_instance_valid(granary_stash_node):
		granary_stash_node.visible = false
	game.play_sfx("loot_epic", -6)
	game.rules.score += 150
	game.player.add_reserve_ammo(30)
	game.player.medkits += 1
	if game.rules.can_loot():
		game.rules.add_loot("诚庄贡米玉匣", 390, 5)
	game._notice("★ 开启诚庄大粮仓秘库！获得【诚庄贡米玉匣】+150 分、急救包 +1、备弹 +30！", Color("ffd466"))
	_refresh_quest_hud()


func _start_puzzle(kind: String):
	puzzle_kind = kind
	puzzle_active = true
	puzzle_round = 0
	puzzle_goal = 3
	if str(quest_states.get(kind, "unaccepted")) == "unaccepted":
		quest_states[kind] = "in_progress"
		_refresh_npc_badges()
	puzzle_overlay.visible = true
	if is_instance_valid(quest_panel):
		quest_panel.visible = false
	game.paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if kind == "waterwheel":
		puzzle_title_lbl.text = "西岸古水车复流机关 · 英语拼词校准"
	else:
		puzzle_title_lbl.text = "东岸古船闸绞盘 · 英语密码解锁"
	_next_puzzle_round()


func _next_puzzle_round():
	var pool: Array = game.pool if not game.pool.is_empty() else game.words
	if pool.size() < 4:
		pool = game.words
	var picks: Array = pool.duplicate()
	picks.shuffle()
	picks = picks.slice(0, mini(4, picks.size()))
	puzzle_correct_idx = rng.randi() % picks.size()
	puzzle_word = picks[puzzle_correct_idx]
	puzzle_choices = picks
	puzzle_progress_lbl.text = "校准进度：%d / %d（答对 %d 轮立即启动机关！）" % [puzzle_round, puzzle_goal, puzzle_goal]
	puzzle_prompt_lbl.text = "听音辨词 / 中文释义：「%s」" % str(puzzle_word.get("chinese", ""))
	puzzle_status_lbl.text = "请选择对应的正确英语单词（按 [X] 可重听美音）"
	for i in 4:
		var btn: Button = puzzle_btns[i]
		if i < puzzle_choices.size():
			btn.text = str(puzzle_choices[i].get("english", ""))
			btn.disabled = false
	replay_puzzle_audio()


func replay_puzzle_audio():
	if puzzle_active and not puzzle_word.is_empty():
		game.speak_english(str(puzzle_word.get("english", "")))


func _answer_puzzle(idx: int):
	if not puzzle_active:
		return
	var en := str(puzzle_word.get("english", ""))
	var wid := str(puzzle_word.get("id", ""))
	var ok := (idx == puzzle_correct_idx)
	game.rules.answered += 1
	if ok:
		game.rules.correct += 1
	if wid != "":
		game.rules.learning.record_recognition(wid, ok, puzzle_choices.size(), false, -1, "chengzhuang_" + puzzle_kind, "text_audio")
	if ok:
		game.play_sfx("hit_correct", -9)
		puzzle_round += 1
		if puzzle_round >= puzzle_goal:
			_complete_puzzle()
		else:
			puzzle_status_lbl.text = "校准成功！齿轮转动中……进入下一轮！"
			_next_puzzle_round()
	else:
		game.play_sfx("hit_wrong", -10)
		puzzle_status_lbl.text = "拼词偏差！正确单词是「%s」，请再仔细听一遍美音！" % en
		replay_puzzle_audio()


func solve_puzzle_for_test(kind: String):
	if not puzzle_active:
		_start_puzzle(kind)
	while puzzle_active:
		_answer_puzzle(puzzle_correct_idx)


func _complete_puzzle():
	var kind := puzzle_kind
	cancel_active_ui()
	game.play_sfx("cipher_unlock", -7)
	if kind == "waterwheel":
		waterwheel_puzzled = true
		if is_instance_valid(waterwheel_marker):
			waterwheel_marker.visible = false
		if is_instance_valid(game.chengzhuang_world):
			game.chengzhuang_world.set_waterwheel_restored(true)
		if str(quest_states.waterwheel) != "completed":
			quest_states["waterwheel"] = "ready_to_turn_in"
		game._notice("★ 古水车渡槽全速车水灌田！请向身旁【陈师傅】金色光柱按 [F] 交付任务解锁粮仓秘库！", Color("ffe64d"))
	elif kind == "lock_gate":
		lock_gate_puzzled = true
		if is_instance_valid(lock_gate_marker):
			lock_gate_marker.visible = false
		if is_instance_valid(game.chengzhuang_world):
			game.chengzhuang_world.unlock_canal_lock_gate(true)
		if str(quest_states.lock_gate) != "completed":
			quest_states["lock_gate"] = "ready_to_turn_in"
		game._notice("★ 东岸古船闸升起、捷径撤离点已激活！请向身旁【沈先生】金色光柱按 [F] 交付任务领取大金！", Color("ffe64d"))
	_refresh_npc_badges()
	_refresh_quest_hud()


func _state_icon(qid: String) -> String:
	var st := str(quest_states.get(qid, "unaccepted"))
	if st == "completed":
		return "✓"
	if st == "ready_to_turn_in":
		return "★"
	if st == "in_progress":
		return "◐"
	return "!"


func _state_tag(qid: String, prog_text: String, npc_name: String) -> String:
	var st := str(quest_states.get(qid, "unaccepted"))
	if st == "completed":
		return "已交付完成"
	if st == "ready_to_turn_in":
		return "找%s交付！" % npc_name
	return prog_text


func _refresh_quest_hud():
	if not is_instance_valid(quest_lbl) or not is_instance_valid(game):
		return
	var camps_done := int(game.rules.outposts_cleared)
	var camps_req := int(game.rules.required_outposts())
	var drag_done: bool = is_instance_valid(game.dragon_boss) and bool(game.dragon_boss.boss_defeated)
	var mode_tag := str(game.rules.mode_label())
	quest_lbl.text = (
		"【诚庄村河港 · %s】 [J]手账\n"
		+ "%s 周伯运单：%s\n"
		+ "%s 陈师傅水车：%s\n"
		+ "%s 柳阿婆茶谱：%s\n"
		+ "%s 沈先生船闸：%s\n"
		+ "%s 阿宝四景打卡：%s\n"
		+ "%s 外围水匪营地：%d/%d 处\n"
		+ "%s 沧澜镇水真龙：%s"
	) % [
		mode_tag,
		_state_icon("manifests"), _state_tag("manifests", "%d/3" % manifests_found.size(), "周伯"),
		_state_icon("waterwheel"), _state_tag("waterwheel", "待校准", "陈师傅"),
		_state_icon("tea"), _state_tag("tea", "%d/2" % tea_clues_found.size(), "柳阿婆"),
		_state_icon("lock_gate"), _state_tag("lock_gate", "待破译", "沈先生"),
		_state_icon("scenic"), _state_tag("scenic", "%d/4" % viewpoints_visited.size(), "阿宝"),
		"✓" if camps_done >= camps_req else "○", camps_done, camps_req,
		"✓" if drag_done else "★", "已平息！" if drag_done else "潜伏北港龙潭"
	]


func _refresh_journal_text():
	if not is_instance_valid(journal_body) or not is_instance_valid(game):
		return
	var camps_done := int(game.rules.outposts_cleared)
	var camps_req := int(game.rules.required_outposts())
	var drag_done: bool = is_instance_valid(game.dragon_boss) and bool(game.dragon_boss.boss_defeated)
	journal_body.text = (
		"战区档案：SEC-01C // 诚庄村河港（江南水乡大河港 · 活态村落）\n"
		+ "当前难度：%s（撤离限时 %d 分钟 · 需清剿 %d 处外围营地 · 达标分 %d · 命中率 %d%%）\n\n"
		+ "1) [%s] 周伯漕运运单（%d/3）—— 寻回 3 份运单后回南岸渡口找【周伯】交付，获【河港护佑】\n"
		+ "2) [%s] 陈师傅古水车渡槽 —— 校准水车英语机关后找【陈师傅】交付，开启大粮仓秘库\n"
		+ "3) [%s] 柳阿婆江南香茶谱（%d/2）—— 寻回茉莉/荷香茶谱后回临河茶棚找【柳阿婆】交付\n"
		+ "4) [%s] 沈先生东岸古船闸 —— 破译密码开闸后找【沈先生】交付，获【乌篷雕花船模】与捷径撤离\n"
		+ "5) [%s] 阿宝四景打卡（%d/4）—— 望江亭二楼 / 古水车渡槽 / 水上古戏台 / 盘龙古桥\n"
		+ "6) [%s] 清剿外围雾隐营地（%d/%d） · 挑战北端龙潭『沧澜镇水真龙』（%s）\n"
		+ "7) 水乡文化探索点：%d/6 已考证 · 已交付水乡祝福：%d/4"
	) % [
		game.rules.mode_label(),
		int(round(game.rules.run_time_limit_seconds() / 60.0)),
		camps_req,
		int(game.rules.extraction_score_required()),
		int(round(game.rules.required_extract_accuracy() * 100.0)),
		_state_tag("manifests", "进行中", "周伯"), manifests_found.size(),
		_state_tag("waterwheel", "待探索", "陈师傅"),
		_state_tag("tea", "进行中", "柳阿婆"), tea_clues_found.size(),
		_state_tag("lock_gate", "待探索", "沈先生"),
		_state_tag("scenic", "进行中", "阿宝"), viewpoints_visited.size(),
		"已达标" if camps_done >= camps_req else "进行中", camps_done, camps_req,
		"已击败" if drag_done else "潜伏北港",
		lore_solved_ids.size(),
		completed_blessing_count(),
	]
