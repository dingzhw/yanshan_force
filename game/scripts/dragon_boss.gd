extends Node3D
## Yanshan Force v0.10.2 — Flagship Boss Overhaul:
## 「沧澜镇水应龙 · Azure River Yinglong」 (25.6m Wingspan, 99-Bone Non-Plastic 2K PBR Rig + 10 CC0 Motion Clips!)
##
## Ender-Dragon-Inspired 9-Pillar Sanctuary Combat Loop:
##   - Submerged Lurk in 88m x 88m North Dragon Harbor ('盘龙古渡 · 九柱龙潭') -> <= 36m triggers 100% Arena Isolation
##     + 3.2s Water-Eruption Emergence Cutscene showcasing the 9 towering carved Dragon Pillars!
##   - Vast 3D Aerial Patrol (R=24..50m, Y=15..26m): real flapping/gliding wings, banked turns, low-altitude water swoops,
##     3D spatial wingbeat audio & dynamic bone-tracked hitboxes!
##   - Flight Stamina -> Pillar Perch Cycle: tires after 16-20s of soaring, smoothly lands atop one of the 9 Dragon Pillars
##     (`Pillar_Land` -> `Pillar_Idle` -> `Pillar_TakeOff`), tethers to its Summit Resonance Crystal, and unleashes
##     distinct Perched Attacks: Sweeping Hydro-Lightning Breath (BLOCKABLE behind solid Dragon Pillars!) &
##     9-Pillar Chain Lightning!
##   - Ender-Crystal Counterplay: shooting a pillar's Summit Resonance Crystal shatters it; breaking the perched pillar's
##     crystal immediately knocks the Dragon into a Chest Dragon Pearl critical Stagger Window!
##   - True Physical-Grade 3D VFX & Fair Jump-Dodge: constant-thickness curling Tsunami Crest Wall (±0.58m honest crest
##     core + instant liftoff grace + '完美跃浪闪避'), Fractal Multi-Branch Sky Lightning, Spiraling Waterspout Geysers,
##     Shootable Storm Orbs & Real CC0 Spatial Audio!

const ChengzhuangLayout = preload("res://scripts/chengzhuang_layout.gd")
const DragonVFX = preload("res://scripts/dragon_vfx.gd")

const HIT_LAYER := 512  # Dedicated bit 9 for Scales, Chest Pearl, Word Orbs, Pillar Crystals & Shootable Storm Orbs!
const BOSS_GLB := "res://assets/slice/v010_boss_river_dragon.glb"
const PORTRAIT_TEX := "res://assets/portraits/river_dragon.png"
const AERIAL_ANIM_LIFT := 6.50  # Exact delta between Fly_Flap/Fly_Glide hips height & Pillar_Idle grounded hips height!

