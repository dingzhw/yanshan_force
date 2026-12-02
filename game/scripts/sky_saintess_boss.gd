extends Node3D
## Yanshan Force v0.10.0_dev2 — Giant Female Mecha Boss '天空圣斗士 · Sky Saintess' (Challenging 4-Phase Overhaul!)
## Hosted by Homeroom English Teacher Miss Han inside Jingtang Primary School's sealed West Playground ('天穹圣殿'):
##   - 100% Isolated Raid Arena: Suspends & hides all outdoor Mistbound squads/hazards while active!
##   - Invincible Aegis Rule: Direct rifle shots on body DEFLECT (0 dmg) while Word-Shields are up; break shields or
##     counter Safe-Dome Judgments to stagger her Star-Core open for critical rifle burst DPS!
##   - 4 Escalating Locked-HP Phases (4,800 HP: 4800 -> 3600 -> 2400 -> 1200 -> 0):
##       Phase 1 (100->75%): '圣翼律动' — 3 Orbiting Shields (9.5s clock) + Twin Lance Sweep + Expanding Jump Shockwave Ring!
##       Phase 2 ( 75->50%): '天穹圣羽裁决' — Cinematic Ult #1 + TWO Audio Safe-Dome Feather-Rain Waves (Wave 2 Pure Audio!)
##                           + 4 Orbiting Shields (8.5s clock) + Targeted Feather Meteor Salvo!
##       Phase 3 ( 50->25%): '星环圣光矩阵' — Cinematic Ult #2 + 4 Floating Grade-5 Cloze Grammar Drones (9.2s clock)
##                           + Real Crisscrossing Astral Laser Grid + Jump Shockwaves + Meteor Salvo!
##       Phase 4 ( 25-> 0%): '天穹破晓·单词星河降临' — Cinematic Ult #3 + Golden Starry Overdrive + 6 Rapid Starfall Shields
##                           (4 choices, 7.8s clock) + Mid-Phase Pure-Audio Safe-Dome + Relentless Combo Attacks!
##   - Consistent Controls: [X] replays English audio, [R] reloads rifle normally, [Space] jumps over shockwave rings!

const JingtangLayout = preload("res://scripts/jingtang_layout.gd")

const HIT_LAYER := 256  # Dedicated bit 8 for Giant Mecha Boss & Word-Shield / Drone targets!
const BOSS_GLB := "res://assets/slice/v010_boss_sky_saintess.glb"
const PORTRAIT_TEX := "res://assets/portraits/sky_saintess.png"

const MAX_HP := 4800
const PHASE_FLOORS := {1: 3600, 2: 2400, 3: 1200, 4: 0}
const PHASE_NAMES := {
	1: "一阶段 · 圣翼律动",
	2: "二阶段 · 天穹圣羽裁决",
	3: "三阶段 · 星环圣光矩阵",
	4: "终阶段 · 天穹破晓·单词星河降临",
}

var game
var rng := RandomNumberGenerator.new()

# Raid State
var raid_active: bool = false
var raid_victory: bool = false
var phase: int = 1
var hp: int = MAX_HP
var boss_clock: float = 0.0
var stagger_left: float = 0.0
var stagger_shots_left: int = 0
var shield_streak: int = 0
var shields_broken_since_stagger: int = 0
var wrong_speedup_left: float = 0.0
var boss_dash_cd: float = 7.0
var boss_target_anchor: Vector3 = JingtangLayout.BOSS_SPAWN_POS
var boundary_warn_cd: float = 0.0

# Boss 3D Rig
var boss_root: Node3D = null
var boss_anim: AnimationPlayer = null
var boss_core_area: Area3D = null
var boss_aura_ring: MeshInstance3D = null
var boss_core_glow: MeshInstance3D = null
var boss_core_mat: StandardMaterial3D = null

# Full-Screen Cinematic Ultimate Demonstration Camera & State
var cine_cam: Camera3D = null
var cine_active: bool = false
var cine_ult_idx: int = 0          # 1, 2, 3
var cine_elapsed: float = 0.0
var cine_duration: float = 2.6
var cine_seen_count: int = 0

# Phase 1 / 2 / 3 / 4 Interactive Word Targets (Orbiting Shields / Grammar Drones / Starfall Crystals)
var word_orbs: Array = []          # [{root, area, label, mat, angle, radius, y, idx}]
var current_question: Dictionary = {}
var current_choices: Array = []    # Array of word Dictionaries or strings
var current_correct_idx: int = 0
var word_timer_left: float = 9.5
var word_timer_max: float = 9.5
var phase4_shields_left: int = 6
var phase4_mid_feather_done: bool = false

# Phase 2 & 4 Safe-Pillar Audio Feather-Rain State
var feather_event_active: bool = false
var feather_pure_audio: bool = false   # Wave 2 in Phase 2 & Mid-Phase 4: PURE ENGLISH LISTENING (NO Chinese cue!)
var phase2_second_feather_done: bool = false
var feather_timer: float = 0.0
var feather_correct_pillar: int = 0
var feather_target_word: Dictionary = {}
var feather_meshes: Array = []

# Escalating Multi-Pattern Arena Hazards
var hazard_cd: float = 2.8
var attack_cycle: int = 0
var active_hazards: Array = []     # lance_beam / jump_ring / meteor_strike / astral_laser / ring_fx
var hazard_alert_text: String = ""
var hazard_alert_left: float = 0.0
var celebration_fx: Array = []     # [{node, vel, ttl}]

# Raid Boss HUD & Full-Screen Cinematic Overlay (on game.hud / game.ui)
var boss_hud: PanelContainer = null
var boss_name_lbl: Label = null
var boss_phase_lbl: Label = null
var boss_hp_bar: ProgressBar = null
var boss_timer_bar: ProgressBar = null
var boss_prompt_lbl: Label = null
var boss_sub_lbl: Label = null
var boss_alert_lbl: Label = null

var cine_overlay: Control = null
var cine_bar_top: ColorRect = null
var cine_bar_bot: ColorRect = null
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
	reset_for_run()

func reset_for_run():
	var was_active := raid_active
	raid_active = false
	raid_victory = false
	phase = 1
	hp = MAX_HP
	boss_clock = 0.0
	stagger_left = 0.0
	stagger_shots_left = 0
	shield_streak = 0
	shields_broken_since_stagger = 0
	wrong_speedup_left = 0.0
	boss_dash_cd = 7.0
	boss_target_anchor = JingtangLayout.BOSS_SPAWN_POS
	boundary_warn_cd = 0.0
	cine_active = false
	cine_ult_idx = 0
	cine_seen_count = 0
	feather_event_active = false
	feather_pure_audio = false
	phase2_second_feather_done = false
	phase4_shields_left = 6
	phase4_mid_feather_done = false
	attack_cycle = 0
	hazard_alert_text = ""
	hazard_alert_left = 0.0
	_clear_3d_boss_and_fx()
	if is_instance_valid(boss_hud):
		boss_hud.visible = false
	if is_instance_valid(cine_overlay):
		cine_overlay.visible = false
	if is_instance_valid(game):
		if was_active and is_instance_valid(game.combat) and game.combat.has_method("set_event_isolation"):
			game.combat.set_event_isolation(false)
		if is_instance_valid(game.jingtang_events) and game.jingtang_events.has_method("set_race_targets_visible"):
			game.jingtang_events.set_race_targets_visible(true)
		if game.has_method("set_top_prompt_hidden"):
			game.set_top_prompt_hidden(false)
		if is_instance_valid(game.hud) and is_instance_valid(game.menu) and not game.menu.visible:
			game.hud.visible = true
		if is_instance_valid(game.player) and is_instance_valid(game.player.camera):
			game.player.camera.current = true
		if is_instance_valid(game.landscape) and game.landscape.has_method("set_sky_sanctuary_active"):
			game.landscape.set_sky_sanctuary_active(false)

func _clear_3d_boss_and_fx():
	for ch in get_children():
		ch.queue_free()
	boss_root = null
	boss_anim = null
	boss_core_area = null
	boss_aura_ring = null
	boss_core_glow = null
	boss_core_mat = null
	cine_cam = null
	word_orbs.clear()
	feather_meshes.clear()
	active_hazards.clear()
	celebration_fx.clear()

