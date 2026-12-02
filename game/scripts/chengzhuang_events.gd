extends Node3D
## Yanshan Force v0.10.0_dev3 — "诚庄村河港" Water-Town NPC Boatman Zhou, Cargo Manifests,
## Waterwheel English Irrigation Puzzle, Unlockable Canal Lock-Gate Shortcut Extraction & [J] Port Journal!

const ChengzhuangLayout = preload("res://scripts/chengzhuang_layout.gd")
const NPC_BOATMAN_ZHOU_GLB := "res://assets/slice/npc_boatman_zhou.glb"

var game
var map_enabled: bool = false
var rng := RandomNumberGenerator.new()

# Water-Town Quest Progress State
var boatman_talked: bool = false
var manifests_found: Dictionary = {}   # id -> bool
var quest_manifests: bool = false      # Q1: 寻回3份失落漕运运单 (grants Dragon Raid Blessing!)
var quest_waterwheel: bool = false     # Q2: 修复西岸古水车磨坊 (unlocks Granary Secret Tribute Stash!)
var granary_stash_claimed: bool = false
var quest_lock_gate: bool = false      # Q3: 开启东岸古船闸 (activates Shortcut Extraction Dock #2!)
var lore_solved_ids: Dictionary = {}   # 6 water-town cultural lore clues

# 3D NPC & Interactive World Markers
var zhou_root: Node3D = null
var zhou_anim: AnimationPlayer = null
var manifest_nodes: Dictionary = {}    # id -> Node3D
var waterwheel_marker: Node3D = null
var lock_gate_marker: Node3D = null
var granary_stash_node: Node3D = null

# Interactive UI Overlays (cleanly isolated under game.ui / game.hud)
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
	_spawn_boatman_zhou()
	_spawn_world_interactables()
	_build_hud_and_overlays()
	set_map_enabled(false)


func set_map_enabled(on: bool):
	map_enabled = on
	visible = on
	if is_instance_valid(quest_panel):
		quest_panel.visible = on and not (is_instance_valid(game) and game.is_dragon_boss_active())
	if not on:
		cancel_active_ui()
	else:
		_refresh_quest_hud()


func reset_for_run():
	boatman_talked = false
	manifests_found.clear()
	quest_manifests = false
	quest_waterwheel = false
	granary_stash_claimed = false
	quest_lock_gate = false
	lore_solved_ids.clear()
	cancel_active_ui()
	for mid in manifest_nodes:
		var mn: Node3D = manifest_nodes[mid]
		if is_instance_valid(mn):
			mn.visible = true
	if is_instance_valid(granary_stash_node):
		granary_stash_node.visible = false
	if is_instance_valid(waterwheel_marker):
		waterwheel_marker.visible = true
	if is_instance_valid(lock_gate_marker):
		lock_gate_marker.visible = true
	if is_instance_valid(game) and is_instance_valid(game.chengzhuang_world):
		game.chengzhuang_world.set_waterwheel_restored(false)
		game.chengzhuang_world.unlock_canal_lock_gate(false)
	_refresh_quest_hud()


func is_busy() -> bool:
	if puzzle_active:
		return true
	if is_instance_valid(dialogue_overlay) and dialogue_overlay.visible:
		return true
	if is_instance_valid(journal_overlay) and journal_overlay.visible:
		return true
	return false


func cancel_active_ui():
	var was_open := is_busy()
	puzzle_active = false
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
	if puzzle_active or (is_instance_valid(dialogue_overlay) and dialogue_overlay.visible):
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
	if quest_lock_gate:
		c += 1
	return c


func on_explore_solved(explore_id: String):
	if explore_id.begins_with("cz_"):
		lore_solved_ids[explore_id] = true
		_refresh_quest_hud()


