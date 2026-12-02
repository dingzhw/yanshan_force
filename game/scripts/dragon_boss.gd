extends Node3D
## Yanshan Force v0.10.0_dev3 — Strongest Boss in the Game:
## 「沧澜镇水真龙 · Azure River Sovereign」 (26m 36-Bone Jade-Gold Eastern River Dragon!)
##
## Features:
##   - Submerged Lurk in North Dragon Harbor ('盘龙古渡') -> Proximity <= 26m triggers 100% Arena Isolation
##     + 3.2s Full-Screen Water-Eruption Emergence Cutscene (14m Waterspout + DragonCinematicCamera + 1:1 Portrait!)
##   - Orbiting English Word Orbs (4-6 glowing dragon-jade word scrolls spiraling around the Dragon's live coils!)
##   - Invincible Dragon Scales (0 dmg while Word Orbs active) -> break 3 consecutive orbs to stagger open the
##     Chest Dragon Pearl weakpoint for a capped 5-shot critical rifle burst!
##   - 3 Difficulty Tiers:
##       • Normal (6,000 HP, 4 Phases)
##       • Confidential (8,400 HP, 4 Enhanced Phases + Pure-Audio Lantern Pavilion Shelters)
##       • Extreme (12,000 HP, 5 Phases + Exclusive Phase 5 '沧澜天劫 · 真龙御字大阵' + Guaranteed T7 Supreme Red!)
##   - 5 Distinct 3D Water/Thunder Attacks: Tidal Tail-Whip, Waterspout Geysers, Jumpable Twin Tsunami Rings,
##     Homing Storm Orbs & Crisscrossing Thunder-Water Laser Grid!

const ChengzhuangLayout = preload("res://scripts/chengzhuang_layout.gd")

const HIT_LAYER := 512  # Dedicated bit 9 for River Dragon Scales, Chest Dragon Pearl & Orbiting Word Orbs!
const BOSS_GLB := "res://assets/slice/v010_boss_river_dragon.glb"
const PORTRAIT_TEX := "res://assets/portraits/river_dragon.png"

const PHASE_NAMES := {
	1: "一阶段 · 潜龙破浪",
	2: "二阶段 · 沧澜水柱阵",
	3: "三阶段 · 龙灯听音避劫",
	4: "四阶段 · 雷涛御字决",
	5: "极限终阶段 · 沧澜天劫·真龙御字大阵",
}

var game
var rng := RandomNumberGenerator.new()

# Core Raid State
var map_enabled: bool = false
var raid_active: bool = false
var boss_defeated: bool = false
var emerged: bool = false
var phase: int = 1
var total_phases: int = 4
var max_hp: int = 6000
var hp: int = 6000
var phase_floors: Dictionary = {1: 4500, 2: 3000, 3: 1500, 4: 0}
var boss_clock: float = 0.0
var stagger_left: float = 0.0
var stagger_shots_left: int = 0
var orb_streak: int = 0
var orbs_broken_since_stagger: int = 0
var wrong_speedup_left: float = 0.0
var boundary_warn_cd: float = 0.0
var scale_deflect_count: int = 0

# 3D Dragon Rig & Waterspout Emergence FX
var dragon_root: Node3D = null
var dragon_visual: Node3D = null
var dragon_anim: AnimationPlayer = null
var scale_body_area: Area3D = null
var pearl_area: Area3D = null
var pearl_glow_mesh: MeshInstance3D = null
var pearl_glow_mat: StandardMaterial3D = null
var waterspout_mesh: MeshInstance3D = null
var waterspout_ring: MeshInstance3D = null

# Cinematic Emergence & Ultimate Camera State
var cine_cam: Camera3D = null
var cine_active: bool = false
var cine_kind: String = ""           # "emerge", "ult_2", "ult_3", "ult_4", "ult_5"
var cine_elapsed: float = 0.0
var cine_duration: float = 3.2
var cine_seen_count: int = 0

# Orbiting English Word Orbs spiraling around the Dragon's serpentine coils!
var word_orbs: Array = []            # [{root, area, label, mat, slot, y_off, radius, idx}]
var current_question: Dictionary = {}
var current_choices: Array = []
var current_correct_idx: int = 0
var word_timer_left: float = 9.5
var word_timer_max: float = 9.5

# Phase 3 & Extreme Phase 5 Lantern Pavilion Shelter Judgment
var shelter_active: bool = false
var shelter_pure_audio: bool = false
var shelter_timer: float = 0.0
var shelter_timer_max: float = 10.5
var shelter_flash_left: float = 0.0
var shelter_correct_idx: int = 0
var shelter_target_word: Dictionary = {}
var phase3_shelter_done: bool = false
var phase5_shelter_done: bool = false

# 5 Escalating 3D Water/Thunder Arena Hazards
var hazard_cd: float = 3.0
var attack_cycle: int = 0
var active_hazards: Array = []       # tail_whip / geyser / tsunami_ring / storm_orb / thunder_laser / ring_fx
var hazard_alert_text: String = ""
var hazard_alert_left: float = 0.0
var victory_fx: Array = []

# HUD & Full-Screen Cinematic Cutscene Overlay
var boss_hud: PanelContainer = null
var boss_name_lbl: Label = null
var boss_phase_lbl: Label = null
var boss_hp_bar: ProgressBar = null
var boss_timer_bar: ProgressBar = null
var boss_prompt_lbl: Label = null
var boss_sub_lbl: Label = null
var boss_alert_lbl: Label = null

var cine_overlay: Control = null
var cine_flash: ColorRect = null
var cine_card: PanelContainer = null
var cine_portrait: TextureRect = null
var cine_ult_title: Label = null
var cine_ult_sub: Label = null
var cine_ult_quote: Label = null


func setup(main_game):
	game = main_game
	rng.randomize()
	_build_hud_and_cinematic_ui()
	set_map_enabled(false)


func set_map_enabled(on: bool):
	map_enabled = on
	visible = on
	if not on:
		reset_for_run(false)
	else:
		reset_for_run(true)


func reset_for_run(spawn_lurking: bool = true):
	var was_active := raid_active
	raid_active = false
	boss_defeated = false
	emerged = false
	phase = 1
	_configure_difficulty_tiers()
	hp = max_hp
	boss_clock = 0.0
	stagger_left = 0.0
	stagger_shots_left = 0
	orb_streak = 0
	orbs_broken_since_stagger = 0
	wrong_speedup_left = 0.0
	boundary_warn_cd = 0.0
	scale_deflect_count = 0
	cine_active = false
	cine_kind = ""
	cine_seen_count = 0
	shelter_active = false
	shelter_pure_audio = false
	phase3_shelter_done = false
	phase5_shelter_done = false
	attack_cycle = 0
	hazard_cd = 3.0
	hazard_alert_text = ""
	hazard_alert_left = 0.0
	_clear_all_3d()
	if is_instance_valid(boss_hud):
		boss_hud.visible = false
	if is_instance_valid(cine_overlay):
		cine_overlay.visible = false
	if is_instance_valid(game):
		if was_active and is_instance_valid(game.combat) and game.combat.has_method("set_event_isolation"):
			game.combat.set_event_isolation(false)
		if is_instance_valid(game.chengzhuang_world):
			game.chengzhuang_world.set_dragon_storm_active(false, false)
			game.chengzhuang_world.set_safe_pillars([], false)
		if is_instance_valid(game.chengzhuang_events):
			game.chengzhuang_events.set_hud_visible(map_enabled)
		if game.has_method("set_top_prompt_hidden"):
			game.set_top_prompt_hidden(false)
		if is_instance_valid(game.player) and is_instance_valid(game.player.camera):
			game.player.camera.current = true
	if spawn_lurking and map_enabled:
		_spawn_dragon_rig(true)


func _configure_difficulty_tiers():
	if is_instance_valid(game) and is_instance_valid(game.rules) and game.rules.is_extreme():
		max_hp = 12000
		total_phases = 5
		phase_floors = {1: 9600, 2: 7200, 3: 4800, 4: 2400, 5: 0}
		word_timer_max = 6.8
	elif is_instance_valid(game) and is_instance_valid(game.rules) and game.rules.is_confidential():
		max_hp = 8400
		total_phases = 4
		phase_floors = {1: 6300, 2: 4200, 3: 2100, 4: 0}
		word_timer_max = 8.2
	else:
		max_hp = 6000
		total_phases = 4
		phase_floors = {1: 4500, 2: 3000, 3: 1500, 4: 0}
		word_timer_max = 9.5