func _style_box(bg: Color, border: Color, bw: int = 2, r: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(r)
	return sb

func _build_hud_and_cinematic_ui():
	# 1) Top-Center 4-Phase Giant Boss HP, Word Clock & Mechanic Warning HUD
	boss_hud = PanelContainer.new()
	boss_hud.anchor_left = 0.255
	boss_hud.anchor_right = 0.785
	boss_hud.anchor_top = 0.012
	boss_hud.anchor_bottom = 0.012
	boss_hud.offset_top = 6
	boss_hud.offset_bottom = 178
	var bsb := _style_box(Color(0.04, 0.09, 0.17, 0.96), Color("48d4ff"), 3, 12)
	bsb.content_margin_left = 18
	bsb.content_margin_right = 18
	bsb.content_margin_top = 8
	bsb.content_margin_bottom = 8
	boss_hud.add_theme_stylebox_override("panel", bsb)
	boss_hud.visible = false
	game.hud.add_child(boss_hud)

	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 4)
	boss_hud.add_child(bv)

	var top_r := HBoxContainer.new()
	bv.add_child(top_r)

	boss_name_lbl = Label.new()
	boss_name_lbl.text = "✦ 巨型女性机甲 · 天空圣斗士 SKY SAINTESS（韩老师）"
	boss_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boss_name_lbl.add_theme_font_override("font", game.font)
	boss_name_lbl.add_theme_font_size_override("font_size", 17)
	boss_name_lbl.add_theme_color_override("font_color", Color("ffd86b"))
	top_r.add_child(boss_name_lbl)

	boss_phase_lbl = Label.new()
	boss_phase_lbl.text = "一阶段 · 圣翼律动"
	boss_phase_lbl.add_theme_font_override("font", game.font)
	boss_phase_lbl.add_theme_font_size_override("font_size", 15)
	boss_phase_lbl.add_theme_color_override("font_color", Color("7ce8ff"))
	top_r.add_child(boss_phase_lbl)

	boss_hp_bar = ProgressBar.new()
	boss_hp_bar.min_value = 0
	boss_hp_bar.max_value = MAX_HP
	boss_hp_bar.value = MAX_HP
	boss_hp_bar.show_percentage = false
	boss_hp_bar.custom_minimum_size = Vector2(0, 15)
	var bg_s := StyleBoxFlat.new()
	bg_s.bg_color = Color(0.08, 0.12, 0.20, 0.95)
	bg_s.set_corner_radius_all(5)
	var fg_s := StyleBoxFlat.new()
	fg_s.bg_color = Color("36c8ff")
	fg_s.set_corner_radius_all(5)
	boss_hp_bar.add_theme_stylebox_override("background", bg_s)
	boss_hp_bar.add_theme_stylebox_override("fill", fg_s)
	bv.add_child(boss_hp_bar)

	# Slim amber/coral per-word countdown bar (forces brisk English recognition!)
	boss_timer_bar = ProgressBar.new()
	boss_timer_bar.min_value = 0.0
	boss_timer_bar.max_value = 100.0
	boss_timer_bar.value = 100.0
	boss_timer_bar.show_percentage = false
	boss_timer_bar.custom_minimum_size = Vector2(0, 6)
	var tbg := StyleBoxFlat.new()
	tbg.bg_color = Color(0.10, 0.14, 0.22, 0.90)
	tbg.set_corner_radius_all(3)
	var tfg := StyleBoxFlat.new()
	tfg.bg_color = Color("ffd25a")
	tfg.set_corner_radius_all(3)
	boss_timer_bar.add_theme_stylebox_override("background", tbg)
	boss_timer_bar.add_theme_stylebox_override("fill", tfg)
	bv.add_child(boss_timer_bar)

	boss_prompt_lbl = Label.new()
	boss_prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_prompt_lbl.add_theme_font_override("font", game.font)
	boss_prompt_lbl.add_theme_font_size_override("font_size", 21)
	boss_prompt_lbl.add_theme_color_override("font_color", Color("ffffff"))
	bv.add_child(boss_prompt_lbl)

	boss_sub_lbl = Label.new()
	boss_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_sub_lbl.add_theme_font_override("font", game.font)
	boss_sub_lbl.add_theme_font_size_override("font_size", 13)
	boss_sub_lbl.add_theme_color_override("font_color", Color("a8e2ff"))
	bv.add_child(boss_sub_lbl)

	boss_alert_lbl = Label.new()
	boss_alert_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_alert_lbl.add_theme_font_override("font", game.font)
	boss_alert_lbl.add_theme_font_size_override("font_size", 15)
	boss_alert_lbl.add_theme_color_override("font_color", Color("ff9472"))
	boss_alert_lbl.visible = false
	bv.add_child(boss_alert_lbl)

	# 2) Full-Screen Cinematic Ultimate Demonstration Overlay (Letterbox + Art Cut-In + Title Card!)
	cine_overlay = Control.new()
	cine_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	cine_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cine_overlay.visible = false
	game.ui.add_child(cine_overlay)

	cine_flash = ColorRect.new()
	cine_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	cine_flash.color = Color(0.45, 0.88, 1.0, 0.0)
	cine_overlay.add_child(cine_flash)

	cine_bar_top = ColorRect.new()
	cine_bar_top.anchor_left = 0.0
	cine_bar_top.anchor_right = 1.0
	cine_bar_top.anchor_top = 0.0
	cine_bar_top.anchor_bottom = 0.0
	cine_bar_top.offset_bottom = 78
	cine_bar_top.color = Color(0.02, 0.04, 0.08, 0.94)
	cine_overlay.add_child(cine_bar_top)

	cine_bar_bot = ColorRect.new()
	cine_bar_bot.anchor_left = 0.0
	cine_bar_bot.anchor_right = 1.0
	cine_bar_bot.anchor_top = 1.0
	cine_bar_bot.anchor_bottom = 1.0
	cine_bar_bot.offset_top = -96
	cine_bar_bot.color = Color(0.02, 0.04, 0.08, 0.94)
	cine_overlay.add_child(cine_bar_bot)

	cine_card = PanelContainer.new()
	cine_card.anchor_left = 0.08
	cine_card.anchor_right = 0.92
	cine_card.anchor_top = 0.64
	cine_card.anchor_bottom = 0.86
	var csb := _style_box(Color(0.04, 0.11, 0.22, 0.88), Color("ffd86b"), 3, 12)
	csb.content_margin_left = 18
	csb.content_margin_right = 18
	csb.content_margin_top = 10
	csb.content_margin_bottom = 10
	cine_card.add_theme_stylebox_override("panel", csb)
	cine_overlay.add_child(cine_card)

	var ch := HBoxContainer.new()
	ch.add_theme_constant_override("separation", 20)
	cine_card.add_child(ch)

	cine_portrait = TextureRect.new()
	cine_portrait.custom_minimum_size = Vector2(104, 124)
	cine_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cine_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var ptex = load(PORTRAIT_TEX)
	if ptex is Texture2D:
		cine_portrait.texture = ptex
	ch.add_child(cine_portrait)

	var cv := VBoxContainer.new()
	cv.alignment = BoxContainer.ALIGNMENT_CENTER
	cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cv.add_theme_constant_override("separation", 6)
	ch.add_child(cv)

	cine_ult_sub = Label.new()
	cine_ult_sub.text = "✦ FULL-SCREEN ULTIMATE // SKY SAINTESS OVERDRIVE"
	cine_ult_sub.add_theme_font_override("font", game.font)
	cine_ult_sub.add_theme_font_size_override("font_size", 15)
	cine_ult_sub.add_theme_color_override("font_color", Color("6ce6ff"))
	cv.add_child(cine_ult_sub)

	cine_ult_title = Label.new()
	cine_ult_title.text = "天穹圣羽裁决 · CELESTIAL FEATHER JUDGMENT"
	cine_ult_title.add_theme_font_override("font", game.font)
	cine_ult_title.add_theme_font_size_override("font_size", 30)
	cine_ult_title.add_theme_color_override("font_color", Color("ffe074"))
	cv.add_child(cine_ult_title)

	cine_ult_quote = Label.new()
	cine_ult_quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cine_ult_quote.add_theme_font_override("font", game.font)
	cine_ult_quote.add_theme_font_size_override("font_size", 18)
	cine_ult_quote.add_theme_color_override("font_color", Color("eef8ff"))
	cv.add_child(cine_ult_quote)

func start_raid(full_badge_blessing: bool = false, prep_stars: int = 0):
	reset_for_run()
	raid_active = true
	raid_victory = false
	phase = 1
	hp = MAX_HP
	boss_clock = 0.0
	stagger_left = 0.0
	stagger_shots_left = 0
	shield_streak = 0
	shields_broken_since_stagger = 0
	wrong_speedup_left = 0.0
	hazard_cd = 2.6
	boss_dash_cd = 6.5
	boss_target_anchor = JingtangLayout.BOSS_SPAWN_POS

	# 1) 100% Isolate Outdoor Mistbound Squads, Hide Shooting Race Stands & Conflicting Top Combat Prompt!
	if is_instance_valid(game.combat) and game.combat.has_method("set_event_isolation"):
		game.combat.set_event_isolation(true)
	if is_instance_valid(game.jingtang_events) and game.jingtang_events.has_method("set_race_targets_visible"):
		game.jingtang_events.set_race_targets_visible(false)
	if game.has_method("set_top_prompt_hidden"):
		game.set_top_prompt_hidden(true)

	# 2) Activate glowing sealed '天穹圣殿' Holographic Boss Arena on West Playground!
	if is_instance_valid(game.landscape) and game.landscape.has_method("set_sky_sanctuary_active"):
		game.landscape.set_sky_sanctuary_active(true, false)

	# 3) Teleport player smoothly onto the South entrance of Sky Sanctuary facing the giant mecha!
	if is_instance_valid(game.player):
		game.player.position = JingtangLayout.on_ground(JingtangLayout.BOSS_PLAYER_ENTRY) + Vector3.UP * 0.14
		game.player.yaw = 0.0
		game.player.pitch = 0.10
		game.player.ammo = game.rules.magazine()
		var eff_stars: int = maxi(prep_stars, 3 if full_badge_blessing else 0)
		if eff_stars > 0 and is_instance_valid(game.combat):
			var sh_gain: int = eff_stars * 8
			var hp_gain: int = 28 if eff_stars >= 3 else eff_stars * 7
			game.combat.heal(hp_gain, sh_gain)
			game.player.add_reserve_ammo(eff_stars * 5)
			game._notice("★ %d 星校园任务祝福生效！生命 +%d · 护盾 +%d · 备弹 +%d · 迎战【天空圣斗士】！" % [eff_stars, hp_gain, sh_gain, eff_stars * 5], Color("ffd86b"))

	_spawn_boss_model()
	_spawn_word_orbs(3, false)
	if is_instance_valid(boss_hud):
		boss_hud.visible = true
	if is_instance_valid(game.jingtang_events):
		game.jingtang_events._refresh_quest_hud()
	_refresh_boss_hud()
	game.play_sfx("loot_epic", -7)
	game._notice("⚡ 【天穹圣殿】结界封锁！破词盾露星核 · [Space]跳光环 · [X]重听！", Color("7ce8ff"))