func _spawn_boatman_zhou():
	zhou_root = Node3D.new()
	zhou_root.name = "NPC_BoatmanZhou"
	zhou_root.position = ChengzhuangLayout.NPC_BOATMAN_ZHOU_POS
	zhou_root.rotation_degrees.y = -28.0  # Facing toward player spawn plaza!
	add_child(zhou_root)

	var packed = load(NPC_BOATMAN_ZHOU_GLB)
	if packed != null:
		var inst: Node = packed.instantiate()
		zhou_root.add_child(inst)
		var ap := inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if ap != null:
			zhou_anim = ap
			var anim_list := ap.get_animation_list()
			for pref in ["Idle", "Wave"]:
				for an in anim_list:
					if an.to_lower().contains(pref.to_lower()):
						var a := ap.get_animation(an)
						if a != null:
							a.loop_mode = Animation.LOOP_LINEAR
						ap.play(an)
						break
				if ap.is_playing():
					break

	var lbl := Label3D.new()
	lbl.text = "老船工 · 周伯\n[F] 打听河港与巨龙情报"
	lbl.font = game.font
	lbl.font_size = 36
	lbl.pixel_size = 0.0055
	lbl.modulate = Color("ffe89a")
	lbl.outline_size = 7
	lbl.outline_modulate = Color("0c1c20")
	lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	lbl.position = Vector3(0.0, 2.15, 0.0)
	lbl.visibility_range_end = 36.0
	zhou_root.add_child(lbl)


func _spawn_world_interactables():
	# 1. 3 Stolen Glowing Cargo Manifest Scrolls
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
		lbl.visibility_range_end = 32.0
		node.add_child(lbl)

		manifest_nodes[str(item.id)] = node

	# 2. West Waterwheel Mill English Puzzle Beacon
	waterwheel_marker = _make_beacon(
		"WaterwheelPuzzleBeacon",
		ChengzhuangLayout.WATERWHEEL_INTERACT_POS,
		Color("52f2cc"),
		"古水车复流机关\n[F] 破译英语词汇修复水车（解锁粮仓秘宝）"
	)

	# 3. East Canal Lock-Gate Cipher Beacon
	lock_gate_marker = _make_beacon(
		"LockGateCipherBeacon",
		ChengzhuangLayout.LOCK_GATE_INTERACT_POS,
		Color("ffd166"),
		"东岸古船闸绞盘\n[F] 破译英语密码开启捷径撤离点！"
	)

	# 4. Secret Granary Tribute Stash (appears inside East Bay of Walkable Granary once Waterwheel is restored!)
	granary_stash_node = _make_beacon(
		"GranarySecretStash",
		ChengzhuangLayout.GRANARY_VAULT_POS + Vector3(4.2, 0.0, 0.0),
		Color("ff9e44"),
		"诚庄贡米玉匣秘库（已开启！）\n[F] 领取贡米秘藏与水乡补给"
	)
	granary_stash_node.visible = false