const PHASE_NAMES := {
	1: "一阶段 · 应龙破浪巡空",
	2: "二阶段 · 九柱引雷沧澜阵",
	3: "三阶段 · 龙灯听音避天劫",
	4: "四阶段 · 雷息震涛御字决",
	5: "极限终阶段 · 沧澜天劫·九柱真龙大阵",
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
var crystals_shattered: int = 0
var perfect_wave_dodges: int = 0
var breath_pillar_blocks: int = 0

# Ender-Dragon Flight & 9-Pillar Perch State Machine
var boss_state: String = "lurking"  # lurking/emerge/aerial_patrol/swoop_attack/approaching_pillar/landing/perched/taking_off/staggered/shelter/defeated
var flight_angle: float = 0.0
var flight_stamina: float = 18.0
var flight_stamina_max: float = 18.0
var state_timer: float = 0.0
var wing_sfx_cd: float = 0.0
var swoop_cd: float = 9.5
var swoop_start: Vector3 = Vector3.ZERO
var swoop_mid: Vector3 = Vector3.ZERO
var swoop_end: Vector3 = Vector3.ZERO
var swoop_wave_spawned: bool = false
var target_pillar_idx: int = -1
var last_pillar_idx: int = -1
var perch_attack_idx: int = 0
var approach_start_pos: Vector3 = Vector3.ZERO
var current_anim_clip: String = ""
var current_body_pos: Vector3 = Vector3.ZERO
var current_mouth_pos: Vector3 = Vector3.ZERO
var flight_positions_sampled: Array[Vector3] = []

# 3D Dragon Rig, Live Skeleton Tracking & Waterspout Emergence FX
var dragon_root: Node3D = null
var dragon_visual: Node3D = null
var dragon_anim: AnimationPlayer = null
var dragon_skel: Skeleton3D = null
var bone_spine_idx: int = -1
var bone_mouth_idx: int = -1
var scale_body_area: Area3D = null
var pearl_area: Area3D = null
var pearl_glow_mesh: MeshInstance3D = null
var pearl_glow_mat: StandardMaterial3D = null
var waterspout_mesh: MeshInstance3D = null
var waterspout_ring: MeshInstance3D = null
var pillar_crystal_areas: Array = []   # 9 Area3Ds on HIT_LAYER for shooting Pillar Resonance Crystals!
var perch_tether_fx: Dictionary = {}   # Active crackling crystal-to-dragon energy tether during Perch!

# Cinematic Emergence & Ultimate Camera State
var cine_cam: Camera3D = null
var cine_active: bool = false
var cine_kind: String = ""           # "emerge", "ult_2", "ult_3", "ult_4", "ult_5"
var cine_elapsed: float = 0.0
var cine_duration: float = 3.2
var cine_seen_count: int = 0

# Orbiting English Word Orbs
var word_orbs: Array = []            # [{root, area, ring, label, mat, slot, total, idx}]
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

# Active Physical-Grade 3D Water/Thunder/Breath Hazards
var hazard_cd: float = 3.0
var attack_cycle: int = 0
var storm_orb_uid_seq: int = 0
var active_hazards: Array = []
var transient_fx: Array = []         # Crystal shatter bursts, landing dust rings, scorch fadeouts, fireworks
var hazard_alert_text: String = ""
var hazard_alert_left: float = 0.0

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
	boss_state = "lurking"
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
	crystals_shattered = 0
	perfect_wave_dodges = 0
	breath_pillar_blocks = 0
	flight_angle = 0.0
	flight_stamina_max = 18.0
	flight_stamina = flight_stamina_max
	state_timer = 0.0
	wing_sfx_cd = 0.0
	swoop_cd = 9.5
	target_pillar_idx = -1
	last_pillar_idx = -1
	perch_attack_idx = 0
	current_anim_clip = ""
	flight_positions_sampled.clear()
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
			if game.chengzhuang_world.has_method("reset_dragon_pillar_crystals"):
				game.chengzhuang_world.reset_dragon_pillar_crystals()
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
		flight_stamina_max = 15.0
	elif is_instance_valid(game) and is_instance_valid(game.rules) and game.rules.is_confidential():
		max_hp = 8400
		total_phases = 4
		phase_floors = {1: 6300, 2: 4200, 3: 2100, 4: 0}
		word_timer_max = 8.2
		flight_stamina_max = 17.0
	else:
		max_hp = 6000
		total_phases = 4
		phase_floors = {1: 4500, 2: 3000, 3: 1500, 4: 0}
		word_timer_max = 9.5
		flight_stamina_max = 19.0


func _clear_all_3d():
	for orb in word_orbs:
		if is_instance_valid(orb.root):
			orb.root.queue_free()
	word_orbs.clear()
	_clear_active_hazards()
	for fx in transient_fx:
		if is_instance_valid(fx.node):
			fx.node.queue_free()
	transient_fx.clear()
	for pa in pillar_crystal_areas:
		if is_instance_valid(pa):
			pa.queue_free()
	pillar_crystal_areas.clear()
	_clear_perch_tether()
	if is_instance_valid(dragon_root):
		dragon_root.queue_free()
		dragon_root = null
	if is_instance_valid(scale_body_area):
		scale_body_area.queue_free()
		scale_body_area = null
	if is_instance_valid(pearl_area):
		pearl_area.queue_free()
		pearl_area = null
	if is_instance_valid(waterspout_mesh):
		waterspout_mesh.queue_free()
		waterspout_mesh = null
	if is_instance_valid(waterspout_ring):
		waterspout_ring.queue_free()
		waterspout_ring = null
	if is_instance_valid(cine_cam):
		cine_cam.queue_free()
		cine_cam = null
	dragon_visual = null
	dragon_anim = null
	dragon_skel = null
	bone_spine_idx = -1
	bone_mouth_idx = -1
	pearl_glow_mesh = null
	pearl_glow_mat = null


func _clear_active_hazards():
	for hz in active_hazards:
		var n = hz.get("node")
		if is_instance_valid(n):
			n.queue_free()
		var arcs: Array = hz.get("arcs", [])
		for arc in arcs:
			if is_instance_valid(arc.get("root")):
				(arc.root as Node3D).queue_free()
	active_hazards.clear()


func _clear_perch_tether():
	if not perch_tether_fx.is_empty():
		var r = perch_tether_fx.get("root")
		if is_instance_valid(r):
			r.queue_free()
		perch_tether_fx = {}


func _spawn_dragon_rig(lurking: bool):
	if is_instance_valid(dragon_root):
		dragon_root.queue_free()
	dragon_root = Node3D.new()
	dragon_root.name = "AzureRiverDragonRoot"
	dragon_root.position = ChengzhuangLayout.BOSS_SPAWN_POS + Vector3(0.0, -10.5 if lurking else 5.0, 0.0)
	dragon_root.visible = not lurking
	add_child(dragon_root)

	var packed = load(BOSS_GLB)
	if packed != null:
		dragon_visual = packed.instantiate() as Node3D
		if dragon_visual != null:
			dragon_root.add_child(dragon_visual)
			dragon_anim = dragon_visual.find_child("AnimationPlayer", true, false) as AnimationPlayer
			dragon_skel = dragon_visual.find_child("Skeleton3D", true, false) as Skeleton3D
			if dragon_skel != null:
				bone_spine_idx = dragon_skel.find_bone("spine_1")
				if bone_spine_idx < 0:
					bone_spine_idx = dragon_skel.find_bone("hips")
				bone_mouth_idx = dragon_skel.find_bone("mouth_upper")
				if bone_mouth_idx < 0:
					bone_mouth_idx = dragon_skel.find_bone("head")
			if dragon_anim != null:
				_play_dragon_anim("Pillar_Idle" if lurking else "Fly_Flap", true)

	# 1. Bone-Tracked Invincible Dragon Scale Body Hitbox (world-positioned from live skeleton every frame!)
	scale_body_area = Area3D.new()
	scale_body_area.name = "DragonScaleBodyHitbox"
	scale_body_area.collision_layer = 0 if lurking else HIT_LAYER
	scale_body_area.collision_mask = 0
	scale_body_area.monitoring = false
	scale_body_area.monitorable = true
	scale_body_area.set_meta("dragon_target", "scales")
	var bshp := CollisionShape3D.new()
	var bsph := SphereShape3D.new()
	bsph.radius = 4.2
	bshp.shape = bsph
	scale_body_area.add_child(bshp)
	add_child(scale_body_area)

	# 2. Bone-Tracked Chest Dragon Pearl Critical Weakpoint (blazes gold during Stagger!)
	pearl_area = Area3D.new()
	pearl_area.name = "DragonPearlWeakpoint"
	pearl_area.collision_layer = 0 if lurking else HIT_LAYER
	pearl_area.collision_mask = 0
	pearl_area.monitoring = false
	pearl_area.monitorable = true
	pearl_area.set_meta("dragon_target", "pearl")
	var pshp := CollisionShape3D.new()
	var psph := SphereShape3D.new()
	psph.radius = 1.95
	pshp.shape = psph
	pearl_area.add_child(pshp)
	add_child(pearl_area)

	pearl_glow_mesh = MeshInstance3D.new()
	var pgm := SphereMesh.new()
	pgm.radius = 1.15
	pgm.height = 2.30
	pearl_glow_mesh.mesh = pgm
	pearl_glow_mat = StandardMaterial3D.new()
	pearl_glow_mat.albedo_color = Color(0.24, 0.94, 1.0, 0.42)
	pearl_glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pearl_glow_mat.emission_enabled = true
	pearl_glow_mat.emission = Color("2aeaff")
	pearl_glow_mat.emission_energy_multiplier = 2.2
	pearl_glow_mesh.material_override = pearl_glow_mat
	pearl_glow_mesh.visible = not lurking
	pearl_area.add_child(pearl_glow_mesh)

	# 3. Translucent Emergence Waterspout Splash Cone & Expanding Foam Ring
	waterspout_mesh = MeshInstance3D.new()
	var wm := CylinderMesh.new()
	wm.top_radius = 6.2
	wm.bottom_radius = 2.8
	wm.height = 7.4
	wm.cap_top = false
	wm.cap_bottom = false
	waterspout_mesh.mesh = wm
	waterspout_mesh.position = ChengzhuangLayout.BOSS_SPAWN_POS + Vector3(0.0, 3.2, 0.0)
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(0.24, 0.88, 0.96, 0.30)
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
	wrm.inner_radius = 5.2
	wrm.outer_radius = 8.4
	waterspout_ring.mesh = wrm
	waterspout_ring.position = ChengzhuangLayout.BOSS_SPAWN_POS + Vector3(0.0, 0.35, 0.0)
	waterspout_ring.scale = Vector3(1.0, 0.25, 1.0)
	waterspout_ring.material_override = wmat
	waterspout_ring.visible = false
	add_child(waterspout_ring)

	# 4. Mount 9 Shootable Summit Resonance Crystal Hitboxes (Ender-Crystal counterplay!)
	_mount_pillar_crystal_areas(not lurking)

	cine_cam = Camera3D.new()
	cine_cam.name = "DragonCinematicCamera"
	cine_cam.fov = 62.0
	add_child(cine_cam)
	_sync_dragon_bone_anchors()


func _mount_pillar_crystal_areas(active_now: bool):
	for pa in pillar_crystal_areas:
		if is_instance_valid(pa):
			pa.queue_free()
	pillar_crystal_areas.clear()
	for pd in ChengzhuangLayout.DRAGON_PILLARS:
		var pid: int = int(pd.id)
		var ppos: Vector3 = pd.pos
		var ph: float = float(pd.height)
		var area := Area3D.new()
		area.name = "PillarCrystalHitbox_%d" % pid
		area.position = ppos + Vector3(0.0, ph + 5.85, 0.0)
		area.collision_layer = HIT_LAYER if active_now else 0
		area.collision_mask = 0
		area.monitoring = false
		area.monitorable = true
		area.set_meta("dragon_target", "pillar_crystal")
		area.set_meta("pillar_idx", pid)
		var shp := CollisionShape3D.new()
		var sph := SphereShape3D.new()
		sph.radius = 1.75
		shp.shape = sph
		area.add_child(shp)
		add_child(area)
		pillar_crystal_areas.append(area)


func _sync_dragon_bone_anchors():
	if not is_instance_valid(dragon_root):
		return
	var base_body := dragon_root.global_position + Vector3(0.0, 4.5, 0.0)
	var base_mouth := dragon_root.global_position + dragon_root.global_transform.basis.z * 5.2 + Vector3(0.0, 4.2, 0.0)
	if is_instance_valid(dragon_skel) and bone_spine_idx >= 0:
		base_body = dragon_skel.global_transform * dragon_skel.get_bone_global_pose(bone_spine_idx).origin
	if is_instance_valid(dragon_skel) and bone_mouth_idx >= 0:
		base_mouth = dragon_skel.global_transform * dragon_skel.get_bone_global_pose(bone_mouth_idx).origin
	current_body_pos = base_body
	current_mouth_pos = base_mouth
	if is_instance_valid(scale_body_area):
		scale_body_area.global_position = base_body
	if is_instance_valid(pearl_area):
		# Chest Dragon Pearl hangs right beneath spine_1 (facing player along dragon +Z forward!)
		var fwd := dragon_root.global_transform.basis.z.normalized()
		pearl_area.global_position = base_body + fwd * 1.15 + Vector3(0.0, -1.25, 0.0)


func _play_dragon_anim(clip_name: String, loop: bool = true, speed: float = 1.0, force_restart: bool = false):
	if not is_instance_valid(dragon_anim):
		return
	if not force_restart and loop and current_anim_clip == clip_name and dragon_anim.is_playing():
		dragon_anim.speed_scale = speed
		return
	var anim_list := dragon_anim.get_animation_list()
	var chosen := ""
	for an in anim_list:
		if str(an).to_lower() == clip_name.to_lower():
			chosen = str(an)
			break
	if chosen == "":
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
	dragon_anim.play(chosen, 0.25)
	current_anim_clip = clip_name


func _play_3d_sfx(id: String, world_pos: Vector3, vol_db: float = -3.0, jitter: float = 0.05):
	if not is_instance_valid(game):
		return
	if game.has_method("play_sfx_3d"):
		game.play_sfx_3d(id, world_pos, vol_db, jitter, 145.0)
	else:
		game.play_sfx(id, vol_db)


func _build_hud_and_cinematic_ui():
	boss_hud = PanelContainer.new()
	boss_hud.anchor_left = 0.5
	boss_hud.anchor_right = 0.5
	boss_hud.offset_left = -212.0
	boss_hud.offset_right = 342.0
	boss_hud.offset_top = 8.0
	boss_hud.offset_bottom = 156.0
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
	boss_name_lbl.text = "沧澜镇水应龙 · AZURE RIVER YINGLONG"
	boss_name_lbl.add_theme_font_override("font", game.font)
	boss_name_lbl.add_theme_font_size_override("font_size", 15)
	boss_name_lbl.add_theme_color_override("font_color", Color("7cf8ff"))
	boss_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hrow.add_child(boss_name_lbl)

	boss_phase_lbl = Label.new()
	boss_phase_lbl.text = PHASE_NAMES[1]
	boss_phase_lbl.add_theme_font_override("font", game.font)
	boss_phase_lbl.add_theme_font_size_override("font_size", 13)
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
	boss_prompt_lbl.add_theme_font_size_override("font_size", 19)
	boss_prompt_lbl.add_theme_color_override("font_color", Color("fff4c2"))
	vb.add_child(boss_prompt_lbl)

	boss_sub_lbl = Label.new()
	boss_sub_lbl.text = "击碎神字破防 · 落柱时可藏柱后挡龙息或射爆柱顶灵晶打断 · [Space] 跃浪 · [X] 重听"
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

	# 2. Full-Screen Cinematic Cutscene Overlay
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
	hazard_cd = 2.6
	flight_angle = 0.0
	flight_stamina = flight_stamina_max
	swoop_cd = 9.0
	target_pillar_idx = -1
	last_pillar_idx = -1
	flight_positions_sampled.clear()

	# 1. 100% Airtight Arena Isolation
	if is_instance_valid(game.combat) and game.combat.has_method("set_event_isolation"):
		game.combat.set_event_isolation(true)
	if is_instance_valid(game.chengzhuang_events):
		game.chengzhuang_events.cancel_active_ui()
		game.chengzhuang_events.set_hud_visible(false)
		var b_cnt: int = game.chengzhuang_events.completed_blessing_count()
		if b_cnt > 0:
			game.combat.heal(20 * b_cnt, 25 * b_cnt)
			game.player.add_reserve_ammo(16 * b_cnt)
			game._notice("★ 水乡筹备祝福生效（%d项任务）！护盾 +%d · 备弹 +%d！" % [b_cnt, 25 * b_cnt, 16 * b_cnt], Color("7cf8e2"))
	if game.has_method("set_top_prompt_hidden"):
		game.set_top_prompt_hidden(true)

	# 2. Switch 9-Pillar Dragon Harbor into brooding Thunder-Jade River Storm!
	if is_instance_valid(game.chengzhuang_world):
		game.chengzhuang_world.set_dragon_storm_active(true, false)
		if game.chengzhuang_world.has_method("reset_dragon_pillar_crystals"):
			game.chengzhuang_world.reset_dragon_pillar_crystals()
	if not is_instance_valid(dragon_root):
		_spawn_dragon_rig(false)
	dragon_root.visible = true
	if is_instance_valid(pearl_glow_mesh):
		pearl_glow_mesh.visible = true
	if is_instance_valid(scale_body_area):
		scale_body_area.collision_layer = HIT_LAYER
	if is_instance_valid(pearl_area):
		pearl_area.collision_layer = HIT_LAYER
	for pa in pillar_crystal_areas:
		if is_instance_valid(pa):
			(pa as Area3D).collision_layer = HIT_LAYER

	if is_instance_valid(game.player):
		game.player.add_reserve_ammo(48)

	if skip_cutscene:
		boss_state = "aerial_patrol"
		dragon_root.position = ChengzhuangLayout.BOSS_SPAWN_POS + Vector3(26.0, 12.0, -8.0)
		_play_dragon_anim("Fly_Flap", true, 1.0)
		_sync_dragon_bone_anchors()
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
	boss_state = "emerge"
	_clear_active_hazards()
	_clear_perch_tether()
	if target_pillar_idx >= 0 and is_instance_valid(game.chengzhuang_world):
		game.chengzhuang_world.set_pillar_energized(target_pillar_idx, false)

	if kind == "emerge":
		game.play_sfx("water_eruption", -3)
		game.play_sfx("dragon_roar", -3)
		_play_dragon_anim("Fly_Flap", true, 1.15, true)
		if is_instance_valid(waterspout_mesh):
			waterspout_mesh.visible = true
		if is_instance_valid(waterspout_ring):
			waterspout_ring.visible = true
		cine_ult_title.text = "沧澜镇水应龙 · 九柱龙潭破水腾空！"
		cine_ult_sub.text = "AZURE RIVER YINGLONG · %s (%d HP · %d 阶段 · 九柱灵晶战)" % [game.rules.mode_label(), max_hp, total_phases]
		cine_ult_quote.text = "「凡人，敢闯九柱盘龙古渡？吾将展翼巡空、栖柱引雷！唯有击碎神字或轰碎镇龙灵晶，方可见沧澜龙珠真容！」"
	elif kind == "ult_2":
		game.play_sfx("water_eruption", -3)
		game.play_sfx("dragon_roar", -3)
		_play_dragon_anim("Dragon_Roar", false, 1.0, true)
		cine_ult_title.text = "奥义 · 九柱引雷沧澜阵！"
		cine_ult_sub.text = "二阶段开启 · 翻卷海啸浪墙 + 九天分叉落雷 + 盘龙柱栖息龙息！"
		cine_ult_quote.text = "「看吾振翼翻江、落柱引雷！海啸浪墙压来时按 [Space] 凌空跃过，龙息扫来快躲到盘龙神柱后方！」"
	elif kind == "ult_3":
		game.play_sfx("thunder_strike", -3)
		game.play_sfx("dragon_roar", -3)
		_play_dragon_anim("Dragon_Roar", false, 1.0, true)
		cine_ult_title.text = "奥义 · 龙灯听音避天劫！"
		cine_ult_sub.text = "三阶段开启 · 听清美音，快跑进对应英语单词的八角龙灯亭避雷！"
		cine_ult_quote.text = "「四座镇水龙灯亭已亮起神字！听清吾所诵之词，速入正确灯亭护盾——破劫者可直击龙珠！」"
	elif kind == "ult_4":
		game.play_sfx("thunder_strike", -2)
		game.play_sfx("dragon_roar", -3)
		_play_dragon_anim("Fly_Flap", true, 1.25, true)
		cine_ult_title.text = "奥义 · 雷息震涛御字决！"
		cine_ult_sub.text = "四阶段开启 · 柱间高压雷链 + 五字高速龙环！"
		cine_ult_quote.text = "「九柱雷链贯通天际！善用神柱掩体并击碎镇龙灵晶，展示你真正的英语实力吧！」"
	else:
		game.play_sfx("thunder_strike", -2)
		game.play_sfx("dragon_roar", -2)
		_play_dragon_anim("Fly_Flap", true, 1.35, true)
		if is_instance_valid(game.chengzhuang_world):
			game.chengzhuang_world.set_dragon_storm_active(true, true)
		cine_ult_title.text = "极限终极奥义 · 沧澜天劫·九柱真龙大阵！"
		cine_ult_sub.text = "极限模式专属五阶段 · 六字龙环 + 金雷天劫！"
		cine_ult_quote.text = "「你竟能将吾逼至绝境！接下诚庄百年最强试炼——胜者必得旷世大红『沧澜龙珠·镇水御印』！」"

	if is_instance_valid(cine_cam):
		cine_cam.current = true


func update(delta: float):
	if not map_enabled or not is_instance_valid(game) or not is_instance_valid(game.player):
		return
	if game.paused:
		return

	_update_transient_fx(delta)

	# 1. Submerged Lurk Proximity Check (<= 36m from Deep Dragon Pool center wakes the Dragon!)
	if not raid_active and not boss_defeated:
		var ppos: Vector3 = game.player.position
		var dist_pool := Vector2(ppos.x - ChengzhuangLayout.BOSS_SPAWN_POS.x, ppos.z - ChengzhuangLayout.BOSS_SPAWN_POS.z).length()
		if is_instance_valid(dragon_root):
			boss_clock += delta
			dragon_root.visible = false
			dragon_root.position = ChengzhuangLayout.BOSS_SPAWN_POS + Vector3(0.0, -10.5, 0.0)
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

	# Keep player inside the 88m x 88m 9-Pillar North Dragon Harbor during battle!
	_enforce_harbor_bounds()

	# 2. Cinematic Camera Update
	if cine_active:
		_update_cinematic(delta)
		return

	# 3. Update Ender-Dragon 3D Flight / Pillar Perch / Stagger / Shelter AI State Machine!
	_update_dragon_ai_state(delta)
	_sync_dragon_bone_anchors()
	_update_pearl_visual()

	# 4. Update Shelter Judgment OR Stagger Window OR Orbiting Word Orbs
	if shelter_active:
		_update_shelter_event(delta)
	elif stagger_left > 0.0:
		stagger_left = maxf(0.0, stagger_left - delta)
		if stagger_left <= 0.0 or stagger_shots_left <= 0:
			stagger_left = 0.0
			stagger_shots_left = 0
			_enter_aerial_patrol()
			_spawn_word_orb_round()
	else:
		_update_word_orbs(delta)

	# 5. Update Active 3D Physical Water/Thunder/Breath Hazards
	_update_hazards(delta)
	_refresh_hud()


func _update_cinematic(delta: float):
	cine_elapsed += delta
	var t := clampf(cine_elapsed / maxf(0.1, cine_duration), 0.0, 1.0)
	var hc := ChengzhuangLayout.BOSS_SPAWN_POS

	if cine_kind == "emerge":
		var ease_t := 1.0 - pow(1.0 - t, 3.0)
		if is_instance_valid(dragon_root):
			dragon_root.visible = true
			dragon_root.position = hc + Vector3(sin(t * PI * 0.8) * 6.0, lerpf(-9.0, 10.5, ease_t), cos(t * PI * 0.5) * 4.0)
			dragon_root.rotation = Vector3(-0.22 * (1.0 - ease_t), (1.0 - ease_t) * PI * 0.55, sin(t * PI) * 0.18)
		if is_instance_valid(waterspout_mesh):
			waterspout_mesh.rotation.y += delta * 5.2
			var ws := sin(t * PI)
			waterspout_mesh.scale = Vector3(0.85 + ws * 0.65, 0.55 + ws * 0.85, 0.85 + ws * 0.65)
		if is_instance_valid(waterspout_ring):
			waterspout_ring.scale = Vector3(1.0 + t * 2.5, 0.25, 1.0 + t * 2.5)
		if is_instance_valid(cine_cam):
			# Sweeping dramatic low-angle vista framing both the emerging Yinglong AND the 9 towering Dragon Pillars!
			var cpos := hc + Vector3(lerpf(-18.0, 14.0, t), lerpf(4.2, 10.5, ease_t), lerpf(34.0, 31.0, t))
			cine_cam.position = cpos
			cine_cam.look_at(hc + Vector3(0.0, lerpf(6.5, 16.0, ease_t), 0.0), Vector3.UP)
	else:
		if is_instance_valid(dragon_root):
			dragon_root.position = dragon_root.position.lerp(hc + Vector3(0.0, 13.5, 0.0), clampf(delta * 2.5, 0.0, 1.0))
			dragon_root.rotation = Vector3(0.0, sin(t * PI) * 0.35, 0.0)
		if is_instance_valid(cine_cam):
			var ang := t * 0.90 - 0.45
			cine_cam.position = hc + Vector3(sin(ang) * 32.0, 11.5 + sin(t * PI) * 4.0, cos(ang) * 32.0)
			cine_cam.look_at(hc + Vector3(0.0, 15.0, 0.0), Vector3.UP)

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
		if is_instance_valid(game.player) and is_instance_valid(game.player.camera):
			game.player.camera.current = true
		if cine_kind == "ult_3":
			_start_shelter_event(game.rules.is_confidential())
		else:
			_enter_aerial_patrol()
			_spawn_word_orb_round()
		_refresh_hud()


func _enter_aerial_patrol():
	boss_state = "aerial_patrol"
	flight_stamina = flight_stamina_max
	state_timer = 0.0
	_clear_perch_tether()
	if target_pillar_idx >= 0 and is_instance_valid(game.chengzhuang_world):
		game.chengzhuang_world.set_pillar_energized(target_pillar_idx, false)
	target_pillar_idx = -1
	_play_dragon_anim("Fly_Flap", true, 1.05)


func _pick_next_perch_pillar() -> int:
	var candidates: Array[int] = []
	var alive_candidates: Array[int] = []
	var pillars: Array = game.chengzhuang_world.dragon_pillars if is_instance_valid(game.chengzhuang_world) else []
	for i in ChengzhuangLayout.DRAGON_PILLARS.size():
		if i == last_pillar_idx:
			continue
		candidates.append(i)
		if i < pillars.size() and bool(pillars[i].get("alive", true)):
			alive_candidates.append(i)
	var pool := alive_candidates if not alive_candidates.is_empty() else candidates
	if pool.is_empty():
		return 0
	return pool[rng.randi() % pool.size()]


func _pillar_perch_pos(pid: int) -> Vector3:
	var pd: Dictionary = ChengzhuangLayout.DRAGON_PILLARS[clampi(pid, 0, ChengzhuangLayout.DRAGON_PILLARS.size() - 1)]
	return (pd.pos as Vector3) + Vector3(0.0, float(pd.height), 0.0)


func _pillar_crystal_pos(pid: int) -> Vector3:
	return _pillar_perch_pos(pid) + Vector3(0.0, 5.85, 0.0)


func _pillar_name(pid: int) -> String:
	var pd: Dictionary = ChengzhuangLayout.DRAGON_PILLARS[clampi(pid, 0, ChengzhuangLayout.DRAGON_PILLARS.size() - 1)]
	return str(pd.name)


func _update_dragon_ai_state(delta: float):
	if not is_instance_valid(dragon_root) or not is_instance_valid(game.player):
		return
	var hc := ChengzhuangLayout.BOSS_ARENA_CENTER
	var ppos: Vector3 = game.player.position
	state_timer += delta

	# Record flight spatial spread periodically for QA verification
	if flight_positions_sampled.size() < 40 and int(boss_clock * 4.0) > flight_positions_sampled.size():
		flight_positions_sampled.append(dragon_root.position)

	if shelter_active:
		# Ascend high above the Deep Dragon Pool commanding the 9-Pillar Thunder Vortex!
		boss_state = "shelter"
		var goal := Vector3(hc.x, 22.0 - AERIAL_ANIM_LIFT, hc.z)
		dragon_root.position = dragon_root.position.lerp(goal, clampf(delta * 2.4, 0.0, 1.0))
		var ty := atan2(ppos.x - dragon_root.position.x, ppos.z - dragon_root.position.z)
		dragon_root.rotation.y = lerp_angle(dragon_root.rotation.y, ty, clampf(delta * 2.5, 0.0, 1.0))
		dragon_root.rotation.x = lerpf(dragon_root.rotation.x, 0.14, clampf(delta * 3.0, 0.0, 1.0))
		dragon_root.rotation.z = lerpf(dragon_root.rotation.z, 0.0, clampf(delta * 3.0, 0.0, 1.0))
		_play_dragon_anim("Fly_Flap", true, 1.25)
		return

	if stagger_left > 0.0:
		# Drops low above center pool in hurt stagger exposing blazing golden Chest Dragon Pearl!
		boss_state = "staggered"
		var s_goal := Vector3(hc.x, 5.2, hc.z)
		dragon_root.position = dragon_root.position.lerp(s_goal, clampf(delta * 3.2, 0.0, 1.0))
		var sy := atan2(ppos.x - dragon_root.position.x, ppos.z - dragon_root.position.z)
		dragon_root.rotation.y = lerp_angle(dragon_root.rotation.y, sy, clampf(delta * 3.2, 0.0, 1.0))
		dragon_root.rotation.x = lerpf(dragon_root.rotation.x, -0.08, clampf(delta * 4.0, 0.0, 1.0))
		dragon_root.rotation.z = lerpf(dragon_root.rotation.z, 0.0, clampf(delta * 4.0, 0.0, 1.0))
		return

	match boss_state:
		"aerial_patrol":
			# Wide majestic 3D Ender-Dragon-style flight sweeping over ALL 9 Dragon Pillars (R = 26..48m, Y_body = 16.5..25.5m)!
			var ang_spd := 0.34 + float(phase - 1) * 0.045
			flight_angle += delta * ang_spd
			var rad_now := 36.5 + sin(flight_angle * 1.55) * 11.0
			var body_y := 20.5 + sin(flight_angle * 2.1) * 4.6
			var target_pos := Vector3(
				hc.x + cos(flight_angle) * rad_now,
				body_y - AERIAL_ANIM_LIFT,
				hc.z + sin(flight_angle) * rad_now * 0.94
			)
			var prev_pos := dragon_root.position
			dragon_root.position = dragon_root.position.lerp(target_pos, clampf(delta * 2.2, 0.0, 1.0))
			var move_v := (dragon_root.position - prev_pos) / maxf(0.001, delta)
			if Vector2(move_v.x, move_v.z).length() > 1.2:
				var fly_yaw := atan2(move_v.x, move_v.z)
				dragon_root.rotation.y = lerp_angle(dragon_root.rotation.y, fly_yaw, clampf(delta * 3.6, 0.0, 1.0))
				var pitch_t := clampf(-move_v.y * 0.045, -0.32, 0.32)
				dragon_root.rotation.x = lerpf(dragon_root.rotation.x, pitch_t, clampf(delta * 3.0, 0.0, 1.0))
				# Banking roll into curved orbital flight!
				var bank_roll := clampf(cos(flight_angle * 1.55) * 0.34 + 0.18, -0.45, 0.45)
				dragon_root.rotation.z = lerpf(dragon_root.rotation.z, bank_roll, clampf(delta * 2.8, 0.0, 1.0))

			# Alternate powerful Wing Flap (climbing/cruising) & Sweeping Glide (descending)!
			var gliding := move_v.y < -1.1
			_play_dragon_anim("Fly_Glide" if gliding else "Fly_Flap", true, 1.0 if gliding else 1.12)
			wing_sfx_cd -= delta
			if not gliding and wing_sfx_cd <= 0.0:
				wing_sfx_cd = 1.18
				_play_3d_sfx("dragon_wing_beat", current_body_pos, -4.5, 0.08)

			# Low-altitude diving tidal swoop periodically!
			swoop_cd -= delta
			if swoop_cd <= 0.0 and flight_stamina > 5.0:
				swoop_cd = maxf(9.5, 13.5 - float(phase - 1) * 1.0)
				_begin_swoop_attack()
				return

			# Flight Stamina drains -> Dragon tires and flies to perch atop one of the 9 Dragon Pillars!
			flight_stamina -= delta
			if flight_stamina <= 0.0:
				_begin_pillar_approach(_pick_next_perch_pillar())

		"swoop_attack":
			# Dramatic parabolic dive low across the Dragon Harbor kicking up a real 14m curling river wake wall!
			var dur := 3.2
			var u := clampf(state_timer / dur, 0.0, 1.0)
			# Quadratic Bezier swoop_start -> swoop_mid (low Y!) -> swoop_end (soaring climb!)
			var a := swoop_start.lerp(swoop_mid, u)
			var b := swoop_mid.lerp(swoop_end, u)
			var pos_now := a.lerp(b, u)
			var prev_p := dragon_root.position
			dragon_root.position = pos_now
			var vel := (pos_now - prev_p) / maxf(0.001, delta)
			if Vector2(vel.x, vel.z).length() > 1.0:
				dragon_root.rotation.y = lerp_angle(dragon_root.rotation.y, atan2(vel.x, vel.z), clampf(delta * 6.0, 0.0, 1.0))
				dragon_root.rotation.x = clampf(-vel.y * 0.035, -0.42, 0.42)
				dragon_root.rotation.z = lerpf(dragon_root.rotation.z, sin(u * PI) * 0.25, clampf(delta * 4.0, 0.0, 1.0))
			if u >= 0.44 and not swoop_wave_spawned:
				swoop_wave_spawned = true
				_spawn_dive_tidal_wall(pos_now, Vector3(vel.x, 0.0, vel.z).normalized())
			if u >= 1.0:
				boss_state = "aerial_patrol"
				state_timer = 0.0
				_play_dragon_anim("Fly_Flap", true, 1.1)

		"approaching_pillar":
			# Smoothly glide directly above the chosen Dragon Pillar capital (zero vertical snap into Pillar_Land!)
			var perch := _pillar_perch_pos(target_pillar_idx)
			var dur_a := 2.4
			var u_a := clampf(state_timer / dur_a, 0.0, 1.0)
			var ease_u := u_a * u_a * (3.0 - 2.0 * u_a)
			var mid_arc := approach_start_pos.lerp(perch, 0.5) + Vector3(0.0, 5.5, 0.0)
			var p_now := approach_start_pos.lerp(mid_arc, ease_u).lerp(mid_arc.lerp(perch, ease_u), ease_u)
			var prev_a := dragon_root.position
			dragon_root.position = p_now
			var dir_to_p := Vector2(ppos.x - perch.x, ppos.z - perch.z)
			var face_p_yaw := atan2(dir_to_p.x, dir_to_p.y) if dir_to_p.length() > 0.1 else 0.0
			if u_a < 0.72:
				var mv := p_now - prev_a
				if Vector2(mv.x, mv.z).length() > 0.05:
					dragon_root.rotation.y = lerp_angle(dragon_root.rotation.y, atan2(mv.x, mv.z), clampf(delta * 4.2, 0.0, 1.0))
			else:
				dragon_root.rotation.y = lerp_angle(dragon_root.rotation.y, face_p_yaw, clampf(delta * 5.0, 0.0, 1.0))
			dragon_root.rotation.x = lerpf(dragon_root.rotation.x, 0.0, clampf(delta * 4.0, 0.0, 1.0))
			dragon_root.rotation.z = lerpf(dragon_root.rotation.z, 0.0, clampf(delta * 4.0, 0.0, 1.0))
			if u_a >= 1.0:
				boss_state = "landing"
				state_timer = 0.0
				dragon_root.position = perch
				_play_dragon_anim("Pillar_Land", false, 1.45, true)
				_play_3d_sfx("dragon_perch_land", perch, -2.0, 0.05)
				_spawn_pillar_dust_ring(perch, 4.2)

		"landing":
			var perch_l := _pillar_perch_pos(target_pillar_idx)
			dragon_root.position = perch_l
			var ly := atan2(ppos.x - perch_l.x, ppos.z - perch_l.z)
			dragon_root.rotation.y = lerp_angle(dragon_root.rotation.y, ly, clampf(delta * 4.5, 0.0, 1.0))
			dragon_root.rotation.x = 0.0
			dragon_root.rotation.z = 0.0
			if state_timer >= 1.55:
				_enter_perched_state(target_pillar_idx)

		"perched":
			var perch_p := _pillar_perch_pos(target_pillar_idx)
			dragon_root.position = perch_p
			dragon_root.rotation.x = 0.0
			dragon_root.rotation.z = 0.0
			# Gently track player unless currently sweeping breath beam!
			var has_active_breath := false
			for hz in active_hazards:
				if str(hz.get("kind", "")) == "hydro_breath":
					has_active_breath = true
					break
			if not has_active_breath:
				var pyaw := atan2(ppos.x - perch_p.x, ppos.z - perch_p.z)
				dragon_root.rotation.y = lerp_angle(dragon_root.rotation.y, pyaw, clampf(delta * 2.4, 0.0, 1.0))
			# Update crackling Crystal-to-Dragon Energy Tether while Pillar Crystal is intact!
			_update_perch_tether(delta)
			# Slowly siphon Pillar Crystal energy (small visual threat motivating Crystal shatter!)
			if _is_pillar_crystal_alive(target_pillar_idx) and hp < max_hp:
				var floor_hp: int = int(phase_floors.get(phase, 0))
				var ceil_hp: int = int(phase_floors.get(phase - 1, max_hp)) if phase > 1 else max_hp
				if int(state_timer * 2.0) != int((state_timer - delta) * 2.0):
					hp = mini(ceil_hp, maxi(floor_hp + 1, hp + 18))

			var perch_dur := 11.5 if game.rules.is_extreme() else 13.0
			if state_timer >= perch_dur:
				_begin_pillar_takeoff()

		"taking_off":
			var perch_t := _pillar_perch_pos(target_pillar_idx)
			dragon_root.position = perch_t
			if state_timer >= 1.35:
				# Seamless handoff from Pillar_TakeOff frame 81 (elevated) straight into Fly_Flap!
				flight_angle = atan2(perch_t.z - hc.z, perch_t.x - hc.x)
				_enter_aerial_patrol()


func _begin_swoop_attack():
	boss_state = "swoop_attack"
	state_timer = 0.0
	swoop_wave_spawned = false
	var hc := ChengzhuangLayout.BOSS_ARENA_CENTER
	var ppos: Vector3 = game.player.position
	swoop_start = dragon_root.position
	var to_p := Vector3(ppos.x - swoop_start.x, 0.0, ppos.z - swoop_start.z)
	var dir := to_p.normalized() if to_p.length() > 1.0 else Vector3.FORWARD
	# Dive low over the pool/plaza ahead of the player so the swoop looks breathtaking!
	swoop_mid = hc + dir * 8.0 + Vector3(0.0, 6.2 - AERIAL_ANIM_LIFT, 0.0)
	swoop_end = hc + dir * 42.0 + Vector3(0.0, 21.0 - AERIAL_ANIM_LIFT, 0.0)
	_play_dragon_anim("Fly_Glide", true, 1.25)
	_play_3d_sfx("dragon_roar", current_body_pos, -4.0, 0.08)
	hazard_alert_text = "🐉 应龙低空掠水俯冲！注意横向避开破浪水墙！"
	hazard_alert_left = 2.6


func _begin_pillar_approach(pid: int):
	target_pillar_idx = clampi(pid, 0, ChengzhuangLayout.DRAGON_PILLARS.size() - 1)
	last_pillar_idx = target_pillar_idx
	boss_state = "approaching_pillar"
	state_timer = 0.0
	approach_start_pos = dragon_root.position
	_play_dragon_anim("Fly_Glide", true, 1.0)
	var pname := _pillar_name(target_pillar_idx)
	hazard_alert_text = "🏛 应龙飞疲，正降落至【%s】盘龙神柱栖息！" % pname
	hazard_alert_left = 3.2
	game._notice("🏛 沧澜应龙正向「%s」盘龙神柱降落！落柱后可藏于柱后格挡龙息，或点射柱顶灵晶打断！" % pname, Color("86f4ff"))


func _enter_perched_state(pid: int):
	boss_state = "perched"
	target_pillar_idx = pid
	state_timer = 0.0
	perch_attack_idx = 0
	hazard_cd = 1.4  # Quick first perched signature attack!
	_play_dragon_anim("Pillar_Idle", true, 1.0)
	var is_gold := phase >= 5
	if is_instance_valid(game.chengzhuang_world):
		game.chengzhuang_world.set_pillar_energized(pid, true, is_gold)
	if _is_pillar_crystal_alive(pid):
		var cpos := _pillar_crystal_pos(pid)
		perch_tether_fx = DragonVFX.build_tesla_arc(cpos, current_body_pos, is_gold, 0.16, rng)
		add_child(perch_tether_fx.root)
		hazard_alert_text = "💎 应龙栖于【%s】连接镇龙灵晶！射爆柱顶发光灵晶可直接击落硬直！" % _pillar_name(pid)
		hazard_alert_left = 3.8


func _begin_pillar_takeoff():
	boss_state = "taking_off"
	state_timer = 0.0
	_clear_perch_tether()
	var perch := _pillar_perch_pos(target_pillar_idx)
	if is_instance_valid(game.chengzhuang_world):
		game.chengzhuang_world.set_pillar_energized(target_pillar_idx, false)
	_play_dragon_anim("Pillar_TakeOff", false, 1.45, true)
	_play_3d_sfx("dragon_takeoff", perch, -2.0, 0.06)
	_spawn_pillar_dust_ring(perch, 6.2)
	hazard_alert_text = "🪽 沧澜应龙蹬柱展翼，重返九柱高空！"
	hazard_alert_left = 2.4


func _update_perch_tether(delta: float):
	if not _is_pillar_crystal_alive(target_pillar_idx):
		_clear_perch_tether()
		return
	if perch_tether_fx.is_empty() or not is_instance_valid(perch_tether_fx.get("mi")):
		return
	# Flicker crackling crystal-to-dragon energy tether every ~0.09s
	if int(boss_clock * 11.0) != int((boss_clock - delta) * 11.0):
		var cpos := _pillar_crystal_pos(target_pillar_idx)
		(perch_tether_fx.mi as MeshInstance3D).mesh = DragonVFX.build_lightning_bolt_mesh(cpos, current_body_pos, 0.16, 0.65, 1, rng)


func _is_pillar_crystal_alive(pid: int) -> bool:
	if pid < 0 or not is_instance_valid(game.chengzhuang_world):
		return false
	var arr: Array = game.chengzhuang_world.dragon_pillars
	if pid >= arr.size():
		return false
	return bool(arr[pid].get("alive", false))


func _update_pearl_visual():
	if is_instance_valid(pearl_glow_mat) and is_instance_valid(pearl_glow_mesh):
		if stagger_left > 0.0:
			var pul := 1.25 + sin(boss_clock * 14.0) * 0.24
			pearl_glow_mesh.scale = Vector3.ONE * pul
			pearl_glow_mat.albedo_color = Color(1.0, 0.86, 0.28, 0.84)
			pearl_glow_mat.emission = Color("ffcf40")
			pearl_glow_mat.emission_energy_multiplier = 4.8
		else:
			pearl_glow_mesh.scale = Vector3.ONE * 0.86
			pearl_glow_mat.albedo_color = Color(0.20, 0.88, 0.96, 0.34)
			pearl_glow_mat.emission = Color("28e2ff")
			pearl_glow_mat.emission_energy_multiplier = 1.5


func _enforce_harbor_bounds():
	if not is_instance_valid(game.player):
		return
	var hc := ChengzhuangLayout.BOSS_ARENA_CENTER
	var ppos: Vector3 = game.player.position
	var delta_xz := Vector2(ppos.x - hc.x, ppos.z - hc.z)
	var dist := delta_xz.length()
	var max_r := ChengzhuangLayout.CLOUD_ARENA_RADIUS + 0.2
	if dist > max_r:
		var clamped := delta_xz.normalized() * (ChengzhuangLayout.CLOUD_ARENA_RADIUS - 0.1)
		game.player.position.x = hc.x + clamped.x
		game.player.position.z = hc.z + clamped.y
		game.player.position.y = ChengzhuangLayout.height(game.player.position.x, game.player.position.z)
		if boundary_warn_cd <= 0.0:
			boundary_warn_cd = 2.6
			game._notice("⚡ 沧澜九柱结界已封锁盘龙古渡！平息应龙方能解开水幕结界！", Color("66f2ff"))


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
	word_timer_left = maxf(6.0, base_time)

	for i in picks.size():
		var wdict: Dictionary = picks[i]
		var orb_root := Node3D.new()
		orb_root.name = "DragonWordOrb_%d" % i
		add_child(orb_root)

		var sphere := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.92
		sm.height = 1.84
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
		rm.inner_radius = 1.08
		rm.outer_radius = 1.22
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
		lbl.font_size = 96
		lbl.pixel_size = 0.0096
		lbl.modulate = Color("fffdf0")
		lbl.outline_size = 12
		lbl.outline_modulate = Color("061e26")
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.position = Vector3(0.0, 1.56, 0.0)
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
		csph.radius = 1.48
		cshp.shape = csph
		area.add_child(cshp)
		orb_root.add_child(area)

		word_orbs.append({
			"root": orb_root, "area": area, "ring": ring, "label": lbl, "mat": omat,
			"slot": i, "total": picks.size(), "idx": i,
		})

	_position_word_orbs(0.0)
	replay_prompt_audio()


func _position_word_orbs(delta: float):
	if not is_instance_valid(dragon_root):
		return
	var hc := ChengzhuangLayout.BOSS_ARENA_CENTER
	var orbit_center: Vector3
	var base_y: float
	var rad_base: float
	if boss_state == "perched" and target_pillar_idx >= 0:
		# Tight legible crown orbiting around the perched Dragon Pillar shaft!
		var pp := _pillar_perch_pos(target_pillar_idx)
		orbit_center = Vector3(pp.x, 0.0, pp.z)
		base_y = clampf(pp.y - 5.2, 5.2, 10.2)
		rad_base = 6.8
	else:
		# Track Dragon horizontally blended toward central Deep Pool so orbs ALWAYS remain crisply legible & shootable!
		var d_xz := Vector2(current_body_pos.x, current_body_pos.z)
		var h_xz := Vector2(hc.x, hc.z)
		var track_xz := h_xz.lerp(d_xz, 0.42)
		orbit_center = Vector3(track_xz.x, 0.0, track_xz.y)
		base_y = 5.4
		rad_base = 11.4

	var orbit_speed := (0.40 + float(phase - 1) * 0.10) * (1.60 if wrong_speedup_left > 0.0 else 1.0)
	var base_angle := boss_clock * orbit_speed
	for orb in word_orbs:
		if not is_instance_valid(orb.root):
			continue
		var slot: int = orb.slot
		var total: int = maxi(1, int(orb.total))
		var ang := base_angle + (float(slot) / float(total)) * TAU
		var rad := rad_base + sin(boss_clock * 1.4 + float(slot)) * 0.85
		var wy := base_y + (float(slot % 3) * 2.35) + sin(boss_clock * 1.8 + float(slot) * 1.3) * 0.45
		(orb.root as Node3D).position = Vector3(orbit_center.x + cos(ang) * rad, wy, orbit_center.z + sin(ang) * rad)
		if is_instance_valid(orb.ring):
			(orb.ring as Node3D).rotation.y += delta * 2.2


func _update_word_orbs(delta: float):
	_position_word_orbs(delta)
	word_timer_left -= delta
	if word_timer_left <= 0.0:
		wrong_speedup_left = 4.0
		orb_streak = 0
		_spawn_sky_lightning_at(game.player.position, true)
		_damage_player(18 if game.rules.is_extreme() else 14, "⚡ 龙环神字倒计时耗尽！九天霹雳惩戒降临！")
		_spawn_word_orb_round()


func _start_shelter_event(pure_audio: bool):
	for orb in word_orbs:
		if is_instance_valid(orb.root):
			orb.root.queue_free()
	word_orbs.clear()

	shelter_active = true
	shelter_pure_audio = pure_audio
	shelter_flash_left = 0.0
	shelter_timer_max = 10.2 if game.rules.is_extreme() else 11.5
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
	game.play_sfx("thunder_strike", -3)
	game.play_sfx("tidal_wave", -4)
	# Dramatic visual sky-lightning bolts striking all 3 unsafe pavilions!
	for idx in ChengzhuangLayout.BOSS_SAFE_PILLARS.size():
		if idx != shelter_correct_idx:
			_spawn_sky_lightning_at(ChengzhuangLayout.BOSS_SAFE_PILLARS[idx], true)

	if dist <= 4.5:
		game.rules.answered += 1
		game.rules.correct += 1
		game.rules.score += 120
		game.play_sfx("hit_correct", -6)
		game._notice("★ 成功躲入「%s」镇水龙灯亭！天劫反噬应龙，龙珠暴露可猛攻！" % en, Color("66f5c8"))
		_enter_stagger_window()
	else:
		game.rules.answered += 1
		_damage_player(32 if game.rules.is_extreme() else 24, "⚡ 未进入正确灯亭「%s」！遭遇沧澜天雷重创！" % en)
		_enter_aerial_patrol()
		_spawn_word_orb_round()

	shelter_flash_left = 1.6


func _enter_stagger_window(from_crystal: bool = false):
	for orb in word_orbs:
		if is_instance_valid(orb.root):
			orb.root.queue_free()
	word_orbs.clear()
	_clear_active_hazards()
	_clear_perch_tether()
	if target_pillar_idx >= 0 and is_instance_valid(game.chengzhuang_world):
		game.chengzhuang_world.set_pillar_energized(target_pillar_idx, false)
	boss_state = "staggered"
	stagger_left = 5.0
	stagger_shots_left = 5
	orbs_broken_since_stagger = 0
	_play_dragon_anim("Stagger_Hurt", false, 0.85, true)
	game.play_sfx("boss_phase", -4)
	if from_crystal:
		game._notice("💎 镇龙灵晶轰碎！应龙受创坠入中空，龙珠暴露（限 5 发暴击重创）！", Color("ffd85a"))
	else:
		game._notice("★ 三连破字！沧澜龙珠暴露（限 5 发暴击重创）——立刻瞄准胸口发光龙珠开火！", Color("ffd85a"))


func try_shoot_target(camera: Camera3D) -> bool:
	if not raid_active or cine_active or not is_instance_valid(camera):
		return false
	var from := camera.global_position
	var to := from + (-camera.global_transform.basis.z) * 185.0
	var q := PhysicsRayQueryParameters3D.create(from, to, HIT_LAYER)
	q.collide_with_areas = true
	q.collide_with_bodies = false
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return false
	var area := hit.get("collider") as Area3D
	if area == null:
		return false
	return hit_bullet_area(area, hit.get("position", area.global_position))


func hit_bullet_area(area: Area3D, hit_pos: Vector3 = Vector3.ZERO) -> bool:
	if not raid_active or cine_active or not is_instance_valid(area):
		return false
	var tkind := str(area.get_meta("dragon_target", ""))
	if tkind == "orb":
		var oidx := int(area.get_meta("orb_index", -1))
		_handle_orb_hit(oidx)
		return true
	elif tkind == "pillar_crystal":
		var pid := int(area.get_meta("pillar_idx", -1))
		_handle_pillar_crystal_hit(pid)
		return true
	elif tkind == "storm_orb":
		var suid := int(area.get_meta("storm_orb_uid", -1))
		_handle_storm_orb_shot(suid, hit_pos)
		return true
	elif tkind == "pearl":
		_handle_pearl_hit()
		return true
	elif tkind == "scales":
		_handle_scale_hit(hit_pos)
		return true
	return false


func _handle_pillar_crystal_hit(pid: int):
	if pid < 0 or pid >= pillar_crystal_areas.size() or not _is_pillar_crystal_alive(pid):
		return
	var cpos := _pillar_crystal_pos(pid)
	crystals_shattered += 1
	if is_instance_valid(game.chengzhuang_world):
		game.chengzhuang_world.set_pillar_crystal_alive(pid, false)
	var pa: Area3D = pillar_crystal_areas[pid]
	if is_instance_valid(pa):
		pa.collision_layer = 0
	_play_3d_sfx("pillar_crystal_shatter", cpos, -2.0, 0.06)
	_spawn_crystal_shatter_burst(cpos)
	game.show_hitmarker(true)
	game.rules.score += 75
	if is_instance_valid(game.player):
		game.player.add_screen_shake(0.28)
	var bonus_dmg := 260 if not game.rules.is_extreme() else 340
	var phased := _apply_dragon_damage(bonus_dmg)
	if not raid_active or cine_active or phased:
		return
	if boss_state in ["perched", "landing"] and target_pillar_idx == pid:
		_enter_stagger_window(true)
	else:
		game._notice("💎 击碎【%s】镇龙灵晶！重创应龙能量源（-%d HP · +75 分）！" % [_pillar_name(pid), bonus_dmg], Color("7cf8ff"))


func _handle_storm_orb_shot(uid: int, hit_pos: Vector3):
	for i in range(active_hazards.size() - 1, -1, -1):
		var hz: Dictionary = active_hazards[i]
		if str(hz.get("kind", "")) == "storm_orb" and int(hz.get("uid", -1)) == uid:
			var pos := (hz.node as Node3D).global_position if is_instance_valid(hz.node) else hit_pos
			if is_instance_valid(hz.node):
				hz.node.queue_free()
			active_hazards.remove_at(i)
			_spawn_crystal_shatter_burst(pos)
			_play_3d_sfx("pillar_crystal_shatter", pos, -6.0, 0.14)
			game.show_hitmarker(true)
			game.rules.score += 20
			game._notice("⚡ 半空击爆追踪风暴水雷球！(+20 分)", Color("7cf8e2"))
			return


func _handle_scale_hit(hit_pos: Vector3 = Vector3.ZERO):
	if stagger_left > 0.0:
		_handle_pearl_hit()
		return
	scale_deflect_count += 1
	_play_3d_sfx("warden_shield_deflect", hit_pos if hit_pos != Vector3.ZERO else current_body_pos, -7.0, 0.08)
	game._notice("🛡 应龙翠玉鳞甲护体（0 伤害）！请击碎英语神字或柱顶灵晶破防！", Color("96e6f5"))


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
		_enter_aerial_patrol()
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
		if phase == 5 and not phase5_shelter_done and hp <= int(max_hp * 0.12):
			phase5_shelter_done = true
			_start_shelter_event(true)
			return
		if orbs_broken_since_stagger >= 3:
			_enter_stagger_window(false)
		else:
			_spawn_word_orb_round()
	else:
		orb_streak = 0
		wrong_speedup_left = 4.0
		game.play_sfx("hit_wrong", -6)
		_spawn_sky_lightning_at(game.player.position, true)
		_damage_player(20 if game.rules.is_extreme() else 14, "✕ 击中错误神字！正确单词是「%s」——九天雷击反噬！" % en)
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
	# Spawn state-aware attacks (Aerial Kit vs Distinct Perched Pillar Kit!)
	if not shelter_active and stagger_left <= 0.0 and boss_state in ["aerial_patrol", "perched"]:
		hazard_cd -= delta
		if hazard_cd <= 0.0:
			if boss_state == "perched":
				hazard_cd = 4.8 if game.rules.is_extreme() else 5.6
				_spawn_perched_attack()
			else:
				var base_cd := 4.4 if not game.rules.is_confidential() else (3.3 if game.rules.is_extreme() else 3.8)
				hazard_cd = maxf(2.4, base_cd - float(phase - 1) * 0.22)
				_spawn_aerial_attack()

	var ppos: Vector3 = game.player.position
	var ground_y := ChengzhuangLayout.height(ppos.x, ppos.z)
	for i in range(active_hazards.size() - 1, -1, -1):
		var hz: Dictionary = active_hazards[i]
		hz.age = float(hz.age) + delta
		var ttl: float = float(hz.ttl)
		if hz.age >= ttl or not is_instance_valid(hz.node):
			if is_instance_valid(hz.node):
				hz.node.queue_free()
			var arcs_clean: Array = hz.get("arcs", [])
			for a in arcs_clean:
				if is_instance_valid(a.get("root")):
					(a.root as Node3D).queue_free()
			active_hazards.remove_at(i)
			continue

		var kind: String = hz.kind
		var node: Node3D = hz.node

		if kind == "tsunami_ring":
			# TRUE 3D Curling Breaking Tsunami Wall with CONSTANT 1.10m thickness & FAIR, RESPONSIVE jump-dodge!
			var r_now: float = 4.5 + float(hz.age) * float(hz.spd)
			var smat: ShaderMaterial = hz.smat
			var fade := clampf((ttl - float(hz.age)) / 0.55, 0.0, 1.0)
			if smat != null:
				smat.set_shader_parameter("u_radius", r_now)
				smat.set_shader_parameter("u_time", boss_clock)
				smat.set_shader_parameter("u_alpha", fade)
			var wash: MeshInstance3D = hz.wash
			if is_instance_valid(wash):
				wash.scale = Vector3(r_now + 0.55, 0.06, r_now + 0.55)
				var wmat: StandardMaterial3D = hz.wash_mat
				if wmat != null:
					wmat.albedo_color.a = 0.36 * fade
			if not bool(hz.hit_done) and not bool(hz.dodged):
				var dp := Vector2(ppos.x - node.position.x, ppos.z - node.position.z).length()
				# Honest ±0.58m damage core right on the visible curling crest lip (NOT 1.35m early/late!)
				if absf(dp - r_now) <= 0.58:
					# Instant liftoff protection: pressing [Space] right before wave reaches your boots cleanly vaults over!
					var airborne: bool = (ppos.y - ground_y) >= 0.16 or (not bool(game.player.is_on_floor()) and float(game.player.velocity.y) > -4.5)
					if airborne:
						hz.dodged = true
						perfect_wave_dodges += 1
						game.play_sfx("wave_dodge_whoosh", -6, 0.06)
						game._notice("★ 完美跃浪闪避！凌空跨过沧澜海啸浪墙！", Color("66f8d4"))
					else:
						hz.hit_done = true
						_damage_player(16 if game.rules.is_extreme() else 12, "🌊 被沧澜海啸浪墙拍中！看到白沫浪尖逼近时按 [Space] 跃起！")

		elif kind == "dive_tidal_wall":
			var dir_w: Vector3 = hz.dir
			node.position += dir_w * float(hz.spd) * delta
			var smat_d: ShaderMaterial = hz.smat
			if smat_d != null:
				smat_d.set_shader_parameter("u_time", boss_clock)
			if not bool(hz.hit_done) and not bool(hz.dodged):
				var rel := Vector2(ppos.x - node.position.x, ppos.z - node.position.z)
				var fwd2 := Vector2(dir_w.x, dir_w.z)
				var right2 := Vector2(-fwd2.y, fwd2.x)
				var along := rel.dot(fwd2)
				var side := absf(rel.dot(right2))
				if absf(along) <= 0.85 and side <= 6.2:
					var airborne_d: bool = (ppos.y - ground_y) >= 0.20 or (not bool(game.player.is_on_floor()) and float(game.player.velocity.y) > -4.2)
					if airborne_d:
						hz.dodged = true
						perfect_wave_dodges += 1
						game.play_sfx("wave_dodge_whoosh", -6, 0.06)
						game._notice("★ 凌空跃过应龙俯冲破浪水墙！", Color("66f8d4"))
					else:
						hz.hit_done = true
						_damage_player(18 if game.rules.is_extreme() else 13, "🌊 被应龙俯冲破浪水墙击中！")

		elif kind == "geyser":
			var tele: float = float(hz.tele)
			var omat_g: ShaderMaterial = hz.omat
			if omat_g != null:
				omat_g.set_shader_parameter("u_time", boss_clock)
			if not bool(hz.detonated):
				# Pulse telegraph warning ring faster as detonation nears!
				var prog := clampf(float(hz.age) / maxf(0.1, tele), 0.0, 1.0)
				var imat_t: StandardMaterial3D = hz.tele_imat
				if imat_t != null:
					imat_t.albedo_color.a = 0.16 + prog * 0.45
				if float(hz.age) >= tele:
					hz.detonated = true
					(hz.col_root as Node3D).visible = true
					_play_3d_sfx("water_eruption", node.position, -5.0, 0.09)
					var dg := Vector2(ppos.x - node.position.x, ppos.z - node.position.z).length()
					if dg <= 2.65:
						_damage_player(18 if game.rules.is_extreme() else 13, "🌊 被螺旋沧澜水柱掀飞！")
						if is_instance_valid(game.player):
							game.player.velocity.y = maxf(game.player.velocity.y, 4.8)
			else:
				var crown: Node3D = hz.crown
				if is_instance_valid(crown):
					crown.rotation.y += delta * 5.2

		elif kind == "sky_lightning":
			var tele_l: float = float(hz.tele)
			if not bool(hz.detonated):
				var prog_l := clampf(float(hz.age) / maxf(0.1, tele_l), 0.0, 1.0)
				var imat_l: StandardMaterial3D = hz.tele_imat
				if imat_l != null:
					imat_l.albedo_color.a = 0.15 + prog_l * 0.52
				if float(hz.age) >= tele_l:
					hz.detonated = true
					if is_instance_valid(hz.tele_root):
						(hz.tele_root as Node3D).visible = false
					var strike_pos: Vector3 = hz.target_pos
					var sky_top := strike_pos + Vector3(rng.randf_range(-4.0, 4.0), 38.0, rng.randf_range(-4.0, 4.0))
					var bolt := DragonVFX.build_lightning_strike_node(sky_top, strike_pos, phase >= 5, 4, rng)
					node.add_child(bolt.root)
					hz.bolt = bolt
					hz.flicker_cd = 0.06
					_play_3d_sfx("thunder_strike", strike_pos, -2.5, 0.08)
					if is_instance_valid(game.player):
						var dist_p := Vector2(ppos.x - strike_pos.x, ppos.z - strike_pos.z).length()
						if dist_p < 20.0:
							game.player.add_screen_shake(clampf(0.45 * (1.0 - dist_p / 22.0), 0.08, 0.45))
						if dist_p <= float(hz.radius):
							_damage_player(22 if game.rules.is_extreme() else 16, "⚡ 遭九天分叉霹雳雷击！")
			else:
				var post := float(hz.age) - tele_l
				var bolt_d: Dictionary = hz.get("bolt", {})
				if not bolt_d.is_empty():
					if post < 0.44:
						hz.flicker_cd = float(hz.flicker_cd) - delta
						if float(hz.flicker_cd) <= 0.0:
							hz.flicker_cd = 0.055
							DragonVFX.refresh_lightning_bolt(bolt_d, rng)
					else:
						if is_instance_valid(bolt_d.get("core")):
							(bolt_d.core as Node3D).visible = false
						if is_instance_valid(bolt_d.get("halo")):
							(bolt_d.halo as Node3D).visible = false
					if is_instance_valid(bolt_d.get("light")):
						(bolt_d.light as OmniLight3D).light_energy = maxf(0.0, 8.5 * (1.0 - post / 0.35))
					if is_instance_valid(bolt_d.get("scorch_mat")):
						var smat_s: StandardMaterial3D = bolt_d.scorch_mat
						smat_s.albedo_color.a = clampf(0.78 * (1.0 - post / 1.4), 0.0, 0.78)
						smat_s.emission_energy_multiplier = maxf(0.0, 1.6 * (1.0 - post / 0.7))

		elif kind == "pillar_chain":
			# Flicker pillar-to-pillar high-voltage Tesla arcs, then slam branching sky-to-ground bolts!
			var tele_c: float = float(hz.tele)
			var arcs: Array = hz.arcs
			hz.flicker_cd = float(hz.flicker_cd) - delta
			if float(hz.flicker_cd) <= 0.0:
				hz.flicker_cd = 0.065
				for arc in arcs:
					if is_instance_valid(arc.get("mi")):
						(arc.mi as MeshInstance3D).mesh = DragonVFX.build_lightning_bolt_mesh(arc.p_from, arc.p_to, float(arc.width), 1.15, 2, rng)
			if not bool(hz.detonated) and float(hz.age) >= tele_c:
				hz.detonated = true
				var strike_pts: Array = hz.strike_pts
				for sp in strike_pts:
					_spawn_sky_lightning_at(sp as Vector3, true)

		elif kind == "hydro_breath":
			# Volumetric Sweeping Dragon Breath from live mouth_upper bone — BLOCKABLE behind solid Dragon Pillars!
			var charge_t: float = float(hz.charge_t)
			var bfx: Dictionary = hz.bfx
			var sh_mat: ShaderMaterial = bfx.sheath_mat
			if sh_mat != null:
				sh_mat.set_shader_parameter("u_time", boss_clock)
			var origin := current_mouth_pos
			(bfx.root as Node3D).global_position = origin

			if float(hz.age) < charge_t:
				var cp := float(hz.age) / maxf(0.1, charge_t)
				(bfx.beam_pivot as Node3D).visible = false
				(bfx.charge_orb as Node3D).visible = true
				(bfx.charge_orb as Node3D).scale = Vector3.ONE * (0.35 + cp * 1.15)
				(bfx.impact as Node3D).visible = false
			else:
				if not bool(hz.sfx_started):
					hz.sfx_started = true
					_play_3d_sfx("dragon_breath_roar", origin, -2.0, 0.04)
				var sweep_u := clampf((float(hz.age) - charge_t) / maxf(0.1, ttl - charge_t), 0.0, 1.0)
				var yaw_now := lerpf(float(hz.start_yaw), float(hz.end_yaw), sweep_u)
				if is_instance_valid(dragon_root) and boss_state == "perched":
					dragon_root.rotation.y = lerp_angle(dragon_root.rotation.y, yaw_now, clampf(delta * 8.0, 0.0, 1.0))
				var ground_target := Vector3(
					origin.x + sin(yaw_now) * float(hz.reach),
					ChengzhuangLayout.LAND_Y + 0.85,
					origin.z + cos(yaw_now) * float(hz.reach)
				)
				var beam_dir := (ground_target - origin).normalized()
				var max_len := origin.distance_to(ground_target)

				# REAL PHYSICS RAYCAST OCCLUSION against Layer 1 (9 Dragon Pillars + Lantern Pavilions + terrain)!
				var hit_pt := ground_target
				var hit_len := max_len
				if get_world_3d() != null:
					var rq := PhysicsRayQueryParameters3D.create(origin, ground_target, 1)
					var rh := get_world_3d().direct_space_state.intersect_ray(rq)
					if not rh.is_empty():
						hit_pt = rh.position
						hit_len = origin.distance_to(hit_pt)

				var bp: Node3D = bfx.beam_pivot
				bp.visible = true
				(bfx.charge_orb as Node3D).visible = true
				(bfx.charge_orb as Node3D).scale = Vector3.ONE * (0.85 + sin(boss_clock * 22.0) * 0.14)
				bp.look_at(origin - beam_dir * 4.0, Vector3.UP)  # Cylinder built along +Z -> look_at opposite aligns +Z to beam_dir!
				bp.scale = Vector3(1.0, 1.0, maxf(1.0, hit_len))
				var imp: Node3D = bfx.impact
				imp.visible = true
				imp.global_position = hit_pt
				imp.scale = Vector3.ONE * (0.90 + sin(boss_clock * 26.0) * 0.22)

				# Check player hit ONLY if player is inside the un-occluded beam segment AND line-of-sight is NOT blocked by a Dragon Pillar!
				hz.tick_cd = float(hz.tick_cd) - delta
				if float(hz.tick_cd) <= 0.0:
					var p_chest := ppos + Vector3(0.0, 1.05, 0.0)
					var to_p := p_chest - origin
					var proj_d := to_p.dot(beam_dir)
					if proj_d > 2.0 and proj_d < hit_len + 1.4:
						var perp_d := (p_chest - (origin + beam_dir * proj_d)).length()
						if perp_d <= 1.95:
							if _is_point_shielded_by_pillar(origin, p_chest):
								breath_pillar_blocks += 1
								hz.tick_cd = 0.65
								game._notice("🛡 盘龙神柱为你完美挡下了沧澜雷水龙息！", Color("7cf8d6"))
							else:
								hz.tick_cd = 0.55
								_damage_player(15 if game.rules.is_extreme() else 11, "🔥 遭到沧澜雷水龙息冲刷！快躲到盘龙神柱后方格挡！")

		elif kind == "storm_orb":
			var to_p_s: Vector3 = (ppos + Vector3(0.0, 1.1, 0.0) - node.position)
			if to_p_s.length() > 0.1:
				var cur_v: Vector3 = hz.vel
				var des_v := to_p_s.normalized() * float(hz.spd)
				hz.vel = cur_v.lerp(des_v, clampf(delta * 1.4, 0.0, 1.0))
			node.position += (hz.vel as Vector3) * delta
			var r_orb: Node3D = hz.ring
			if is_instance_valid(r_orb):
				r_orb.rotation.y += delta * 5.2
				r_orb.rotation.x += delta * 3.6
			if node.position.distance_to(ppos + Vector3(0.0, 1.0, 0.0)) <= 1.55:
				_damage_player(16 if game.rules.is_extreme() else 12, "⚡ 命中追踪风暴水雷球！也可直接开枪在半空将其击爆！")
				node.queue_free()
				active_hazards.remove_at(i)


func _is_point_shielded_by_pillar(origin: Vector3, target_pt: Vector3) -> bool:
	if get_world_3d() == null:
		return false
	var rq := PhysicsRayQueryParameters3D.create(origin, target_pt, 1)
	var rh := get_world_3d().direct_space_state.intersect_ray(rq)
	if rh.is_empty():
		return false
	var dist_hit := origin.distance_to(rh.position)
	var dist_target := origin.distance_to(target_pt)
	return dist_hit < dist_target - 0.55


func _spawn_aerial_attack():
	attack_cycle += 1
	var max_kind := 3 if phase == 1 else 4
	var pick := (attack_cycle % max_kind) + 1
	var ppos: Vector3 = game.player.position

	match pick:
		1:  # True 3D Curling Breaking Tsunami Crest Wall ([Space] to jump!)
			_spawn_tsunami_wave()
		2:  # True Multi-Branch Sky-to-Ground Lightning Strikes!
			hazard_alert_text = "⚡ 九天分叉落雷锁定！迅速移出地面雷纹圈！"
			hazard_alert_left = 2.6
			var l_cnt := 2 if phase <= 2 else (4 if phase >= 5 else 3)
			for li in l_cnt:
				var off := Vector3.ZERO if li == 0 else Vector3(rng.randf_range(-8.5, 8.5), 0.0, rng.randf_range(-8.5, 8.5))
				var lp := ChengzhuangLayout.clamp_walkable(ppos + off)
				_spawn_sky_lightning_at(lp, false)
		3:  # Multi-Layer Spiraling Waterspout Geysers!
			hazard_alert_text = "🌊 脚下沧澜螺旋水柱预警！立刻移步闪避！"
			hazard_alert_left = 2.4
			var g_cnt := 2 if phase <= 2 else (4 if phase >= 5 else 3)
			for gi in g_cnt:
				var off_g := Vector3.ZERO if gi == 0 else Vector3(rng.randf_range(-6.5, 6.5), 0.0, rng.randf_range(-6.5, 6.5))
				var gp := ChengzhuangLayout.clamp_walkable(ppos + off_g)
				var gfx := DragonVFX.build_spiraling_geyser(gp, phase >= 5)
				add_child(gfx.root)
				active_hazards.append({
					"kind": "geyser", "node": gfx.root, "col_root": gfx.col_root,
					"omat": gfx.omat, "crown": gfx.crown, "tele_imat": gfx.tele.imat,
					"age": 0.0, "ttl": 2.45, "tele": 1.35, "detonated": false,
				})
		4:  # Shootable Homing Storm-Water Vortex Orbs!
			hazard_alert_text = "⚡ 追踪风暴水雷球来袭！侧移闪避或直接开枪击爆！"
			hazard_alert_left = 2.5
			var o_cnt := 3 if game.rules.is_extreme() else 2
			for oi in o_cnt:
				storm_orb_uid_seq += 1
				var ofx := DragonVFX.build_storm_vortex_orb(phase >= 5, HIT_LAYER, storm_orb_uid_seq)
				var start_p := current_mouth_pos + Vector3((float(oi) - 0.5) * 4.5, 0.5, 0.0)
				(ofx.root as Node3D).position = start_p
				add_child(ofx.root)
				var init_v: Vector3 = (ppos + Vector3(0.0, 1.0, 0.0) - start_p).normalized() * 11.5
				active_hazards.append({
					"kind": "storm_orb", "node": ofx.root, "ring": ofx.ring, "uid": storm_orb_uid_seq,
					"age": 0.0, "ttl": 4.8, "vel": init_v, "spd": 12.0 if game.rules.is_extreme() else 10.2,
				})


func _spawn_perched_attack():
	## Distinct Pillar-Perch Attack Kit (completely different from Aerial attacks!):
	## Alternates between Sweeping Hydro-Lightning Breath (pillar-blockable!) & 9-Pillar Chain Lightning!
	perch_attack_idx += 1
	if perch_attack_idx % 2 == 1:
		_spawn_hydro_breath_sweep()
	else:
		_spawn_pillar_chain_lightning()


func _spawn_tsunami_wave():
	var hc := ChengzhuangLayout.BOSS_SPAWN_POS
	_play_3d_sfx("tidal_wave", hc + Vector3(0.0, 2.0, 0.0), -2.5, 0.05)
	hazard_alert_text = "🌊 沧澜翻卷海啸浪墙扩散！看准白沫浪尖按 [Space] 凌空跃过！"
	hazard_alert_left = 2.8
	var wfx := DragonVFX.build_tsunami_wave_ring(phase >= 5)
	(wfx.root as Node3D).position = Vector3(hc.x, ChengzhuangLayout.LAND_Y + 0.05, hc.z)
	add_child(wfx.root)
	var spd := 11.2 if game.rules.is_extreme() else 9.8
	active_hazards.append({
		"kind": "tsunami_ring", "node": wfx.root, "smat": wfx.mat,
		"wash": wfx.wash, "wash_mat": wfx.wash_mat,
		"age": 0.0, "ttl": 4.2, "spd": spd, "hit_done": false, "dodged": false,
	})


func _spawn_dive_tidal_wall(origin_pos: Vector3, dir_xz: Vector3):
	_play_3d_sfx("tidal_wave", origin_pos, -3.0, 0.08)
	var dfx := DragonVFX.build_dive_tidal_wall(phase >= 5)
	var root: Node3D = dfx.root
	root.position = Vector3(origin_pos.x, ChengzhuangLayout.LAND_Y + 0.05, origin_pos.z)
	root.rotation.y = atan2(dir_xz.x, dir_xz.z)
	add_child(root)
	active_hazards.append({
		"kind": "dive_tidal_wall", "node": root, "smat": dfx.mat,
		"dir": dir_xz, "spd": 13.5 if game.rules.is_extreme() else 11.5,
		"age": 0.0, "ttl": 3.0, "hit_done": false, "dodged": false,
	})


func _spawn_sky_lightning_at(target_pos: Vector3, instant: bool = false):
	var root := Node3D.new()
	add_child(root)
	var tele_d := DragonVFX.build_lightning_telegraph_ring(target_pos, 2.8, phase >= 5)
	root.add_child(tele_d.root)
	var tele_dur := 0.02 if instant else (1.15 if game.rules.is_extreme() else 1.35)
	if instant:
		(tele_d.root as Node3D).visible = false
	active_hazards.append({
		"kind": "sky_lightning", "node": root, "target_pos": target_pos, "radius": 2.85,
		"tele_root": tele_d.root, "tele_imat": tele_d.imat,
		"age": 0.0, "ttl": tele_dur + 1.45, "tele": tele_dur, "detonated": false, "flicker_cd": 0.0,
	})


func _spawn_hydro_breath_sweep():
	if target_pillar_idx < 0:
		return
	var ppos: Vector3 = game.player.position
	var origin := current_mouth_pos
	var base_yaw := atan2(ppos.x - origin.x, ppos.z - origin.z)
	var sweep_half := deg_to_rad(32.0)
	var sgn := 1.0 if (perch_attack_idx % 4 == 1) else -1.0
	_play_dragon_anim("Hydro_Breath", true, 1.0, true)
	hazard_alert_text = "🔥 应龙柱顶蓄力喷吐沧澜雷息！快躲到盘龙神柱后方格挡！"
	hazard_alert_left = 3.4
	var bfx := DragonVFX.build_hydro_breath_beam(phase >= 5)
	(bfx.root as Node3D).position = origin
	add_child(bfx.root)
	var reach := clampf(Vector2(ppos.x - origin.x, ppos.z - origin.z).length() + 14.0, 32.0, 74.0)
	active_hazards.append({
		"kind": "hydro_breath", "node": bfx.root, "bfx": bfx,
		"start_yaw": base_yaw - sweep_half * sgn, "end_yaw": base_yaw + sweep_half * sgn,
		"reach": reach, "charge_t": 1.10, "ttl": 3.75, "age": 0.0,
		"sfx_started": false, "tick_cd": 0.0,
	})


func _spawn_pillar_chain_lightning():
	var pid := target_pillar_idx if target_pillar_idx >= 0 else 0
	var n_pil := ChengzhuangLayout.DRAGON_PILLARS.size()
	var left_p := (pid - 1 + n_pil) % n_pil
	var right_p := (pid + 1) % n_pil
	var c_mid := _pillar_crystal_pos(pid)
	var c_left := _pillar_crystal_pos(left_p)
	var c_right := _pillar_crystal_pos(right_p)

	_play_dragon_anim("Dragon_Roar", false, 1.0, true)
	_play_3d_sfx("lightning_chain_arc", c_mid, -2.0, 0.05)
	hazard_alert_text = "⚡ 九柱链式引雷阵启动！电弧柱间即将劈落多道天雷！"
	hazard_alert_left = 3.0

	var root := Node3D.new()
	add_child(root)
	var arc1 := DragonVFX.build_tesla_arc(c_mid, c_left, phase >= 5, 0.24, rng)
	var arc2 := DragonVFX.build_tesla_arc(c_mid, c_right, phase >= 5, 0.24, rng)
	add_child(arc1.root)
	add_child(arc2.root)

	# Telegraph 3-4 ground strike spots along the energized corridor & player's immediate area!
	var ppos: Vector3 = game.player.position
	var strike_pts: Array = [ChengzhuangLayout.clamp_walkable(ppos)]
	var p_left_g := (ChengzhuangLayout.DRAGON_PILLARS[left_p].pos as Vector3).lerp(ChengzhuangLayout.BOSS_ARENA_CENTER, 0.35)
	var p_right_g := (ChengzhuangLayout.DRAGON_PILLARS[right_p].pos as Vector3).lerp(ChengzhuangLayout.BOSS_ARENA_CENTER, 0.35)
	strike_pts.append(ChengzhuangLayout.clamp_walkable(p_left_g))
	strike_pts.append(ChengzhuangLayout.clamp_walkable(p_right_g))
	if phase >= 4:
		strike_pts.append(ChengzhuangLayout.clamp_walkable(ppos + Vector3(rng.randf_range(-5.5, 5.5), 0.0, rng.randf_range(-5.5, 5.5))))
	for sp in strike_pts:
		var td := DragonVFX.build_lightning_telegraph_ring(sp as Vector3, 2.75, phase >= 5)
		root.add_child(td.root)

	active_hazards.append({
		"kind": "pillar_chain", "node": root, "arcs": [arc1, arc2], "strike_pts": strike_pts,
		"age": 0.0, "ttl": 1.65, "tele": 1.35, "detonated": false, "flicker_cd": 0.06,
	})


func _spawn_crystal_shatter_burst(pos: Vector3):
	for i in 16:
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.32, 0.52, 0.28)
		m.mesh = bm
		m.position = pos
		var mat := StandardMaterial3D.new()
		var col := Color("5ef8ff") if i % 2 == 0 else Color("ffd85a")
		mat.albedo_color = col
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = 3.2
		m.material_override = mat
		add_child(m)
		var ang := (float(i) / 16.0) * TAU
		transient_fx.append({
			"node": m, "vel": Vector3(cos(ang) * rng.randf_range(4.5, 9.5), rng.randf_range(3.5, 9.0), sin(ang) * rng.randf_range(4.5, 9.5)),
			"ttl": 1.35, "gravity": 12.5, "spin": true,
		})