func _spawn_boss_model():
	boss_root = Node3D.new()
	boss_root.name = "SkySaintessBossRoot"
	boss_root.position = JingtangLayout.BOSS_SPAWN_POS
	add_child(boss_root)

	var packed = load(BOSS_GLB)
	if packed != null:
		var inst: Node3D = packed.instantiate()
		inst.scale = Vector3.ONE * 1.25  # Towering 6.0m heroic giant female mecha scale!
		boss_root.add_child(inst)
		var aps := inst.find_children("*", "AnimationPlayer", true, false)
		if not aps.is_empty():
			boss_anim = aps[0] as AnimationPlayer
			_play_boss_anim("Hover_Idle", true)

	# Glowing azure-gold ground magic aura beneath her hovering boots
	boss_aura_ring = MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 2.6
	rm.outer_radius = 3.0
	boss_aura_ring.mesh = rm
	boss_aura_ring.position = Vector3(0, 0.25, 0)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color("3ad8ff")
	rmat.emission_enabled = true
	rmat.emission = Color("2cc8ff")
	rmat.emission_energy_multiplier = 2.2
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	boss_aura_ring.material_override = rmat
	boss_root.add_child(boss_aura_ring)

	# Glowing Chest Star-Core Visual (dim blue while Aegis active -> flares bright gold-crimson during Stagger Vulnerability!)
	boss_core_glow = MeshInstance3D.new()
	var cm := SphereMesh.new()
	cm.radius = 0.58
	boss_core_glow.mesh = cm
	boss_core_glow.position = Vector3(0, 3.65, 0.72)
	boss_core_mat = StandardMaterial3D.new()
	boss_core_mat.albedo_color = Color(0.28, 0.80, 1.0, 0.55)
	boss_core_mat.emission_enabled = true
	boss_core_mat.emission = Color("36c8ff")
	boss_core_mat.emission_energy_multiplier = 1.4
	boss_core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	boss_core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	boss_core_glow.material_override = boss_core_mat
	boss_root.add_child(boss_core_glow)

	# Star-Core direct hitbox on her chest/body (DEFLECTS while shielded; MASSIVE crit DPS during Stagger!)
	boss_core_area = Area3D.new()
	boss_core_area.collision_layer = HIT_LAYER
	boss_core_area.collision_mask = 0
	boss_core_area.set_meta("sky_boss_core", true)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 1.35
	cap.height = 4.8
	cs.shape = cap
	cs.position = Vector3(0, 3.3, 0)
	boss_core_area.add_child(cs)
	boss_root.add_child(boss_core_area)

	# Dedicated Full-Screen Cinematic Camera
	cine_cam = Camera3D.new()
	cine_cam.name = "BossCinematicCamera"
	cine_cam.fov = 52.0
	cine_cam.current = false
	add_child(cine_cam)

func _play_boss_anim(anim_name: String, loop_on: bool = true):
	if not is_instance_valid(boss_anim):
		return
	var chosen := ""
	for a in boss_anim.get_animation_list():
		if a == anim_name or a.ends_with("/" + anim_name):
			chosen = a
			break
	if chosen == "" and not boss_anim.get_animation_list().is_empty():
		chosen = boss_anim.get_animation_list()[0]
	if chosen != "":
		var an := boss_anim.get_animation(chosen)
		if an != null:
			an.loop_mode = Animation.LOOP_LINEAR if loop_on else Animation.LOOP_NONE
		boss_anim.play(chosen)

func _clear_word_orbs():
	for o in word_orbs:
		if is_instance_valid(o.root):
			o.root.queue_free()
	word_orbs.clear()

func _pick_pool_words(count: int) -> Array:
	var pool: Array = game.pool if not game.pool.is_empty() else game.words
	if pool.size() < count:
		pool = game.words
	var copy: Array = pool.duplicate()
	copy.shuffle()
	return copy.slice(0, mini(count, copy.size()))

func _phase_orb_count() -> int:
	return 3 if phase == 1 else 4

func _phase_word_clock() -> float:
	if phase == 1:
		return 9.5
	if phase == 2:
		return 8.5
	if phase == 3:
		return 9.2
	return 7.8

func _spawn_word_orbs(count: int, is_cloze_drones: bool):
	_clear_word_orbs()
	if not is_instance_valid(boss_root):
		return

	word_timer_max = _phase_word_clock()
	word_timer_left = word_timer_max

	var display_texts: Array = []
	if is_cloze_drones:
		# Phase 3: Real Jiangsu Grade 5A Cloze Sentence Grammar Drones!
		var valid_s: Array = []
		for s in game.sentences:
			var cts: Array = s.get("cloze_targets", [])
			if not cts.is_empty():
				valid_s.append(s)
		if not valid_s.is_empty():
			var sent: Dictionary = valid_s[rng.randi() % valid_s.size()]
			var cts: Array = sent.get("cloze_targets", [])
			var chosen_ct: Dictionary = cts[rng.randi() % cts.size()]
			var ans_str := str(chosen_ct.get("span", "")).strip_edges()
			current_question = {
				"id": str(sent.get("id", "boss_cloze")),
				"english": str(sent.english),
				"chinese": str(sent.chinese),
				"masked": str(sent.english).replacen(ans_str, " ____ "),
				"answer": ans_str,
				"is_cloze": true,
			}
			display_texts = [ans_str]
			for w in _pick_pool_words(10):
				var en := str(w.english)
				if en.to_lower() != ans_str.to_lower() and not (en in display_texts):
					display_texts.append(en)
				if display_texts.size() >= count:
					break
			display_texts.shuffle()
			current_correct_idx = 0
			for i in display_texts.size():
				if str(display_texts[i]).to_lower() == ans_str.to_lower():
					current_correct_idx = i
					break
			current_choices = display_texts.duplicate()
		else:
			is_cloze_drones = false

	if not is_cloze_drones:
		var picks := _pick_pool_words(count)
		current_correct_idx = rng.randi() % picks.size()
		var tw: Dictionary = picks[current_correct_idx]
		current_question = {
			"id": str(tw.get("id", "")),
			"english": str(tw.english),
			"chinese": str(tw.chinese),
			"answer": str(tw.english),
			"is_cloze": false,
		}
		current_choices = picks
		for p in picks:
			display_texts.append(str(p.english))

	# Create 3–4 glowing floating Wing Word-Shields / Grammar Ring Drones / Starfall Crystals!
	var col_main := Color("ffd65a") if phase == 4 else (Color("b278ff") if is_cloze_drones else Color("3cd8ff"))
	for i in display_texts.size():
		var orb := Node3D.new()
		orb.name = "BossWordOrb_%d" % i
		add_child(orb)

		var ring := MeshInstance3D.new()
		var rm := TorusMesh.new()
		rm.inner_radius = 0.78
		rm.outer_radius = 0.94
		ring.mesh = rm
		ring.rotation_degrees.x = 90.0
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = col_main
		rmat.emission_enabled = true
		rmat.emission = col_main
		rmat.emission_energy_multiplier = 2.1
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ring.material_override = rmat
		orb.add_child(ring)

		var plate := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(2.15, 0.88, 0.14)
		plate.mesh = pm
		var pmat := StandardMaterial3D.new()
		pmat.albedo_color = Color(0.05, 0.12, 0.22, 0.92)
		pmat.emission_enabled = true
		pmat.emission = col_main.darkened(0.45)
		pmat.emission_energy_multiplier = 0.85
		plate.material_override = pmat
		orb.add_child(plate)

		var lbl := Label3D.new()
		lbl.text = str(display_texts[i])
		lbl.font = game.font
		lbl.font_size = 70
		lbl.pixel_size = 0.0082
		lbl.modulate = Color("fffdf0")
		lbl.outline_size = 10
		lbl.outline_modulate = Color("0a1828")
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.position = Vector3(0, 0, -0.26)
		orb.add_child(lbl)

		var area := Area3D.new()
		area.collision_layer = HIT_LAYER
		area.collision_mask = 0
		area.set_meta("sky_boss_orb", i)
		var cs := CollisionShape3D.new()
		var shp := SphereShape3D.new()
		shp.radius = 1.12
		cs.shape = shp
		area.add_child(cs)
		orb.add_child(area)

		var ang := float(i) * (TAU / float(maxi(1, display_texts.size())))
		var rad := 7.4 if is_cloze_drones else (5.8 if phase == 4 else 5.1)
		var yy := (2.6 + float(i % 2) * 1.45) if is_cloze_drones else (2.8 + float(i % 2) * 0.85)
		word_orbs.append({"root": orb, "area": area, "label": lbl, "mat": rmat, "angle": ang, "radius": rad, "y": yy, "idx": i})

	_update_word_orb_positions(0.0)
	game.speak_english(str(current_question.get("english", "")))
	_refresh_boss_hud()