func _clear_all_3d():
	for orb in word_orbs:
		if is_instance_valid(orb.root):
			orb.root.queue_free()
	word_orbs.clear()
	for hz in active_hazards:
		if is_instance_valid(hz.node):
			hz.node.queue_free()
	active_hazards.clear()
	for fx in victory_fx:
		if is_instance_valid(fx.node):
			fx.node.queue_free()
	victory_fx.clear()
	if is_instance_valid(dragon_root):
		dragon_root.queue_free()
		dragon_root = null
	if is_instance_valid(cine_cam):
		cine_cam.queue_free()
		cine_cam = null
	dragon_visual = null
	dragon_anim = null
	scale_body_area = null
	pearl_area = null
	pearl_glow_mesh = null
	pearl_glow_mat = null
	waterspout_mesh = null
	waterspout_ring = null


func _spawn_dragon_rig(lurking: bool):
	if is_instance_valid(dragon_root):
		dragon_root.queue_free()
	dragon_root = Node3D.new()
	dragon_root.name = "AzureRiverDragonRoot"
	dragon_root.position = ChengzhuangLayout.BOSS_SPAWN_POS + Vector3(0.0, -10.5 if lurking else 1.2, 0.0)
	dragon_root.visible = not lurking
	add_child(dragon_root)

	var packed = load(BOSS_GLB)
	if packed != null:
		dragon_visual = packed.instantiate() as Node3D
		if dragon_visual != null:
			dragon_root.add_child(dragon_visual)
			dragon_anim = dragon_visual.find_child("AnimationPlayer", true, false) as AnimationPlayer
			if dragon_anim != null:
				_play_dragon_anim("Submerged_Lurk" if lurking else "Sky_Coil_Idle", true)

	# 1. Invincible Dragon Scale Body Hitbox (deflects rifle bullets to 0 dmg while Word Orbs active!)
	scale_body_area = Area3D.new()
	scale_body_area.name = "DragonScaleBodyHitbox"
	scale_body_area.collision_layer = 0 if lurking else HIT_LAYER
	scale_body_area.collision_mask = 0
	scale_body_area.monitoring = false
	scale_body_area.monitorable = true
	scale_body_area.set_meta("dragon_target", "scales")
	var bshp := CollisionShape3D.new()
	var bcap := CapsuleShape3D.new()
	bcap.radius = 2.4
	bcap.height = 10.5
	bshp.shape = bcap
	bshp.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	bshp.position = Vector3(0.0, 6.2, -3.5)
	scale_body_area.add_child(bshp)
	dragon_root.add_child(scale_body_area)

	# 2. Chest Dragon Pearl Critical Weakpoint (glows & takes critical shots during Stagger Window!)
	pearl_area = Area3D.new()
	pearl_area.name = "DragonPearlWeakpoint"
	pearl_area.collision_layer = 0 if lurking else HIT_LAYER
	pearl_area.collision_mask = 0
	pearl_area.monitoring = false
	pearl_area.monitorable = true
	pearl_area.set_meta("dragon_target", "pearl")
	pearl_area.position = Vector3(0.0, 5.75, 4.55)
	var pshp := CollisionShape3D.new()
	var psph := SphereShape3D.new()
	psph.radius = 1.45
	pshp.shape = psph
	pearl_area.add_child(pshp)
	dragon_root.add_child(pearl_area)

	pearl_glow_mesh = MeshInstance3D.new()
	var pgm := SphereMesh.new()
	pgm.radius = 1.05
	pgm.height = 2.10
	pearl_glow_mesh.mesh = pgm
	pearl_glow_mat = StandardMaterial3D.new()
	pearl_glow_mat.albedo_color = Color(0.24, 0.94, 1.0, 0.48)
	pearl_glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pearl_glow_mat.emission_enabled = true
	pearl_glow_mat.emission = Color("2aeaff")
	pearl_glow_mat.emission_energy_multiplier = 2.4
	pearl_glow_mesh.material_override = pearl_glow_mat
	pearl_area.add_child(pearl_glow_mesh)

	# 3. Translucent Base Waterspout Splash Cone & Expanding Foam Ring (keeps rising 26m Dragon 100% heroically visible!)
	waterspout_mesh = MeshInstance3D.new()
	var wm := CylinderMesh.new()
	wm.top_radius = 5.4
	wm.bottom_radius = 2.6
	wm.height = 5.8
	wm.cap_top = false
	wm.cap_bottom = false
	waterspout_mesh.mesh = wm
	waterspout_mesh.position = ChengzhuangLayout.BOSS_SPAWN_POS + Vector3(0.0, 2.5, 0.0)
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(0.24, 0.88, 0.96, 0.28)
	wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wmat.emission_enabled = true
	wmat.emission = Color("2eeaff")
	wmat.emission_energy_multiplier = 0.95
	wmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	waterspout_mesh.material_override = wmat
	waterspout_mesh.visible = false
	add_child(waterspout_mesh)

	waterspout_ring = MeshInstance3D.new()
	var wrm := TorusMesh.new()
	wrm.inner_radius = 4.5
	wrm.outer_radius = 7.2
	waterspout_ring.mesh = wrm
	waterspout_ring.position = ChengzhuangLayout.BOSS_SPAWN_POS + Vector3(0.0, 0.35, 0.0)
	waterspout_ring.scale = Vector3(1.0, 0.25, 1.0)
	waterspout_ring.material_override = wmat
	waterspout_ring.visible = false
	add_child(waterspout_ring)

	cine_cam = Camera3D.new()
	cine_cam.name = "DragonCinematicCamera"
	cine_cam.fov = 60.0
	add_child(cine_cam)


func _play_dragon_anim(clip_name: String, loop: bool = true, speed: float = 1.0):
	if not is_instance_valid(dragon_anim):
		return
	var anim_list := dragon_anim.get_animation_list()
	var chosen := ""
	for an in anim_list:
		if str(an).to_lower().contains(clip_name.to_lower()):
			chosen = str(an)
			break
	if chosen == "" and anim_list.size() > 0:
		chosen = str(anim_list[0])
	if chosen == "":
		return
	var res := dragon_anim.get_animation(chosen)
	if res != null:
		res.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	dragon_anim.speed_scale = speed
	dragon_anim.play(chosen, 0.22)