func _spawn_pillar_dust_ring(pos: Vector3, max_rad: float):
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.72
	tm.outer_radius = 1.0
	ring.mesh = tm
	ring.position = pos + Vector3(0.0, 0.25, 0.0)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.68, 0.94, 1.0, 0.72)
	ring.material_override = mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	transient_fx.append({
		"node": ring, "mat": mat, "kind": "ring", "max_rad": max_rad, "ttl": 0.65, "life": 0.65,
	})


func _damage_player(amt: int, msg: String):
	if is_instance_valid(game.combat):
		game.combat.apply_player_damage(amt)
	game._notice(msg, Color("ff8066"))


func _trigger_dragon_victory():
	raid_active = false
	boss_defeated = true
	boss_state = "defeated"
	cine_active = false
	shelter_active = false
	stagger_left = 0.0
	for orb in word_orbs:
		if is_instance_valid(orb.root):
			orb.root.queue_free()
	word_orbs.clear()
	_clear_active_hazards()
	_clear_perch_tether()
	if is_instance_valid(scale_body_area):
		scale_body_area.collision_layer = 0
	if is_instance_valid(pearl_area):
		pearl_area.collision_layer = 0
	for pa in pillar_crystal_areas:
		if is_instance_valid(pa):
			(pa as Area3D).collision_layer = 0
	if is_instance_valid(boss_hud):
		boss_hud.visible = false
	if is_instance_valid(cine_overlay):
		cine_overlay.visible = false
	if is_instance_valid(game.player) and is_instance_valid(game.player.camera):
		game.player.camera.current = true

	if is_instance_valid(game.combat) and game.combat.has_method("set_event_isolation"):
		game.combat.set_event_isolation(false)
	if is_instance_valid(game.chengzhuang_world):
		game.chengzhuang_world.set_dragon_storm_active(false, false)
		game.chengzhuang_world.set_safe_pillars([], false)
		for pid in ChengzhuangLayout.DRAGON_PILLARS.size():
			game.chengzhuang_world.set_pillar_energized(pid, false)
	if is_instance_valid(game.chengzhuang_events):
		game.chengzhuang_events.set_hud_visible(true)
		game.chengzhuang_events._refresh_quest_hud()
	if game.has_method("set_top_prompt_hidden"):
		game.set_top_prompt_hidden(false)

	_play_dragon_anim("Fly_Flap", true, 0.9, true)
	game.play_sfx("loot_mythic_red", -3)
	game.play_sfx("dragon_roar", -6)
	_spawn_victory_fireworks()

	game.rules.boss_defeated = true
	shelter_flash_left = 0.0
	if is_instance_valid(game.combat) and game.combat.has_method("show_question"):
		game.combat.show_question()
	var bonus_score := 1500 if game.rules.is_extreme() else (1100 if game.rules.is_confidential() else 800)
	game.rules.score += bonus_score
	if game.rules.can_loot():
		if game.rules.is_extreme():
			game.rules.add_loot("沧澜龙珠·镇水御印", 2280, 7)
			game._notice("★ 极限凯旋！平息九柱最强首领「沧澜镇水应龙」(+%d 分) · 必得旷世大红【沧澜龙珠·镇水御印】！" % bonus_score, Color("ff5c77"))
		elif game.rules.is_confidential():
			game.rules.add_loot("乌篷雕花船模", 920, 6)
			if rng.randf() < 0.45:
				game.rules.add_loot("沧澜龙珠·镇水御印", 2280, 7)
				game._notice("★ 机密凯旋！平息「沧澜镇水应龙」(+%d 分) · 暴出旷世大红【沧澜龙珠·镇水御印】！" % bonus_score, Color("ff5c77"))
			else:
				game._notice("★ 机密凯旋！平息「沧澜镇水应龙」(+%d 分) · 获得传说大金【乌篷雕花船模】！" % bonus_score, Color("ffd85a"))
		else:
			game.rules.add_loot("江南青花酒坛", 360, 5)
			game._notice("★ 凯旋平息「沧澜镇水应龙」(+%d 分) · 获得珍品【江南青花酒坛】！可前往撤离点凯旋！" % bonus_score, Color("7cf8d6"))