func _update_word_orb_positions(delta: float):
	if not is_instance_valid(boss_root):
		return
	var base_spd := 0.78 if phase == 1 else (0.92 if phase == 2 else (0.98 if phase == 3 else 1.22))
	var spd := base_spd * (1.42 if wrong_speedup_left > 0.0 else 1.0)
	var center := boss_root.global_position
	for o in word_orbs:
		if not is_instance_valid(o.root):
			continue
		o.angle += delta * spd
		var bob := sin(boss_clock * 2.8 + float(o.idx) * 1.7) * 0.45
		var pos := center + Vector3(cos(o.angle) * float(o.radius), float(o.y) + bob, sin(o.angle) * float(o.radius))
		(o.root as Node3D).global_position = pos
		if is_instance_valid(game.player):
			var lp: Vector3 = game.player.global_position
			lp.y = pos.y
			if pos.distance_to(lp) > 0.3:
				(o.root as Node3D).look_at(lp, Vector3.UP)

# =============================================================================
# Full-Screen Cinematic Ultimate Demonstration Animations (Ult #1, #2, #3!)
# =============================================================================
func _trigger_cinematic_ultimate(ult_idx: int):
	cine_active = true
	cine_ult_idx = ult_idx
	cine_elapsed = 0.0
	cine_duration = 2.6 if ult_idx == 1 else (2.7 if ult_idx == 2 else 3.0)
	cine_seen_count += 1
	stagger_left = 0.0
	shields_broken_since_stagger = 0
	_clear_word_orbs()
	_clear_hazards()

	# Switch active viewport camera to BossCinematicCamera & hide standard HUD for pure cinema!
	if is_instance_valid(cine_cam):
		cine_cam.current = true
	if is_instance_valid(game.hud):
		game.hud.visible = false
	if is_instance_valid(cine_overlay):
		cine_overlay.visible = true
	if is_instance_valid(boss_hud):
		boss_hud.visible = false

	# Dramatic full-screen title banner & Miss Han's iconic callout
	if ult_idx == 1:
		cine_ult_sub.text = "✦ FULL-SCREEN ULTIMATE I // 75% HP PHASE SHIFT"
		cine_ult_title.text = "天穹圣羽裁决 · CELESTIAL FEATHER JUDGMENT"
		cine_ult_quote.text = "韩老师：「第一重全屏大招来了！听清英文发音，在漫天金羽落下前冲进对应单词的圣光安全穹顶！」"
		_play_boss_anim("Ult_FeatherRain", false)
	elif ult_idx == 2:
		cine_ult_sub.text = "✦ FULL-SCREEN ULTIMATE II // 50% HP PHASE SHIFT"
		cine_ult_title.text = "星环圣光矩阵 · ASTRAL GRAMMAR MATRIX"
		cine_ult_quote.text = "韩老师：「第二重全屏大招展开！闪避纵横圣光矩阵激光，射碎补全五年级英语句型的星环无人机！」"
		_play_boss_anim("Ult_AstralGrid", false)
	else:
		cine_ult_sub.text = "✦ FINAL FULL-SCREEN OVERDRIVE // 25% HP CLIMAX"
		cine_ult_title.text = "天穹破晓·单词星河降临 · DAWN STARFALL"
		cine_ult_quote.text = "韩老师：「最终全屏奥义降临！在光环、流星与激光齐射下连破 6 道星坠词盾，摘下总冠军！」"
		_play_boss_anim("Ult_DawnStarfall", false)
		if is_instance_valid(game.landscape) and game.landscape.has_method("set_sky_sanctuary_active"):
			game.landscape.set_sky_sanctuary_active(true, true)

	_spawn_shockwave_ring_fx(boss_root.global_position + Vector3(0, 2.5, 0), Color("ffd86b") if ult_idx == 3 else Color("42d8ff"), 16.0, 1.4)
	game.play_sfx("loot_epic", -6)
	_update_cinematic_camera(0.0)

func _update_cinematic_camera(t: float):
	if not is_instance_valid(cine_cam) or not is_instance_valid(boss_root):
		return
	var bpos := boss_root.global_position
	var frac := clampf(t / maxf(0.1, cine_duration), 0.0, 1.0)
	var ang := -0.55 + frac * 1.15
	var dist := lerpf(11.8, 8.6, sin(frac * PI))
	var cam_h := lerpf(2.8, 5.8, frac) if cine_ult_idx != 2 else lerpf(5.2, 3.0, frac)
	cine_cam.global_position = bpos + Vector3(sin(ang) * dist, cam_h, cos(ang) * dist)
	cine_cam.look_at(bpos + Vector3(0.0, 3.6 + frac * 0.9, 0.0), Vector3.UP)

	if is_instance_valid(cine_flash):
		var pulse := maxf(0.0, 1.0 - frac * 4.5) * 0.42 + maxf(0.0, (frac - 0.80) / 0.20) * 0.35
		var fcol := Color(1.0, 0.86, 0.38, pulse) if cine_ult_idx == 3 else Color(0.38, 0.88, 1.0, pulse)
		cine_flash.color = fcol

func _end_cinematic_ultimate():
	cine_active = false
	if is_instance_valid(cine_overlay):
		cine_overlay.visible = false
	if is_instance_valid(game) and is_instance_valid(game.hud) and is_instance_valid(game.menu) and not game.menu.visible:
		game.hud.visible = true
	if is_instance_valid(game.player) and is_instance_valid(game.player.camera):
		game.player.camera.current = true
	if is_instance_valid(boss_hud):
		boss_hud.visible = true
	_play_boss_anim("Hover_Idle", true)

	if cine_ult_idx == 1:
		phase2_second_feather_done = false
		_start_feather_rain_wave(false)
	elif cine_ult_idx == 2:
		hazard_cd = 1.6
		_spawn_word_orbs(4, true)
		_spawn_astral_laser_grid()
	elif cine_ult_idx == 3:
		phase4_shields_left = 6
		phase4_mid_feather_done = false
		hazard_cd = 1.5
		_spawn_word_orbs(4, false)
		_spawn_jump_shockwave_ring()
	_refresh_boss_hud()

# =============================================================================
# Phase 2 & 4 Mechanic: Audio Safe-Dome Pillars + Sky Golden Feather Rain!
# =============================================================================
func _start_feather_rain_wave(pure_audio: bool):
	feather_event_active = true
	feather_pure_audio = pure_audio
	feather_timer = 6.0 if pure_audio else 6.8
	_clear_word_orbs()
	var picks := _pick_pool_words(4)
	feather_correct_pillar = rng.randi() % picks.size()
	feather_target_word = picks[feather_correct_pillar]
	var labels: Array = []
	for p in picks:
		labels.append(str(p.english))
	if is_instance_valid(game.landscape) and game.landscape.has_method("set_safe_pillars"):
		game.landscape.set_safe_pillars(labels, true)
	# Spawn 32 dramatic shimmering golden feathers falling across the arena sky!
	_clear_feathers()
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color("ffe066")
	fmat.emission_enabled = true
	fmat.emission = Color("ffd040")
	fmat.emission_energy_multiplier = 2.8
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in 32:
		var fm := MeshInstance3D.new()
		var cm := PrismMesh.new()
		cm.size = Vector3(0.38, 1.35, 0.14)
		fm.mesh = cm
		fm.material_override = fmat
		var rx := JingtangLayout.BOSS_ARENA_CENTER.x + rng.randf_range(-17.5, 17.5)
		var rz := JingtangLayout.BOSS_ARENA_CENTER.z + rng.randf_range(-17.5, 17.5)
		fm.position = Vector3(rx, rng.randf_range(12.0, 26.0), rz)
		fm.rotation_degrees = Vector3(180.0, rng.randf_range(0, 360), 0)
		add_child(fm)
		feather_meshes.append({"node": fm, "speed": rng.randf_range(7.5, 12.5)})
	_set_hazard_alert("🔊 纯听音裁决！无中文提示 — 按 [X] 重听英文，冲进对应安全穹顶！" if pure_audio else "🔊 天穹羽雨袭来！听发音冲进对应单词安全穹顶（按 [X] 重听）！", feather_timer)
	game.speak_english(str(feather_target_word.english))
	_refresh_boss_hud()

func _clear_feathers():
	for f in feather_meshes:
		if is_instance_valid(f.node):
			f.node.queue_free()
	feather_meshes.clear()