func _build_hud_and_cinematic_ui():
	# 1. Top Boss Bar + Word Prompt HUD (cleanly clear of top-left stat pill & top-right minimap!)
	boss_hud = PanelContainer.new()
	boss_hud.anchor_left = 0.5
	boss_hud.anchor_right = 0.5
	boss_hud.offset_left = -242.0
	boss_hud.offset_right = 318.0
	boss_hud.offset_top = 12.0
	boss_hud.offset_bottom = 172.0
	boss_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_hud.visible = false
	var bs := StyleBoxFlat.new()
	bs.bg_color = Color(0.03, 0.09, 0.14, 0.88)
	bs.border_color = Color("36e6ff")
	bs.set_border_width_all(2)
	bs.set_corner_radius_all(10)
	bs.set_content_margin_all(10)
	boss_hud.add_theme_stylebox_override("panel", bs)
	game.hud.add_child(boss_hud)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	boss_hud.add_child(vb)

	var hrow := HBoxContainer.new()
	vb.add_child(hrow)

	boss_name_lbl = Label.new()
	boss_name_lbl.text = "沧澜镇水真龙 · AZURE RIVER SOVEREIGN"
	boss_name_lbl.add_theme_font_override("font", game.font)
	boss_name_lbl.add_theme_font_size_override("font_size", 17)
	boss_name_lbl.add_theme_color_override("font_color", Color("7cf8ff"))
	boss_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hrow.add_child(boss_name_lbl)

	boss_phase_lbl = Label.new()
	boss_phase_lbl.text = PHASE_NAMES[1]
	boss_phase_lbl.add_theme_font_override("font", game.font)
	boss_phase_lbl.add_theme_font_size_override("font_size", 14)
	boss_phase_lbl.add_theme_color_override("font_color", Color("ffd970"))
	hrow.add_child(boss_phase_lbl)

	boss_hp_bar = ProgressBar.new()
	boss_hp_bar.custom_minimum_size = Vector2(0, 16)
	boss_hp_bar.max_value = 6000
	boss_hp_bar.value = 6000
	boss_hp_bar.show_percentage = false
	var hp_bg := StyleBoxFlat.new()
	hp_bg.bg_color = Color(0.08, 0.14, 0.20, 0.9)
	hp_bg.set_corner_radius_all(4)
	var hp_fill := StyleBoxFlat.new()
	hp_fill.bg_color = Color("1cd8e8")
	hp_fill.set_corner_radius_all(4)
	boss_hp_bar.add_theme_stylebox_override("background", hp_bg)
	boss_hp_bar.add_theme_stylebox_override("fill", hp_fill)
	vb.add_child(boss_hp_bar)

	boss_timer_bar = ProgressBar.new()
	boss_timer_bar.custom_minimum_size = Vector2(0, 7)
	boss_timer_bar.max_value = 100.0
	boss_timer_bar.value = 100.0
	boss_timer_bar.show_percentage = false
	var tm_fill := StyleBoxFlat.new()
	tm_fill.bg_color = Color("ffd85a")
	tm_fill.set_corner_radius_all(3)
	boss_timer_bar.add_theme_stylebox_override("background", hp_bg)
	boss_timer_bar.add_theme_stylebox_override("fill", tm_fill)
	vb.add_child(boss_timer_bar)

	boss_prompt_lbl = Label.new()
	boss_prompt_lbl.text = ""
	boss_prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_prompt_lbl.add_theme_font_override("font", game.font)
	boss_prompt_lbl.add_theme_font_size_override("font_size", 20)
	boss_prompt_lbl.add_theme_color_override("font_color", Color("fff4c2"))
	vb.add_child(boss_prompt_lbl)

	boss_sub_lbl = Label.new()
	boss_sub_lbl.text = "击碎环绕龙身的英语神字破防 · [X] 重听美音 · [R] 换弹 · [Space] 跃过海啸环"
	boss_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_sub_lbl.add_theme_font_override("font", game.font)
	boss_sub_lbl.add_theme_font_size_override("font_size", 12)
	boss_sub_lbl.add_theme_color_override("font_color", Color("9eeef2"))
	vb.add_child(boss_sub_lbl)

	boss_alert_lbl = Label.new()
	boss_alert_lbl.text = ""
	boss_alert_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_alert_lbl.add_theme_font_override("font", game.font)
	boss_alert_lbl.add_theme_font_size_override("font_size", 15)
	boss_alert_lbl.add_theme_color_override("font_color", Color("ff8066"))
	vb.add_child(boss_alert_lbl)

	# 2. Full-Screen Cinematic Water-Eruption & Ultimate Cutscene Overlay (1:1 Portrait + Title Banner!)
	cine_overlay = Control.new()
	cine_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	cine_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cine_overlay.visible = false
	game.ui.add_child(cine_overlay)

	cine_flash = ColorRect.new()
	cine_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	cine_flash.color = Color(0.24, 0.90, 1.0, 0.0)
	cine_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cine_overlay.add_child(cine_flash)

	for top_bar in [true, false]:
		var bar := ColorRect.new()
		bar.anchor_left = 0.0
		bar.anchor_right = 1.0
		if top_bar:
			bar.anchor_top = 0.0
			bar.anchor_bottom = 0.0
			bar.offset_bottom = 66.0
		else:
			bar.anchor_top = 1.0
			bar.anchor_bottom = 1.0
			bar.offset_top = -66.0
		bar.color = Color(0.02, 0.06, 0.09, 0.92)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cine_overlay.add_child(bar)

	cine_card = PanelContainer.new()
	cine_card.anchor_left = 0.5
	cine_card.anchor_right = 0.5
	cine_card.anchor_top = 1.0
	cine_card.anchor_bottom = 1.0
	cine_card.offset_left = -390.0
	cine_card.offset_right = 390.0
	cine_card.offset_top = -236.0
	cine_card.offset_bottom = -78.0
	cine_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cs := StyleBoxFlat.new()
	cs.bg_color = Color(0.03, 0.10, 0.15, 0.92)
	cs.border_color = Color("3ef0ff")
	cs.set_border_width_all(2)
	cs.set_corner_radius_all(12)
	cs.set_content_margin_all(12)
	cine_card.add_theme_stylebox_override("panel", cs)
	cine_overlay.add_child(cine_card)

	var ch := HBoxContainer.new()
	ch.add_theme_constant_override("separation", 16)
	cine_card.add_child(ch)

	cine_portrait = TextureRect.new()
	cine_portrait.custom_minimum_size = Vector2(108, 132)
	cine_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cine_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var ptex = load(PORTRAIT_TEX)
	if ptex is Texture2D:
		cine_portrait.texture = ptex
	ch.add_child(cine_portrait)

	var cv := VBoxContainer.new()
	cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cv.add_theme_constant_override("separation", 6)
	ch.add_child(cv)

	cine_ult_title = Label.new()
	cine_ult_title.add_theme_font_override("font", game.font)
	cine_ult_title.add_theme_font_size_override("font_size", 24)
	cine_ult_title.add_theme_color_override("font_color", Color("8ef8ff"))
	cv.add_child(cine_ult_title)

	cine_ult_sub = Label.new()
	cine_ult_sub.add_theme_font_override("font", game.font)
	cine_ult_sub.add_theme_font_size_override("font_size", 15)
	cine_ult_sub.add_theme_color_override("font_color", Color("ffd970"))
	cv.add_child(cine_ult_sub)

	cine_ult_quote = Label.new()
	cine_ult_quote.add_theme_font_override("font", game.font)
	cine_ult_quote.add_theme_font_size_override("font_size", 14)
	cine_ult_quote.add_theme_color_override("font_color", Color("e4faf8"))
	cine_ult_quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cv.add_child(cine_ult_quote)


func start_dragon_encounter(skip_cutscene: bool = false):
	if raid_active or boss_defeated or not map_enabled:
		return
	emerged = true
	raid_active = true
	phase = 1
	_configure_difficulty_tiers()
	hp = max_hp
	boss_clock = 0.0
	stagger_left = 0.0
	stagger_shots_left = 0
	orb_streak = 0
	orbs_broken_since_stagger = 0
	wrong_speedup_left = 0.0
	phase3_shelter_done = false
	phase5_shelter_done = false
	attack_cycle = 0
	hazard_cd = 2.8

	# 1. 100% Airtight Arena Isolation (freezes & hides all outdoor Mistbound soldiers so ZERO interference!)
	if is_instance_valid(game.combat) and game.combat.has_method("set_event_isolation"):
		game.combat.set_event_isolation(true)
	if is_instance_valid(game.chengzhuang_events):
		game.chengzhuang_events.cancel_active_ui()
		game.chengzhuang_events.set_hud_visible(false)
		# Convert completed Water-Town Quests into tangible Dragon Raid Blessings!
		var b_cnt: int = game.chengzhuang_events.completed_blessing_count()
		if b_cnt > 0:
			game.combat.heal(20 * b_cnt, 25 * b_cnt)
			game.player.add_reserve_ammo(16 * b_cnt)
			game._notice("★ 水乡筹备祝福生效（%d项任务）！护盾 +%d · 备弹 +%d！" % [b_cnt, 25 * b_cnt, 16 * b_cnt], Color("7cf8e2"))
	if game.has_method("set_top_prompt_hidden"):
		game.set_top_prompt_hidden(true)

	# 2. Switch Dragon Harbor into brooding Thunder-Jade River Storm!
	if is_instance_valid(game.chengzhuang_world):
		game.chengzhuang_world.set_dragon_storm_active(true, false)
	if not is_instance_valid(dragon_root):
		_spawn_dragon_rig(false)
	dragon_root.visible = true
	if is_instance_valid(scale_body_area):
		scale_body_area.collision_layer = HIT_LAYER
	if is_instance_valid(pearl_area):
		pearl_area.collision_layer = HIT_LAYER

	# Guarantee generous starter ammo for the multi-phase epic dragon fight!
	if is_instance_valid(game.player):
		game.player.add_reserve_ammo(36)

	if skip_cutscene:
		dragon_root.position = ChengzhuangLayout.BOSS_SPAWN_POS + Vector3(0.0, 1.2, 0.0)
		_play_dragon_anim("Sky_Coil_Idle", true)
		boss_hud.visible = true
		_spawn_word_orb_round()
		_refresh_hud()
	else:
		_trigger_cinematic("emerge")