func _spawn_victory_fireworks():
	var hc := ChengzhuangLayout.BOSS_SPAWN_POS + Vector3(0.0, 10.0, 0.0)
	for i in 24:
		var m := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.30
		sm.height = 0.60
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
		var ang := (float(i) / 24.0) * TAU
		transient_fx.append({
			"node": m, "vel": Vector3(cos(ang) * 9.5, rng.randf_range(5.5, 12.5), sin(ang) * 9.5),
			"ttl": 2.4, "gravity": 4.5, "spin": false,
		})


func _update_transient_fx(delta: float):
	for i in range(transient_fx.size() - 1, -1, -1):
		var fx: Dictionary = transient_fx[i]
		fx.ttl = float(fx.ttl) - delta
		var n: Node3D = fx.get("node")
		if float(fx.ttl) <= 0.0 or not is_instance_valid(n):
			if is_instance_valid(n):
				n.queue_free()
			transient_fx.remove_at(i)
			continue
		if str(fx.get("kind", "")) == "ring":
			var u := 1.0 - float(fx.ttl) / maxf(0.05, float(fx.life))
			var sc := 1.0 + u * float(fx.max_rad)
			n.scale = Vector3(sc, 0.25, sc)
			var mat: StandardMaterial3D = fx.get("mat")
			if mat != null:
				mat.albedo_color.a = (1.0 - u) * 0.72
		else:
			var v: Vector3 = fx.vel
			n.position += v * delta
			v.y -= float(fx.get("gravity", 6.0)) * delta
			fx.vel = v
			if bool(fx.get("spin", false)):
				n.rotation += Vector3(4.5, 6.2, 3.8) * delta
	if boss_defeated and is_instance_valid(dragon_root):
		dragon_root.position.y += delta * 5.2
		dragon_root.rotation.y += delta * 0.45
		if dragon_root.position.y > 58.0:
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
	var state_tag := "栖柱【%s】" % _pillar_name(target_pillar_idx) if (boss_state == "perched" and target_pillar_idx >= 0) else ("俯冲破浪" if boss_state == "swoop_attack" else ("降落神柱" if boss_state in ["approaching_pillar", "landing"] else "九柱巡空"))
	boss_phase_lbl.text = "%s · %s (%d/%d)" % [str(PHASE_NAMES.get(phase, "")), state_tag, hp, max_hp]
	if shelter_active:
		boss_timer_bar.value = clampf((shelter_timer / maxf(1.0, shelter_timer_max)) * 100.0, 0.0, 100.0)
		if shelter_pure_audio:
			boss_prompt_lbl.text = "🎧 【纯听音避劫】快跑进美音对应的龙灯亭！(剩余 %.1fs · [X]重听)" % maxf(0.0, shelter_timer)
		else:
			boss_prompt_lbl.text = "🏃 【龙灯避劫】「%s」——快跑进对应英语灯亭！(%.1fs)" % [str(shelter_target_word.get("chinese", "")), maxf(0.0, shelter_timer)]
	elif stagger_left > 0.0:
		boss_timer_bar.value = clampf((stagger_left / 5.0) * 100.0, 0.0, 100.0)
		boss_prompt_lbl.text = "💥 龙珠破防暴露！瞄准应龙胸口发光龙珠暴击（余 %d 发 · %.1fs）！" % [stagger_shots_left, stagger_left]
	else:
		boss_timer_bar.value = clampf((word_timer_left / maxf(1.0, word_timer_max)) * 100.0, 0.0, 100.0)
		boss_prompt_lbl.text = "🎯 击碎神字：「%s」  （破字 %d/3 暴露龙珠 · %.1fs）" % [
			str(current_question.get("chinese", "")), orbs_broken_since_stagger, maxf(0.0, word_timer_left)
		]
	boss_alert_lbl.text = hazard_alert_text


# Deterministic QA Test Helpers (100% Boss + 9-Pillar + Fair Wave Dodge + Breath Cover coverage!)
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

func hit_pillar_crystal_for_test(pid: int):
	if raid_active and not cine_active:
		_handle_pillar_crystal_hit(pid)

func force_perch_on_pillar_for_test(pid: int = 0):
	if raid_active and not cine_active:
		target_pillar_idx = clampi(pid, 0, ChengzhuangLayout.DRAGON_PILLARS.size() - 1)
		last_pillar_idx = target_pillar_idx
		if is_instance_valid(dragon_root):
			dragon_root.position = _pillar_perch_pos(target_pillar_idx)
		_sync_dragon_bone_anchors()
		_enter_perched_state(target_pillar_idx)

func spawn_tsunami_wave_for_test():
	if raid_active and not cine_active:
		_spawn_tsunami_wave()

func spawn_hydro_breath_for_test():
	if raid_active and not cine_active:
		if boss_state != "perched":
			force_perch_on_pillar_for_test(0)
		_spawn_hydro_breath_sweep()

func spawn_pillar_chain_for_test():
	if raid_active and not cine_active:
		if boss_state != "perched":
			force_perch_on_pillar_for_test(0)
		_spawn_pillar_chain_lightning()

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