func _resolve_phase2_feather_rain():
	feather_event_active = false
	_clear_feathers()
	if is_instance_valid(game.landscape) and game.landscape.has_method("highlight_safe_pillar"):
		game.landscape.highlight_safe_pillar(feather_correct_pillar)

	var safe_center: Vector3 = JingtangLayout.BOSS_SAFE_PILLARS[feather_correct_pillar]
	var in_safe := false
	if is_instance_valid(game.player):
		var p2 := Vector2(game.player.global_position.x, game.player.global_position.z)
		var c2 := Vector2(safe_center.x, safe_center.z)
		in_safe = p2.distance_to(c2) <= 4.1

	var wid := str(feather_target_word.get("id", ""))
	if wid != "":
		game.rules.learning.record_recognition(wid, in_safe, 4, false, -1, "jingtang_boss_audio_pillar", "audio_only" if feather_pure_audio else "audio")

	if in_safe:
		game.play_sfx("loot_epic", -8)
		_enter_stagger_window(4.5)
		_apply_boss_damage(360)
		if is_instance_valid(game.combat):
			game.combat.heal(8, 12)
		game._notice(
			"✦ 圣光穹顶反击成功！【%s（%s）】 圣甲破防 4.5 秒，快集火射击胸口星核暴击！" % [
				str(feather_target_word.english), str(feather_target_word.chinese)
			],
			Color("8ef5c8")
		)
	else:
		game.play_sfx("hit_wrong", -9)
		if is_instance_valid(game.combat):
			game.combat.apply_player_damage(28)
		game._notice(
			"✖ 未及时进入【%s（%s）】安全穹顶！承受 28 点圣羽裁决重创！" % [
				str(feather_target_word.english), str(feather_target_word.chinese)
			],
			Color("ff9e82")
		)

	if is_instance_valid(game.landscape) and game.landscape.has_method("set_safe_pillars"):
		game.landscape.set_safe_pillars([], false)
	if raid_active and not cine_active and stagger_left <= 0.0:
		_spawn_word_orbs(_phase_orb_count(), phase == 3)
	_refresh_boss_hud()

func _enter_stagger_window(dur: float):
	stagger_left = maxf(stagger_left, dur)
	stagger_shots_left = 4
	shields_broken_since_stagger = 0
	_clear_word_orbs()
	_set_hazard_alert("⚡ 圣甲破防！胸口星核暴露（可暴击 4 发 / %.1fs）— 立刻集火机甲胸口！" % stagger_left, dur)
	_update_core_glow_visual()

func _end_stagger_and_resume():
	stagger_left = 0.0
	stagger_shots_left = 0
	_update_core_glow_visual()
	if not raid_active or cine_active or feather_event_active:
		return
	if is_instance_valid(boss_root):
		_spawn_shockwave_ring_fx(boss_root.global_position + Vector3(0, 3.0, 0), Color("3ad8ff"), 6.2, 0.45)
	if phase == 2 and hp <= 3000 and not phase2_second_feather_done:
		phase2_second_feather_done = true
		_start_feather_rain_wave(true)
	else:
		game._notice("🛡 天空圣斗士重聚圣甲护盾！新一轮英文词盾展开！", Color("7ce8ff"))
		_spawn_word_orbs(_phase_orb_count(), phase == 3)
	_refresh_boss_hud()

func _update_core_glow_visual():
	if not is_instance_valid(boss_core_mat):
		return
	if stagger_left > 0.0:
		boss_core_mat.albedo_color = Color(1.0, 0.35, 0.22, 0.92)
		boss_core_mat.emission = Color("ff5c28")
		boss_core_mat.emission_energy_multiplier = 4.2
		if is_instance_valid(boss_core_glow):
			boss_core_glow.scale = Vector3.ONE * 1.45
	else:
		boss_core_mat.albedo_color = Color(0.28, 0.80, 1.0, 0.50)
		boss_core_mat.emission = Color("36c8ff")
		boss_core_mat.emission_energy_multiplier = 1.4
		if is_instance_valid(boss_core_glow):
			boss_core_glow.scale = Vector3.ONE

# =============================================================================
# Damage, Invincible Aegis Rule, Locked-HP Phase Transitions & Bullet Handler
# =============================================================================
func hit_bullet(collider: Object) -> bool:
	if not raid_active or cine_active or not (collider is Area3D):
		return false
	if collider.has_meta("sky_boss_orb"):
		var idx := int(collider.get_meta("sky_boss_orb"))
		resolve_orb_hit(idx)
		return true
	if collider.has_meta("sky_boss_core"):
		# Invincible Celestial Aegis Rule: Shooting her body while Word-Shields are up DEFLECTS (0 damage)!
		if stagger_left <= 0.0:
			game.play_sfx("warden_shield_deflect", -10)
			if is_instance_valid(boss_root):
				_spawn_shockwave_ring_fx(boss_root.global_position + Vector3(0, 3.2, 0), Color("4ad4ff"), 3.6, 0.35)
			game._notice("🛡 天空圣甲护盾未破（0伤害）！请先击破正确英文词盾或触发失衡再集火核心！", Color("7ce8ff"))
			return true
		# Core Vulnerability Window: Capped 4-shot high-impact burst directly into her exposed Star-Core (prevents auto-fire phase skip!)
		var dmg := 80
		stagger_shots_left = maxi(0, stagger_shots_left - 1)
		game.show_hitmarker(true)
		game.play_sfx("hit_correct", -11)
		_apply_boss_damage(dmg)
		if raid_active and not cine_active and stagger_left > 0.0 and stagger_shots_left <= 0:
			_end_stagger_and_resume()
		return true
	return false

func resolve_orb_hit(idx: int):
	if not raid_active or cine_active or idx < 0 or idx >= word_orbs.size():
		return
	var ok := (idx == current_correct_idx)
	game.rules.answered += 1
	if ok:
		game.rules.correct += 1
	var wid := str(current_question.get("id", ""))
	if wid != "":
		game.rules.learning.record_recognition(wid, ok, maxi(2, word_orbs.size()), false, -1, "jingtang_boss_orb", "audio_visual")

	if ok:
		shield_streak += 1
		shields_broken_since_stagger += 1
		game.show_hitmarker(true)
		game.play_sfx("hit_correct", -9)
		# Modest sustain ONLY on >=2 streak so dodging Boss attacks truly matters!
		var sh_txt := ""
		if shield_streak >= 2 and is_instance_valid(game.combat):
			game.combat.heal(0, 6)
			sh_txt = " · 🔥%d连破(+6盾)" % shield_streak
		game.rules.score += 35
		_spawn_shockwave_ring_fx((word_orbs[idx].root as Node3D).global_position, Color("66ffc0"), 4.4, 0.45)

		if phase == 4:
			phase4_shields_left = maxi(0, phase4_shields_left - 1)
			game._notice("✦ 击破星坠词盾！剩余 %d 道%s · %s" % [phase4_shields_left, sh_txt, str(current_question.get("answer", ""))], Color("ffd86b"))
			_apply_boss_damage(200 if phase4_shields_left > 0 else 1500)
			if raid_active and not cine_active:
				if phase4_shields_left == 3 and not phase4_mid_feather_done:
					phase4_mid_feather_done = true
					_start_feather_rain_wave(true)
				else:
					_spawn_word_orbs(4, false)
		else:
			var burst := 280 if phase == 3 else 260
			game._notice("✦ 命中英文词盾！-%d HP%s · %s" % [burst, sh_txt, str(current_question.get("answer", ""))], Color("8ef5c8"))
			_apply_boss_damage(burst)
			if raid_active and not cine_active and not feather_event_active:
				# Phase 2 Mid-HP Second Pure-Audio Feather Rain Judgment!
				if phase == 2 and hp <= 3000 and not phase2_second_feather_done:
					phase2_second_feather_done = true
					_start_feather_rain_wave(true)
				elif shields_broken_since_stagger >= 2:
					# Every 2 consecutive shield breaks shatters Aegis -> 4.0s Core Burst Window!
					_enter_stagger_window(4.0)
				else:
					_spawn_word_orbs(_phase_orb_count(), phase == 3)
	else:
		shield_streak = 0
		wrong_speedup_left = 3.5
		game.play_sfx("hit_wrong", -9)
		if is_instance_valid(game.combat):
			game.combat.apply_player_damage(20)
		if is_instance_valid(game.player) and is_instance_valid(boss_root) and game.player.has_method("apply_knockback"):
			var kdir: Vector3 = game.player.global_position - boss_root.global_position
			kdir.y = 0.0
			if kdir.length_squared() > 0.04:
				game.player.apply_knockback(kdir.normalized() * 4.5 + Vector3.UP * 1.1)
		_set_hazard_alert("✖ 误击干扰词盾！遭圣光反噬 -20，词盾加速旋转！正解：%s" % str(current_question.get("answer", "")), 2.5)
		game._notice("✖ 误击干扰词盾！反噬 -20 · 正解：%s" % str(current_question.get("answer", "")), Color("ff9e82"))
		# Rotate immediately to a fresh word so player cannot brute-force!
		if raid_active and not cine_active and not feather_event_active:
			_spawn_word_orbs(_phase_orb_count(), phase == 3)

func _apply_boss_damage(amount: int):
	if not raid_active or raid_victory:
		return
	var floor_hp: int = int(PHASE_FLOORS.get(phase, 0))
	hp = maxi(floor_hp, hp - amount)
	_refresh_boss_hud()

	# Check Locked-HP Phase Transitions (4800 -> 3600 -> 2400 -> 1200 -> 0)!
	if phase == 1 and hp <= 3600:
		phase = 2
		_trigger_cinematic_ultimate(1)
	elif phase == 2 and hp <= 2400:
		phase = 3
		_trigger_cinematic_ultimate(2)
	elif phase == 3 and hp <= 1200:
		phase = 4
		_trigger_cinematic_ultimate(3)
	elif phase == 4 and hp <= 0:
		_on_raid_victory()