func _trigger_cinematic(kind: String):
	cine_active = true
	cine_kind = kind
	cine_elapsed = 0.0
	cine_seen_count += 1
	cine_duration = 3.2 if kind == "emerge" else 2.5
	cine_overlay.visible = true
	boss_hud.visible = false

	# Clear active hazards during cinematic so player never takes cheap damage mid-cutscene!
	for hz in active_hazards:
		if is_instance_valid(hz.node):
			hz.node.queue_free()
	active_hazards.clear()

	if kind == "emerge":
		game.play_sfx("water_eruption", -3)
		game.play_sfx("dragon_roar", -3)
		_play_dragon_anim("Thunder_Roar", true, 1.0)
		if is_instance_valid(waterspout_mesh):
			waterspout_mesh.visible = true
		if is_instance_valid(waterspout_ring):
			waterspout_ring.visible = true
		cine_ult_title.text = "沧澜镇水真龙 · 破水腾空！"
		cine_ult_sub.text = "AZURE RIVER SOVEREIGN · %s (%d HP · %d 阶段)" % [game.rules.mode_label(), max_hp, total_phases]
		cine_ult_quote.text = "「凡人，敢闯盘龙深水港？唯有以精准英语击碎吾身周环绕的镇水神字，方可见沧澜龙珠真容！」"
	elif kind == "ult_2":
		game.play_sfx("water_eruption", -4)
		game.play_sfx("dragon_roar", -4)
		_play_dragon_anim("Thunder_Roar", false, 1.0)
		cine_ult_title.text = "奥义 · 沧澜冲天水柱阵！"
		cine_ult_sub.text = "二阶段开启 · 冲天水柱 + 跃浪海啸环来袭！"
		cine_ult_quote.text = "「看吾呼风唤雨，翻江倒海！脚下青环亮起时疾跑闪避，海啸波环压来时按 [Space] 跃起！」"
	elif kind == "ult_3":
		game.play_sfx("thunder_strike", -3)
		game.play_sfx("dragon_roar", -4)
		_play_dragon_anim("Thunder_Roar", false, 1.0)
		cine_ult_title.text = "奥义 · 龙灯听音避劫！"
		cine_ult_sub.text = "三阶段开启 · 听清美音，快跑进对应英语单词的镇水龙灯亭躲避雷涛！"
		cine_ult_quote.text = "「四座镇水龙灯亭已亮起神字！听清吾所诵之词，速入正确灯亭护盾——破劫者可直击龙珠！」"
	elif kind == "ult_4":
		game.play_sfx("thunder_strike", -3)
		game.play_sfx("dragon_roar", -3)
		_play_dragon_anim("Spiral_Dive", true, 1.15)
		cine_ult_title.text = "奥义 · 雷涛御字决！"
		cine_ult_sub.text = "四阶段开启 · 雷水激光网 + 五字高速龙环！"
		cine_ult_quote.text = "「雷电与江涛齐鸣！在交错雷网中锁定真字，展示你真正的英语实力吧！」"
	else:
		game.play_sfx("thunder_strike", -2)
		game.play_sfx("dragon_roar", -2)
		_play_dragon_anim("Spiral_Dive", true, 1.25)
		if is_instance_valid(game.chengzhuang_world):
			game.chengzhuang_world.set_dragon_storm_active(true, true)
		cine_ult_title.text = "极限终极奥义 · 沧澜天劫·真龙御字大阵！"
		cine_ult_sub.text = "极限模式专属五阶段 · 六字高速龙环 + 金雷天劫！"
		cine_ult_quote.text = "「你竟能将吾逼至绝境！接下诚庄百年最强试炼——胜者将获镇河至宝『沧澜龙珠·镇水御印』！」"

	if is_instance_valid(cine_cam):
		cine_cam.current = true


func update(delta: float):
	if not map_enabled or not is_instance_valid(game) or not is_instance_valid(game.player):
		return
	if game.paused:
		return

	_update_victory_fx(delta)

	# 1. Submerged Lurk Proximity Check (<= 26.0m from Deep Dragon Pool center wakes the Dragon!)
	if not raid_active and not boss_defeated:
		var ppos: Vector3 = game.player.position
		var dist_pool := Vector2(ppos.x - ChengzhuangLayout.BOSS_SPAWN_POS.x, ppos.z - ChengzhuangLayout.BOSS_SPAWN_POS.z).length()
		if is_instance_valid(dragon_root):
			boss_clock += delta
			dragon_root.visible = false
			dragon_root.rotation.y = boss_clock * 0.18
			dragon_root.position.y = -10.5
		if dist_pool <= ChengzhuangLayout.BOSS_PROXIMITY_RADIUS and game.rules.phase in ["active", "extracting"]:
			start_dragon_encounter(false)
		return

	if not raid_active:
		return

	boss_clock += delta
	wrong_speedup_left = maxf(0.0, wrong_speedup_left - delta)
	boundary_warn_cd = maxf(0.0, boundary_warn_cd - delta)
	if hazard_alert_left > 0.0:
		hazard_alert_left = maxf(0.0, hazard_alert_left - delta)
		if hazard_alert_left <= 0.0:
			hazard_alert_text = ""
	if shelter_flash_left > 0.0:
		shelter_flash_left = maxf(0.0, shelter_flash_left - delta)
		if shelter_flash_left <= 0.0 and not shelter_active and is_instance_valid(game.chengzhuang_world):
			game.chengzhuang_world.set_safe_pillars([], false)

	# Keep player inside the 44m x 44m North Dragon Harbor combat promenade during the fight!
	_enforce_harbor_bounds()

	# 2. Update Full-Screen Cinematic Camera if active
	if cine_active:
		_update_cinematic(delta)
		return

	# 3. Animate Dragon facing player + pulsing Chest Dragon Pearl!
	_update_dragon_pose(delta)

	# 4. Update Shelter Judgment (Phase 3 / Extreme Phase 5) OR Orbiting Word Orbs + Stagger Window
	if shelter_active:
		_update_shelter_event(delta)
	elif stagger_left > 0.0:
		stagger_left = maxf(0.0, stagger_left - delta)
		if stagger_left <= 0.0 or stagger_shots_left <= 0:
			stagger_left = 0.0
			stagger_shots_left = 0
			_play_dragon_anim("Sky_Coil_Idle", true)
			_spawn_word_orb_round()
	else:
		_update_word_orbs(delta)

	# 5. Update & Spawn 5 Escalating 3D Water/Thunder Attacks
	_update_hazards(delta)
	_refresh_hud()


func _update_cinematic(delta: float):
	cine_elapsed += delta
	var t := clampf(cine_elapsed / maxf(0.1, cine_duration), 0.0, 1.0)
	var hc := ChengzhuangLayout.BOSS_SPAWN_POS

	if cine_kind == "emerge":
		# Explosive rise out of the Deep Dragon Pool towering heroically ABOVE the translucent splash cone & banner!
		var ease_t := 1.0 - pow(1.0 - t, 3.0)
		if is_instance_valid(dragon_root):
			dragon_root.visible = true
			dragon_root.position = hc + Vector3(0.0, lerpf(-9.5, 2.8, ease_t), 0.0)
			dragon_root.rotation.y = (1.0 - ease_t) * PI * 0.45
		if is_instance_valid(waterspout_mesh):
			waterspout_mesh.rotation.y += delta * 4.5
			var ws := sin(t * PI)
			waterspout_mesh.scale = Vector3(0.75 + ws * 0.55, 0.45 + ws * 0.65, 0.75 + ws * 0.55)
		if is_instance_valid(waterspout_ring):
			waterspout_ring.scale = Vector3(1.0 + t * 2.2, 0.25, 1.0 + t * 2.2)
		if is_instance_valid(cine_cam):
			var cpos := hc + Vector3(lerpf(-10.0, 7.5, t), lerpf(3.2, 7.2, ease_t), lerpf(24.0, 21.0, t))
			cine_cam.position = cpos
			cine_cam.look_at(hc + Vector3(0.0, lerpf(5.0, 9.8, ease_t), 0.0), Vector3.UP)
	else:
		if is_instance_valid(cine_cam):
			var ang := t * 0.85 - 0.42
			cine_cam.position = hc + Vector3(sin(ang) * 21.0, 7.5 + sin(t * PI) * 3.0, cos(ang) * 21.0)
			cine_cam.look_at(hc + Vector3(0.0, 7.2, 0.0), Vector3.UP)

	var flash_a := sin(t * PI) * (0.28 if cine_kind == "emerge" else 0.18)
	cine_flash.color = Color(0.24, 0.92, 1.0, flash_a) if cine_kind != "ult_5" else Color(1.0, 0.82, 0.26, flash_a)

	if cine_elapsed >= cine_duration:
		cine_active = false
		cine_overlay.visible = false
		boss_hud.visible = true
		if is_instance_valid(waterspout_mesh):
			waterspout_mesh.visible = false
		if is_instance_valid(waterspout_ring):
			waterspout_ring.visible = false
		if is_instance_valid(dragon_root):
			dragon_root.position = hc + Vector3(0.0, 1.2, 0.0)
			dragon_root.rotation.y = 0.0
		_play_dragon_anim("Sky_Coil_Idle", true)
		if is_instance_valid(game.player) and is_instance_valid(game.player.camera):
			game.player.camera.current = true
		if cine_kind == "ult_3":
			_start_shelter_event(game.rules.is_confidential())
		elif cine_kind == "ult_5":
			_spawn_word_orb_round()
		else:
			_spawn_word_orb_round()
		_refresh_hud()