func _make_beacon(bname: String, pos: Vector3, col: Color, text: String) -> Node3D:
	var n := Node3D.new()
	n.name = bname
	n.position = pos
	add_child(n)

	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.85
	tm.outer_radius = 1.05
	ring.mesh = tm
	ring.position = Vector3(0.0, 0.14, 0.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 1.9
	ring.material_override = mat
	n.add_child(ring)

	var lbl := Label3D.new()
	lbl.text = text
	lbl.font = game.font
	lbl.font_size = 34
	lbl.pixel_size = 0.0054
	lbl.modulate = col.lightened(0.25)
	lbl.outline_size = 6
	lbl.outline_modulate = Color("0c1c1e")
	lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	lbl.position = Vector3(0.0, 1.85, 0.0)
	lbl.visibility_range_end = 36.0
	n.add_child(lbl)
	return n


func _build_hud_and_overlays():
	# 1. Compact Right-Side Water-Town Quest Tracker Card
	quest_panel = PanelContainer.new()
	quest_panel.anchor_left = 1.0
	quest_panel.anchor_right = 1.0
	quest_panel.offset_left = -298.0
	quest_panel.offset_right = -14.0
	quest_panel.offset_top = 200.0
	quest_panel.offset_bottom = 352.0
	quest_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ps := StyleBoxFlat.new()
	ps.bg_color = Color(0.04, 0.11, 0.14, 0.82)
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

	# 2. Boatman Zhou Dialogue Modal
	dialogue_overlay = Control.new()
	dialogue_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	dialogue_overlay.visible = false
	game.ui.add_child(dialogue_overlay)

	var dcard := PanelContainer.new()
	dcard.anchor_left = 0.5
	dcard.anchor_right = 0.5
	dcard.anchor_top = 0.5
	dcard.anchor_bottom = 0.5
	dcard.offset_left = -340.0
	dcard.offset_right = 340.0
	dcard.offset_top = -175.0
	dcard.offset_bottom = 175.0
	var ds := StyleBoxFlat.new()
	ds.bg_color = Color(0.04, 0.10, 0.13, 0.95)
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

	# 3. Interactive Waterwheel / Lock-Gate 3-Round English Cipher Modal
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

	# 4. [J] Chengzhuang Water-Town Port Journal Overlay
	journal_overlay = Control.new()
	journal_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	journal_overlay.visible = false
	game.ui.add_child(journal_overlay)

	var jcard := PanelContainer.new()
	jcard.anchor_left = 0.5
	jcard.anchor_right = 0.5
	jcard.anchor_top = 0.5
	jcard.anchor_bottom = 0.5
	jcard.offset_left = -360.0
	jcard.offset_right = 360.0
	jcard.offset_top = -225.0
	jcard.offset_bottom = 225.0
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
	jtitle.text = "诚庄村河港 · 水乡特勤手账 [J]"
	jtitle.add_theme_font_override("font", game.font)
	jtitle.add_theme_font_size_override("font_size", 22)
	jtitle.add_theme_color_override("font_color", Color("8ef8e8"))
	jv.add_child(jtitle)

	journal_body = Label.new()
	journal_body.add_theme_font_override("font", game.font)
	journal_body.add_theme_font_size_override("font_size", 15)
	journal_body.add_theme_color_override("font_color", Color("e8faf8"))
	journal_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	journal_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	jv.add_child(journal_body)

	var jclose := Button.new()
	jclose.text = "合上手账 (J / Esc)"
	jclose.add_theme_font_override("font", game.font)
	jclose.pressed.connect(cancel_active_ui)
	jv.add_child(jclose)


func get_interact_hint() -> String:
	if not map_enabled or not is_instance_valid(game) or not is_instance_valid(game.player):
		return ""
	var ppos: Vector3 = game.player.position
	if ppos.distance_to(ChengzhuangLayout.NPC_BOATMAN_ZHOU_POS) <= 4.4:
		return "[F] 与老船工·周伯对话"
	for item in ChengzhuangLayout.CARGO_MANIFEST_SPOTS:
		var mid := str(item.id)
		if not manifests_found.get(mid, false) and ppos.distance_to(item.pos) <= 4.6:
			return "[F] 拾取失落漕运运单「%s」" % str(item.en)
	if not quest_waterwheel and ppos.distance_to(ChengzhuangLayout.WATERWHEEL_INTERACT_POS) <= 4.6:
		return "[F] 破译古水车复流英语机关"
	if quest_waterwheel and not granary_stash_claimed and ppos.distance_to(ChengzhuangLayout.GRANARY_VAULT_POS + Vector3(4.2, 0.0, 0.0)) <= 4.6:
		return "[F] 开启诚庄大粮仓贡米秘库"
	if not quest_lock_gate and ppos.distance_to(ChengzhuangLayout.LOCK_GATE_INTERACT_POS) <= 4.8:
		return "[F] 破译东岸古船闸密码（激活捷径撤离点）"
	return ""


func try_interact() -> bool:
	if not map_enabled or is_busy() or not is_instance_valid(game) or not is_instance_valid(game.player):
		return false
	var ppos: Vector3 = game.player.position

	# 1. Talk to Grounded NPC Old Boatman Zhou
	if ppos.distance_to(ChengzhuangLayout.NPC_BOATMAN_ZHOU_POS) <= 4.6:
		_open_boatman_dialogue()
		return true

	# 2. Pick up any of the 3 stolen Cargo Manifests
	for item in ChengzhuangLayout.CARGO_MANIFEST_SPOTS:
		var mid := str(item.id)
		if not manifests_found.get(mid, false) and ppos.distance_to(item.pos) <= 4.6:
			_claim_manifest(item)
			return true

	# 3. West Waterwheel Mill English Irrigation Puzzle
	if not quest_waterwheel and ppos.distance_to(ChengzhuangLayout.WATERWHEEL_INTERACT_POS) <= 4.6:
		_start_puzzle("waterwheel")
		return true

	# 4. Claim Secret Granary Tribute Stash (unlocked after Waterwheel!)
	if quest_waterwheel and not granary_stash_claimed and ppos.distance_to(ChengzhuangLayout.GRANARY_VAULT_POS + Vector3(4.2, 0.0, 0.0)) <= 4.6:
		_claim_granary_stash()
		return true

	# 5. East Canal Lock-Gate Cipher Puzzle (unlocks Shortcut Extraction Dock #2!)
	if not quest_lock_gate and ppos.distance_to(ChengzhuangLayout.LOCK_GATE_INTERACT_POS) <= 4.8:
		_start_puzzle("lock_gate")
		return true

	return false


func _open_boatman_dialogue():
	boatman_talked = true
	if is_instance_valid(zhou_anim):
		for an in zhou_anim.get_animation_list():
			if an.to_lower().contains("wave"):
				zhou_anim.play(an)
				break
	game.play_sfx("oar_splash", -6)
	dialogue_title_lbl.text = "老船工 · 周伯（诚庄古渡）"
	if quest_manifests:
		dialogue_body_lbl.text = (
			"「好样的年轻游侠！三份被雾隐水匪顺走的漕运运单都完璧归赵啦！\n\n"
			+ "北边『盘龙古渡』水下盘踞着守护诚庄百年的『沧澜镇水真龙』——雾隐帮扰乱河道后，它正躁动不安。\n"
			+ "你靠近龙潭 26 米内它就会破水腾空，用环绕龙身的英语神字考验挑战者！"
			+ "老汉已为你加满水乡护佑，祝你破阵凯旋！」"
		)
	else:
		var n := manifests_found.size()
		dialogue_body_lbl.text = (
			"「欢迎来到诚庄村河港！雾隐水匪趁晨雾抢走了三份英语漕运运单（已寻回 %d/3）：\n"
			+ "  • 南岸东侧乌篷泊位（ferry）\n"
			+ "  • 西岸古水车稻田北头（grain）\n"
			+ "  • 东岸造船坞木吊架下（harbor）\n\n"
			+ "另外：修好西岸古水车能打开『诚庄大粮仓』秘库；解开东岸古船闸密码，能直接激活『东岸捷径撤离点』！\n"
			+ "最北端的『盘龙古渡』水下潜伏着全游戏最强的『沧澜镇水真龙』——靠近深潭它就会腾空而起！」"
		) % n
	dialogue_overlay.visible = true
	if is_instance_valid(quest_panel):
		quest_panel.visible = false
	game.paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh_quest_hud()


func _claim_manifest(item: Dictionary):
	var mid := str(item.id)
	manifests_found[mid] = true
	if manifest_nodes.has(mid) and is_instance_valid(manifest_nodes[mid]):
		manifest_nodes[mid].visible = false
	game.play_sfx("ammo_pickup", -8)
	game.speak_english(str(item.en))
	game.rules.score += 40
	game._notice("寻回漕运运单：%s（%s） +40 分（%d/3）" % [str(item.en), str(item.zh), manifests_found.size()], Color("ffe288"))
	if manifests_found.size() >= ChengzhuangLayout.CARGO_MANIFEST_SPOTS.size() and not quest_manifests:
		quest_manifests = true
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
		game._notice("★ 完成「周伯运单」！获得【河港护佑】生命+25 护盾+35 备弹+24 与水乡藏品！", Color("66f5c8"))
	_refresh_quest_hud()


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
		quest_waterwheel = true
		if is_instance_valid(waterwheel_marker):
			waterwheel_marker.visible = false
		if is_instance_valid(granary_stash_node):
			granary_stash_node.visible = true
		if is_instance_valid(game.chengzhuang_world):
			game.chengzhuang_world.set_waterwheel_restored(true)
		game.rules.score += 130
		game._notice("★ 古水车全速复流！中岛「诚庄大粮仓」贡米秘库已开启（+130 分）！", Color("66f5cc"))
	elif kind == "lock_gate":
		quest_lock_gate = true
		if is_instance_valid(lock_gate_marker):
			lock_gate_marker.visible = false
		if is_instance_valid(game.chengzhuang_world):
			game.chengzhuang_world.unlock_canal_lock_gate(true)
		game.rules.score += 160
		if game.rules.can_loot():
			game.rules.add_loot("乌篷雕花船模", 920, 6)
		game._notice("★ 东岸古船闸升起！【东岸船闸捷径撤离点】已激活 + 获得传说大金「乌篷雕花船模」！", Color("ffd866"))
	_refresh_quest_hud()


func _refresh_quest_hud():
	if not is_instance_valid(quest_lbl) or not is_instance_valid(game):
		return
	var camps_done := int(game.rules.outposts_cleared)
	var camps_req := int(game.rules.required_outposts())
	var drag_done: bool = is_instance_valid(game.dragon_boss) and bool(game.dragon_boss.boss_defeated)
	var mode_tag := str(game.rules.mode_label())
	quest_lbl.text = (
		"【诚庄村河港 · %s】 [J]手账\n"
		+ "%s 周伯运单：%d/3\n"
		+ "%s 西岸古水车：%s\n"
		+ "%s 东岸古船闸：%s\n"
		+ "%s 河匪营地：%d/%d 处\n"
		+ "%s 沧澜镇水真龙：%s"
	) % [
		mode_tag,
		"✓" if quest_manifests else "○", manifests_found.size(),
		"✓" if quest_waterwheel else "○", "已复流" if quest_waterwheel else "待校准",
		"✓" if quest_lock_gate else "○", "捷径撤离已开" if quest_lock_gate else "待破译",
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
		"战区档案：SEC-01C // 诚庄村河港（240m × 280m 江南水乡大河港）\n"
		+ "当前难度：%s（撤离限时 %d 分钟 · 需清剿 %d 处营地 · 达标分 %d · 命中率 %d%%）\n\n"
		+ "1) [%s] 寻回失落漕运运单（%d/3）—— 找南岸周伯对话并寻回 3 份英语运单，获【河港护佑】\n"
		+ "2) [%s] 修复西岸古水车磨坊 —— 破译 3 轮水车英语拼词，解锁大粮仓『诚庄贡米玉匣』秘库\n"
		+ "3) [%s] 开启东岸古船闸捷径 —— 破译 3 轮船闸密码，激活【东岸船闸捷径撤离点】与船模藏品\n"
		+ "4) [%s] 清剿雾隐水匪营地（%d/%d 处）—— 南码头 / 大粮仓 / 西稻田 / 东船坞 / 盘龙渡口\n"
		+ "5) [%s] 挑战最强首领『沧澜镇水真龙』—— 靠近北端龙潭 26m 内破水腾空，击碎环绕龙身的英语神字破防！\n"
		+ "6) 水乡文化探索点：%d/6 已考证\n\n"
		+ "提示：已完成的水乡任务（%d/3）将在真龙现身时转化为护盾与备弹祝福！"
	) % [
		game.rules.mode_label(),
		int(round(game.rules.run_time_limit_seconds() / 60.0)),
		camps_req,
		int(game.rules.extraction_score_required()),
		int(round(game.rules.required_extract_accuracy() * 100.0)),
		"已完成" if quest_manifests else "进行中", manifests_found.size(),
		"已完成" if quest_waterwheel else "待探索",
		"已完成" if quest_lock_gate else "待探索",
		"已达标" if camps_done >= camps_req else "进行中", camps_done, camps_req,
		"已击败" if drag_done else "潜伏北港",
		lore_solved_ids.size(),
		completed_blessing_count(),
	]