func _on_raid_victory():
	raid_active = false
	raid_victory = true
	cine_active = false
	feather_event_active = false
	stagger_left = 0.0
	_clear_word_orbs()
	_clear_hazards()
	_clear_feathers()
	if is_instance_valid(boss_core_area):
		boss_core_area.collision_layer = 0
	if is_instance_valid(boss_hud):
		boss_hud.visible = false
	if is_instance_valid(game.combat) and game.combat.has_method("set_event_isolation"):
		game.combat.set_event_isolation(false)
	if is_instance_valid(game.jingtang_events) and game.jingtang_events.has_method("set_race_targets_visible"):
		game.jingtang_events.set_race_targets_visible(true)
	if game.has_method("set_top_prompt_hidden"):
		game.set_top_prompt_hidden(false)
	if is_instance_valid(game.landscape) and game.landscape.has_method("set_safe_pillars"):
		game.landscape.set_safe_pillars([], false)
	if is_instance_valid(game.landscape) and game.landscape.has_method("set_sky_sanctuary_active"):
		game.landscape.set_sky_sanctuary_active(false)
	_play_boss_anim("Party_Cheer", true)

	_spawn_victory_fireworks()

	game.rules.score += 450
	game.rules.boss_defeated = true
	game.rules.outposts_cleared = maxi(game.rules.outposts_cleared, game.Rules.REQUIRED_OUTPOSTS)
	if game.rules.can_loot():
		game.rules.add_loot("天空圣斗士·黄金圣翼徽章", 1280, 7)
	game.play_sfx("loot_epic", -6)
	game._notice(
		"🏆 恭喜攻克【鲸塘单词派对大副本】！击败 4 阶段巨型机甲「天空圣斗士」+450分 · 获赠 7 阶大红【黄金圣翼徽章】！快去校门按 [F] 凯旋撤离！",
		Color("ffd86b")
	)
	if is_instance_valid(game.jingtang_events):
		game.jingtang_events._refresh_quest_hud()

# =============================================================================
# 5 Escalating 3D Arena Attack Patterns (Multi-Lance / Jump Ring / Meteors / Laser Grid)
# =============================================================================
func _set_hazard_alert(msg: String, dur: float = 2.0):
	hazard_alert_text = msg
	hazard_alert_left = dur
	if is_instance_valid(boss_alert_lbl):
		boss_alert_lbl.text = msg
		boss_alert_lbl.visible = (msg != "")

func _clear_hazards():
	for h in active_hazards:
		if h.has("node") and is_instance_valid(h.node):
			h.node.queue_free()
		if h.has("extra") and is_instance_valid(h.extra):
			h.extra.queue_free()
	active_hazards.clear()

func _spawn_shockwave_ring_fx(pos: Vector3, col: Color, max_r: float, dur: float):
	var ring := MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 0.82
	rm.outer_radius = 1.0
	ring.mesh = rm
	ring.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 2.6
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = mat
	add_child(ring)
	active_hazards.append({"kind": "ring_fx", "node": ring, "ttl": dur, "max_ttl": dur, "max_r": max_r, "triggered": true})

func _dispatch_phase_attack():
	## Escalates attack variety & intensity smoothly across all 4 phases!
	attack_cycle += 1
	if phase == 1:
		if attack_cycle % 2 == 1:
			_spawn_multi_lance_sweep(2)
		else:
			_spawn_jump_shockwave_ring()
	elif phase == 2:
		var m := attack_cycle % 3
		if m == 0:
			_spawn_feather_meteor_salvo(3)
		elif m == 1:
			_spawn_jump_shockwave_ring()
		else:
			_spawn_multi_lance_sweep(3)
	elif phase == 3:
		var m := attack_cycle % 3
		if m == 0:
			_spawn_astral_laser_grid()
		elif m == 1:
			_spawn_feather_meteor_salvo(4)
		else:
			_spawn_jump_shockwave_ring()
	else:
		# Phase 4 Overdrive: Relentless alternating combo assaults!
		var m := attack_cycle % 4
		if m == 0:
			_spawn_jump_shockwave_ring()
			_spawn_feather_meteor_salvo(3)
		elif m == 1:
			_spawn_astral_laser_grid()
		elif m == 2:
			_spawn_multi_lance_sweep(3)
		else:
			_spawn_feather_meteor_salvo(5)

func _spawn_multi_lance_sweep(beam_count: int):
	## Pattern A: Twin V-Sweep (P1) or 3-Way Fan Celestial Lance Beams (P2-P4)!
	if not is_instance_valid(boss_root) or not is_instance_valid(game.player):
		return
	_play_boss_anim("Lance_Sweep", false)
	var bpos: Vector3 = boss_root.global_position
	var ppos: Vector3 = game.player.global_position
	var base_dir: Vector3 = ppos - bpos
	base_dir.y = 0.0
	if base_dir.length() < 0.5:
		base_dir = Vector3(0, 0, 1)
	base_dir = base_dir.normalized()

	var angles: Array = [-0.18, 0.18] if beam_count == 2 else [-0.32, 0.0, 0.32]
	var dmg: int = 22 if phase <= 2 else 26
	for a in angles:
		var d: Vector3 = base_dir.rotated(Vector3.UP, float(a)).normalized()
		var strip := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(2.4, 0.16, 32.0)
		strip.mesh = bm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.32, 0.20, 0.52)
		mat.emission_enabled = true
		mat.emission = Color("ff4c2b")
		mat.emission_energy_multiplier = 2.4
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		strip.material_override = mat
		add_child(strip)
		var mid: Vector3 = Vector3(bpos.x, 0.14, bpos.z) + d * 16.0
		strip.global_position = mid
		strip.look_at(mid + d, Vector3.UP)
		active_hazards.append({
			"kind": "lance_beam", "node": strip, "mat": mat,
			"ttl": 1.25, "max_ttl": 1.25, "origin": Vector3(bpos.x, 0.0, bpos.z),
			"dir": d, "length": 32.0, "half_w": 1.45, "damage": dmg, "triggered": false,
		})
	_set_hazard_alert("⚠ 圣枪光束锁定！快速横移闪出红色扇形预警线！", 1.5)

func _spawn_jump_shockwave_ring():
	## Pattern B: Arena-Wide Expanding Ground Shockwave — MUST press [Space] to jump over!
	if not is_instance_valid(boss_root):
		return
	_play_boss_anim("Lance_Sweep", false)
	var org := Vector3(boss_root.global_position.x, 0.24, boss_root.global_position.z)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.86
	tm.outer_radius = 1.0
	tm.rings = 48
	ring.mesh = tm
	ring.position = org
	var col := Color("ffd652") if phase == 4 else Color("3ae0ff")
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(col.r, col.g, col.b, 0.90)
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 3.2
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = mat
	add_child(ring)
	var spd := 9.8 if phase == 1 else (10.8 if phase == 2 else (11.6 if phase == 3 else 12.6))
	active_hazards.append({
		"kind": "jump_ring", "node": ring, "mat": mat, "origin": org,
		"radius": 1.8, "max_r": 23.0, "speed": spd,
		"damage": 24 if phase <= 2 else 28, "hit_player": false, "dodged_announced": false,
		"ttl": 3.0, "max_ttl": 3.0,
	})
	game.play_sfx("skill_slam", -9)
	_set_hazard_alert("⚡ 天穹裂地光环扩散！看准时机按 [Space] 跳起跃过光环！", 2.0)

func _spawn_feather_meteor_salvo(count: int):
	## Pattern C: Targeted Falling Golden Feather-Spears locking player path (forces sprinting & kiting!)
	if not is_instance_valid(game.player):
		return
	var ppos: Vector3 = game.player.global_position
	var pvel: Vector3 = game.player.get_real_velocity()
	var lead := Vector3(pvel.x, 0.0, pvel.z)
	var dmg := 24 if phase <= 3 else 28

	for i in count:
		var target := Vector3(ppos.x, 0.0, ppos.z)
		if i == 1 and lead.length() > 0.5:
			target += lead.normalized() * 4.5
		elif i > 0:
			var ang := float(i) * (TAU / float(maxi(1, count - 1))) + rng.randf_range(-0.35, 0.35)
			target += Vector3(cos(ang), 0.0, sin(ang)) * rng.randf_range(3.6, 7.2)
		# Clamp inside Sky Sanctuary arena
		var off := Vector2(target.x - JingtangLayout.BOSS_ARENA_CENTER.x, target.z - JingtangLayout.BOSS_ARENA_CENTER.z)
		if off.length() > 17.5:
			off = off.normalized() * 17.5
			target.x = JingtangLayout.BOSS_ARENA_CENTER.x + off.x
			target.z = JingtangLayout.BOSS_ARENA_CENTER.z + off.y

		var disk := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 2.65
		cm.bottom_radius = 2.65
		cm.height = 0.08
		disk.mesh = cm
		disk.position = Vector3(target.x, 0.08, target.z)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.32, 0.22, 0.45)
		mat.emission_enabled = true
		mat.emission = Color("ff5830")
		mat.emission_energy_multiplier = 2.2
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		disk.material_override = mat
		add_child(disk)

		# Giant plummeting golden feather-spear descending from 18m sky!
		var spear := MeshInstance3D.new()
		var sm := PrismMesh.new()
		sm.size = Vector3(0.65, 2.4, 0.22)
		spear.mesh = sm
		spear.rotation_degrees = Vector3(180.0, rng.randf_range(0, 360), 0.0)
		spear.position = Vector3(target.x, 18.0, target.z)
		var smat := StandardMaterial3D.new()
		smat.albedo_color = Color("ffe066")
		smat.emission_enabled = true
		smat.emission = Color("ffd038")
		smat.emission_energy_multiplier = 3.0
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		spear.material_override = smat
		add_child(spear)

		active_hazards.append({
			"kind": "meteor_strike", "node": disk, "extra": spear, "mat": mat,
			"target": target, "radius": 2.75, "damage": dmg,
			"ttl": 1.35 + float(i) * 0.14, "max_ttl": 1.35 + float(i) * 0.14, "triggered": false,
		})
	_set_hazard_alert("☄ 圣羽流星点名阵！立刻疾跑脱离地面红圈！", 1.8)