func _update_dragon_pose(delta: float):
	if not is_instance_valid(dragon_root) or not is_instance_valid(game.player):
		return
	var hc := ChengzhuangLayout.BOSS_SPAWN_POS
	var ppos: Vector3 = game.player.position
	# Majestic floating coil hover above the Deep Dragon Pool, smoothly facing the player!
	var sway_x := sin(boss_clock * 0.55) * 2.2
	var hover_y := 1.25 + sin(boss_clock * 1.35) * 0.55 - (1.4 if stagger_left > 0.0 else 0.0)
	dragon_root.position = dragon_root.position.lerp(Vector3(hc.x + sway_x, hover_y, hc.z), clampf(delta * 3.0, 0.0, 1.0))
	var target_yaw := atan2(ppos.x - dragon_root.position.x, ppos.z - dragon_root.position.z)
	dragon_root.rotation.y = lerp_angle(dragon_root.rotation.y, target_yaw, clampf(delta * 2.2, 0.0, 1.0))

	# Pulse Chest Dragon Pearl golden-bright during Stagger Window so player immediately sees weakpoint!
	if is_instance_valid(pearl_glow_mat) and is_instance_valid(pearl_glow_mesh):
		if stagger_left > 0.0:
			var pul := 1.15 + sin(boss_clock * 14.0) * 0.22
			pearl_glow_mesh.scale = Vector3.ONE * pul
			pearl_glow_mat.albedo_color = Color(1.0, 0.86, 0.28, 0.78)
			pearl_glow_mat.emission = Color("ffcf40")
			pearl_glow_mat.emission_energy_multiplier = 4.6
		else:
			pearl_glow_mesh.scale = Vector3.ONE * 0.92
			pearl_glow_mat.albedo_color = Color(0.20, 0.88, 0.96, 0.38)
			pearl_glow_mat.emission = Color("28e2ff")
			pearl_glow_mat.emission_energy_multiplier = 1.6


func _enforce_harbor_bounds():
	if not is_instance_valid(game.player):
		return
	var hc := ChengzhuangLayout.BOSS_ARENA_CENTER
	var ppos: Vector3 = game.player.position
	var delta_xz := Vector2(ppos.x - hc.x, ppos.z - hc.z)
	var dist := delta_xz.length()
	if dist > 30.2:
		var clamped := delta_xz.normalized() * 30.0
		game.player.position.x = hc.x + clamped.x
		game.player.position.z = hc.z + clamped.y
		game.player.position.y = ChengzhuangLayout.height(game.player.position.x, game.player.position.z)
		if boundary_warn_cd <= 0.0:
			boundary_warn_cd = 2.6
			game._notice("⚡ 沧澜真龙结界已封锁盘龙深水港！击败巨龙方能解开水幕结界！", Color("66f2ff"))


func _desired_orb_count() -> int:
	if phase >= 5:
		return 6
	if phase >= 4:
		return 5
	return 4


func _spawn_word_orb_round():
	for orb in word_orbs:
		if is_instance_valid(orb.root):
			orb.root.queue_free()
	word_orbs.clear()

	var cnt := _desired_orb_count()
	var pool: Array = game.pool if not game.pool.is_empty() else game.words
	if pool.size() < cnt:
		pool = game.words
	var picks: Array = pool.duplicate()
	picks.shuffle()
	picks = picks.slice(0, mini(cnt, picks.size()))
	current_correct_idx = rng.randi() % picks.size()
	current_question = picks[current_correct_idx]
	current_choices = picks

	var base_time := word_timer_max - float(phase - 1) * 0.35
	word_timer_left = maxf(5.8, base_time)

	# Build glowing 3D Dragon Jade Word Orbs spiraling around the Dragon's live serpentine body!
	for i in picks.size():
		var wdict: Dictionary = picks[i]
		var orb_root := Node3D.new()
		orb_root.name = "DragonWordOrb_%d" % i
		add_child(orb_root)

		var sphere := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.88
		sm.height = 1.76
		sphere.mesh = sm
		var omat := StandardMaterial3D.new()
		omat.albedo_color = Color(0.10, 0.62, 0.72, 0.88)
		omat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		omat.emission_enabled = true
		omat.emission = Color("2ae4ff") if phase < 5 else Color("ffd454")
		omat.emission_energy_multiplier = 1.75
		sphere.material_override = omat
		orb_root.add_child(sphere)

		var ring := MeshInstance3D.new()
		var rm := TorusMesh.new()
		rm.inner_radius = 1.05
		rm.outer_radius = 1.18
		ring.mesh = rm
		ring.rotation_degrees = Vector3(72.0, float(i) * 45.0, 0.0)
		var gmat := StandardMaterial3D.new()
		gmat.albedo_color = Color("ffd864")
		gmat.emission_enabled = true
		gmat.emission = Color("ffc842")
		gmat.emission_energy_multiplier = 1.35
		ring.material_override = gmat
		orb_root.add_child(ring)

		var lbl := Label3D.new()
		lbl.text = str(wdict.get("english", ""))
		lbl.font = game.font
		lbl.font_size = 92
		lbl.pixel_size = 0.0092
		lbl.modulate = Color("fffdf0")
		lbl.outline_size = 12
		lbl.outline_modulate = Color("061e26")
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.position = Vector3(0.0, 1.48, 0.0)
		orb_root.add_child(lbl)

		var area := Area3D.new()
		area.collision_layer = HIT_LAYER
		area.collision_mask = 0
		area.monitoring = false
		area.monitorable = true
		area.set_meta("dragon_target", "orb")
		area.set_meta("orb_index", i)
		var cshp := CollisionShape3D.new()
		var csph := SphereShape3D.new()
		csph.radius = 1.35
		cshp.shape = csph
		area.add_child(cshp)
		orb_root.add_child(area)

		word_orbs.append({
			"root": orb_root,
			"area": area,
			"ring": ring,
			"label": lbl,
			"mat": omat,
			"slot": i,
			"total": picks.size(),
			"idx": i,
		})

	_position_word_orbs(0.0)
	replay_prompt_audio()


func _position_word_orbs(delta: float):
	if not is_instance_valid(dragon_root):
		return
	var center := dragon_root.position + Vector3(0.0, 5.2, 0.0)
	var orbit_speed := (0.42 + float(phase - 1) * 0.12) * (1.65 if wrong_speedup_left > 0.0 else 1.0)
	var base_angle := boss_clock * orbit_speed
	for orb in word_orbs:
		if not is_instance_valid(orb.root):
			continue
		var slot: int = orb.slot
		var total: int = maxi(1, int(orb.total))
		var ang := base_angle + (float(slot) / float(total)) * TAU
		var rad := 10.2 + sin(boss_clock * 1.4 + float(slot)) * 0.85
		# 3-tier staggered vertical helix surrounding the Dragon's 26m coils (zero label overlap even on long phrases!)
		var wy := 3.9 + (float(slot % 3) * 2.55) + sin(boss_clock * 1.8 + float(slot) * 1.3) * 0.55
		(orb.root as Node3D).position = Vector3(center.x + cos(ang) * rad, wy, center.z + sin(ang) * rad)
		if is_instance_valid(orb.ring):
			(orb.ring as Node3D).rotation.y += delta * 2.2


func _update_word_orbs(delta: float):
	_position_word_orbs(delta)
	word_timer_left -= delta
	if word_timer_left <= 0.0:
		# Timeout retaliation!
		wrong_speedup_left = 4.0
		orb_streak = 0
		game.play_sfx("thunder_strike", -6)
		_damage_player(18 if game.rules.is_extreme() else 14, "⚡ 龙环神字倒计时耗尽！沧澜真龙降下水雷惩戒！")
		_spawn_word_orb_round()


func _start_shelter_event(pure_audio: bool):
	for orb in word_orbs:
		if is_instance_valid(orb.root):
			orb.root.queue_free()
	word_orbs.clear()

	shelter_active = true
	shelter_pure_audio = pure_audio
	shelter_flash_left = 0.0
	shelter_timer_max = 9.2 if game.rules.is_extreme() else 10.5
	shelter_timer = shelter_timer_max

	var pool: Array = game.pool if not game.pool.is_empty() else game.words
	if pool.size() < 4:
		pool = game.words
	var picks: Array = pool.duplicate()
	picks.shuffle()
	picks = picks.slice(0, 4)
	shelter_correct_idx = rng.randi() % 4
	shelter_target_word = picks[shelter_correct_idx]
	var labels := []
	for p in picks:
		labels.append(str(p.get("english", "")))
	if is_instance_valid(game.chengzhuang_world):
		game.chengzhuang_world.set_safe_pillars(labels, true)
	game.play_sfx("warning_lock", -5)
	replay_prompt_audio()