func _spawn_astral_laser_grid():
	## Pattern D (Phase 3 & 4): Real Crisscrossing Holographic Laser Grid Lanes across the entire playground!
	var center := JingtangLayout.BOSS_ARENA_CENTER
	var lane_count := 3 if phase == 3 else 4
	var base_rot := rng.randf_range(0.0, PI * 0.5)
	var dmg := 26 if phase == 3 else 30

	for i in lane_count:
		var ang := base_rot + float(i) * (PI / float(lane_count))
		var dir := Vector3(cos(ang), 0.0, sin(ang)).normalized()
		var side := Vector3(-dir.z, 0.0, dir.x)
		var shift := rng.randf_range(-5.5, 5.5) if i > 0 else 0.0
		var origin := Vector3(center.x, 0.0, center.z) + side * shift - dir * 19.0

		var wall := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(2.2, 0.24, 38.0)
		wall.mesh = bm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.76, 0.34, 1.0, 0.42)
		mat.emission_enabled = true
		mat.emission = Color("b65cff")
		mat.emission_energy_multiplier = 2.2
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		wall.material_override = mat
		add_child(wall)
		var mid := origin + dir * 19.0 + Vector3(0.0, 0.18, 0.0)
		wall.global_position = mid
		wall.look_at(mid + dir, Vector3.UP)

		active_hazards.append({
			"kind": "astral_laser", "node": wall, "mat": mat,
			"origin": origin, "dir": dir, "length": 38.0, "half_w": 1.30,
			"damage": dmg, "ttl": 1.45, "max_ttl": 1.45, "triggered": false,
		})
	_set_hazard_alert("✦ 星环圣光矩阵展开！迅速站进紫色激光网格的安全空隙！", 1.8)

func _spawn_victory_fireworks():
	var cols := [Color("ffd852"), Color("48e2ff"), Color("ff7a98"), Color("72ffac")]
	for i in 28:
		var sp := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.25
		sp.mesh = sm
		var c: Color = cols[i % cols.size()]
		var mat := StandardMaterial3D.new()
		mat.albedo_color = c
		mat.emission_enabled = true
		mat.emission = c
		mat.emission_energy_multiplier = 3.2
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sp.material_override = mat
		sp.position = JingtangLayout.BOSS_SPAWN_POS + Vector3(rng.randf_range(-4.5, 4.5), rng.randf_range(4.5, 10.0), rng.randf_range(-4.5, 4.5))
		add_child(sp)
		var vel := Vector3(rng.randf_range(-7.0, 7.0), rng.randf_range(3.8, 9.0), rng.randf_range(-7.0, 7.0))
		celebration_fx.append({"node": sp, "vel": vel, "ttl": rng.randf_range(2.2, 3.8)})

func _refresh_boss_hud():
	if not is_instance_valid(boss_hud):
		return
	boss_phase_lbl.text = "%s  (%d / %d HP)" % [str(PHASE_NAMES.get(phase, "")), hp, MAX_HP]
	boss_hp_bar.value = hp
	if is_instance_valid(boss_timer_bar):
		if feather_event_active:
			boss_timer_bar.value = clampf((feather_timer / (6.0 if feather_pure_audio else 6.8)) * 100.0, 0.0, 100.0)
		elif stagger_left > 0.0:
			boss_timer_bar.value = clampf((stagger_left / 4.5) * 100.0, 0.0, 100.0)
		else:
			boss_timer_bar.value = clampf((word_timer_left / maxf(0.1, word_timer_max)) * 100.0, 0.0, 100.0)

	if feather_event_active:
		if feather_pure_audio:
			boss_prompt_lbl.text = "🔊 纯听音安全穹顶裁决！（无中文 · 剩余 %.1fs · [X] 重听）" % feather_timer
			boss_sub_lbl.text = "听清韩老师英文读音，疾跑站进操场四角对应的圣光穹顶即可免疫并破防！"
		else:
			boss_prompt_lbl.text = "🔊 听音冲进安全穹顶！【%s】（剩余 %.1fs · [X] 重听）" % [str(feather_target_word.get("chinese", "")), feather_timer]
			boss_sub_lbl.text = "站进操场四角对应英文的圣光穹顶即可免疫羽雨并令天空圣斗士失衡 4.5s！"
	elif stagger_left > 0.0:
		boss_prompt_lbl.text = "⚡ 圣甲破防！胸口星核暴露（剩 %d 发暴击 · %.1fs）— 集火射击机甲胸口！" % [stagger_shots_left, stagger_left]
		boss_sub_lbl.text = "星核暴击每发 80 伤 · [R] 换弹 · 4 发暴击后圣甲将重新展开词盾！"
	elif phase == 3 and bool(current_question.get("is_cloze", false)):
		boss_prompt_lbl.text = "句型矩阵（%.1fs）：%s" % [word_timer_left, str(current_question.get("masked", ""))]
		boss_sub_lbl.text = "中文：%s · 躲避星光激光网并射碎正确填空无人机 · [X] 重听 / [R] 换弹" % str(current_question.get("chinese", ""))
	elif phase == 4:
		boss_prompt_lbl.text = "★ 最终星坠词盾（剩 %d 道 · %.1fs）：请击碎【%s】" % [phase4_shields_left, word_timer_left, str(current_question.get("chinese", ""))]
		boss_sub_lbl.text = "终极过载！[Space] 跳光环 · 躲流星与激光网 · [X] 重听 / [R] 换弹"
	else:
		var need_br := maxi(1, 2 - shields_broken_since_stagger)
		boss_prompt_lbl.text = "请击碎英文词盾（%.1fs）：【%s】" % [word_timer_left, str(current_question.get("chinese", ""))]
		boss_sub_lbl.text = "圣甲未破前射身体免疫 · 再破 %d 盾核心失衡 · [Space] 跳光环 · [X] 重听 · [R] 换弹" % need_br

	if is_instance_valid(boss_alert_lbl):
		boss_alert_lbl.visible = (hazard_alert_left > 0.0 and hazard_alert_text != "")
		if boss_alert_lbl.visible:
			boss_alert_lbl.text = hazard_alert_text

func replay_current_audio():
	if not raid_active:
		return
	if feather_event_active and feather_target_word.has("english"):
		game.speak_english(str(feather_target_word.english))
		game._notice("🔊 重播圣羽安全穹顶英文发音", Color("7ce8ff"))
	elif current_question.has("english"):
		game.speak_english(str(current_question.english))
		game._notice("🔊 重播天空圣斗士词盾英文发音", Color("7ce8ff"))

func _process(delta: float):
	# Animate celebratory fireworks even after raid_victory
	for i in range(celebration_fx.size() - 1, -1, -1):
		var fx: Dictionary = celebration_fx[i]
		fx.ttl -= delta
		if fx.ttl <= 0.0:
			if is_instance_valid(fx.node):
				fx.node.queue_free()
			celebration_fx.remove_at(i)
		elif is_instance_valid(fx.node):
			fx.vel.y -= 9.2 * delta
			(fx.node as Node3D).position += fx.vel * delta

	if not raid_active or game.paused:
		return

	boss_clock += delta
	wrong_speedup_left = maxf(0.0, wrong_speedup_left - delta)
	boundary_warn_cd = maxf(0.0, boundary_warn_cd - delta)
	if hazard_alert_left > 0.0:
		hazard_alert_left = maxf(0.0, hazard_alert_left - delta)
	if is_instance_valid(boss_aura_ring):
		boss_aura_ring.rotation.y += delta * (2.6 if stagger_left > 0.0 else 1.5)

	# Keep player inside sealed '天穹圣殿' holographic arena boundary during Raid!
	if not cine_active and is_instance_valid(game.player):
		var ac := JingtangLayout.BOSS_ARENA_CENTER
		var dx: float = game.player.position.x - ac.x
		var dz: float = game.player.position.z - ac.z
		var dist_xz := sqrt(dx * dx + dz * dz)
		if dist_xz > 19.4:
			var sc := 19.4 / dist_xz
			game.player.position.x = ac.x + dx * sc
			game.player.position.z = ac.z + dz * sc
			if boundary_warn_cd <= 0.0:
				boundary_warn_cd = 2.8
				game._notice("✦ 天穹圣殿独立结界已封锁操场，击败天空圣斗士即可解除结界！", Color("7ce8ff"))

	# 1) Full-Screen Cinematic Ultimate Demonstration Playback!
	if cine_active:
		cine_elapsed += delta
		_update_cinematic_camera(cine_elapsed)
		if cine_elapsed >= cine_duration:
			_end_cinematic_ultimate()
		return

	# 2) Dynamic Boss Aerial Dash & Quadrant Repositioning across Sky Sanctuary!
	if is_instance_valid(boss_root) and is_instance_valid(game.player):
		if stagger_left <= 0.0:
			boss_dash_cd -= delta
			if boss_dash_cd <= 0.0:
				boss_dash_cd = 6.4 if phase <= 2 else (5.2 if phase == 3 else 4.2)
				var q_ang := rng.randf_range(-PI * 0.85, -PI * 0.15) if phase <= 2 else rng.randf_range(0.0, TAU)
				var q_rad := rng.randf_range(8.5, 13.0)
				boss_target_anchor = JingtangLayout.BOSS_ARENA_CENTER + Vector3(cos(q_ang) * q_rad, 0.0, sin(q_ang) * q_rad)
				_spawn_shockwave_ring_fx(boss_root.global_position + Vector3(0, 1.4, 0), Color("3ad8ff"), 5.5, 0.45)
			var drift := Vector3(sin(boss_clock * 0.65) * 3.0, 0.0, cos(boss_clock * 0.52) * 2.0)
			boss_root.position = boss_root.position.lerp(boss_target_anchor + drift, minf(1.0, delta * 2.6))
		var dir: Vector3 = game.player.global_position - boss_root.global_position
		dir.y = 0.0
		if dir.length() > 0.4:
			var want_y := atan2(dir.x, dir.z)
			boss_root.rotation.y = lerp_angle(boss_root.rotation.y, want_y, minf(1.0, delta * 4.0))

	# 3) Core Vulnerability Stagger Countdown
	if stagger_left > 0.0:
		stagger_left = maxf(0.0, stagger_left - delta)
		_update_core_glow_visual()
		if stagger_left <= 0.0 and not feather_event_active:
			_end_stagger_and_resume()

	# 4) Phase 2 & 4 Falling Golden Feather Rain countdown vs Active Shield/Attack Loop
	if feather_event_active:
		feather_timer = maxf(0.0, feather_timer - delta)
		for f in feather_meshes:
			if is_instance_valid(f.node):
				var n: Node3D = f.node
				n.position.y -= float(f.speed) * delta
				if n.position.y < 0.4:
					n.position.y = rng.randf_range(16.0, 24.0)
		if feather_timer <= 0.0:
			_resolve_phase2_feather_rain()
	else:
		_update_word_orb_positions(delta)
		if stagger_left <= 0.0:
			# Per-word countdown pressure: hesitation unleashes an Overdrive Pulse & rotates word!
			if not word_orbs.is_empty():
				word_timer_left = maxf(0.0, word_timer_left - delta)
				if word_timer_left <= 0.0:
					shield_streak = 0
					if is_instance_valid(game.combat):
						game.combat.apply_player_damage(18)
					game.play_sfx("hit_wrong", -9)
					_set_hazard_alert("⏰ 词盾超时！圣翼脉冲 -18 · 立即切换新词！（原正解：%s）" % str(current_question.get("answer", "")), 2.2)
					_spawn_word_orbs(_phase_orb_count(), phase == 3)

			# Escalating multi-pattern attack cadence!
			hazard_cd -= delta
			if hazard_cd <= 0.0:
				hazard_cd = 3.4 if phase == 1 else (2.9 if phase == 2 else (2.6 if phase == 3 else 2.2))
				_dispatch_phase_attack()

	# 5) Update ALL active 3D arena hazards (Lance Beams / Jump Shockwave Rings / Meteors / Astral Laser Grid)
	for i in range(active_hazards.size() - 1, -1, -1):
		var h: Dictionary = active_hazards[i]
		h.ttl -= delta
		var kind := str(h.kind)

		if kind == "ring_fx":
			if is_instance_valid(h.node):
				var frac := 1.0 - clampf(h.ttl / maxf(0.05, float(h.max_ttl)), 0.0, 1.0)
				var sc := lerpf(1.0, float(h.max_r), frac)
				(h.node as Node3D).scale = Vector3(sc, 1.0, sc)

		elif kind == "lance_beam" or kind == "astral_laser":
			if not bool(h.triggered) and h.ttl <= 0.30:
				h.triggered = true
				if is_instance_valid(h.mat):
					(h.mat as StandardMaterial3D).albedo_color = Color(1.0, 0.94, 0.45, 0.95)
					(h.mat as StandardMaterial3D).emission = Color("ffe666")
					(h.mat as StandardMaterial3D).emission_energy_multiplier = 4.2
				if kind == "astral_laser" and is_instance_valid(h.node):
					(h.node as Node3D).scale.y = 14.0
				game.play_sfx("boss_slash", -10)
				if is_instance_valid(game.player):
					var rel: Vector3 = game.player.global_position - (h.origin as Vector3)
					var d_dir: Vector3 = h.dir
					var proj := rel.x * d_dir.x + rel.z * d_dir.z
					if proj >= 0.0 and proj <= float(h.length):
						var perp := absf(rel.x * (-d_dir.z) + rel.z * d_dir.x)
						if perp <= float(h.half_w) and is_instance_valid(game.combat):
							game.combat.apply_player_damage(int(h.damage))

		elif kind == "jump_ring":
			h.radius = float(h.radius) + float(h.speed) * delta
			var r_cur := float(h.radius)
			if is_instance_valid(h.node):
				(h.node as Node3D).scale = Vector3(r_cur, 1.0, r_cur)
			if is_instance_valid(h.mat):
				(h.mat as StandardMaterial3D).albedo_color.a = clampf((1.0 - r_cur / float(h.max_r)) * 0.92, 0.0, 0.92)
			if not bool(h.hit_player) and is_instance_valid(game.player):
				var org: Vector3 = h.origin
				var d_xz := Vector2(game.player.global_position.x - org.x, game.player.global_position.z - org.z).length()
				if absf(d_xz - r_cur) <= 1.05:
					if game.player.global_position.y <= 0.72:
						h.hit_player = true
						if is_instance_valid(game.combat):
							game.combat.apply_player_damage(int(h.damage))
						if game.player.has_method("apply_knockback"):
							var pdir := Vector3(game.player.global_position.x - org.x, 0.0, game.player.global_position.z - org.z)
							if pdir.length_squared() > 0.04:
								game.player.apply_knockback(pdir.normalized() * 5.2 + Vector3.UP * 1.4)
						game._notice("⚡ 被【天穹裂地光环】震退 -%d！按 [Space] 跳起即可越过光环！" % int(h.damage), Color("ff9e82"))
					elif not bool(h.dodged_announced):
						h.dodged_announced = true
						game._notice("✦ 漂亮！成功跃过【天穹裂地光环】！", Color("8ef5c8"))
			if r_cur >= float(h.max_r):
				h.ttl = 0.0

		elif kind == "meteor_strike":
			var frac_m := 1.0 - clampf((h.ttl - 0.25) / maxf(0.1, float(h.max_ttl) - 0.25), 0.0, 1.0)
			if h.has("extra") and is_instance_valid(h.extra):
				var tgt: Vector3 = h.target
				(h.extra as Node3D).position = Vector3(tgt.x, lerpf(18.0, 0.8, frac_m), tgt.z)
			if not bool(h.triggered) and h.ttl <= 0.25:
				h.triggered = true
				if is_instance_valid(h.mat):
					(h.mat as StandardMaterial3D).albedo_color = Color(1.0, 0.88, 0.36, 0.92)
					(h.mat as StandardMaterial3D).emission = Color("ffe055")
					(h.mat as StandardMaterial3D).emission_energy_multiplier = 4.0
				game.play_sfx("boss_skyfall", -12)
				if is_instance_valid(game.player):
					var tgt2: Vector3 = h.target
					var dist_m := Vector2(game.player.global_position.x - tgt2.x, game.player.global_position.z - tgt2.z).length()
					if dist_m <= float(h.radius) and is_instance_valid(game.combat):
						game.combat.apply_player_damage(int(h.damage))

		if h.ttl <= 0.0:
			if h.has("node") and is_instance_valid(h.node):
				h.node.queue_free()
			if h.has("extra") and is_instance_valid(h.extra):
				h.extra.queue_free()
			active_hazards.remove_at(i)

	_refresh_boss_hud()

# =============================================================================
# Deterministic QA Helpers for game/tests/jingtang.gd
# =============================================================================
func finish_cinematic_for_test():
	if cine_active:
		_end_cinematic_ultimate()

func solve_current_mechanic_for_test() -> bool:
	if not raid_active:
		return false
	if cine_active:
		_end_cinematic_ultimate()
		return true
	if feather_event_active:
		if is_instance_valid(game.player):
			game.player.position = JingtangLayout.on_ground(JingtangLayout.BOSS_SAFE_PILLARS[feather_correct_pillar]) + Vector3.UP * 0.14
		_resolve_phase2_feather_rain()
		return true
	if stagger_left > 0.0 and is_instance_valid(boss_core_area):
		hit_bullet(boss_core_area)
		return true
	if not word_orbs.is_empty():
		resolve_orb_hit(current_correct_idx)
		return true
	return false