func _update_shelter_event(delta: float):
	shelter_timer -= delta
	if shelter_timer <= 0.0:
		_resolve_shelter_event()


func _resolve_shelter_event():
	shelter_active = false
	var safe_pos: Vector3 = ChengzhuangLayout.BOSS_SAFE_PILLARS[shelter_correct_idx]
	var ppos: Vector3 = game.player.position
	var dist := Vector2(ppos.x - safe_pos.x, ppos.z - safe_pos.z).length()
	var en := str(shelter_target_word.get("english", ""))
	if is_instance_valid(game.chengzhuang_world):
		game.chengzhuang_world.highlight_safe_pillar(shelter_correct_idx)
	game.play_sfx("thunder_strike", -4)
	game.play_sfx("tidal_wave", -4)

	if dist <= 4.3:
		game.rules.answered += 1
		game.rules.correct += 1
		game.rules.score += 120
		game.play_sfx("hit_correct", -6)
		game._notice("★ 成功躲入「%s」镇水龙灯亭！沧澜雷涛反噬巨龙，龙珠暴露可猛攻！" % en, Color("66f5c8"))
		_enter_stagger_window()
	else:
		game.rules.answered += 1
		_damage_player(32 if game.rules.is_extreme() else 24, "⚡ 未进入正确灯亭「%s」！遭遇沧澜雷涛重创！" % en)
		_spawn_word_orb_round()

	# Hold green/red sanctuary dome feedback visible for 1.6s before clearing!
	shelter_flash_left = 1.6


func _enter_stagger_window():
	for orb in word_orbs:
		if is_instance_valid(orb.root):
			orb.root.queue_free()
	word_orbs.clear()
	stagger_left = 4.6
	stagger_shots_left = 5
	orbs_broken_since_stagger = 0
	_play_dragon_anim("Thunder_Roar", false, 0.75)
	game.play_sfx("boss_phase", -5)
	game._notice("★ 三连破字！沧澜龙珠暴露（限 5 发暴击重创）——立刻瞄准巨龙胸口发光龙珠开火！", Color("ffd85a"))


func try_shoot_target(camera: Camera3D) -> bool:
	if not raid_active or cine_active or not is_instance_valid(camera):
		return false
	var from := camera.global_position
	var to := from + (-camera.global_transform.basis.z) * 140.0
	var q := PhysicsRayQueryParameters3D.create(from, to, HIT_LAYER)
	q.collide_with_areas = true
	q.collide_with_bodies = false
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return false
	var area := hit.get("collider") as Area3D
	if area == null:
		return false
	var tkind := str(area.get_meta("dragon_target", ""))
	if tkind == "orb":
		var oidx := int(area.get_meta("orb_index", -1))
		_handle_orb_hit(oidx)
		return true
	elif tkind == "pearl":
		_handle_pearl_hit()
		return true
	elif tkind == "scales":
		_handle_scale_hit()
		return true
	return false


func _handle_scale_hit():
	if stagger_left > 0.0:
		_handle_pearl_hit()
		return
	scale_deflect_count += 1
	game.play_sfx("warden_shield_deflect", -8)
	game._notice("🛡 镇水龙鳞护体（0 伤害）！请先射碎环绕龙身的正确英语神字破防！", Color("96e6f5"))


func _handle_pearl_hit():
	if stagger_left <= 0.0 or stagger_shots_left <= 0:
		_handle_scale_hit()
		return
	stagger_shots_left -= 1
	var dmg := 420 if game.rules.is_extreme() else (360 if game.rules.is_confidential() else 320)
	game.show_hitmarker(true)
	game.play_sfx("hit_correct", -5)
	_apply_dragon_damage(dmg)
	if stagger_shots_left <= 0 and raid_active and not cine_active:
		stagger_left = 0.0
		_play_dragon_anim("Sky_Coil_Idle", true)
		_spawn_word_orb_round()


func _handle_orb_hit(oidx: int):
	if oidx < 0 or oidx >= current_choices.size():
		return
	var en := str(current_question.get("english", ""))
	var wid := str(current_question.get("id", ""))
	var ok := (oidx == current_correct_idx)
	game.rules.answered += 1
	if ok:
		game.rules.correct += 1
	if wid != "":
		game.rules.learning.record_recognition(wid, ok, current_choices.size(), false, -1, "chengzhuang_dragon", "text_audio")
	if ok:
		orb_streak += 1
		orbs_broken_since_stagger += 1
		game.rules.score += 55
		game.show_hitmarker(true)
		game.play_sfx("hit_correct", -6)
		game.speak_english(en)
		var dmg := 380 if game.rules.is_extreme() else (330 if game.rules.is_confidential() else 300)
		var phased := _apply_dragon_damage(dmg)
		if not raid_active or cine_active or phased:
			return
		# Extreme Phase 5 mid-phase pure-audio lantern pavilion check at 10% HP!
		if phase == 5 and not phase5_shelter_done and hp <= int(max_hp * 0.12):
			phase5_shelter_done = true
			_start_shelter_event(true)
			return
		if orbs_broken_since_stagger >= 3:
			_enter_stagger_window()
		else:
			_spawn_word_orb_round()
	else:
		orb_streak = 0
		wrong_speedup_left = 4.0
		game.play_sfx("hit_wrong", -6)
		game.play_sfx("thunder_strike", -7)
		_damage_player(20 if game.rules.is_extreme() else 14, "✕ 击中错误神字！正确单词是「%s」——真龙雷击反噬！" % en)
		replay_prompt_audio()


func _apply_dragon_damage(dmg: int) -> bool:
	var floor_hp: int = int(phase_floors.get(phase, 0))
	hp = maxi(floor_hp, hp - dmg)
	if hp <= 0:
		_trigger_dragon_victory()
		return true
	if hp <= floor_hp and phase < total_phases:
		phase += 1
		stagger_left = 0.0
		stagger_shots_left = 0
		orbs_broken_since_stagger = 0
		_trigger_cinematic("ult_%d" % phase)
		return true
	return false


func _update_hazards(delta: float):
	# Spawn 5 escalating 3D Water/Thunder attacks cleanly spaced so gameplay stays thrilling & fair!
	if not shelter_active and stagger_left <= 0.0:
		hazard_cd -= delta
		if hazard_cd <= 0.0:
			var base_cd := 4.4 if not game.rules.is_confidential() else (3.1 if game.rules.is_extreme() else 3.7)
			hazard_cd = maxf(2.2, base_cd - float(phase - 1) * 0.25)
			_spawn_next_attack()

	var ppos: Vector3 = game.player.position
	for i in range(active_hazards.size() - 1, -1, -1):
		var hz: Dictionary = active_hazards[i]
		hz.age = float(hz.age) + delta
		var ttl: float = float(hz.ttl)
		if hz.age >= ttl or not is_instance_valid(hz.node):
			if is_instance_valid(hz.node):
				hz.node.queue_free()
			active_hazards.remove_at(i)
			continue

		var kind: String = hz.kind
		var node: Node3D = hz.node
		if kind == "geyser":
			var tele: float = float(hz.tele)
			if hz.age >= tele and not bool(hz.detonated):
				hz.detonated = true
				game.play_sfx("tidal_wave", -7)
				node.scale = Vector3(1.15, 7.5, 1.15)
				var d := Vector2(ppos.x - node.position.x, ppos.z - node.position.z).length()
				if d <= 2.9:
					_damage_player(18 if game.rules.is_extreme() else 13, "🌊 被沧澜冲天水柱掀飞！")
		elif kind == "tsunami_ring":
			var r_now: float = 4.0 + hz.age * float(hz.spd)
			node.scale = Vector3(r_now, 0.35, r_now)
			if not bool(hz.hit_done):
				var dp := Vector2(ppos.x - node.position.x, ppos.z - node.position.z).length()
				var player_airborne: bool = ppos.y > ChengzhuangLayout.height(ppos.x, ppos.z) + 0.42
				if absf(dp - r_now) <= 1.35 and not player_airborne:
					hz.hit_done = true
					_damage_player(16 if game.rules.is_extreme() else 12, "🌊 被沧澜海啸波环拍中！下次记得按 [Space] 跃起！")
		elif kind == "tail_whip":
			node.rotation.y += delta * float(hz.ang_spd)
			if not bool(hz.hit_done) and hz.age > 0.45:
				var rel := Vector2(ppos.x - node.position.x, ppos.z - node.position.z)
				var beam_dir := Vector2(sin(node.rotation.y), cos(node.rotation.y))
				var along := rel.dot(beam_dir)
				var perp := absf(rel.x * (-beam_dir.y) + rel.y * beam_dir.x)
				if along > 14.0 and along < 30.5 and perp < 1.65:
					hz.hit_done = true
					_damage_player(18 if game.rules.is_extreme() else 13, "🐉 被真龙神尾扫浪击中！")
		elif kind == "storm_orb":
			var to_p: Vector3 = (ppos + Vector3(0.0, 1.1, 0.0) - node.position)
			if to_p.length() > 0.1:
				var cur_v: Vector3 = hz.vel
				var des_v := to_p.normalized() * float(hz.spd)
				hz.vel = cur_v.lerp(des_v, clampf(delta * 1.4, 0.0, 1.0))
			node.position += (hz.vel as Vector3) * delta
			if node.position.distance_to(ppos + Vector3(0.0, 1.0, 0.0)) <= 1.65:
				_damage_player(16 if game.rules.is_extreme() else 12, "⚡ 命中真龙追踪水雷球！")
				node.queue_free()
				active_hazards.remove_at(i)
		elif kind == "thunder_laser":
			if hz.age >= float(hz.tele) and not bool(hz.detonated):
				hz.detonated = true
				game.play_sfx("thunder_strike", -7)
				node.scale = Vector3(1.0, 3.4, 1.0)
				var d_line := absf((ppos.x - node.position.x) * cos(node.rotation.y) - (ppos.z - node.position.z) * sin(node.rotation.y))
				if d_line <= 1.45:
					_damage_player(22 if game.rules.is_extreme() else 16, "⚡ 触碰雷水交错激光网！")


func _spawn_next_attack():
	attack_cycle += 1
	var max_kind := 3 if phase == 1 else (4 if phase == 2 else 5)
	var pick := (attack_cycle % max_kind) + 1
	var ppos: Vector3 = game.player.position
	var hc := ChengzhuangLayout.BOSS_SPAWN_POS

	match pick:
		1:  # Tidal Tail-Whip sweeping crescent beam!
			_play_dragon_anim("Tail_Tidal_Whip", false, 1.15)
			game.play_sfx("tidal_wave", -6)
			hazard_alert_text = "⚠ 真龙神尾扫浪！横向疾跑闪避青浪！"
			hazard_alert_left = 2.4
			var bm := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(1.6, 1.1, 16.0)
			bm.mesh = box
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.18, 0.90, 0.98, 0.65)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.emission_enabled = true
			mat.emission = Color("2ae6ff")
			mat.emission_energy_multiplier = 2.2
			bm.material_override = mat
			var pivot := Node3D.new()
			pivot.position = Vector3(hc.x, ChengzhuangLayout.LAND_Y + 0.85, hc.z)
			pivot.rotation.y = atan2(ppos.x - hc.x, ppos.z - hc.z) - 0.85
			bm.position = Vector3(0.0, 0.0, 22.0)
			pivot.add_child(bm)
			add_child(pivot)
			active_hazards.append({"kind": "tail_whip", "node": pivot, "age": 0.0, "ttl": 2.2, "ang_spd": 1.15, "hit_done": false})

		2:  # Rising Waterspout Geysers under player!
			hazard_alert_text = "⚠ 脚下沧澜水柱预警！立刻移步离开青光圈！"
			hazard_alert_left = 2.2
			var g_cnt := 2 if phase <= 2 else (4 if phase >= 5 else 3)
			for gi in g_cnt:
				var off := Vector3.ZERO if gi == 0 else Vector3(rng.randf_range(-5.5, 5.5), 0.0, rng.randf_range(-5.5, 5.5))
				var gp := ChengzhuangLayout.clamp_walkable(ppos + off)
				var cyl := MeshInstance3D.new()
				var cm := CylinderMesh.new()
				cm.top_radius = 2.4
				cm.bottom_radius = 2.6
				cm.height = 1.2
				cyl.mesh = cm
				cyl.position = Vector3(gp.x, gp.y + 0.35, gp.z)
				var gmat := StandardMaterial3D.new()
				gmat.albedo_color = Color(0.22, 0.94, 1.0, 0.52)
				gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				gmat.emission_enabled = true
				gmat.emission = Color("2eeaff")
				gmat.emission_energy_multiplier = 2.0
				cyl.material_override = gmat
				add_child(cyl)
				active_hazards.append({"kind": "geyser", "node": cyl, "age": 0.0, "ttl": 2.15, "tele": 1.35, "detonated": false})

		3:  # Jumpable Twin Tsunami Shockwave Rings ([Space] to jump!)
			game.play_sfx("tidal_wave", -5)
			hazard_alert_text = "⚠ 沧澜海啸波环扩散！看准波浪按 [Space] 跃起躲避！"
			hazard_alert_left = 2.6
			var ring := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.92
			tm.outer_radius = 1.05
			tm.rings = 32
			ring.mesh = tm
			ring.position = Vector3(hc.x, ChengzhuangLayout.LAND_Y + 0.32, hc.z)
			ring.scale = Vector3(4.0, 0.35, 4.0)
			var rmat := StandardMaterial3D.new()
			rmat.albedo_color = Color(0.22, 0.94, 1.0, 0.78)
			rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			rmat.emission_enabled = true
			rmat.emission = Color("36f0ff")
			rmat.emission_energy_multiplier = 2.6
			ring.material_override = rmat
			add_child(ring)
			active_hazards.append({"kind": "tsunami_ring", "node": ring, "age": 0.0, "ttl": 3.4, "spd": 9.8 if game.rules.is_extreme() else 8.2, "hit_done": false})

		4:  # Homing Storm-Water Orbs!
			hazard_alert_text = "⚠ 追踪水雷球来袭！侧移或借龙灯亭闪避！"
			hazard_alert_left = 2.2
			var o_cnt := 3 if game.rules.is_extreme() else 2
			for oi in o_cnt:
				var sp := MeshInstance3D.new()
				var sm := SphereMesh.new()
				sm.radius = 0.72
				sm.height = 1.44
				sp.mesh = sm
				sp.position = hc + Vector3((float(oi) - 0.5) * 4.5, 6.2, 5.5)
				var smat := StandardMaterial3D.new()
				smat.albedo_color = Color("5ef2ff")
				smat.emission_enabled = true
				smat.emission = Color("32d8ff")
				smat.emission_energy_multiplier = 2.8
				sp.material_override = smat
				add_child(sp)
				var init_v: Vector3 = (ppos + Vector3(0.0, 1.0, 0.0) - sp.position).normalized() * 11.5
				active_hazards.append({"kind": "storm_orb", "node": sp, "age": 0.0, "ttl": 4.2, "vel": init_v, "spd": 12.2 if game.rules.is_extreme() else 10.5})

		5:  # Crisscrossing Thunder-Water Laser Grid (Phase 3–5!)
			hazard_alert_text = "⚠ 雷水激光网锁定！迅速横向跨出光束带！"
			hazard_alert_left = 2.4
			var l_cnt := 3 if phase >= 5 else 2
			for li in l_cnt:
				var laser := MeshInstance3D.new()
				var lbox := BoxMesh.new()
				lbox.size = Vector3(1.1, 0.45, 58.0)
				laser.mesh = lbox
				laser.position = Vector3(ppos.x + float(li - 1) * 4.2, ChengzhuangLayout.LAND_Y + 0.55, ppos.z)
				laser.rotation.y = float(li) * 0.78 + boss_clock * 0.3
				var lmat := StandardMaterial3D.new()
				lmat.albedo_color = Color(1.0, 0.84, 0.28, 0.58) if phase >= 5 else Color(0.28, 0.92, 1.0, 0.58)
				lmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				lmat.emission_enabled = true
				lmat.emission = Color("ffd448") if phase >= 5 else Color("3ceeff")
				lmat.emission_energy_multiplier = 2.8
				laser.material_override = lmat
				add_child(laser)
				active_hazards.append({"kind": "thunder_laser", "node": laser, "age": 0.0, "ttl": 2.1, "tele": 1.25, "detonated": false})


func _damage_player(amt: int, msg: String):
	if is_instance_valid(game.combat):
		game.combat.apply_player_damage(amt)
	game._notice(msg, Color("ff8066"))


func _trigger_dragon_victory():
	raid_active = false
	boss_defeated = true
	cine_active = false
	shelter_active = false
	stagger_left = 0.0
	for orb in word_orbs:
		if is_instance_valid(orb.root):
			orb.root.queue_free()
	word_orbs.clear()
	for hz in active_hazards:
		if is_instance_valid(hz.node):
			hz.node.queue_free()
	active_hazards.clear()
	if is_instance_valid(scale_body_area):
		scale_body_area.collision_layer = 0
	if is_instance_valid(pearl_area):
		pearl_area.collision_layer = 0
	if is_instance_valid(boss_hud):
		boss_hud.visible = false
	if is_instance_valid(cine_overlay):
		cine_overlay.visible = false
	if is_instance_valid(game.player) and is_instance_valid(game.player.camera):
		game.player.camera.current = true

	# Release 100% Arena Isolation & restore calm radiant Jiangnan sky!
	if is_instance_valid(game.combat) and game.combat.has_method("set_event_isolation"):
		game.combat.set_event_isolation(false)
	if is_instance_valid(game.chengzhuang_world):
		game.chengzhuang_world.set_dragon_storm_active(false, false)
		game.chengzhuang_world.set_safe_pillars([], false)
	if is_instance_valid(game.chengzhuang_events):
		game.chengzhuang_events.set_hud_visible(true)
		game.chengzhuang_events._refresh_quest_hud()
	if game.has_method("set_top_prompt_hidden"):
		game.set_top_prompt_hidden(false)

	# Wholesome Victory Ascension animation + Jade-Gold celebratory fireworks!
	_play_dragon_anim("Victory_Ascend", false, 1.0)
	game.play_sfx("loot_reveal_mythic_red", -3)
	game.play_sfx("dragon_roar", -6)
	_spawn_victory_fireworks()

	# Massive Score + Guaranteed Difficulty-Scaled Dragon Treasure Drop!
	game.rules.boss_defeated = true
	shelter_flash_left = 0.0
	if is_instance_valid(game.combat) and game.combat.has_method("show_question"):
		game.combat.show_question()
	var bonus_score := 1500 if game.rules.is_extreme() else (1100 if game.rules.is_confidential() else 800)
	game.rules.score += bonus_score
	if game.rules.can_loot():
		if game.rules.is_extreme():
			game.rules.add_loot("沧澜龙珠·镇水御印", 2280, 7)
			game._notice("★ 极限凯旋！平息最强首领「沧澜镇水真龙」(+%d 分) · 必得旷世大红【沧澜龙珠·镇水御印】！" % bonus_score, Color("ff5c77"))
		elif game.rules.is_confidential():
			game.rules.add_loot("乌篷雕花船模", 920, 6)
			if rng.randf() < 0.45:
				game.rules.add_loot("沧澜龙珠·镇水御印", 2280, 7)
				game._notice("★ 机密凯旋！平息「沧澜镇水真龙」(+%d 分) · 暴出旷世大红【沧澜龙珠·镇水御印】！" % bonus_score, Color("ff5c77"))
			else:
				game._notice("★ 机密凯旋！平息「沧澜镇水真龙」(+%d 分) · 获得传说大金【乌篷雕花船模】！" % bonus_score, Color("ffd85a"))
		else:
			game.rules.add_loot("江南青花酒坛", 360, 5)
			game._notice("★ 凯旋平息「沧澜镇水真龙」(+%d 分) · 获得珍品【江南青花酒坛】！可前往撤离点凯旋！" % bonus_score, Color("7cf8d6"))


func _spawn_victory_fireworks():
	var hc := ChengzhuangLayout.BOSS_SPAWN_POS + Vector3(0.0, 6.0, 0.0)
	for i in 18:
		var m := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.28
		sm.height = 0.56
		m.mesh = sm
		m.position = hc
		var mat := StandardMaterial3D.new()
		var col := Color("ffd85a") if i % 2 == 0 else Color("3cf2ff")
		mat.albedo_color = col
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = 3.2
		m.material_override = mat
		add_child(m)
		var ang := (float(i) / 18.0) * TAU
		victory_fx.append({"node": m, "vel": Vector3(cos(ang) * 7.5, rng.randf_range(5.0, 10.5), sin(ang) * 7.5), "ttl": 2.4})


func _update_victory_fx(delta: float):
	for i in range(victory_fx.size() - 1, -1, -1):
		var fx: Dictionary = victory_fx[i]
		fx.ttl = float(fx.ttl) - delta
		if fx.ttl <= 0.0 or not is_instance_valid(fx.node):
			if is_instance_valid(fx.node):
				fx.node.queue_free()
			victory_fx.remove_at(i)
		else:
			(fx.node as Node3D).position += (fx.vel as Vector3) * delta
			fx.vel = (fx.vel as Vector3) + Vector3(0.0, -4.5 * delta, 0.0)
	if boss_defeated and is_instance_valid(dragon_root):
		dragon_root.position.y += delta * 4.5
		if dragon_root.position.y > 46.0:
			dragon_root.visible = false


func replay_prompt_audio():
	if not raid_active or cine_active:
		return
	if shelter_active and not shelter_target_word.is_empty():
		game.speak_english(str(shelter_target_word.get("english", "")))
	elif not current_question.is_empty():
		game.speak_english(str(current_question.get("english", "")))


func _refresh_hud():
	if not is_instance_valid(boss_hud) or not boss_hud.visible:
		return
	boss_hp_bar.max_value = max_hp
	boss_hp_bar.value = hp
	boss_phase_lbl.text = "%s (%d/%d HP)" % [str(PHASE_NAMES.get(phase, "")), hp, max_hp]
	if shelter_active:
		boss_timer_bar.value = clampf((shelter_timer / maxf(1.0, shelter_timer_max)) * 100.0, 0.0, 100.0)
		if shelter_pure_audio:
			boss_prompt_lbl.text = "🎧 【纯听音避劫】快跑进美音对应的龙灯亭！(剩余 %.1fs · [X]重听)" % maxf(0.0, shelter_timer)
		else:
			boss_prompt_lbl.text = "🏃 【龙灯避劫】「%s」——快跑进对应英语灯亭！(%.1fs)" % [str(shelter_target_word.get("chinese", "")), maxf(0.0, shelter_timer)]
	elif stagger_left > 0.0:
		boss_timer_bar.value = clampf((stagger_left / 4.6) * 100.0, 0.0, 100.0)
		boss_prompt_lbl.text = "💥 龙珠破防暴露！瞄准巨龙胸口发光龙珠暴击（余 %d 发 · %.1fs）！" % [stagger_shots_left, stagger_left]
	else:
		boss_timer_bar.value = clampf((word_timer_left / maxf(1.0, word_timer_max)) * 100.0, 0.0, 100.0)
		boss_prompt_lbl.text = "🎯 击碎龙环神字：「%s」  （破字 %d/3 暴露龙珠 · %.1fs）" % [
			str(current_question.get("chinese", "")), orbs_broken_since_stagger, maxf(0.0, word_timer_left)
		]
	boss_alert_lbl.text = hazard_alert_text


# Deterministic QA Test Helpers (for automated 100% Boss coverage in game/tests/chengzhuang.gd!)
func trigger_emergence_for_test(skip_cutscene: bool = true):
	start_dragon_encounter(skip_cutscene)

func hit_correct_word_orb_for_test():
	if raid_active and not cine_active and not shelter_active and stagger_left <= 0.0:
		_handle_orb_hit(current_correct_idx)

func hit_wrong_word_orb_for_test():
	if raid_active and not cine_active and not shelter_active and stagger_left <= 0.0 and current_choices.size() >= 2:
		var wrong := (current_correct_idx + 1) % current_choices.size()
		_handle_orb_hit(wrong)

func hit_dragon_body_for_test():
	if raid_active and not cine_active:
		_handle_scale_hit()

func hit_dragon_pearl_for_test():
	if raid_active and not cine_active:
		_handle_pearl_hit()

func finish_cinematic_for_test():
	if cine_active:
		cine_elapsed = cine_duration + 0.1
		_update_cinematic(0.05)

func complete_shelter_for_test(succeed: bool = true):
	if shelter_active:
		if succeed:
			var safe_pos: Vector3 = ChengzhuangLayout.BOSS_SAFE_PILLARS[shelter_correct_idx]
			game.player.position = safe_pos
		else:
			game.player.position = ChengzhuangLayout.BOSS_PLAYER_ENTRY
		shelter_timer = 0.0
		_resolve_shelter_event()
