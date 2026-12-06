extends Node3D

const Rules = preload("res://scripts/rules.gd")
const Player = preload("res://scripts/player.gd")
const MapWidget = preload("res://scripts/minimap.gd")
const Props = preload("res://scripts/props.gd")
const Layout = preload("res://scripts/layout.gd")
const AhsarahLayout = preload("res://scripts/ahsarah_layout.gd")
const JingtangLayout = preload("res://scripts/jingtang_layout.gd")
const ChengzhuangLayout = preload("res://scripts/chengzhuang_layout.gd")
const Challenge = preload("res://scripts/challenge.gd")
const Combat = preload("res://scripts/combat.gd")
const PerformanceTour = preload("res://scripts/performance_tour.gd")
const CipherTerminal = preload("res://scripts/cipher_terminal.gd")
const LootUI = preload("res://scripts/loot_ui.gd")
const LootContainerUI = preload("res://scripts/loot_container_ui.gd")
const WorldLoot = preload("res://scripts/world_loot.gd")
const LearningStore = preload("res://scripts/learning_store.gd")
const SrsScheduler = preload("res://scripts/srs_scheduler.gd")
const Achievements = preload("res://scripts/achievements.gd")
const Rangers = preload("res://scripts/rangers.gd")
const PrologueScene = preload("res://scenes/prologue_chapter.tscn")
const VERSION = "0.10.2"
const SAVE_SLOT_COUNT = 3
const HudWidgets = preload("res://scripts/hud_widgets.gd")
const WeaponCatalog = preload("res://scripts/weapon_catalog.gd")
const Ballistics = preload("res://scripts/ballistics.gd")
const GunsmithUI = preload("res://scripts/gunsmith_ui.gd")
const ShootingRange = preload("res://scripts/shooting_range.gd")
const LoreCodexUI = preload("res://scripts/lore_codex_ui.gd")
const WarMap3D = preload("res://scripts/war_map_3d.gd")
const SliceWorld = preload("res://scripts/slice_world.gd")
const AhsarahWorld = preload("res://scripts/ahsarah_world.gd")
const JingtangWorld = preload("res://scripts/jingtang_world.gd")
const JingtangEvents = preload("res://scripts/jingtang_events.gd")
const SkySaintessBoss = preload("res://scripts/sky_saintess_boss.gd")
const ChengzhuangWorld = preload("res://scripts/chengzhuang_world.gd")
const ChengzhuangEvents = preload("res://scripts/chengzhuang_events.gd")
const ChengzhuangVillagers = preload("res://scripts/chengzhuang_villagers.gd")
const DragonBoss = preload("res://scripts/dragon_boss.gd")
const MandelEvent = preload("res://scripts/mandel_event.gd")
const WeaponView = preload("res://scripts/weapon.gd")
const Exploration = preload("res://scripts/exploration.gd")
const Wildlife = preload("res://scripts/wildlife.gd")
const CaveWarden = preload("res://scripts/cave_warden.gd")

const INK = Color("101f29")
const MINT = Color("8de8c0")
const CREAM = Color("f1f2df")
const GOLD = Color("f4ca84")

var rules = Rules.new()
var active_map_id: String = "yanshan"
var active_layout = Layout
var confidential_warden_slain_this_run: bool = false
var jingtang_events
var sky_saintess
var chengzhuang_world
var chengzhuang_events
var chengzhuang_villagers
var dragon_boss
var ballistics
var gunsmith_ui
var shooting_range
var weapon_sfx_cache := {}
var scope_overlay: Control
var scope_zoom_lbl: Label
var scope_breath_bar: ColorRect
var crosshair_arms: Array[ColorRect] = []
var active_shot_id := 0
var shot_answered_id := -1
var font: Font
var player
var words = []
var sentences: Array = []
var cloze_index: Dictionary = {}
var pool = []
var question_queue = []
var question = {}
var choices = []
var answer_index = -1
var stations = []
var active_station = -1
var targets = []
var target_materials = []
var crate_nodes = []
var pickup_nodes = []
var cached_interactables = []
var exit_position = Layout.on_ground(Layout.EXIT)
var time_left = 900.0
var extraction_left = 0.0
var next_question_left = 0.0
var wrong_words = []
var paused = true
var scene_cache = {}
var sound_cache = {}
var sfx_cache = {}
var voice_manifest: Dictionary = {}
var voice_cache: Dictionary = {}
var voice_player: AudioStreamPlayer = null
var cn_voice_manifest: Dictionary = {}
var cn_voice_groups: Dictionary = {}
var cn_voice_cache: Dictionary = {}
var cn_voice_player: AudioStreamPlayer = null
var cn_voice_cd: float = 0.0
var cn_voice_rng := RandomNumberGenerator.new()
var last_cn_voice_id: String = ""
var last_cn_voice_text: String = ""
var last_cn_voice_group_line: Dictionary = {}
var last_voice_backend: String = ""
var last_voice_key: String = ""
var tts_voice_id = ""
var tts_speaking_active: bool = false
var listening_mode = false
var question_help_used := false
var question_audio_assisted := false
var question_audiovisual_played := false
var run_started_ms := -1
var run_help_count: int = 0
var review_unlock_cleared_ids: Dictionary = {}
var active_save_slot: int = 1
var slot_base_dir_override: String = ""
var profile_read_failed := false
var profile_backup_failed := false
var last_save_error := ""
var last_backup_path := ""
var _unknown_profile_fields: Dictionary = {}
var force_save_fail_for_test := false
var force_backup_fail_for_test := false
var distractor_rng := RandomNumberGenerator.new()

var ui: Control
var hud: Control
var menu: Control
var menu_title: Label
var menu_summary: Label
var menu_finance: Label
var menu_status: Label
var start_button: Button
var confidential_button: Button
var extreme_button: Button
var prologue_button: Button
var story_deploy_normal_btn: Button
var map_yanshan_btn: Button
var map_ahsarah_btn: Button
var settings_button: Button
var settings_panel: Control
var setting_strict_cb: CheckBox
var setting_autospeak_cb: CheckBox
var setting_shake_cb: CheckBox
var setting_ahsarah_unlock_cb: CheckBox
var setting_rangers_unlock_cb: CheckBox
var setting_tp_cb: CheckBox
var setting_sfx_slider: HSlider
var setting_sfx_lbl: Label
var setting_voice_slider: HSlider
var setting_voice_lbl: Label
var setting_cn_voice_slider: HSlider
var setting_cn_voice_lbl: Label
var setting_sens_slider: HSlider
var setting_sens_lbl: Label
var save_slot_buttons: Array = []
var save_slot_info_label: Label
var sidebar_slot_badge: Button
var terminal_title_label: Label
var radar_title_label: Label
var minimap_panel: Control
var weapon_mode_hud_lbl: Label
var stance_widget
var weapon_glyph
var ammo_big_label: Label
var slot_medkit
var slot_emp
var slot_stim
var slot_skill
var objective_chip: Panel
var objective_chip_label: Label
var radio_panel: Panel
var radio_label: Label
var radio_left: float = 0.0
var intel_overlay: Control
var intel_visible: bool = false
var sell_button: Button
var armory_panel: Control
var armory_progress: Label
var retest_button: Button
var shop_buttons = {}
var unit_picker: OptionButton
var include_extra: CheckBox
var question_panel: Panel
var word_switch_flash: float = 0.0
var ammo_respawn_timers: Dictionary = {}
var question_label: Label
var speak_badge: Label
var cloze_label: Label
var unit_label: Label
var prompt_timer_bg: ColorRect
var prompt_timer_fill: ColorRect
var top_prompt_hidden: bool = false
var station_prompt_timer_left: float = 0.0
var station_prompt_timer_max: float = 10.0
var stat_label: Label
var mission_label: Label
var bag_label: Label
var bag_slots_box: HFlowContainer
var bag_signature = ""
var ammo_label: Label
var skill_panel: Panel
var skill_label: Label
var skill_bar_fill: ColorRect
var interaction_panel: Panel
var interaction_label: Label
var feedback_label: Label
var feedback_panel: Panel
var feedback_left = 0.0
var closest_interaction
var screen_flash: ColorRect
var crosshair_label: Label
var hitmarker_label: Label
var hitmarker_left = 0.0
var threat_banner: Panel
var threat_label: Label
var hp_bar_fill: ColorRect
var shield_bar_fill: ColorRect
var extract_pulse_clock = 0.0

var qa_mode = false
var screenshot_path = ""
var profile_path_override = ""
var guide_label: Label
var fps_label: Label
var review_overlay: Control
var review_text: RichTextLabel
var review_button: Button
var tutorial_moved = false
var render_age = 0.0
var abandon_button: Button
var practice_button: Button
var warehouse_button: Button
var compendium_button: Button
var lore_codex_button: Button
var nav_story_btn: Button
var deploy_drawer: Panel
var deploy_ranger_bar: Panel
var deploy_ranger_buttons: Dictionary = {}
var deploy_ranger_info_lbl: Label
var deploy_title_lbl: Label
var deploy_status_lbl: Label
var deploy_accent_rail: ColorRect
var sidebar_brand_rail: ColorRect
var deploy_back_btn: Button
var selected_nav_tab: String = "yanshan"
var selected_landmark_id: String = "yanshan_base"
var camp_display_stand: Node3D
var camp_display_upper_shelf: Node3D
var camp_display_header: Label3D
var camp_display_slots: Array = []
var camp_display_clock: float = 0.0
var combat: Node3D
var combat_panel: Panel
var combat_label: Label
var exploration
var wildlife
var cipher_terminal
var achievements
var rangers
var lore_codex
var war_map
var cave_warden
var mandel_event
var prologue
var loot_ui
var loot_container_ui
var world_loot
var landscape
var minimap
var startup_ms := {}
var startup_menu_frame_ms := 0

func _ready():
	var startup_begin := Time.get_ticks_msec()
	startup_ms["boot_to_ready"] = startup_begin
	var step_begin := startup_begin
	qa_mode = qa_mode or ("--qa" in OS.get_cmdline_user_args()) or ("--hardware-check" in OS.get_cmdline_user_args())
	get_tree().auto_accept_quit = false
	distractor_rng.randomize()
	var variable_font = FontVariation.new()
	variable_font.base_font = load("res://assets/font/NotoSansSC.ttf")
	variable_font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 500.0}
	font = variable_font
	_init_voice_pack()
	_init_cn_voice_pack()
	_init_tts()
	_load_words()
	sentences = LearningStore.load_sentences()
	cloze_index = LearningStore.build_cloze_index(sentences)
	_load_active_slot_meta()
	_load_profile()
	startup_ms["font_voice_profile"] = Time.get_ticks_msec() - step_begin
	step_begin = Time.get_ticks_msec()
	_build_world()
	startup_ms["world_total"] = Time.get_ticks_msec() - step_begin
	step_begin = Time.get_ticks_msec()
	player = Player.new()
	player.game = self
	add_child(player)
	player.position = Layout.on_ground(Layout.SPAWN) + Vector3.UP * 0.15
	combat = Combat.new()
	combat.game = self
	add_child(combat)
	_build_ui()
	startup_ms["player_ui"] = Time.get_ticks_msec() - step_begin
	step_begin = Time.get_ticks_msec()
	exploration = Exploration.new()
	add_child(exploration)
	exploration.setup(self)
	wildlife = Wildlife.new()
	add_child(wildlife)
	wildlife.setup(self)
	cave_warden = CaveWarden.new()
	add_child(cave_warden)
	cave_warden.setup(self)
	mandel_event = MandelEvent.new()
	add_child(mandel_event)
	mandel_event.setup(self)
	jingtang_events = JingtangEvents.new()
	add_child(jingtang_events)
	jingtang_events.setup(self)
	sky_saintess = SkySaintessBoss.new()
	add_child(sky_saintess)
	sky_saintess.setup(self)
	chengzhuang_events = ChengzhuangEvents.new()
	add_child(chengzhuang_events)
	chengzhuang_events.setup(self)
	chengzhuang_villagers = ChengzhuangVillagers.new()
	add_child(chengzhuang_villagers)
	chengzhuang_villagers.setup(self)
	dragon_boss = DragonBoss.new()
	add_child(dragon_boss)
	dragon_boss.setup(self)
	ballistics = Ballistics.new()
	add_child(ballistics)
	ballistics.setup(self)
	shooting_range = ShootingRange.new()
	add_child(shooting_range)
	shooting_range.setup(self)
	startup_ms["exploration_wildlife"] = Time.get_ticks_msec() - step_begin
	step_begin = Time.get_ticks_msec()
	world_loot = WorldLoot.new()
	add_child(world_loot)
	world_loot.setup(self)
	cipher_terminal = CipherTerminal.new()
	add_child(cipher_terminal)
	cipher_terminal.setup(self)
	loot_ui = LootUI.new()
	add_child(loot_ui)
	loot_ui.setup(self)
	loot_container_ui = LootContainerUI.new()
	add_child(loot_container_ui)
	loot_container_ui.setup(self)
	achievements = Achievements.new()
	add_child(achievements)
	achievements.setup(self)
	prologue = PrologueScene.instantiate()
	add_child(prologue)
	prologue.setup(self)
	rangers = Rangers.new()
	add_child(rangers)
	rangers.setup(self)
	lore_codex = LoreCodexUI.new()
	add_child(lore_codex)
	lore_codex.setup(self)
	_build_camp_display_stand()
	refresh_camp_display_stand()
	apply_active_ranger_visuals()
	_sync_settings_ui()
	_apply_initial_menu_selection()
	_refresh_menu()
	_sync_menu_world_rendering()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	startup_ms["loot_and_menu"] = Time.get_ticks_msec() - step_begin
	startup_ms["ready_total"] = Time.get_ticks_msec() - startup_begin
	var args := OS.get_cmdline_user_args()
	if "--startup-check" in args or "--hardware-check" in args:
		await get_tree().process_frame
		startup_ms["first_process_frame"] = Time.get_ticks_msec()
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
		startup_menu_frame_ms = Time.get_ticks_msec()
		startup_ms["playable_ready_ms"] = startup_menu_frame_ms
		print("STARTUP_REPORT ", JSON.stringify({
			"version": VERSION, "renderer": RenderingServer.get_current_rendering_method(),
			"menu_frame_ms": startup_menu_frame_ms, "playable_ready_ms": startup_menu_frame_ms,
			"stages_ms": startup_ms,
			"tts_setting_enabled": bool(ProjectSettings.get_setting("audio/general/text_to_speech", false)),
			"tts_voice_ready": tts_voice_id != "",
			"voice_pack_count": voice_manifest.size(),
			"voice_sample_playable": load_voice_stream("Dragon Boat Festival") != null
		}))
		if "--startup-check" in args:
			get_tree().quit()
			return
	if "--hardware-check" in OS.get_cmdline_user_args():
		var tour = PerformanceTour.new()
		tour.game = self
		add_child(tour)
		tour.call_deferred("run")
		return
	if "--preview" in OS.get_cmdline_user_args():
		start_action()
		await get_tree().process_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		_capture("preview-v05.png")
	if qa_mode and "--preview-combat" in OS.get_cmdline_user_args():
		seed(42030)
		start_action(true)
		await get_tree().physics_frame
		player.position = Layout.on_ground(Layout.COMBAT_ZONES[0].at) + Vector3(0, 0.1, 3.0)
		await get_tree().create_timer(0.7).timeout
		await RenderingServer.frame_post_draw
		_capture("preview-combat.png")
	if "--auto-quit" in OS.get_cmdline_user_args():
		await get_tree().create_timer(3).timeout
		get_tree().quit()

static func normalize_voice_key(text: String) -> String:
	var s := text.replace("...", " ").replace("…", " ").replace("’", "'").replace("‘", "'")
	s = s.replace("\t", " ").replace("\n", " ").replace("\r", " ")
	var parts: PackedStringArray = s.strip_edges().split(" ", false)
	return " ".join(parts).to_lower()

func _init_voice_pack():
	voice_manifest.clear()
	var path := "res://data/learning/voice_manifest.json"
	if FileAccess.file_exists(path):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary and parsed.get("entries") is Dictionary:
			voice_manifest = parsed.entries
	if not is_instance_valid(voice_player):
		voice_player = AudioStreamPlayer.new()
		voice_player.volume_db = -1.5
		add_child(voice_player)

func _init_cn_voice_pack():
	cn_voice_rng.randomize()
	cn_voice_manifest.clear()
	cn_voice_groups.clear()
	var path := "res://data/audio/cn_voice_manifest.json"
	if FileAccess.file_exists(path):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary:
			if parsed.get("entries") is Dictionary:
				cn_voice_manifest = parsed.entries
			if parsed.get("groups") is Dictionary:
				cn_voice_groups = parsed.groups
	if not is_instance_valid(cn_voice_player):
		cn_voice_player = AudioStreamPlayer.new()
		cn_voice_player.volume_db = -2.5
		add_child(cn_voice_player)

func load_cn_voice_stream(line_id: String) -> AudioStream:
	if line_id == "" or not cn_voice_manifest.has(line_id):
		return null
	if cn_voice_cache.has(line_id):
		return cn_voice_cache[line_id]
	var fname := str(cn_voice_manifest[line_id].get("file", ""))
	if fname == "":
		return null
	var path := "res://assets/voice_cn/" + fname
	if not ResourceLoader.exists(path):
		return null
	var stream = load(path)
	if stream is AudioStream:
		cn_voice_cache[line_id] = stream
		return stream
	return null

func show_radio_caption(speaker: String, text: String, col: Color = GOLD, dur: float = 3.8):
	last_cn_voice_text = "%s：%s" % [speaker, text]
	if is_instance_valid(radio_panel) and is_instance_valid(radio_label):
		radio_label.text = "🎙 %s：『%s』" % [speaker, text]
		radio_label.add_theme_color_override("font_color", col)
		radio_panel.show()
		radio_left = dur

func play_cn_voice(line_id: String, distance_m: float = 12.0, force_priority: bool = false, show_caption: bool = true) -> bool:
	if line_id == "" or not cn_voice_manifest.has(line_id):
		return false
	if not force_priority and cn_voice_cd > 0.0:
		return false
	# English learning voice ALWAYS takes priority over ambient Chinese barks!
	var en_busy: bool = is_instance_valid(voice_player) and voice_player.playing
	if en_busy and not force_priority:
		return false
	var meta: Dictionary = cn_voice_manifest[line_id]
	var stream := load_cn_voice_stream(line_id)
	if stream == null:
		return false
	last_cn_voice_id = line_id
	cn_voice_cd = 2.6 if force_priority else 4.2
	var speaker: String = str(meta.get("speaker", "敌方频段"))
	var vtag: String = str(meta.get("tag", ""))
	if vtag == "stage1":
		speaker += " · 嚣张"
	elif vtag == "stage2":
		speaker += " · 慎重"
	elif vtag == "stage3":
		speaker += " · 敬佩"
	elif vtag == "stage4":
		speaker += " · 畏惧"
	elif vtag == "stage3_4":
		speaker += " · 劲敌"
	var sub: String = str(meta.get("text", ""))
	if show_caption and sub != "":
		var grp: String = str(meta.get("group", ""))
		var cap_col := Color("ffbe76") if vtag == "stage4" else (
			Color("8ef5c8") if vtag == "stage3" else (
			Color("ff9e58") if ("saeed" in grp or "ironface" in grp) else (
			Color("ffd86b") if ("reis" in grp or "overlord" in grp) else (
			Color("7ceeff") if ("haavk" in grp or "cave" in grp) else Color("f3d8a8")))))
		show_radio_caption(speaker, sub, cap_col, 3.8 if force_priority else 3.4)
	var gain: float = float(rules.setting("cn_voice_volume", 1.0))
	if qa_mode or DisplayServer.get_name() == "headless" or gain <= 0.005:
		return true
	if not is_instance_valid(cn_voice_player):
		cn_voice_player = AudioStreamPlayer.new()
		add_child(cn_voice_player)
	var atten_db := clampf(-maxf(0.0, distance_m - 10.0) * 0.28, -11.0, 0.0)
	var en_gain: float = float(rules.setting("voice_volume", 1.0))
	var en_db := (-1.5 + linear_to_db(maxf(0.01, en_gain))) if en_gain > 0.005 else -60.0
	var base_cn_db := -2.0 + linear_to_db(gain) + atten_db
	cn_voice_player.volume_db = minf(base_cn_db - 9.0, en_db - 12.0) if (en_busy and en_gain > 0.005) else base_cn_db
	cn_voice_player.stop()
	cn_voice_player.stream = stream
	cn_voice_player.play()
	return true

func play_cn_voice_group(group: String, preferred_tag: String = "", distance_m: float = 14.0, force_priority: bool = false, show_caption: bool = true) -> String:
	if not cn_voice_groups.has(group):
		return ""
	var all_ids: Array = cn_voice_groups[group]
	if all_ids.is_empty():
		return ""
	var pool_ids: Array = []
	if preferred_tag != "":
		for lid in all_ids:
			if str(cn_voice_manifest.get(lid, {}).get("tag", "")) == preferred_tag:
				pool_ids.append(lid)
	if pool_ids.is_empty():
		pool_ids = all_ids.duplicate()
	var prev_id: String = str(last_cn_voice_group_line.get(group, ""))
	if pool_ids.size() > 1 and prev_id in pool_ids:
		pool_ids.erase(prev_id)
	var chosen: String = str(pool_ids[cn_voice_rng.randi_range(0, pool_ids.size() - 1)])
	if play_cn_voice(chosen, distance_m, force_priority, show_caption):
		last_cn_voice_group_line[group] = chosen
		return chosen
	return ""

func _init_tts():
	if qa_mode or DisplayServer.get_name() == "headless":
		return
	var voices = DisplayServer.tts_get_voices_for_language("en")
	if voices.size() > 0:
		tts_voice_id = voices[0]

func has_english_voice(text: String = "") -> bool:
	if text.strip_edges() != "":
		var key := normalize_voice_key(text)
		if voice_manifest.has(key):
			var fname := str(voice_manifest[key].get("file", ""))
			if fname != "" and ResourceLoader.exists("res://assets/voice/" + fname):
				return true
		return tts_voice_id != ""
	return not voice_manifest.is_empty() or tts_voice_id != ""

func load_voice_stream(text: String) -> AudioStream:
	var key := normalize_voice_key(text)
	if key == "" or not voice_manifest.has(key):
		return null
	if voice_cache.has(key):
		return voice_cache[key]
	var fname := str(voice_manifest[key].get("file", ""))
	if fname == "":
		return null
	var path := "res://assets/voice/" + fname
	if not ResourceLoader.exists(path):
		return null
	var stream = load(path)
	if stream is AudioStream:
		voice_cache[key] = stream
		return stream
	return null

func is_english_voice_audible() -> bool:
	return float(rules.setting("voice_volume", 1.0)) > 0.005

func clear_question_help():
	question_help_used = false
	question_audio_assisted = false
	question_audiovisual_played = false

func recognition_modality() -> String:
	if listening_mode:
		return "listening"
	if question_audio_assisted:
		return "assisted_audio"
	if question_audiovisual_played:
		return "audiovisual"
	return "recognition"

func speak_english(text: String) -> bool:
	var key := normalize_voice_key(text)
	last_voice_key = key
	if key == "":
		last_voice_backend = "none"
		return false
	var voice_gain: float = float(rules.setting("voice_volume", 1.0))
	if voice_gain <= 0.005:
		last_voice_backend = "muted"
		return false
	var stream := load_voice_stream(text)
	if stream != null:
		last_voice_backend = "ogg"
		if qa_mode or DisplayServer.get_name() == "headless":
			return true
		if tts_speaking_active:
			DisplayServer.tts_stop()
			tts_speaking_active = false
		if not is_instance_valid(voice_player):
			voice_player = AudioStreamPlayer.new()
			add_child(voice_player)
		var en_db := -1.5 + linear_to_db(voice_gain)
		voice_player.volume_db = en_db
		voice_player.stop()
		voice_player.stream = stream
		voice_player.play()
		# Keep English pronunciation >=12 dB above overlapping Chinese enemy barks even at low voice volume!
		if is_instance_valid(cn_voice_player) and cn_voice_player.playing:
			cn_voice_player.volume_db = minf(cn_voice_player.volume_db, minf(-13.0, en_db - 12.0))
		return true
	if qa_mode or DisplayServer.get_name() == "headless":
		last_voice_backend = "tts" if tts_voice_id != "" else "none"
		return tts_voice_id != ""
	if tts_voice_id == "":
		_init_tts()
	if tts_voice_id == "":
		last_voice_backend = "none"
		return false
	if is_instance_valid(voice_player):
		voice_player.stop()
	var clean := text.replace("...", " ").replace("…", " ").replace("’", "'").replace("‘", "'").strip_edges()
	if tts_speaking_active:
		DisplayServer.tts_stop()
	DisplayServer.tts_speak(clean, tts_voice_id, clampi(roundi(90.0 * voice_gain), 0, 100), 1.0, 0.96)
	tts_speaking_active = true
	last_voice_backend = "tts"
	return true

func trigger_question_audio(is_auto_switch: bool = false) -> bool:
	## v0.9.9.6_dev2: Single source of truth for pre-answer question audio!
	## - Muted (voice_volume <= 0): plays nothing and NEVER falsely penalizes independent credit.
	## - Default audiovisual mode (auto_speak_on_switch == true): auto-speaks English on ADS aim / encounter / target switch,
	##   logging modality="audiovisual" while crediting independent word-spelling mastery cleanly (no false review_due debt!).
	## - Silent blind-reading mode (auto_speak_on_switch == false): stays silent pre-answer (modality="recognition");
	##   manual [X] audio request in silent mode flags question_help_used & modality="assisted_audio".
	## - Listening challenge (listening_mode == true): audio IS the prompt (no help penalty).
	if question.is_empty():
		return false
	var en_text := str(question.get("english", ""))
	if en_text == "" or not has_english_voice(en_text):
		return false
	if not is_english_voice_audible():
		return false
	var auto_on := bool(rules.setting("auto_speak_on_switch", true))
	if is_auto_switch and not listening_mode and not auto_on:
		return false
	var spoke := speak_english(en_text)
	if spoke and not listening_mode:
		if is_auto_switch or auto_on:
			question_audiovisual_played = true
		else:
			question_help_used = true
			question_audio_assisted = true
	return spoke

func replay_question_audio():
	if is_instance_valid(dragon_boss) and dragon_boss.raid_active:
		dragon_boss.replay_prompt_audio()
		return
	if is_instance_valid(chengzhuang_events) and chengzhuang_events.puzzle_active:
		chengzhuang_events.replay_puzzle_audio()
		return
	if is_instance_valid(sky_saintess) and sky_saintess.raid_active:
		sky_saintess.replay_current_audio()
		return
	if is_instance_valid(jingtang_events) and jingtang_events.race_active:
		jingtang_events.replay_race_audio()
		return
	if question.is_empty():
		return
	var en_text := str(question.get("english", ""))
	if not is_english_voice_audible():
		_notice("🔇 英语语音音量为 0%，请在 ⚙ 设置中调高音量后再试听（本次未计入助听）", GOLD)
		return
	if has_english_voice(en_text):
		var auto_on := bool(rules.setting("auto_speak_on_switch", true))
		if trigger_question_audio(false):
			_notice("🔊 正在朗读英文发音" if (listening_mode or auto_on) else "🔊 正在朗读英文发音（助听提示）", MINT)
			return
	_notice("提示：当前环境未检测到可用英文语音（离线语音与系统语音均未命中）", GOLD)

func set_top_prompt_hidden(hidden: bool):
	top_prompt_hidden = hidden
	for ctrl in [question_panel, question_label, speak_badge, cloze_label, unit_label]:
		if is_instance_valid(ctrl):
			ctrl.visible = not hidden
	if hidden:
		if is_instance_valid(prompt_timer_bg):
			prompt_timer_bg.visible = false
		if is_instance_valid(prompt_timer_fill):
			prompt_timer_fill.visible = false

func _load_words():
	for file in DirAccess.get_files_at("res://data/wordpacks"):
		if file.ends_with(".json"):
			var pack = JSON.parse_string(FileAccess.get_file_as_string("res://data/wordpacks/" + file))
			if pack is Dictionary and pack.get("schema_version", 0) == 1:
				words.append_array(pack.get("entries", []))
	assert(words.size() >= 4, "词库至少需要四个词条")

func cloze_for_word(word_id: String) -> Dictionary:
	return cloze_index.get(word_id, {})

func _slot_base_dir() -> String:
	return slot_base_dir_override if slot_base_dir_override != "" else "user://"

func _slots_meta_path() -> String:
	return _slot_base_dir().path_join("save-slots-meta.json")

func slot_path(slot_idx: int) -> String:
	var idx := clampi(slot_idx, 1, SAVE_SLOT_COUNT)
	var base := _slot_base_dir()
	if idx == 1:
		return base.path_join("profile-v070.json")
	return base.path_join("profile-slot%d.json" % idx)

func _load_active_slot_meta():
	if profile_path_override != "" or (qa_mode and slot_base_dir_override == ""):
		active_save_slot = 1
		return
	var mp := _slots_meta_path()
	if not FileAccess.file_exists(mp):
		active_save_slot = 1
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(mp))
	if parsed is Dictionary:
		active_save_slot = clampi(int(parsed.get("active_slot", 1)), 1, SAVE_SLOT_COUNT)

func _save_active_slot_meta() -> bool:
	if profile_path_override != "" or (qa_mode and slot_base_dir_override == ""):
		return true
	var base := _slot_base_dir()
	if base != "user://":
		DirAccess.make_dir_recursive_absolute(base)
	var mp := _slots_meta_path()
	var f := FileAccess.open(mp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify({"active_slot": active_save_slot, "version": VERSION}, "\t"))
	var err := f.get_error()
	f.close()
	return err == OK

func get_save_slot_summary(slot_idx: int) -> Dictionary:
	var idx := clampi(slot_idx, 1, SAVE_SLOT_COUNT)
	var sp := slot_path(idx)
	var out := {
		"slot": idx,
		"path": sp,
		"exists": false,
		"coins": 0,
		"extractions": 0,
		"mastered": 0,
		"prologue_done": false,
		"saved_by": "",
		"label": "空槽位 · 新建进度"
	}
	if not FileAccess.file_exists(sp):
		return out
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(sp))
	if not (parsed is Dictionary):
		out["exists"] = true
		out["label"] = "⚠ 存档损坏"
		return out
	out["exists"] = true
	out["coins"] = maxi(0, int(parsed.get("coins", 0)))
	out["extractions"] = maxi(0, int(parsed.get("extractions", 0)))
	out["prologue_done"] = bool(parsed.get("prologue_completed", false))
	out["saved_by"] = str(parsed.get("saved_by_version", ""))
	var ls_tmp := LearningStore.new(parsed)
	var mastered_cnt: int = ls_tmp.mastered_count(words) if not words.is_empty() else 0
	out["mastered"] = mastered_cnt
	out["label"] = "%d词 · %d币 · %d撤" % [mastered_cnt, int(out["coins"]), int(out["extractions"])]
	return out

func switch_save_slot(slot_idx: int) -> bool:
	if rules.phase in ["active", "extracting"]:
		if is_instance_valid(menu_status):
			menu_status.text = "⚠ 行动进行中无法切换存档槽，请先撤离或放弃本局。"
		return false
	var target := clampi(slot_idx, 1, SAVE_SLOT_COUNT)
	active_save_slot = target
	_save_active_slot_meta()
	reset_review_unlock_cycle()
	rules.reset_profile_to_default()
	_load_profile()
	if active_map_id == "ahsarah" and not rules.is_map_unlocked("ahsarah"):
		switch_map("yanshan")
	if is_instance_valid(camp_display_stand):
		refresh_camp_display_stand()
	apply_active_ranger_visuals()
	_sync_settings_ui()
	_apply_initial_menu_selection()
	_refresh_menu()
	if is_instance_valid(menu_status):
		var sm := get_save_slot_summary(active_save_slot)
		menu_status.text = "已切换至【存档槽 %d】(%s)" % [active_save_slot, str(sm.label)]
	return true

func _sync_menu_world_rendering():
	## v0.9.9.6: Main menu has an opaque backdrop + its own isolated 3D WarMap SubViewport (own_world_3d=true),
	## so skipping the hidden main-world 3D pass while the menu is visible cuts cold startup time dramatically!
	if DisplayServer.get_name() == "headless":
		return
	var menu_up: bool = is_instance_valid(menu) and menu.visible
	var vp := get_viewport()
	if is_instance_valid(vp):
		vp.disable_3d = menu_up
	if is_instance_valid(war_map):
		war_map.set_rendering_active(menu_up)

func _save_path() -> String:
	if profile_path_override != "":
		return profile_path_override
	if qa_mode and slot_base_dir_override == "":
		return "user://qa-profile.json"
	return slot_path(active_save_slot)

func _backup_pre_upgrade_profile(_source_path: String, raw_text: String) -> bool:
	## v0.9.9.6 Hardened upgrade backup: writes pre-v3 snapshot and verifies byte-for-byte readback.
	## Returns false on ANY write/readback failure so caller aborts migration overwrite cleanly!
	var bak_path: String
	if profile_path_override != "":
		bak_path = profile_path_override + ".pre-v3.bak"
	elif active_save_slot == 1:
		bak_path = _slot_base_dir().path_join("profile-backup-pre-v3.json")
	else:
		bak_path = _slot_base_dir().path_join("profile-slot%d-backup-pre-v3.json" % active_save_slot)
	if force_backup_fail_for_test:
		profile_backup_failed = true
		last_save_error = "升级前备份失败（QA 模拟受阻），已中止升级覆盖并开启只读保护：" + bak_path
		push_warning("Pre-upgrade backup failed (simulated): " + bak_path)
		return false
	if FileAccess.file_exists(bak_path):
		var existing := FileAccess.get_file_as_string(bak_path)
		if existing.length() > 0:
			last_backup_path = bak_path
			return true
	var bf := FileAccess.open(bak_path, FileAccess.WRITE)
	if bf == null:
		profile_backup_failed = true
		last_save_error = "升级前备份创建失败，已中止覆盖旧档并开启只读保护：" + bak_path
		push_warning("Cannot create pre-upgrade backup: " + bak_path)
		return false
	bf.store_string(raw_text)
	var w_err := bf.get_error()
	bf.close()
	var verify_text := FileAccess.get_file_as_string(bak_path) if FileAccess.file_exists(bak_path) else ""
	if w_err != OK or verify_text != raw_text:
		profile_backup_failed = true
		last_save_error = "升级前备份校验失败，已中止覆盖旧档并开启只读保护：" + bak_path
		push_warning("Pre-upgrade backup verification mismatch: " + bak_path)
		return false
	last_backup_path = bak_path
	return true

func _load_profile():
	if qa_mode and profile_path_override == "" and slot_base_dir_override == "":
		return
	reset_review_unlock_cycle()
	profile_read_failed = false
	profile_backup_failed = false
	last_save_error = ""
	_unknown_profile_fields.clear()
	var path := _save_path()
	var loaded_from_legacy_file := false
	if not FileAccess.file_exists(path):
		if profile_path_override != "" or active_save_slot != 1:
			return
		var fallback := ""
		var base := _slot_base_dir()
		for cand_name in ["profile-v067.json", "profile-v01.json"]:
			var candidate := base.path_join(cand_name)
			if FileAccess.file_exists(candidate):
				fallback = candidate
				break
		if fallback == "":
			return
		path = fallback
		loaded_from_legacy_file = true
	var raw_text := FileAccess.get_file_as_string(path)
	var data = JSON.parse_string(raw_text)
	if not (data is Dictionary):
		profile_read_failed = true
		last_save_error = "存档损坏或无法解析：" + path
		push_warning("Cannot read save profile: " + path)
		return
	if data is Dictionary:
		var incoming_schema: int = int(data.get("schema_version", 1))
		if loaded_from_legacy_file or incoming_schema < Rules.PROFILE_SCHEMA_VERSION:
			if not _backup_pre_upgrade_profile(path, raw_text):
				profile_read_failed = true
				profile_backup_failed = true
		for k in data.keys():
			if not rules.profile.has(k):
				_unknown_profile_fields[k] = data[k]
		for key in rules.profile:
			if data.has(key) and typeof(data[key]) == typeof(rules.profile[key]):
				rules.profile[key] = data[key]
		rules.profile["schema_version"] = incoming_schema
		for key in ["coins", "xp", "points", "runs", "extractions", "red_extracted", "gold_extracted", "small_gold_extracted", "best_haul", "best_item_value", "prologue_best_seconds"]:
			if data.has(key) or rules.profile.has(key):
				rules.profile[key] = maxi(0, int(data.get(key, rules.profile.get(key, 0))))
		var normalized_wh = []
		for item in rules.profile.warehouse:
			if item is Dictionary:
				var raw_d := {
					"title": str(item.get("title", "物资")),
					"en": str(item.get("en", "")),
					"value": maxi(1, int(item.get("value", 20))),
					"rarity": clampi(int(item.get("rarity", 1)), 1, Rules.MAX_RARITY),
					"cond": str(item.get("cond", "标准")),
					"grid": str(item.get("grid", "")),
					"icon": str(item.get("icon", "")),
					"lore": str(item.get("lore", ""))
				}
				if item.has("locked"):
					raw_d["locked"] = bool(item.get("locked", false))
				normalized_wh.append(rules._enrich_loot_dict(raw_d))
		rules.profile.warehouse = normalized_wh
	rules.migrate_legacy_items()
	rules.ensure_equipped()

func _save() -> bool:
	if qa_mode and profile_path_override == "" and slot_base_dir_override == "":
		return true
	if force_save_fail_for_test:
		last_save_error = "模拟磁盘写入受阻（QA 测试）"
		return false
	if profile_backup_failed:
		if last_save_error == "":
			last_save_error = "升级前备份失败，为防止覆盖旧档已进入只读保护"
		return false
	if profile_read_failed:
		last_save_error = "原存档读取失败，为防止覆盖已中止写入"
		return false
	var path := _save_path()
	if slot_base_dir_override != "" and profile_path_override == "":
		DirAccess.make_dir_recursive_absolute(slot_base_dir_override)
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		last_save_error = "无法创建临时存档：" + temp
		push_warning("Cannot create temporary save: " + temp)
		return false
	rules.profile["schema_version"] = Rules.PROFILE_SCHEMA_VERSION
	rules.profile["saved_by_version"] = VERSION
	var payload: Dictionary = _unknown_profile_fields.duplicate(true)
	for k in rules.profile.keys():
		payload[k] = rules.profile[k]
	file.store_string(JSON.stringify(payload, "\t"))
	var write_error := file.get_error()
	file.close()
	if write_error != OK or DirAccess.rename_absolute(temp, path) != OK:
		last_save_error = "无法替换存档文件：" + path
		push_warning("Cannot replace save profile: " + path)
		return false
	last_save_error = ""
	return true

func _notification(what: int):
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_instance_valid(menu):
		_quit_game()

func _quit_game():
	if rules.phase in ["active", "extracting"]:
		_end_run(false, "退出行动")
	get_tree().quit()

func is_ahsarah_map() -> bool:
	return active_map_id == "ahsarah"

func is_jingtang_map() -> bool:
	return active_map_id == "jingtang"

func is_chengzhuang_map() -> bool:
	return active_map_id == "chengzhuang"

func is_dragon_boss_active() -> bool:
	return is_instance_valid(dragon_boss) and dragon_boss.raid_active

func active_extraction_distance() -> float:
	if not is_instance_valid(player):
		return 9999.0
	var best: float = player.position.distance_to(exit_position)
	if is_chengzhuang_map() and is_instance_valid(chengzhuang_events) and (chengzhuang_events.lock_gate_puzzled or chengzhuang_events.quest_lock_gate):
		best = minf(best, player.position.distance_to(ChengzhuangLayout.on_ground(ChengzhuangLayout.SHORTCUT_EXIT)))
	return best

func terrain_height(x: float, z: float) -> float:
	return active_layout.height(x, z)

func on_confidential_cave_warden_defeated():
	confidential_warden_slain_this_run = true
	if is_instance_valid(landscape) and landscape.has_method("refresh_dimensional_rift_visual"):
		landscape.refresh_dimensional_rift_visual(true, rules.is_ahsarah_permanently_unlocked())
	if not rules.is_ahsarah_permanently_unlocked():
		_notice("✦ 机密循音石卫已破！一线天光正后方的【次元石壁】已苏醒——靠近按 [F] 拼词开启新战场【阿萨拉堡垒】！", Color("7cf7ec"))

func unlock_ahsarah_map(source_tag: String = "dimensional_rift"):
	var newly := rules.unlock_map("ahsarah")
	if is_instance_valid(rangers):
		rangers.unlock_card("ahsarah_guard", false)
		rangers.unlock_card("haavk_corp", false)
	if is_instance_valid(landscape) and landscape.has_method("refresh_dimensional_rift_visual"):
		landscape.refresh_dimensional_rift_visual(true, true)
	_save()
	if newly:
		_notice("✦ 次元石壁开启！已永久解锁全新战场【阿萨拉堡垒】——下次返回营地主菜单即可切换出击！", Color("ffd86b"))
	elif source_tag == "dimensional_rift":
		_notice("✦ 次元石壁已与【阿萨拉堡垒】建立稳定通道，随时可在营地切换战区！", Color("7cf7ec"))

func switch_map(map_id: String, force_rebuild: bool = false) -> bool:
	var target_id := "ahsarah" if map_id == "ahsarah" else ("jingtang" if map_id == "jingtang" else ("chengzhuang" if map_id == "chengzhuang" else "yanshan"))
	if target_id == "ahsarah" and not rules.is_map_unlocked("ahsarah"):
		if is_instance_valid(menu_status):
			menu_status.text = "🔒 【阿萨拉堡垒】尚未解锁：请在烟山【机密行动】击败烟霞古洞循音石卫并开启一线天光后方「次元石壁」（或在 ⚙ 设置中打开试玩快捷开关）。"
		play_sfx("warning_lock", -12)
		return false
	if target_id == active_map_id and not force_rebuild:
		return true
	if rules.phase in ["active", "extracting"]:
		_end_run(false, "切换战区")
	if is_instance_valid(combat):
		combat.stop()
	var prev_low_q: bool = bool(landscape.low_quality) if (is_instance_valid(landscape) and "low_quality" in landscape) else false
	# Cleanly free old map's standalone stations, crates, pickups & landscape
	for st in stations:
		if is_instance_valid(st):
			st.queue_free()
	stations.clear()
	targets.clear()
	target_materials.clear()
	for cr in crate_nodes:
		if is_instance_valid(cr):
			cr.queue_free()
	crate_nodes.clear()
	for pk in pickup_nodes:
		if is_instance_valid(pk):
			pk.queue_free()
	pickup_nodes.clear()
	cached_interactables.clear()
	if is_instance_valid(landscape):
		remove_child(landscape)
		landscape.queue_free()
		landscape = null

	active_map_id = target_id
	active_layout = AhsarahLayout if target_id == "ahsarah" else (JingtangLayout if target_id == "jingtang" else (ChengzhuangLayout if target_id == "chengzhuang" else Layout))
	rules.active_map = target_id
	exit_position = active_layout.on_ground(active_layout.EXIT)

	_build_world()
	if is_instance_valid(landscape) and landscape.has_method("set_low_quality"):
		landscape.set_low_quality(prev_low_q)
	if is_instance_valid(exploration) and exploration.has_method("rebuild_for_map"):
		exploration.rebuild_for_map()
	if is_instance_valid(world_loot) and world_loot.has_method("rebuild_for_map"):
		world_loot.rebuild_for_map()
	if is_instance_valid(wildlife):
		if wildlife.has_method("set_active_map"):
			wildlife.set_active_map(target_id)
		elif wildlife.has_method("set_map_enabled"):
			wildlife.set_map_enabled(target_id == "yanshan")
	if is_instance_valid(cave_warden) and cave_warden.has_method("set_map_enabled"):
		cave_warden.set_map_enabled(target_id == "yanshan")
	if is_instance_valid(mandel_event):
		mandel_event.reset_for_run()
	if is_instance_valid(jingtang_events):
		jingtang_events.set_map_enabled(target_id == "jingtang")
	if is_instance_valid(sky_saintess):
		sky_saintess.reset_for_run()
	if is_instance_valid(chengzhuang_events):
		chengzhuang_events.set_map_enabled(target_id == "chengzhuang")
	if is_instance_valid(chengzhuang_villagers):
		chengzhuang_villagers.set_map_enabled(target_id == "chengzhuang")
	if is_instance_valid(dragon_boss):
		dragon_boss.set_map_enabled(target_id == "chengzhuang")
	if is_instance_valid(rangers) and rangers.has_method("reposition_camp_npc"):
		rangers.reposition_camp_npc()
	if is_instance_valid(camp_display_stand):
		camp_display_stand.visible = (target_id != "jingtang" and target_id != "chengzhuang")
		if target_id == "ahsarah":
			camp_display_stand.position = active_layout.on_ground(Vector3(-5.5, 0.0, 17.8))
			camp_display_stand.rotation.y = 0.55
		elif target_id == "yanshan":
			camp_display_stand.position = active_layout.on_ground(active_layout.SPAWN + Vector3(-6.8, 0.0, -3.7))
			camp_display_stand.rotation.y = 0.25
		refresh_camp_display_stand()
	if is_instance_valid(player):
		player.position = active_layout.on_ground(active_layout.SPAWN) + Vector3.UP * 0.15
		player.yaw = 0.0
		player.pitch = 0.0
	if target_id == "ahsarah" and is_instance_valid(rangers):
		rangers.unlock_card("ahsarah_guard", false)
		rangers.unlock_card("haavk_corp", false)
	if is_instance_valid(radar_title_label):
		radar_title_label.text = "N"
	if is_instance_valid(minimap):
		minimap.queue_redraw()
	selected_nav_tab = "ahsarah" if target_id == "ahsarah" else "yanshan"
	selected_landmark_id = "ahsarah_fortress" if target_id == "ahsarah" else ("jingtang_school" if target_id == "jingtang" else ("chengzhuang_port" if target_id == "chengzhuang" else "yanshan_base"))
	if is_instance_valid(war_map):
		war_map.set_theater(selected_nav_tab, false)
		war_map.select_landmark(selected_landmark_id)
	_refresh_terminal_title()
	_refresh_menu()
	return true

func _material(color: Color, unshaded = false) -> StandardMaterial3D:
	var material = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.92
	if unshaded:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material

func _mesh_box(parent: Node3D, at: Vector3, dimensions: Vector3, color: Color, collidable = false):
	var node = MeshInstance3D.new()
	var shape = BoxMesh.new()
	shape.size = dimensions
	node.mesh = shape
	node.material_override = _material(color)
	node.position = at
	parent.add_child(node)
	if collidable:
		var body = StaticBody3D.new()
		parent.add_child(body)
		body.position = at
		var collision = CollisionShape3D.new()
		var box = BoxShape3D.new()
		box.size = dimensions
		collision.shape = box
		body.add_child(collision)
	return node

func _label3d(parent: Node3D, text: String, at: Vector3, size = 60, color = CREAM):
	var label = Label3D.new()
	label.text = text
	label.font = font
	label.font_size = size
	label.pixel_size = 0.008
	label.position = at
	label.modulate = color
	label.outline_size = 9
	label.outline_modulate = Color("142421")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = false
	parent.add_child(label)
	return label

func _bounds(node: Node3D, transform_so_far = Transform3D.IDENTITY) -> AABB:
	var xf = transform_so_far * node.transform
	var result = AABB()
	if node is MeshInstance3D:
		result = xf * node.get_aabb()
	for child in node.get_children():
		if child is Node3D:
			var bound = _bounds(child, xf)
			if bound.size.length() > 0:
				result = bound if result.size.length() == 0 else result.merge(bound)
	return result

func _model(parent: Node3D, path: String, at: Vector3, height: float, angle = 0.0, physics = ""):
	if not scene_cache.has(path):
		scene_cache[path] = load(path)
	var instance = scene_cache[path].instantiate()
	var bound = _bounds(instance)
	var scale_factor = height / maxf(bound.size.y, 0.01)
	var pivot = Node3D.new()
	parent.add_child(pivot)
	pivot.position = at
	pivot.rotation.y = angle
	pivot.add_child(instance)
	instance.scale *= scale_factor
	instance.position -= Vector3(bound.get_center().x, bound.position.y, bound.get_center().z) * scale_factor
	for mesh in instance.find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if physics != "":
		Props.mesh_collision(pivot, physics)
	return pivot

func _build_dynamic_crosshair_and_scope(parent_hud: Control):
	crosshair_arms.clear()
	var arm_sizes := [Vector2(10, 2), Vector2(10, 2), Vector2(2, 10), Vector2(2, 10)]
	for i in 4:
		var cr := ColorRect.new()
		cr.size = arm_sizes[i]
		cr.color = Color(0.92, 0.99, 0.95, 0.88)
		cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent_hud.add_child(cr)
		crosshair_arms.append(cr)

	# High-magnification optical scope overlay (4x LPVO & 6x Sniper Scope!)
	scope_overlay = Control.new()
	scope_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scope_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent_hud.add_child(scope_overlay)

	# Crisp radial dark optical vignette shader around circular lens aperture
	var vig := ColorRect.new()
	vig.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
void fragment() {
	vec2 p = (UV - vec2(0.5)) * vec2(1280.0 / 720.0, 1.0);
	float r = length(p);
	float edge = smoothstep(0.415, 0.445, r);
	float ring = (1.0 - smoothstep(0.405, 0.418, r)) * smoothstep(0.392, 0.405, r);
	vec3 col = mix(vec3(0.02, 0.04, 0.05), vec3(0.18, 0.55, 0.48), ring * 0.5);
	COLOR = vec4(col, clamp(edge * 0.985 + ring * 0.35, 0.0, 1.0));
}
"""
	var smat := ShaderMaterial.new()
	smat.shader = sh
	vig.material = smat
	scope_overlay.add_child(vig)

	# Razor-sharp Mil-Dot Stadia Crosshair Lines
	var hline := ColorRect.new()
	hline.position = Vector2(360, 359)
	hline.size = Vector2(560, 2)
	hline.color = Color(0.06, 0.10, 0.12, 0.88)
	hline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scope_overlay.add_child(hline)

	var vline := ColorRect.new()
	vline.position = Vector2(639, 80)
	vline.size = Vector2(2, 560)
	vline.color = Color(0.06, 0.10, 0.12, 0.88)
	vline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scope_overlay.add_child(vline)

	# Glowing illuminated emerald center dot & bullet-drop mildot hash marks
	var cdot := ColorRect.new()
	cdot.position = Vector2(638, 358)
	cdot.size = Vector2(4, 4)
	cdot.color = Color("5ef2c8")
	cdot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scope_overlay.add_child(cdot)

	for step_i in range(1, 5):
		var dy := step_i * 34
		var tick := ColorRect.new()
		tick.position = Vector2(632 - step_i * 2, 359 + dy)
		tick.size = Vector2(16 + step_i * 4, 2)
		tick.color = Color(0.28, 0.92, 0.74, 0.75)
		tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
		scope_overlay.add_child(tick)

	scope_zoom_lbl = _text(scope_overlay, "6.0× · [滚轮/Alt] 变倍 · [Shift] 屏息稳枪", Vector2(460, 628), Vector2(360, 26), 14, MINT)
	scope_zoom_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var b_bg := ColorRect.new()
	b_bg.position = Vector2(560, 656)
	b_bg.size = Vector2(160, 6)
	b_bg.color = Color(0.10, 0.18, 0.20, 0.85)
	b_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scope_overlay.add_child(b_bg)
	scope_breath_bar = ColorRect.new()
	scope_breath_bar.position = Vector2(560, 656)
	scope_breath_bar.size = Vector2(160, 6)
	scope_breath_bar.color = MINT
	scope_breath_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scope_overlay.add_child(scope_breath_bar)
	scope_overlay.hide()

func start_shooting_range(weapon_id: String, loadout: Dictionary):
	if not is_instance_valid(shooting_range):
		return
	if is_instance_valid(ballistics):
		ballistics.clear_all()
	menu.hide()
	if is_instance_valid(gunsmith_ui):
		gunsmith_ui.hide()
	armory_panel.hide()
	settings_panel.hide()
	rules.range_trial_mode = true
	rules.range_trial_weapon = weapon_id
	rules.range_trial_loadout = loadout.duplicate(true)
	rules.combat_mode = false
	rules.phase = "active"
	feedback_left = 0.0
	if is_instance_valid(feedback_panel):
		feedback_panel.hide()
	_set_range_hud_clutter_visible(false)
	hud.show()
	shooting_range.start_range(weapon_id, loadout)
	_sync_menu_world_rendering()

func _set_range_hud_clutter_visible(show_base: bool):
	for n in [question_panel, question_label, speak_badge, cloze_label, unit_label, minimap_panel, minimap, radar_title_label]:
		if is_instance_valid(n):
			n.visible = show_base

func exit_shooting_range_to_gunsmith():
	if is_instance_valid(shooting_range):
		shooting_range.cleanup()
	if is_instance_valid(ballistics):
		ballistics.clear_all()
	_set_range_hud_clutter_visible(true)
	var back_wid: String = str(rules.range_trial_weapon) if str(rules.range_trial_weapon) != "" else str(rules.active_weapon_id(0))
	rules.range_trial_mode = false
	rules.phase = "camp"
	paused = true
	player.clear_movement_input()
	player.active = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.hide()
	menu.show()
	_sync_menu_world_rendering()
	if is_instance_valid(gunsmith_ui):
		gunsmith_ui.open_workbench(back_wid)

func _build_world():
	chengzhuang_world = null
	if active_map_id == "ahsarah":
		landscape = AhsarahWorld.new()
	elif active_map_id == "jingtang":
		landscape = JingtangWorld.new()
	elif active_map_id == "chengzhuang":
		landscape = ChengzhuangWorld.new()
		chengzhuang_world = landscape
	else:
		landscape = SliceWorld.new()
	add_child(landscape)
	landscape.setup(self)

func _add_box_collider(parent: Node3D, at: Vector3, dimensions: Vector3):
	var body := StaticBody3D.new()
	body.position = at
	parent.add_child(body)
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = dimensions
	collision.shape = box
	body.add_child(collision)
	return body

func _build_tower(at: Vector3) -> Node3D:
	var tower = Node3D.new()
	tower.name = "JiangnanWatchtower"
	tower.position = at
	# Parent to active landscape so switching to Ahsarah cleanly frees Yanshan's watchtower (zero sky ghost)!
	(landscape if is_instance_valid(landscape) else self).add_child(tower)

	var arch_glb := "res://assets/slice/v086_architecture.glb"
	var tower_mesh: Mesh = landscape._extract_mesh(arch_glb, "watchtower_jiangnan") if is_instance_valid(landscape) else null
	var timber_mat = StandardMaterial3D.new()
	timber_mat.albedo_color = Color("6b4931")
	timber_mat.albedo_texture = load("res://assets/slice/tree_bark.jpg")
	timber_mat.metallic = 0.08
	timber_mat.roughness = 0.72

	if tower_mesh != null:
		var visual := MeshInstance3D.new()
		visual.name = "WatchtowerVisual"
		visual.mesh = tower_mesh
		visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tower.add_child(visual)
		# Keep exact 4-corner leg & 3-deck physics colliders for Route C parkour & physics.gd raycasts!
		for x in [-0.9, 0.9]:
			for z in [-0.9, 0.9]:
				_add_box_collider(tower, Vector3(x, 3.5, z), Vector3(0.16, 7.0, 0.16))
		for y in [1.0, 3.44, 5.86]:
			_add_box_collider(tower, Vector3(0, y, 0), Vector3(2.1, 0.12, 2.1))
	else:
		for x in [-0.9, 0.9]:
			for z in [-0.9, 0.9]:
				var leg = _mesh_box(tower, Vector3(x, 3.5, z), Vector3(0.16, 7.0, 0.16), Color("636d61"), true)
				leg.material_override = timber_mat
		for y in [1.0, 3.44, 5.86]:
			var deck = _mesh_box(tower, Vector3(0, y, 0), Vector3(2.1, 0.12, 2.1), Color("4a5a4e"), true)
			deck.material_override = timber_mat

	# Exterior spiraling timber-and-jade parkour catwalk up to Deck 1 (1.06), Deck 2 (3.50) & Summit (5.92), all dy <= 0.63m
	var steps := [
		[Vector3(0.0, 0.56, 2.05), Vector2(1.60, 1.45)],
		[Vector3(2.05, 1.62, 0.25), Vector2(1.45, 1.55)],
		[Vector3(2.05, 2.24, -1.45), Vector2(1.45, 1.45)],
		[Vector3(0.35, 2.87, -2.05), Vector2(1.55, 1.45)],
		[Vector3(-2.05, 4.08, -0.25), Vector2(1.45, 1.55)],
		[Vector3(-2.05, 4.70, 1.45), Vector2(1.45, 1.45)],
		[Vector3(-0.35, 5.32, 2.05), Vector2(1.60, 1.45)]
	]
	var step_mat = StandardMaterial3D.new()
	step_mat.albedo_color = Color("8a5e3d")
	step_mat.albedo_texture = load("res://assets/slice/tree_bark.jpg")
	step_mat.roughness = 0.78
	step_mat.metallic = 0.04
	for st_info in steps:
		var top: Vector3 = st_info[0]
		var sz: Vector2 = st_info[1]
		var plat = _mesh_box(tower, Vector3(top.x, top.y - 0.07, top.z), Vector3(sz.x, 0.14, sz.y), Color("7c5538"), true)
		plat.material_override = step_mat
		var trim = _mesh_box(tower, Vector3(top.x, top.y - 0.16, top.z), Vector3(sz.x * 0.90, 0.08, sz.y * 0.90), Color("4b3120"))
		trim.material_override = timber_mat
		var bracket = _mesh_box(tower, Vector3(top.x * 0.56, top.y - 0.36, top.z * 0.56), Vector3(0.14, 0.54, 0.14), Color("4e3322"))
		bracket.material_override = timber_mat
	var tw_lbl = _label3d(tower, "烟山飞檐望楼 · 登顶寻宝", Vector3(0, 9.88, 0), 43, GOLD)
	tw_lbl.visibility_range_end = 44.0
	return tower

func _crate_accent(_tier: int) -> Color:
	# v0.8.0 #11: uniform blind-box accent so containers never spoil rarity before opening!
	return GOLD

func _make_crate(title: String, tier: int, at: Vector3) -> Node3D:
	var crate = Node3D.new()
	crate.position = at
	crate.set_meta("title", title)
	crate.set_meta("tier", tier)
	add_child(crate)
	var req = rules.crate_requirements(tier)
	var lock_desc = "单词+词组双关锁"
	if tier == 2:
		lock_desc = "词组+短句双关锁"
	elif tier >= 3:
		lock_desc = "词汇+词组+整句三重破译"
	var tag = "%s\n%d题 · %d%%正确率 · %s" % [title, req.minimum, roundi(req.accuracy * 100), lock_desc]
	var lbl = _label3d(crate, tag, Vector3(0, 1.75, 0), 30, _crate_accent(tier))
	lbl.pixel_size = 0.0056
	lbl.visibility_range_end = 28.0
	crate_nodes.append(crate)
	return crate

func _build_camp_display_stand():
	## v0.8.0 Camp Courtyard 4-Slot 3D Showcase Display Stand ('烟山奇珍展台')
	## Positioned on sunny east-center camp lawn facing the player courtyard; renders up to 4 pinned 3D collectibles!
	camp_display_stand = Node3D.new()
	camp_display_stand.name = "CampDisplayStand"
	camp_display_stand.position = Layout.on_ground(Layout.SPAWN + Vector3(-6.8, 0.0, -3.7))
	camp_display_stand.rotation.y = 0.62
	add_child(camp_display_stand)

	var wood_mat := StandardMaterial3D.new()
	wood_mat.albedo_color = Color("4a2e22")
	wood_mat.albedo_texture = load("res://assets/slice/tree_bark.jpg")
	wood_mat.uv1_scale = Vector3(2.4, 1.2, 1.0)
	wood_mat.roughness = 0.56
	wood_mat.metallic = 0.06

	var velvet_mat := StandardMaterial3D.new()
	velvet_mat.albedo_color = Color("18322c")
	velvet_mat.roughness = 0.92
	velvet_mat.metallic = 0.0

	var brass_mat := StandardMaterial3D.new()
	brass_mat.albedo_color = Color("d4aa58")
	brass_mat.metallic = 0.80
	brass_mat.roughness = 0.26

	# Grounded carved rosewood gallery cabinet with inset dark jade velvet backboard & brass pillars
	var base: MeshInstance3D = _mesh_box(camp_display_stand, Vector3(0, 0.42, 0), Vector3(3.12, 0.84, 0.78), Color("4a2e22"), true)
	base.material_override = wood_mat
	var plinth: MeshInstance3D = _mesh_box(camp_display_stand, Vector3(0, 0.05, 0), Vector3(3.24, 0.10, 0.88), Color("281a14"), false)
	plinth.material_override = wood_mat
	var trim_top: MeshInstance3D = _mesh_box(camp_display_stand, Vector3(0, 0.855, 0), Vector3(3.20, 0.045, 0.86), Color("d4aa58"), false)
	trim_top.material_override = brass_mat
	var backboard: MeshInstance3D = _mesh_box(camp_display_stand, Vector3(0, 1.22, -0.34), Vector3(3.12, 0.74, 0.09), Color("4a2e22"), false)
	backboard.material_override = wood_mat
	var velvet_inset: MeshInstance3D = _mesh_box(camp_display_stand, Vector3(0, 1.22, -0.29), Vector3(2.88, 0.58, 0.025), Color("18322c"), false)
	velvet_inset.material_override = velvet_mat
	for px in [-1.52, 1.52]:
		var stile: MeshInstance3D = _mesh_box(camp_display_stand, Vector3(px, 1.22, -0.32), Vector3(0.10, 0.76, 0.14), Color("4a2e22"), false)
		stile.material_override = wood_mat
		var brk: MeshInstance3D = _mesh_box(camp_display_stand, Vector3(px, 0.42, 0.39), Vector3(0.06, 0.78, 0.04), Color("d4aa58"), false)
		brk.material_override = brass_mat
	var crown: MeshInstance3D = _mesh_box(camp_display_stand, Vector3(0, 1.59, -0.33), Vector3(3.24, 0.06, 0.16), Color("d4aa58"), false)
	crown.material_override = brass_mat

	camp_display_header = _label3d(camp_display_stand, "🏆 烟山奇珍 3D 展台（最多陈列 4 件）", Vector3(0, 1.80, -0.20), 28, Color("ffd46e"))
	camp_display_header.pixel_size = 0.0052
	camp_display_header.visibility_range_end = 18.0

	# Expandable upper bogu gallery shelf (slots #5-#8 unlocked via 'display_expand' in Armory!)
	camp_display_upper_shelf = Node3D.new()
	camp_display_upper_shelf.name = "UpperGalleryShelf"
	camp_display_stand.add_child(camp_display_upper_shelf)
	var upper_board: MeshInstance3D = _mesh_box(camp_display_upper_shelf, Vector3(0, 1.56, -0.18), Vector3(3.16, 0.06, 0.48), Color("3a241b"), false)
	upper_board.material_override = wood_mat
	var upper_trim: MeshInstance3D = _mesh_box(camp_display_upper_shelf, Vector3(0, 1.595, -0.18), Vector3(3.20, 0.03, 0.52), Color("c9a252"), false)
	upper_trim.material_override = brass_mat

	camp_display_slots.clear()
	var x_offsets := [-1.08, -0.36, 0.36, 1.08]
	for i in 8:
		var is_upper: bool = i >= 4
		var col_i: int = i % 4
		var slot_root := Node3D.new()
		slot_root.position = Vector3(x_offsets[col_i], 1.61 if is_upper else 0.88, -0.14 if is_upper else 0.04)
		(camp_display_upper_shelf if is_upper else camp_display_stand).add_child(slot_root)

		var ped := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.22 if is_upper else 0.25
		cyl.bottom_radius = 0.25 if is_upper else 0.28
		cyl.height = 0.06
		ped.mesh = cyl
		ped.position.y = 0.03
		ped.material_override = wood_mat
		slot_root.add_child(ped)

		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.20 if is_upper else 0.23
		tm.outer_radius = 0.23 if is_upper else 0.26
		ring.mesh = tm
		ring.position.y = 0.062
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = Color("5a7d72")
		rmat.metallic = 0.65
		rmat.roughness = 0.28
		ring.material_override = rmat
		slot_root.add_child(ring)

		var mount := Node3D.new()
		mount.name = "RelicMount"
		mount.position.y = 0.075
		slot_root.add_child(mount)

		var plaque: Label3D = _label3d(slot_root, "空展位 #%d" % (i + 1), Vector3(0, -0.12 if is_upper else -0.18, 0.27 if is_upper else 0.39), 16 if is_upper else 18, Color("9ebdb0"))
		plaque.pixel_size = 0.0034 if is_upper else 0.0036
		plaque.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		plaque.visibility_range_end = 11.0
		camp_display_slots.append({"root": slot_root, "mount": mount, "ring": ring, "plaque": plaque})

func refresh_camp_display_stand():
	if camp_display_slots.is_empty():
		return
	var limit: int = rules.max_display_stand()
	if is_instance_valid(camp_display_upper_shelf):
		camp_display_upper_shelf.visible = limit > 4
	if is_instance_valid(camp_display_header):
		camp_display_header.position.y = 2.48 if limit > 4 else 1.80
		var stand_title := "阿萨拉奇珍 3D 展台" if active_map_id == "ahsarah" else "烟山奇珍 3D 展台"
		camp_display_header.text = "🏆 %s（最多陈列 %d 件）" % [stand_title, limit]
	var stand_titles: Array = rules.profile.get("display_stand", [])
	for i in camp_display_slots.size():
		var slot: Dictionary = camp_display_slots[i]
		var mount: Node3D = slot.mount
		var ring: MeshInstance3D = slot.ring
		var plaque: Label3D = slot.plaque
		for ch in mount.get_children():
			ch.queue_free()
		if i >= limit:
			continue
		if i < stand_titles.size():
			var title_s: String = str(stand_titles[i])
			var meta: Dictionary = Rules.catalog_meta(title_s)
			var r: int = clampi(int(meta.get("rarity", 5)), 1, Rules.MAX_RARITY)
			var r_col: Color = Rules.RARITY_COLORS[r]
			var rmat := StandardMaterial3D.new()
			rmat.albedo_color = r_col
			rmat.metallic = 0.72
			rmat.roughness = 0.22
			rmat.emission_enabled = true
			rmat.emission = r_col
			rmat.emission_energy_multiplier = 1.25 if r >= 6 else 0.75
			ring.material_override = rmat
			var mesh_3d := LootUI.build_world_loot_mesh(meta if not meta.is_empty() else title_s, r, r_col, 1.38)
			mount.add_child(mesh_3d)
			plaque.text = "%s\n%s" % [title_s, str(meta.get("en", ""))]
			plaque.modulate = r_col
		else:
			var dmat := StandardMaterial3D.new()
			dmat.albedo_color = Color("5a7d72")
			dmat.metallic = 0.45
			dmat.roughness = 0.45
			ring.material_override = dmat
			plaque.text = "空展位 #%d\n在仓库点★上展台" % (i + 1)
			plaque.modulate = Color("8aa89c")

func attach_weapon(parent: Node3D):
	var view = WeaponView.new()
	view.game = self
	parent.add_child(view)
	return view

func play_sound(id: String, volume = -16):
	if DisplayServer.get_name() == "headless":
		return
	var gain: float = float(rules.setting("sfx_volume", 1.0))
	if gain <= 0.005:
		return
	var path = "res://assets/fps/sounds/" + id + ".ogg"
	if not ResourceLoader.exists(path):
		return
	if not sound_cache.has(id):
		sound_cache[id] = load(path)
	var sound = AudioStreamPlayer.new()
	sound.stream = sound_cache[id]
	sound.volume_db = volume + linear_to_db(gain)
	add_child(sound)
	sound.finished.connect(sound.queue_free)
	sound.play()

func play_sfx(id: String, volume = -13, pitch_jitter: float = 0.0):
	if DisplayServer.get_name() == "headless":
		return
	var gain: float = float(rules.setting("sfx_volume", 1.0))
	if gain <= 0.005:
		return
	var path = "res://assets/sfx/" + id + ".wav"
	if not ResourceLoader.exists(path):
		return
	if not sfx_cache.has(id):
		sfx_cache[id] = load(path)
	var sound = AudioStreamPlayer.new()
	sound.stream = sfx_cache[id]
	sound.volume_db = volume + linear_to_db(gain)
	if pitch_jitter > 0.001:
		sound.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	add_child(sound)
	sound.finished.connect(sound.queue_free)
	sound.play()

func play_sfx_3d(id: String, world_pos: Vector3, volume_db: float = -4.0, pitch_jitter: float = 0.05, max_dist: float = 130.0):
	## True 3D spatialized sound effect (stereo panning + distance rolloff) for overhead dragon wings,
	## distant pillar landings, sky lightning strikes & hydro-breath beams!
	if DisplayServer.get_name() == "headless":
		return
	var gain: float = float(rules.setting("sfx_volume", 1.0))
	if gain <= 0.005:
		return
	var path := "res://assets/sfx/" + id + ".wav"
	if not ResourceLoader.exists(path):
		return
	if not sfx_cache.has(id):
		sfx_cache[id] = load(path)
	var s3 := AudioStreamPlayer3D.new()
	s3.stream = sfx_cache[id]
	s3.volume_db = volume_db + linear_to_db(gain)
	s3.unit_size = 18.0
	s3.max_distance = max_dist
	s3.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	if pitch_jitter > 0.001:
		s3.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	add_child(s3)
	s3.global_position = world_pos
	s3.finished.connect(s3.queue_free)
	s3.play()

func play_weapon_sfx(id: String, volume: float = -6.0, pitch_jitter: float = 0.0):
	if DisplayServer.get_name() == "headless":
		return
	var gain: float = float(rules.setting("sfx_volume", 1.0))
	if gain <= 0.005:
		return
	var path := "res://assets/sfx/weapons/" + id + ".wav"
	if not ResourceLoader.exists(path):
		path = "res://assets/sfx/weapons/" + id + ".ogg"
	if not ResourceLoader.exists(path):
		play_sfx(id, volume)
		return
	if not weapon_sfx_cache.has(path):
		weapon_sfx_cache[path] = load(path)
	var sound := AudioStreamPlayer.new()
	sound.stream = weapon_sfx_cache[path]
	sound.volume_db = volume + linear_to_db(gain)
	if pitch_jitter > 0.001:
		sound.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	add_child(sound)
	sound.finished.connect(sound.queue_free)
	sound.play()

func _exit_tree():
	if DisplayServer.get_name() != "headless":
		DisplayServer.tts_stop()
	for child in get_children():
		if child is AudioStreamPlayer or child is AudioStreamPlayer3D:
			child.stop()
			child.stream = null

func _panel(parent: Control, rect: Rect2, color = Color(0.042, 0.095, 0.118, 0.86), border = Color(0.45, 0.78, 0.65, 0.34)):
	var panel = Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style = StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	return panel

func _text(parent: Control, text: String, at: Vector2, size: Vector2, font_size = 20, color = CREAM):
	var label = Label.new()
	label.text = text
	label.position = at
	label.size = size
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func _button(parent: Control, text: String, rect: Rect2, callback: Callable, accent = false):
	var button = Button.new()
	button.text = text
	button.position = rect.position
	button.size = rect.size
	button.add_theme_font_size_override("font_size", 16)
	for style_name in ["normal", "hover", "pressed", "disabled"]:
		var style = StyleBoxFlat.new()
		style.bg_color = Color("85d8b1") if accent else Color("22383e")
		if style_name == "hover":
			style.bg_color = style.bg_color.lightened(0.12)
		if style_name == "disabled":
			style.bg_color = Color("19272d")
		style.border_color = Color(0.52, 0.85, 0.72, 0.35 if style_name != "disabled" else 0.12)
		style.set_border_width_all(1)
		style.set_corner_radius_all(6)
		button.add_theme_stylebox_override(style_name, style)
	button.add_theme_color_override("font_color", INK if accent else CREAM)
	button.add_theme_color_override("font_hover_color", INK if accent else CREAM)
	button.add_theme_color_override("font_disabled_color", Color("6f8680"))
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func _style_tactical_button(button: Button, bg: Color, border: Color, font_col: Color):
	for style_name in ["normal", "hover", "pressed", "disabled"]:
		var style = StyleBoxFlat.new()
		style.bg_color = bg
		if style_name == "hover":
			style.bg_color = bg.lightened(0.14)
		elif style_name == "pressed":
			style.bg_color = bg.darkened(0.08)
		elif style_name == "disabled":
			style.bg_color = Color("121a20")
		style.border_color = border if style_name != "disabled" else Color(0.42, 0.54, 0.60, 0.16)
		style.set_border_width_all(1)
		style.border_width_left = 3
		style.set_corner_radius_all(3)
		style.content_margin_left = 10
		style.content_margin_right = 10
		button.add_theme_stylebox_override(style_name, style)
	button.add_theme_color_override("font_color", font_col)
	button.add_theme_color_override("font_hover_color", Color("ffffff"))
	button.add_theme_color_override("font_pressed_color", font_col)
	button.add_theme_color_override("font_disabled_color", Color("5c707a"))


func _style_mech_button(button: Button, bg: Color, border: Color, font_col: Color, left_rail: Color, left_w: int = 4, align_left: bool = false):
	for style_name in ["normal", "hover", "pressed", "disabled"]:
		var style = StyleBoxFlat.new()
		style.bg_color = bg
		if style_name == "hover":
			style.bg_color = bg.lightened(0.16)
		elif style_name == "pressed":
			style.bg_color = bg.darkened(0.10)
		elif style_name == "disabled":
			style.bg_color = Color("0f151b")
		style.border_width_top = 1
		style.border_width_bottom = 1
		style.border_width_right = 1
		style.border_width_left = left_w
		style.border_color = left_rail if style_name != "disabled" else Color("2a3842")
		style.corner_radius_top_left = 2
		style.corner_radius_top_right = 3
		style.corner_radius_bottom_left = 2
		style.corner_radius_bottom_right = 3
		style.content_margin_left = 12
		style.content_margin_right = 10
		button.add_theme_stylebox_override(style_name, style)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT if align_left else HORIZONTAL_ALIGNMENT_CENTER
	button.add_theme_color_override("font_color", font_col)
	button.add_theme_color_override("font_hover_color", Color("ffffff"))
	button.add_theme_color_override("font_pressed_color", font_col)
	button.add_theme_color_override("font_disabled_color", Color("536670"))

func _build_ui():
	var canvas = CanvasLayer.new()
	add_child(canvas)
	ui = Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.theme = Theme.new()
	ui.theme.default_font = font
	canvas.add_child(ui)

	hud = Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(hud)

	# =========================================================================
	# v0.9.3 Delta Force-Inspired Ultra-Clean Minimal Tactical HUD (>70% clear view!)
	# =========================================================================

	# ZONE 1: Top-Left Ultra-Slim Transparent Telemetry Strip (Icons + Numbers only)
	_panel(hud, Rect2(14, 12, 376, 36), Color(0.035, 0.075, 0.095, 0.54), Color(0.48, 0.82, 0.68, 0.28))
	stat_label = _text(hud, "", Vector2(22, 19), Vector2(322, 22), 13, CREAM)
	stat_label.clip_text = true
	fps_label = _text(hud, "", Vector2(346, 20), Vector2(38, 20), 11, Color("9ecfc0"))
	fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	# Dynamic 1-line Objective Chip (hidden when idle; appears only when extract ready / MandelBrick / Prologue)
	objective_chip = _panel(hud, Rect2(14, 52, 336, 26), Color(0.055, 0.12, 0.11, 0.66), Color("ffd86b"))
	objective_chip_label = _text(objective_chip, "", Vector2(10, 3), Vector2(316, 20), 12, Color("ffe594"))
	objective_chip_label.clip_text = true
	objective_chip.hide()

	# Enemy / Boss Chinese Radio Voice Subtitle Toast (only appears when enemy speaks!)
	radio_panel = _panel(hud, Rect2(14, 82, 384, 52), Color(0.05, 0.08, 0.11, 0.80), Color("ffb84d"))
	radio_label = _text(radio_panel, "", Vector2(10, 4), Vector2(364, 44), 12, Color("ffe3a6"))
	radio_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	radio_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	radio_label.clip_text = false
	radio_panel.hide()

	# ZONE 2: Top-Center Sleek English Learning Strip (ONLY essential English learning cue!)
	question_panel = _panel(hud, Rect2(404, 12, 472, 86), Color(0.035, 0.088, 0.110, 0.68), Color(0.55, 0.90, 0.74, 0.45))
	question_label = _text(hud, "", Vector2(416, 14), Vector2(448, 38), 24, CREAM)
	question_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	question_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	question_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	speak_badge = _text(hud, "🔊[X]", Vector2(826, 15), Vector2(44, 18), 11, Color("8de8c0"))
	speak_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cloze_label = _text(hud, "", Vector2(416, 52), Vector2(448, 22), 14, Color("ffe08c"))
	cloze_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cloze_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cloze_label.clip_text = true
	unit_label = _text(hud, "", Vector2(416, 73), Vector2(448, 20), 11, Color("9de5c7"))
	unit_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	unit_label.clip_text = true

	# Slim unanswered-question countdown strip along bottom edge of English Learning Strip
	prompt_timer_bg = ColorRect.new()
	prompt_timer_bg.position = Vector2(408, 94)
	prompt_timer_bg.size = Vector2(464, 3)
	prompt_timer_bg.color = Color(0.10, 0.20, 0.22, 0.75)
	prompt_timer_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_timer_bg.hide()
	hud.add_child(prompt_timer_bg)
	prompt_timer_fill = ColorRect.new()
	prompt_timer_fill.position = Vector2(408, 94)
	prompt_timer_fill.size = Vector2(464, 3)
	prompt_timer_fill.color = MINT
	prompt_timer_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_timer_fill.hide()
	hud.add_child(prompt_timer_fill)

	# Threat Warning Banner (compact, only shown when actively locked on / rage hunt)
	threat_banner = _panel(hud, Rect2(460, 102, 360, 26), Color(0.42, 0.08, 0.08, 0.82), Color("ff6b6b"))
	threat_label = _text(threat_banner, "⚠ 敌方火力锁定", Vector2(8, 2), Vector2(344, 22), 13, Color("ffd6d6"))
	threat_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	threat_banner.hide()

	# ZONE 3: Top-Right Compact Translucent Radar Minimap
	minimap_panel = _panel(hud, Rect2(1112, 12, 154, 154), Color(0.035, 0.075, 0.095, 0.54), Color(0.48, 0.82, 0.68, 0.30))
	var map = MapWidget.new()
	map.game = self
	map.position = Vector2(1114, 14)
	map.size = Vector2(150, 150)
	map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(map)
	minimap = map
	radar_title_label = _text(hud, "N", Vector2(1116, 14), Vector2(146, 16), 11, MINT)
	radar_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	# ZONE 4A: Bottom-Left Minimal Vitals + Vector Stance Silhouette + Compact Bag Icon Chip
	combat_panel = _panel(hud, Rect2(14, 634, 286, 72), Color(0.035, 0.075, 0.095, 0.54), Color(0.48, 0.82, 0.68, 0.28))
	stance_widget = HudWidgets.StanceSilhouette.new()
	stance_widget.position = Vector2(8, 10)
	stance_widget.size = Vector2(46, 52)
	stance_widget.mouse_filter = Control.MOUSE_FILTER_IGNORE
	combat_panel.add_child(stance_widget)

	combat_label = _text(combat_panel, "", Vector2(62, 6), Vector2(216, 20), 13, CREAM)
	combat_label.clip_text = true

	var shield_bg = ColorRect.new()
	shield_bg.position = Vector2(62, 28)
	shield_bg.size = Vector2(214, 6)
	shield_bg.color = Color(0.10, 0.20, 0.24, 0.82)
	shield_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	combat_panel.add_child(shield_bg)
	shield_bar_fill = ColorRect.new()
	shield_bar_fill.position = Vector2(62, 28)
	shield_bar_fill.size = Vector2(214, 6)
	shield_bar_fill.color = Color("56d8ff")
	shield_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	combat_panel.add_child(shield_bar_fill)

	var hp_bg = ColorRect.new()
	hp_bg.position = Vector2(62, 37)
	hp_bg.size = Vector2(214, 8)
	hp_bg.color = Color(0.16, 0.12, 0.12, 0.82)
	hp_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	combat_panel.add_child(hp_bg)
	hp_bar_fill = ColorRect.new()
	hp_bar_fill.position = Vector2(62, 37)
	hp_bar_fill.size = Vector2(214, 8)
	hp_bar_fill.color = Color("6ae3a8")
	hp_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	combat_panel.add_child(hp_bar_fill)

	bag_label = _text(combat_panel, "", Vector2(62, 48), Vector2(216, 20), 12, GOLD)
	bag_label.clip_text = true

	# ZONE 4B: Bottom-Right Minimal Weapon Counter + 4 Vector Tactical Icon Tiles ([H][G][T][V])
	_panel(hud, Rect2(1012, 608, 254, 98), Color(0.035, 0.075, 0.095, 0.54), Color(0.48, 0.82, 0.68, 0.28))
	weapon_mode_hud_lbl = _text(hud, "[1] YS-04 · 全自动", Vector2(1012, 586), Vector2(254, 20), 12, Color("9ef5dc"))
	weapon_mode_hud_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	weapon_mode_hud_lbl.clip_text = true
	weapon_glyph = HudWidgets.WeaponGlyph.new()
	weapon_glyph.position = Vector2(1022, 616)
	weapon_glyph.size = Vector2(56, 28)
	weapon_glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(weapon_glyph)

	ammo_big_label = _text(hud, "08 / 24", Vector2(1082, 611), Vector2(174, 34), 25, CREAM)
	ammo_big_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	slot_medkit = HudWidgets.TacticalSlotIcon.new()
	slot_medkit.position = Vector2(1024, 654)
	slot_medkit.size = Vector2(52, 44)
	slot_medkit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot_medkit.configure("medkit", "H", font)
	hud.add_child(slot_medkit)

	slot_emp = HudWidgets.TacticalSlotIcon.new()
	slot_emp.position = Vector2(1084, 654)
	slot_emp.size = Vector2(52, 44)
	slot_emp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot_emp.configure("emp", "G", font)
	hud.add_child(slot_emp)

	slot_stim = HudWidgets.TacticalSlotIcon.new()
	slot_stim.position = Vector2(1144, 654)
	slot_stim.size = Vector2(52, 44)
	slot_stim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot_stim.configure("stim", "T", font)
	hud.add_child(slot_stim)

	slot_skill = HudWidgets.TacticalSlotIcon.new()
	slot_skill.position = Vector2(1204, 654)
	slot_skill.size = Vector2(52, 44)
	slot_skill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot_skill.configure("skill", "V", font)
	hud.add_child(slot_skill)

	# Subtle corner micro-hint (keeps bottom-center 100% unobstructed!)
	_text(hud, "[P]视角  [F1]战况/按键", Vector2(308, 686), Vector2(150, 18), 11, Color(0.70, 0.82, 0.78, 0.56))

	# On-Demand [F1] Tactical Intel & Keybind Drawer (houses verbose telemetry & legacy QA labels cleanly off-screen!)
	intel_overlay = Control.new()
	intel_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	intel_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(intel_overlay)
	_panel(intel_overlay, Rect2(328, 128, 624, 412), Color(0.035, 0.082, 0.102, 0.90), Color("8de8c0"))
	terminal_title_label = _text(intel_overlay, "YANSHAN · 烟山战术终端", Vector2(348, 140), Vector2(584, 24), 16, MINT)
	mission_label = _text(intel_overlay, "", Vector2(348, 168), Vector2(584, 52), 13, GOLD)
	mission_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	guide_label = _text(intel_overlay, "", Vector2(348, 224), Vector2(584, 42), 13, Color("b4d2c5"))
	guide_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ammo_label = _text(intel_overlay, "", Vector2(348, 270), Vector2(584, 66), 12, CREAM)
	skill_panel = _panel(intel_overlay, Rect2(348, 340, 284, 34), Color(0.055, 0.095, 0.112, 0.90), Color("ffd15c"))
	skill_label = _text(skill_panel, "⚡ 少羽 · [V] 天生神力 · 就绪！", Vector2(8, 3), Vector2(268, 20), 12, Color("ffd86b"))
	skill_bar_fill = ColorRect.new()
	skill_bar_fill.position = Vector2(8, 25)
	skill_bar_fill.size = Vector2(268, 4)
	skill_bar_fill.color = Color("ffd15c")
	skill_panel.add_child(skill_bar_fill)
	bag_slots_box = HFlowContainer.new()
	bag_slots_box.position = Vector2(348, 382)
	bag_slots_box.size = Vector2(584, 62)
	bag_slots_box.add_theme_constant_override("h_separation", 5)
	bag_slots_box.add_theme_constant_override("v_separation", 4)
	intel_overlay.add_child(bag_slots_box)
	var controls_help: Label = _text(intel_overlay,
		"快捷按键：[WASD]移动  [Shift]冲刺  [Space]跳  [C]蹲  [Z/Ctrl]趴  [Q/E]探头  [P/F5]1P/3P视角\n[1/2]枪刀  [R]换弹  [V]游侠技能  [F]交互  [X]听英语  [B]背包  [I]3D检视  [H/G/T]医疗/烟雾/能量  [F6]画质  [F1]收起",
		Vector2(348, 456), Vector2(584, 68), 12, Color("9ec4b5"))
	controls_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intel_overlay.hide()

	# Center Prompts & Tactical Reticles (compact & only visible when active!)
	feedback_panel = _panel(hud, Rect2(330, 536, 620, 64), Color(0.04, 0.10, 0.12, 0.84), Color(0.55, 0.88, 0.72, 0.45))
	feedback_panel.hide()
	feedback_label = _text(hud, "", Vector2(342, 540), Vector2(596, 56), 15, MINT)
	feedback_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	feedback_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	feedback_label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	feedback_label.clip_text = true

	interaction_panel = _panel(hud, Rect2(416, 610, 448, 34), Color(0.04, 0.09, 0.11, 0.78), Color(0.95, 0.82, 0.48, 0.50))
	interaction_label = _text(interaction_panel, "", Vector2(8, 2), Vector2(432, 30), 15, GOLD)
	interaction_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interaction_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	interaction_panel.hide()

	crosshair_label = _text(hud, "+", Vector2(622, 338), Vector2(36, 42), 26, Color(0.92, 0.98, 0.94, 0.85))
	crosshair_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_build_dynamic_crosshair_and_scope(hud)

	hitmarker_label = _text(hud, "×", Vector2(616, 332), Vector2(48, 48), 34, MINT)
	hitmarker_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hitmarker_label.hide()

	screen_flash = ColorRect.new()
	screen_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen_flash.color = Color(0.4, 1, 0.7, 0)
	screen_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(screen_flash)

	# =========================================================================
	# v0.9.6 MODERNIZED GUNMETAL MECHANICAL COMMAND SCREEN (Left 1/5 Rail + Right 4/5 HD 3D Map!)
	# =========================================================================
	menu = Control.new()
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(menu)

	# Deep carbon-steel command backdrop behind everything
	var veil = ColorRect.new()
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.color = Color("060a0e")
	menu.add_child(veil)

	# RIGHT 4/5 (x=268..1280): Ultra-HD 3D Tactical Relief War-Table & 3D Volumetric Beacons!
	war_map = WarMap3D.new()
	menu.add_child(war_map)
	war_map.setup(self, Rect2(268, 0, 1012, 720))
	war_map.landmark_selected.connect(_on_war_map_landmark_selected)

	# LEFT 1/5 GUNMETAL TACTICAL COMMAND RAIL (x=0..268, width=268px ≈ 20.9%)
	var sidebar := Panel.new()
	sidebar.position = Vector2(0, 0)
	sidebar.size = Vector2(268, 720)
	var sb_style := StyleBoxFlat.new()
	sb_style.bg_color = Color("090f15")
	sb_style.border_width_right = 2
	sb_style.border_color = Color("283e4a")
	sidebar.add_theme_stylebox_override("panel", sb_style)
	menu.add_child(sidebar)

	# Firearm-receiver inspired brand plate at top of Left Rail
	var brand_plate := Panel.new()
	brand_plate.position = Vector2(0, 0)
	brand_plate.size = Vector2(266, 70)
	var bp_st := StyleBoxFlat.new()
	bp_st.bg_color = Color("0e1720")
	bp_st.border_width_bottom = 1
	bp_st.border_color = Color("243844")
	brand_plate.add_theme_stylebox_override("panel", bp_st)
	sidebar.add_child(brand_plate)

	sidebar_brand_rail = ColorRect.new()
	sidebar_brand_rail.position = Vector2(0, 0)
	sidebar_brand_rail.size = Vector2(266, 3)
	sidebar_brand_rail.color = Color("3ef0b4")
	sidebar_brand_rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brand_plate.add_child(sidebar_brand_rail)

	var sys_ver_lbl: Label = _text(brand_plate, "YANSHAN // v" + VERSION, Vector2(14, 8), Vector2(152, 14), 10, Color("6ca0ad"))
	sys_ver_lbl.clip_text = true
	menu_title = _text(brand_plate, "烟山行动", Vector2(14, 24), Vector2(148, 30), 22, Color("f4fffa"))
	menu_title.clip_text = true
	_text(brand_plate, "TACTICAL WORD OPS", Vector2(14, 52), Vector2(148, 14), 10, Color("ffb84d"))

	settings_button = _button(brand_plate, "⚙", Rect2(170, 18, 38, 34), func():
		armory_panel.hide()
		settings_panel.visible = not settings_panel.visible
		if settings_panel.visible:
			_sync_settings_ui()
	)
	settings_button.add_theme_font_size_override("font_size", 15)
	settings_button.tooltip_text = "舒适、音量、视角与试玩设置"
	_style_mech_button(settings_button, Color("142029"), Color("324b58"), Color("d8eef6"), Color("4b7485"), 2)
	var quit_btn: Button = _button(brand_plate, "退出", Rect2(212, 18, 44, 34), _quit_game)
	quit_btn.add_theme_font_size_override("font_size", 12)
	_style_mech_button(quit_btn, Color("201518"), Color("58343a"), Color("f0b4b4"), Color("9e444a"), 2)

	# Section 01: Primary Mode & Theater Rail (Top-to-Bottom: 剧情模式 / 烟山行动 / 阿萨拉行动)
	_text(sidebar, "01 // 作战战区 · THEATER", Vector2(14, 78), Vector2(240, 16), 11, Color("6d9aa8"))

	nav_story_btn = _button(sidebar, "00 // 剧情模式", Rect2(12, 98, 242, 44), func():
		_select_nav_theater("story")
	)
	nav_story_btn.add_theme_font_size_override("font_size", 14)

	map_yanshan_btn = _button(sidebar, "01 // 烟山行动", Rect2(12, 148, 242, 44), func():
		_select_nav_theater("yanshan")
	)
	map_yanshan_btn.add_theme_font_size_override("font_size", 14)

	map_ahsarah_btn = _button(sidebar, "02 // 阿萨拉行动", Rect2(12, 198, 242, 44), func():
		_select_nav_theater("ahsarah")
	)
	map_ahsarah_btn.add_theme_font_size_override("font_size", 14)

	# Section 02: Vocabulary Scope & Daily Review
	var div1 := ColorRect.new()
	div1.position = Vector2(12, 250)
	div1.size = Vector2(242, 1)
	div1.color = Color("1f323d")
	sidebar.add_child(div1)

	_text(sidebar, "02 // 词库与复测 · VOCAB", Vector2(14, 258), Vector2(240, 16), 11, Color("6d9aa8"))
	unit_picker = OptionButton.new()
	unit_picker.position = Vector2(12, 278)
	unit_picker.size = Vector2(242, 30)
	unit_picker.add_theme_font_size_override("font_size", 12)
	unit_picker.add_item("全部单元 · %d 条词汇" % words.size())
	for i in range(1, 9):
		unit_picker.add_item("Unit " + str(i))
	var up_st := StyleBoxFlat.new()
	up_st.bg_color = Color("101a22")
	up_st.border_color = Color("2d4756")
	up_st.set_border_width_all(1)
	up_st.border_width_left = 3
	up_st.set_corner_radius_all(2)
	unit_picker.add_theme_stylebox_override("normal", up_st)
	unit_picker.add_theme_stylebox_override("hover", up_st)
	sidebar.add_child(unit_picker)

	include_extra = CheckBox.new()
	include_extra.text = "含拓展词与专名"
	include_extra.position = Vector2(12, 312)
	include_extra.button_pressed = true
	include_extra.add_theme_font_size_override("font_size", 12)
	include_extra.add_theme_color_override("font_color", Color("b8d0dc"))
	sidebar.add_child(include_extra)
	unit_picker.item_selected.connect(func(_index): _refresh_progress())
	include_extra.toggled.connect(func(_on): _refresh_progress())

	retest_button = _button(sidebar, "无提示复测", Rect2(12, 342, 242, 28), _open_retest)
	retest_button.add_theme_font_size_override("font_size", 12)

	# Section 03: Camp Archives & Mechanical Armory (Featuring Standalone ◆ 角色小传!)
	var div2 := ColorRect.new()
	div2.position = Vector2(12, 378)
	div2.size = Vector2(242, 1)
	div2.color = Color("1f323d")
	sidebar.add_child(div2)

	_text(sidebar, "03 // 干员与军械 · ARMORY", Vector2(14, 386), Vector2(240, 16), 11, Color("6d9aa8"))

	lore_codex_button = _button(sidebar, "◆ 角色小传 · 全阵营档案", Rect2(12, 406, 242, 38), func():
		armory_panel.hide()
		settings_panel.hide()
		if is_instance_valid(lore_codex):
			lore_codex.open()
	)
	lore_codex_button.add_theme_font_size_override("font_size", 13)
	_style_mech_button(lore_codex_button, Color("11292e"), Color("346c74"), Color("e8fff8"), Color("3ef0b4"), 4, true)

	warehouse_button = _button(sidebar, "仓库 · 0", Rect2(12, 450, 118, 32), func():
		if is_instance_valid(loot_ui):
			armory_panel.hide()
			settings_panel.hide()
			loot_ui.open_warehouse()
	)
	warehouse_button.add_theme_font_size_override("font_size", 12)
	_style_mech_button(warehouse_button, Color("1e1c14"), Color("4a4228"), Color("ffe8a8"), Color("f0b844"), 3)

	var armory_btn: Button = _button(sidebar, "⚙ 3D改枪台", Rect2(136, 450, 118, 32), func():
		settings_panel.hide()
		armory_panel.hide()
		if is_instance_valid(gunsmith_ui):
			gunsmith_ui.open_workbench()
	)
	armory_btn.add_theme_font_size_override("font_size", 12)
	_style_mech_button(armory_btn, Color("102c28"), Color("389882"), Color("e8fff6"), Color("46f2bc"), 3, true)

	compendium_button = _button(sidebar, "奇珍·成就", Rect2(12, 488, 118, 32), func():
		if is_instance_valid(loot_ui):
			armory_panel.hide()
			settings_panel.hide()
			loot_ui.open_compendium()
	)
	compendium_button.add_theme_font_size_override("font_size", 12)
	_style_mech_button(compendium_button, Color("131f28"), Color("324c5c"), Color("d8eef6"), Color("6ea6bd"), 3)

	var supply_btn: Button = _button(sidebar, "战备补给", Rect2(136, 488, 118, 32), func():
		settings_panel.hide()
		armory_panel.visible = not armory_panel.visible
	)
	supply_btn.add_theme_font_size_override("font_size", 12)
	_style_mech_button(supply_btn, Color("131f28"), Color("324c5c"), Color("d8eef6"), Color("6ea6bd"), 3)

	review_button = _button(sidebar, "本局错词", Rect2(12, 344, 242, 28), _show_review)
	review_button.add_theme_font_size_override("font_size", 12)
	_style_mech_button(review_button, Color("241818"), Color("5a3636"), Color("ffd4d4"), Color("e86464"), 3)
	review_button.hide()

	# Recessed Gunmetal Telemetry Plate on Left Rail Bottom (y=528..668)
	var tele_box := Panel.new()
	tele_box.position = Vector2(12, 528)
	tele_box.size = Vector2(242, 138)
	var tb_s := StyleBoxFlat.new()
	tb_s.bg_color = Color("0c131a")
	tb_s.border_color = Color("1f323d")
	tb_s.set_border_width_all(1)
	tb_s.border_width_left = 2
	tb_s.set_corner_radius_all(2)
	tele_box.add_theme_stylebox_override("panel", tb_s)
	sidebar.add_child(tele_box)

	_text(tele_box, "SYS // 干员遥测", Vector2(10, 6), Vector2(128, 16), 10, Color("5a8494"))
	sidebar_slot_badge = _button(tele_box, "存档槽 1 ▾", Rect2(146, 4, 88, 20), func():
		armory_panel.hide()
		settings_panel.show()
		_sync_settings_ui()
	)
	sidebar_slot_badge.add_theme_font_size_override("font_size", 10)
	sidebar_slot_badge.tooltip_text = "点击打开设置切换 3 个独立本地存档槽位"
	_style_mech_button(sidebar_slot_badge, Color("13242c"), Color("355e6c"), Color("8de8c0"), Color("3ef0b4"), 2)
	for st_n in ["normal", "hover", "pressed", "disabled"]:
		var sbox := sidebar_slot_badge.get_theme_stylebox(st_n)
		if sbox is StyleBoxFlat:
			sbox.content_margin_top = 1
			sbox.content_margin_bottom = 1
			sbox.content_margin_left = 6
			sbox.content_margin_right = 6
	menu_finance = _text(tele_box, "", Vector2(10, 34), Vector2(222, 54), 11, Color("f6ce78"))
	menu_finance.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_status = _text(tele_box, "", Vector2(10, 92), Vector2(222, 42), 10, Color("86a8b2"))
	menu_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	abandon_button = _button(sidebar, "✕ 放弃本局", Rect2(12, 674, 242, 34), func(): _end_run(false, "放弃本局"))
	_style_mech_button(abandon_button, Color("3c1618"), Color("9e383c"), Color("ffe4e4"), Color("ff5c5c"), 4)
	abandon_button.hide()

	# v0.10.0 FLOATING RANGER DEPLOYMENT SELECTOR BAR ABOVE DEPLOYMENT CONSOLE (x=288..1260, y=504..546)
	deploy_ranger_bar = Panel.new()
	deploy_ranger_bar.position = Vector2(288, 504)
	deploy_ranger_bar.size = Vector2(972, 42)
	var drb_st := StyleBoxFlat.new()
	drb_st.bg_color = Color(0.032, 0.056, 0.072, 0.92)
	drb_st.border_color = Color("2d4756")
	drb_st.set_border_width_all(1)
	drb_st.border_width_left = 3
	drb_st.set_corner_radius_all(3)
	deploy_ranger_bar.add_theme_stylebox_override("panel", drb_st)
	menu.add_child(deploy_ranger_bar)

	_text(deploy_ranger_bar, "游侠出战编队 //", Vector2(14, 11), Vector2(114, 20), 12, Color("86b6c4"))
	deploy_ranger_buttons.clear()
	var ranger_bar_defs := [
		["shaoyu", 132, 134],
		["qinghe", 272, 152],
		["zhuying", 430, 152],
	]
	for rd in ranger_bar_defs:
		var r_id: String = str(rd[0])
		var rx: int = int(rd[1])
		var rw: int = int(rd[2])
		var rb: Button = _button(deploy_ranger_bar, r_id, Rect2(rx, 6, rw, 30), func():
			if is_instance_valid(rangers):
				var ok: bool = rangers.select_ranger(r_id, true)
				var r_meta: Dictionary = Rangers.RANGERS.get(r_id, {})
				if is_instance_valid(menu_status):
					if ok:
						menu_status.text = "✦ 已切换出战游侠：【%s · %s】" % [str(r_meta.get("name", r_id)), str(r_meta.get("title", ""))]
					else:
						menu_status.text = "🔒 需名望 %d 解锁【%s】（可在 ⚙ 设置开启游侠试玩开关）" % [int(r_meta.get("reputation_req", 600)), str(r_meta.get("name", r_id))]
				_refresh_menu()
		)
		rb.add_theme_font_size_override("font_size", 12)
		deploy_ranger_buttons[r_id] = rb

	deploy_ranger_info_lbl = _text(deploy_ranger_bar, "", Vector2(592, 11), Vector2(368, 20), 11, Color("b4d8cf"))
	deploy_ranger_info_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	deploy_ranger_info_lbl.clip_text = true

	# FLOATING GUNMETAL TACTICAL DEPLOYMENT CONSOLE OVER BOTTOM OF 3D WAR MAP (x=288..1260, y=552..706)
	deploy_drawer = Panel.new()
	deploy_drawer.position = Vector2(288, 552)
	deploy_drawer.size = Vector2(972, 154)
	var dd_st := StyleBoxFlat.new()
	dd_st.bg_color = Color(0.032, 0.052, 0.068, 0.92)
	dd_st.border_color = Color("2d4756")
	dd_st.set_border_width_all(1)
	dd_st.set_corner_radius_all(3)
	deploy_drawer.add_theme_stylebox_override("panel", dd_st)
	menu.add_child(deploy_drawer)

	deploy_accent_rail = ColorRect.new()
	deploy_accent_rail.position = Vector2(0, 0)
	deploy_accent_rail.size = Vector2(972, 3)
	deploy_accent_rail.color = Color("3ef0b4")
	deploy_accent_rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	deploy_drawer.add_child(deploy_accent_rail)

	deploy_title_lbl = _text(deploy_drawer, "◈ SEC-01A // 烟山基地 · 江南山地搜撤战区", Vector2(20, 12), Vector2(640, 26), 18, Color("f6fffa"))
	deploy_status_lbl = _text(deploy_drawer, "STATUS: READY // 15M · 3 CAMPS", Vector2(666, 15), Vector2(286, 20), 11, Color("5ef0bc"))
	deploy_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	menu_summary = _text(deploy_drawer, "", Vector2(20, 40), Vector2(932, 48), 12, Color("cbdce4"))
	menu_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_summary.clip_text = false

	prologue_button = _button(deploy_drawer, "▶ 启动序章 · 烟山初行 [推荐首玩 · 5–8分钟]", Rect2(20, 96, 460, 44), func():
		try_menu_deploy(false, "prologue")
	)
	prologue_button.add_theme_font_size_override("font_size", 15)
	_style_mech_button(prologue_button, Color("164a3e"), Color("48c9a0"), Color("f6fffb"), Color("5ff5c4"), 5)

	story_deploy_normal_btn = _button(deploy_drawer, "▶ 直接部署：烟山普通行动 [15分·3营]", Rect2(492, 96, 336, 44), func():
		selected_nav_tab = "yanshan"
		selected_landmark_id = "yanshan_base"
		rules.set_setting("last_nav_tab", "yanshan")
		if active_map_id != "yanshan":
			switch_map("yanshan")
		try_menu_deploy(true, "normal")
	)
	story_deploy_normal_btn.add_theme_font_size_override("font_size", 14)
	_style_mech_button(story_deploy_normal_btn, Color("155644"), Color("3ef0b4"), Color("f4fffa"), Color("5ff8c6"), 5)
	story_deploy_normal_btn.hide()

	start_button = _button(deploy_drawer, "▶ 部署：普通行动 [15分·3营]", Rect2(20, 96, 304, 44), func():
		var in_active: bool = rules.phase in ["active", "extracting"]
		try_menu_deploy(rules.combat_mode if in_active else true, rules.operation_tier if in_active else "normal")
	, true)
	start_button.add_theme_font_size_override("font_size", 15)
	_style_mech_button(start_button, Color("155644"), Color("3ef0b4"), Color("f4fffa"), Color("5ff8c6"), 5)

	confidential_button = _button(deploy_drawer, "⚡ 机密行动 [20分·3营]", Rect2(336, 96, 256, 44), func(): try_menu_deploy(true, "confidential"))
	confidential_button.add_theme_font_size_override("font_size", 15)
	_style_mech_button(confidential_button, Color("5a2e10"), Color("d88a32"), Color("fff2d4"), Color("ffb238"), 5)

	extreme_button = _button(deploy_drawer, "🔥 极限 [45分·5营·真龙]", Rect2(440, 96, 224, 44), func(): try_menu_deploy(true, "extreme"))
	extreme_button.add_theme_font_size_override("font_size", 14)
	_style_mech_button(extreme_button, Color("5c121e"), Color("ff4c68"), Color("fff4f6"), Color("ff6e82"), 5)
	extreme_button.hide()

	practice_button = _button(deploy_drawer, "⌖ 自由靶场 [无敌训练]", Rect2(604, 96, 214, 44), func(): try_menu_deploy(false, "normal"))
	practice_button.add_theme_font_size_override("font_size", 14)
	_style_mech_button(practice_button, Color("15232d"), Color("3e6072"), Color("d8eef6"), Color("6ca8c2"), 4)

	deploy_back_btn = _button(deploy_drawer, "↩ 返回已开放作战据点", Rect2(20, 96, 336, 44), func():
		if selected_nav_tab == "ahsarah" and not rules.is_map_unlocked("ahsarah"):
			armory_panel.hide()
			settings_panel.show()
			_sync_settings_ui()
		elif selected_nav_tab == "story":
			if is_instance_valid(war_map):
				war_map.select_landmark("story_ch1")
		elif selected_nav_tab == "ahsarah":
			if is_instance_valid(war_map):
				war_map.select_landmark("ahsarah_fortress")
		else:
			if is_instance_valid(war_map):
				war_map.select_landmark("yanshan_base")
	)
	deploy_back_btn.add_theme_font_size_override("font_size", 14)
	_style_mech_button(deploy_back_btn, Color("162630"), Color("4a7488"), Color("eefaff"), Color("78c0d8"), 4)
	deploy_back_btn.hide()

	# Comfort, Audio, Sensitivity, Strict Review & 3-Slot Local Save Drawer (Right side of Menu/Pause)
	settings_panel = Control.new()
	settings_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	settings_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(settings_panel)
	_panel(settings_panel, Rect2(624, 30, 580, 662), Color(0.038, 0.082, 0.102, 0.97), Color("8de8c0"))
	_text(settings_panel, "⚙ 舒适、音量与本地多存档设置", Vector2(652, 48), Vector2(420, 34), 22, MINT)
	_button(settings_panel, "收起", Rect2(1118, 46, 64, 34), func(): settings_panel.hide())

	setting_shake_cb = CheckBox.new()
	setting_shake_cb.text = "减震动 / 关闭镜头震动（降低晕动，保留清晰文字与命中提示）"
	setting_shake_cb.position = Vector2(652, 90)
	setting_shake_cb.size = Vector2(526, 26)
	setting_shake_cb.add_theme_font_size_override("font_size", 13)
	setting_shake_cb.toggled.connect(func(on: bool):
		rules.set_setting("reduce_screen_shake", on)
		_save()
	)
	settings_panel.add_child(setting_shake_cb)

	setting_tp_cb = CheckBox.new()
	setting_tp_cb.text = "默认第三人称越肩视角（局内可随时按 [P]/[F5] 秒切 1P/3P）"
	setting_tp_cb.position = Vector2(652, 118)
	setting_tp_cb.size = Vector2(526, 26)
	setting_tp_cb.add_theme_font_size_override("font_size", 13)
	setting_tp_cb.toggled.connect(func(on: bool):
		rules.set_setting("default_third_person", on)
		if is_instance_valid(player):
			player.set_third_person(on, true)
		_save()
	)
	settings_panel.add_child(setting_tp_cb)

	setting_sfx_lbl = _text(settings_panel, "枪械与环境音效音量：100%", Vector2(652, 150), Vector2(520, 22), 13, CREAM)
	setting_sfx_slider = HSlider.new()
	setting_sfx_slider.position = Vector2(652, 172)
	setting_sfx_slider.size = Vector2(520, 22)
	setting_sfx_slider.min_value = 0.0
	setting_sfx_slider.max_value = 1.0
	setting_sfx_slider.step = 0.05
	setting_sfx_slider.value = 1.0
	setting_sfx_slider.value_changed.connect(func(v: float):
		rules.set_setting("sfx_volume", v)
		setting_sfx_lbl.text = "枪械与环境音效音量：%d%%" % roundi(v * 100.0)
		_save()
	)
	settings_panel.add_child(setting_sfx_slider)

	setting_voice_lbl = _text(settings_panel, "英语语音读音音量：100%", Vector2(652, 200), Vector2(356, 22), 13, MINT)
	_button(settings_panel, "🔊 试听英语读音", Rect2(1022, 196, 150, 28), func(): speak_english("Dragon Boat Festival"))
	setting_voice_slider = HSlider.new()
	setting_voice_slider.position = Vector2(652, 226)
	setting_voice_slider.size = Vector2(520, 22)
	setting_voice_slider.min_value = 0.0
	setting_voice_slider.max_value = 1.0
	setting_voice_slider.step = 0.05
	setting_voice_slider.value = 1.0
	setting_voice_slider.value_changed.connect(func(v: float):
		rules.set_setting("voice_volume", v)
		setting_voice_lbl.text = "英语语音读音音量：%d%%" % roundi(v * 100.0)
		_save()
	)
	settings_panel.add_child(setting_voice_slider)

	setting_cn_voice_lbl = _text(settings_panel, "阵营与首领中文配音音量：100%", Vector2(652, 254), Vector2(356, 22), 13, GOLD)
	_button(settings_panel, "🎙 试听中文配音", Rect2(1022, 250, 150, 28), func():
		play_cn_voice("reis_01" if is_ahsarah_map() else "over_02", 6.0, true, false)
	)
	setting_cn_voice_slider = HSlider.new()
	setting_cn_voice_slider.position = Vector2(652, 280)
	setting_cn_voice_slider.size = Vector2(520, 22)
	setting_cn_voice_slider.min_value = 0.0
	setting_cn_voice_slider.max_value = 1.0
	setting_cn_voice_slider.step = 0.05
	setting_cn_voice_slider.value = 1.0
	setting_cn_voice_slider.value_changed.connect(func(v: float):
		rules.set_setting("cn_voice_volume", v)
		setting_cn_voice_lbl.text = "阵营与首领中文配音音量：%d%%" % roundi(v * 100.0)
		_save()
	)
	settings_panel.add_child(setting_cn_voice_slider)

	setting_sens_lbl = _text(settings_panel, "鼠标视角灵敏度：1.00x", Vector2(652, 308), Vector2(520, 22), 13, GOLD)
	setting_sens_slider = HSlider.new()
	setting_sens_slider.position = Vector2(652, 330)
	setting_sens_slider.size = Vector2(520, 22)
	setting_sens_slider.min_value = 0.4
	setting_sens_slider.max_value = 2.2
	setting_sens_slider.step = 0.05
	setting_sens_slider.value = 1.0
	setting_sens_slider.value_changed.connect(func(v: float):
		rules.set_setting("mouse_sensitivity", v)
		setting_sens_lbl.text = "鼠标视角灵敏度：%.2fx" % v
		_save()
	)
	settings_panel.add_child(setting_sens_slider)

	setting_strict_cb = CheckBox.new()
	setting_strict_cb.text = "严格今日到期复习门禁（跨单元全词库必做，切单元不可跳过）"
	setting_strict_cb.position = Vector2(652, 360)
	setting_strict_cb.size = Vector2(526, 26)
	setting_strict_cb.add_theme_font_size_override("font_size", 13)
	setting_strict_cb.toggled.connect(func(on: bool):
		rules.set_setting("strict_daily_review", on)
		_save()
		_refresh_progress()
	)
	settings_panel.add_child(setting_strict_cb)

	setting_autospeak_cb = CheckBox.new()
	setting_autospeak_cb.text = "开镜瞄准与遇敌切题时自动先播报英文读音（推荐开启 · 音形义联动）"
	setting_autospeak_cb.position = Vector2(652, 388)
	setting_autospeak_cb.size = Vector2(526, 26)
	setting_autospeak_cb.add_theme_font_size_override("font_size", 13)
	setting_autospeak_cb.toggled.connect(func(on: bool):
		rules.set_setting("auto_speak_on_switch", on)
		_save()
	)
	settings_panel.add_child(setting_autospeak_cb)

	setting_ahsarah_unlock_cb = CheckBox.new()
	setting_ahsarah_unlock_cb.text = "试玩快捷开关：直接解锁【阿萨拉堡垒】战区（家长/试玩体验用）"
	setting_ahsarah_unlock_cb.position = Vector2(652, 414)
	setting_ahsarah_unlock_cb.size = Vector2(526, 24)
	setting_ahsarah_unlock_cb.add_theme_font_size_override("font_size", 13)
	setting_ahsarah_unlock_cb.toggled.connect(func(on: bool):
		rules.set_setting("unlock_ahsarah_preview", on)
		_save()
		if not on and active_map_id == "ahsarah" and not rules.is_ahsarah_permanently_unlocked():
			switch_map("yanshan")
		elif on and selected_nav_tab == "ahsarah" and active_map_id != "ahsarah":
			switch_map("ahsarah")
		else:
			_refresh_menu()
	)
	settings_panel.add_child(setting_ahsarah_unlock_cb)

	setting_rangers_unlock_cb = CheckBox.new()
	setting_rangers_unlock_cb.text = "试玩快捷开关：直接解锁全部已实装游侠【苏青禾 / 竹影】（家长/试玩体验用）"
	setting_rangers_unlock_cb.position = Vector2(652, 440)
	setting_rangers_unlock_cb.size = Vector2(526, 24)
	setting_rangers_unlock_cb.add_theme_font_size_override("font_size", 13)
	setting_rangers_unlock_cb.toggled.connect(func(on: bool):
		rules.set_setting("unlock_rangers_preview", on)
		rules.ensure_ranger_profile()
		apply_active_ranger_visuals()
		_save()
		_refresh_menu()
	)
	settings_panel.add_child(setting_rangers_unlock_cb)

	# v0.9.9.6: 3 Independent Local Save Slots Switcher (Slot 1 = legacy-compatible main save)
	var slot_div := ColorRect.new()
	slot_div.position = Vector2(652, 470)
	slot_div.size = Vector2(524, 1)
	slot_div.color = Color("2b4a56")
	settings_panel.add_child(slot_div)

	_text(settings_panel, "🗂 本地多存档槽位（3 槽完全独立 · 家庭双人轮流游玩互不干扰）", Vector2(652, 476), Vector2(526, 20), 13, GOLD)
	save_slot_buttons.clear()
	for s_i in range(1, SAVE_SLOT_COUNT + 1):
		var sb: Button = _button(settings_panel, "存档槽 %d" % s_i, Rect2(652 + (s_i - 1) * 178, 502, 168, 54), switch_save_slot.bind(s_i))
		sb.add_theme_font_size_override("font_size", 12)
		save_slot_buttons.append(sb)
	save_slot_info_label = _text(settings_panel, "当前使用：存档槽 1（主档 · 自动兼容全部历史旧档与升级前安全备份）", Vector2(652, 562), Vector2(526, 22), 12, Color("9ef5dc"))

	var set_note: Label = _text(settings_panel,
		"说明：\n• 局内按 [P]/[F5] 秒切 1P/3P 视角；按 [F1] 开关完整战况与按键表。\n• 英语读音拥有最高优先级，播报单词时自动压低敌方中文喊话。\n• 低配核显可按 [F6] 关闭实时阴影，或使用「低负载启动.cmd」/「核显目标机复测.cmd」。",
		Vector2(652, 588), Vector2(526, 94), 12, Color("9ec4b5"))
	set_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	settings_panel.hide()

	armory_panel = Control.new()
	armory_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	armory_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(armory_panel)
	_panel(armory_panel, Rect2(634, 56, 560, 608), Color(0.038, 0.082, 0.102, 0.97), Color(0.46, 0.80, 0.66, 0.42))
	_text(armory_panel, "战备仓库与改装", Vector2(662, 134), Vector2(374, 35), 24, MINT)
	armory_progress = _text(armory_panel, "", Vector2(662, 176), Vector2(500, 24), 15, GOLD)
	_button(armory_panel, "收起", Rect2(1104, 86, 64, 36), func(): armory_panel.hide())
	sell_button = _button(armory_panel, "出售仓库物资", Rect2(658, 204, 512, 42), _sell, true)

	var shop_scroll := ScrollContainer.new()
	shop_scroll.position = Vector2(656, 256)
	shop_scroll.size = Vector2(522, 396)
	armory_panel.add_child(shop_scroll)
	var shop_grid := GridContainer.new()
	shop_grid.columns = 3
	shop_grid.add_theme_constant_override("h_separation", 8)
	shop_grid.add_theme_constant_override("v_separation", 8)
	shop_scroll.add_child(shop_grid)

	for idx in Rules.GUNSMITH_ORDER.size():
		var id: String = Rules.GUNSMITH_ORDER[idx]
		var btn: Button = _button(shop_grid, "", Rect2(0, 0, 162, 48), _buy.bind(id))
		btn.custom_minimum_size = Vector2(162, 48)
		btn.add_theme_font_size_override("font_size", 12)
		shop_buttons[id] = btn
	armory_panel.hide()

	gunsmith_ui = GunsmithUI.new()
	gunsmith_ui.game = self
	ui.add_child(gunsmith_ui)

	# Review Overlay
	review_overlay = Control.new()
	review_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(review_overlay)
	var shade = ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.02, 0.04, 0.04, 0.92)
	review_overlay.add_child(shade)
	_panel(review_overlay, Rect2(190, 80, 900, 560))
	_text(review_overlay, "本局错词复盘 · 点击单词可听标准发音", Vector2(220, 103), Vector2(680, 44), 27, MINT)
	_button(review_overlay, "返回营地", Rect2(942, 105, 112, 40), func(): review_overlay.hide())
	review_text = RichTextLabel.new()
	review_text.position = Vector2(220, 170)
	review_text.size = Vector2(830, 430)
	review_text.add_theme_font_size_override("normal_font_size", 22)
	review_text.bbcode_enabled = true
	review_text.meta_clicked.connect(func(meta): speak_english(str(meta)))
	review_overlay.add_child(review_text)
	review_overlay.hide()
	hud.hide()

func _show_review():
	var lines = []
	for word in wrong_words:
		var line := "[url=%s][color=#8de8c0]🔊 %s[/color][/url]  —  %s\n[color=#a9c4b6]Unit %d · 课本第 %d 页[/color]" % [word.english, word.english, word.chinese, word.unit, word.textbook_page]
		var cloze := cloze_for_word(str(word.get("id", "")))
		if not cloze.is_empty():
			line += "\n[color=#ffe08c]例句：%s（%s · p.%d）[/color]" % [cloze.english, cloze.chinese, int(cloze.textbook_page)]
		lines.append(line + "\n")
	review_text.text = "\n".join(lines) if not lines.is_empty() else "本局还没有错词，表现非常棒！"
	review_text.scroll_to_line(0)
	review_overlay.show()

func _warehouse_total_value() -> int:
	var sum = 0
	for item in rules.profile.warehouse:
		sum += int(item.get("value", 0))
	return sum

func _sync_settings_ui():
	var st: Dictionary = rules.ensure_settings()
	if is_instance_valid(setting_shake_cb):
		setting_shake_cb.set_pressed_no_signal(bool(st.get("reduce_screen_shake", false)))
	if is_instance_valid(setting_strict_cb):
		setting_strict_cb.set_pressed_no_signal(bool(st.get("strict_daily_review", true)))
	if is_instance_valid(setting_autospeak_cb):
		setting_autospeak_cb.set_pressed_no_signal(bool(st.get("auto_speak_on_switch", true)))
	if is_instance_valid(setting_ahsarah_unlock_cb):
		setting_ahsarah_unlock_cb.set_pressed_no_signal(bool(st.get("unlock_ahsarah_preview", false)))
	if is_instance_valid(setting_rangers_unlock_cb):
		setting_rangers_unlock_cb.set_pressed_no_signal(bool(st.get("unlock_rangers_preview", false)))
	if is_instance_valid(setting_tp_cb):
		setting_tp_cb.set_pressed_no_signal(bool(st.get("default_third_person", false)))
	if is_instance_valid(setting_sfx_slider):
		var sv: float = float(st.get("sfx_volume", 1.0))
		setting_sfx_slider.set_value_no_signal(sv)
		setting_sfx_lbl.text = "枪械与环境音效音量：%d%%" % roundi(sv * 100.0)
	if is_instance_valid(setting_voice_slider):
		var vv: float = float(st.get("voice_volume", 1.0))
		setting_voice_slider.set_value_no_signal(vv)
		setting_voice_lbl.text = "英语语音读音音量：%d%%" % roundi(vv * 100.0)
	if is_instance_valid(setting_cn_voice_slider):
		var cv: float = float(st.get("cn_voice_volume", 1.0))
		setting_cn_voice_slider.set_value_no_signal(cv)
		setting_cn_voice_lbl.text = "阵营与首领中文配音音量：%d%%" % roundi(cv * 100.0)
	if is_instance_valid(setting_sens_slider):
		var ms: float = float(st.get("mouse_sensitivity", 1.0))
		setting_sens_slider.set_value_no_signal(ms)
		setting_sens_lbl.text = "鼠标视角灵敏度：%.2fx" % ms
	_refresh_save_slot_ui()

func _refresh_save_slot_ui():
	var in_run: bool = rules.phase in ["active", "extracting"]
	if is_instance_valid(sidebar_slot_badge):
		sidebar_slot_badge.text = "存档槽 %d ▾" % active_save_slot
		sidebar_slot_badge.disabled = in_run
	for i in save_slot_buttons.size():
		var s_idx: int = i + 1
		var btn: Button = save_slot_buttons[i]
		if not is_instance_valid(btn):
			continue
		var sm := get_save_slot_summary(s_idx)
		var is_cur := (s_idx == active_save_slot)
		var head := ("★ 槽位 %d (当前)" if is_cur else ("槽位 %d (主档)" if s_idx == 1 else "槽位 %d")) % s_idx
		btn.text = "%s\n%s" % [head, str(sm.label)]
		btn.disabled = in_run
		btn.tooltip_text = "行动结束后可切换" if in_run else ("当前激活槽位：" + str(sm.path) if is_cur else "点击切换到槽位 %d（%s）" % [s_idx, str(sm.label)])
		if is_cur:
			_style_mech_button(btn, Color("164a3e"), Color("48c9a0"), Color("f6fffb"), Color("5ff5c4"), 4)
		else:
			_style_mech_button(btn, Color("121e26"), Color("2f4a58"), Color("cde2ec"), Color("5a8496"), 3)
	if is_instance_valid(save_slot_info_label):
		var note := "主档 · 自动兼容历史旧档" if active_save_slot == 1 else "独立槽位 · 与主档完全隔离"
		if profile_backup_failed:
			save_slot_info_label.text = "⚠ 存档槽 %d 只读保护中：升级前备份失败，原旧档未被覆盖！" % active_save_slot
			save_slot_info_label.add_theme_color_override("font_color", Color("ff8080"))
		else:
			save_slot_info_label.text = "当前激活：存档槽 %d（%s）%s" % [active_save_slot, note, " · 行动中暂不可切换" if in_run else ""]
			save_slot_info_label.add_theme_color_override("font_color", Color("9ef5dc"))

func _pending_retest() -> Array:
	if bool(rules.setting("strict_daily_review", true)):
		return rules.learning.pending(words + sentences, 0, true)
	return rules.learning.pending(words + sentences, unit_picker.selected, include_extra.button_pressed)

func reset_review_unlock_cycle():
	review_unlock_cleared_ids.clear()

func record_review_unlock_progress(term_id: String):
	if term_id != "":
		review_unlock_cleared_ids[term_id] = true

func review_unlock_remaining() -> int:
	## v0.9.9.7: Caps every unlock review session at DAILY_REVIEW_UNLOCK_CAP (13 words max)
	## so returning after a multi-day break never forces 100+ words before playing!
	## Remaining overdue backlog stays intact in SRS for gameplay & subsequent unlock batches.
	var total_due := _pending_retest().size()
	if total_due <= 0:
		return 0
	var cap_left := maxi(0, Rules.DAILY_REVIEW_UNLOCK_CAP - review_unlock_cleared_ids.size())
	return mini(total_due, cap_left)

func daily_review_required() -> bool:
	return (rules.phase not in ["active", "extracting"]) and review_unlock_remaining() > 0

func try_menu_deploy(as_combat: bool, op_tier: String = "normal") -> bool:
	var same_active_run: bool = (rules.phase in ["active", "extracting"]) and (bool(rules.combat_mode) == bool(as_combat)) and (rules.operation_tier == op_tier)
	if same_active_run:
		start_action(as_combat, op_tier)
		return true
	if op_tier == "prologue":
		# First-time players can always enter the standalone Prologue directly from a clean save!
		if not bool(rules.profile.get("prologue_completed", false)) or review_unlock_remaining() == 0:
			start_prologue_chapter(true)
			return true
	var need_unlock := review_unlock_remaining()
	if need_unlock > 0:
		var total_due := _pending_retest().size()
		var scope_note := "（全词库严格模式）" if bool(rules.setting("strict_daily_review", true)) else "（当前单元范围）"
		if total_due > need_unlock:
			menu_status.text = "🔒 请先完成本次解锁复习%s（还需 %d 题 · 每次上限 %d 题 / 总积压 %d 题），通过后立即解锁！" % [scope_note, need_unlock, Rules.DAILY_REVIEW_UNLOCK_CAP, total_due]
		else:
			menu_status.text = "🔒 请先完成今日到期复习%s（剩 %d 题），全部通过后自动解锁出击！" % [scope_note, need_unlock]
		play_sfx("warning_lock", -12)
		_open_retest()
		return false
	if op_tier == "prologue":
		start_prologue_chapter(true)
		return true
	var target_lm := _current_landmark_meta()
	var target_map := str(target_lm.get("map_id", active_map_id))
	if target_map == "jingtang" and active_map_id != "jingtang":
		switch_map("jingtang")
	elif target_map == "chengzhuang" and active_map_id != "chengzhuang":
		switch_map("chengzhuang")
	elif target_map == "yanshan" and active_map_id != "yanshan":
		switch_map("yanshan")
	elif target_map == "ahsarah" and active_map_id != "ahsarah":
		switch_map("ahsarah")
	if active_map_id == "jingtang" and (not as_combat or op_tier != "confidential"):
		if is_instance_valid(menu_status):
			menu_status.text = "🔒 【鲸塘中心小学】难度较高，目前仅开放【机密行动】（无普通模式）！"
		play_sfx("warning_lock", -12)
		return false
	if op_tier == "extreme" and active_map_id != "chengzhuang":
		if is_instance_valid(menu_status):
			menu_status.text = "🔒 【极限行动（45分钟）】目前率先在「SEC-01C 诚庄村河港」开放！"
		play_sfx("warning_lock", -12)
		return false
	start_action(as_combat, op_tier)
	return true

func start_prologue_chapter(auto_briefing: bool = true):
	if active_map_id != "yanshan":
		switch_map("yanshan")
	start_action(false, "prologue")
	if is_instance_valid(prologue):
		prologue.start_prologue(auto_briefing)

func _open_retest():
	if rules.phase not in ["active", "extracting"]:
		var todo := _pending_retest()
		if not todo.is_empty():
			var need_unlock := review_unlock_remaining()
			var batch_limit: int = need_unlock if need_unlock > 0 else Rules.DAILY_REVIEW_UNLOCK_CAP
			cipher_terminal.open_retest(todo.slice(0, mini(todo.size(), batch_limit)))

func _apply_initial_menu_selection():
	## v0.9.9.4: Clean new saves open straight onto '00 // 剧情模式' with one-click Prologue deploy;
	## returning players automatically resume their last chosen theater!
	var is_fresh: bool = (not bool(rules.profile.get("prologue_completed", false))) and int(rules.profile.get("runs", 0)) == 0
	if is_fresh:
		selected_nav_tab = "story"
		selected_landmark_id = "story_ch1"
	else:
		var saved_tab := str(rules.setting("last_nav_tab", ""))
		if saved_tab == "ahsarah" and rules.is_map_unlocked("ahsarah"):
			selected_nav_tab = "ahsarah"
			selected_landmark_id = "ahsarah_fortress"
			if active_map_id != "ahsarah":
				switch_map("ahsarah")
		elif saved_tab == "story":
			selected_nav_tab = "story"
			selected_landmark_id = "story_ch1"
		else:
			selected_nav_tab = "yanshan"
			selected_landmark_id = "yanshan_base"
	if is_instance_valid(war_map):
		war_map.set_theater(selected_nav_tab, false)
		war_map.select_landmark(selected_landmark_id)

func _select_nav_theater(tab: String):
	if rules.phase in ["active", "extracting"]:
		return
	armory_panel.hide()
	settings_panel.hide()
	selected_nav_tab = tab
	rules.set_setting("last_nav_tab", tab)
	if not (qa_mode and profile_path_override == ""):
		_save()
	if tab == "story":
		selected_landmark_id = "story_ch1"
		if is_instance_valid(war_map):
			war_map.set_theater("story", false)
		play_sfx("weapon_change", -15)
		_refresh_menu()
	elif tab == "yanshan":
		selected_landmark_id = "yanshan_base"
		if active_map_id != "yanshan":
			switch_map("yanshan")
		else:
			if is_instance_valid(war_map):
				war_map.set_theater("yanshan", false)
			_refresh_menu()
		play_sfx("weapon_change", -14)
	elif tab == "ahsarah":
		selected_landmark_id = "ahsarah_fortress"
		if rules.is_map_unlocked("ahsarah"):
			if active_map_id != "ahsarah":
				switch_map("ahsarah")
			else:
				if is_instance_valid(war_map):
					war_map.set_theater("ahsarah", false)
				_refresh_menu()
			play_sfx("cipher_unlock", -13)
		else:
			# Still show the grand 3D Desert Diorama & unlock instructions so players can preview Ahsarah!
			if is_instance_valid(war_map):
				war_map.set_theater("ahsarah", false)
			play_sfx("warning_lock", -13)
			_refresh_menu()


func _on_war_map_landmark_selected(landmark_id: String, lm: Dictionary):
	selected_landmark_id = landmark_id
	var in_run: bool = rules.phase in ["active", "extracting"]
	if not in_run and bool(lm.get("open", false)):
		var lm_map := str(lm.get("map_id", ""))
		if lm_map in ["yanshan", "jingtang", "chengzhuang", "ahsarah"] and lm_map != active_map_id and rules.is_map_unlocked(lm_map):
			switch_map(lm_map)
			play_sfx("weapon_change", -16)
			return
	play_sfx("weapon_change", -16)
	_refresh_menu()


func _current_landmark_meta() -> Dictionary:
	var list: Array = WarMap3D.LANDMARKS.get(selected_nav_tab, [])
	for lm in list:
		if str(lm["id"]) == selected_landmark_id:
			return lm
	return list[0] if not list.is_empty() else {}


func _refresh_progress():
	var pending := _pending_retest().size()
	var need_unlock := review_unlock_remaining()
	var in_run: bool = rules.phase in ["active", "extracting"]
	var blocked_by_review: bool = (not in_run) and need_unlock > 0
	var strict_on: bool = bool(rules.setting("strict_daily_review", true))
	if is_instance_valid(prologue_button):
		var done_p: bool = bool(rules.profile.get("prologue_completed", false))
		if done_p:
			prologue_button.text = "🔒 重温序章 · 烟山初行" if blocked_by_review else "✓ 重温序章：烟山初行 [望稻亭失联信标]"
		else:
			prologue_button.text = "▶ 启动序章：烟山初行 [推荐首玩 · 5–8分钟]"
	if blocked_by_review:
		if pending > need_unlock:
			retest_button.text = "🔒 解锁复习（还需 %d/%d · 积压 %d）" % [need_unlock, Rules.DAILY_REVIEW_UNLOCK_CAP, pending]
		else:
			retest_button.text = "🔒 今日到期复习（%s剩 %d 题）" % ["全词库" if strict_on else "本单元", need_unlock]
		_style_mech_button(retest_button, Color("482c10"), Color("d89a3c"), Color("fff0c8"), Color("ffc84a"), 4)
		start_button.text = "🔒 普通行动"
		confidential_button.text = "🔒 机密行动"
		practice_button.text = "🔒 自由靶场"
	else:
		if pending == 0:
			retest_button.text = "今日到期复测 · 0 题待练 ✓"
		else:
			retest_button.text = "✓ 已解锁 · 可选续练（余 %d 题）" % pending
		_style_mech_button(retest_button, Color("101b24"), Color("2c4452"), Color("9ebcc8"), Color("467282"), 3)
		start_button.text = ("▶ 继续%s" % rules.mode_label()) if in_run else "▶ 部署：普通行动 [15分·3营]"
		confidential_button.text = "⚡ 机密行动 [20分·3营]"
		practice_button.text = "⌖ 自由靶场 [无敌训练]"
	retest_button.disabled = pending == 0 or in_run
	var ranger_tag := ""
	if is_instance_valid(rangers):
		var ar: Dictionary = rangers.active_ranger()
		ranger_tag = "游侠·%s · 名望 %d（%s）\n" % [str(ar.name), rangers.reputation(), rangers.reputation_rank()]
	menu_finance.text = "%s词汇 %d/%d · 句型 %d/%d · 到期 %d\n货币 %d · 奖励券 %d" % [
		ranger_tag,
		rules.learning.mastered_count(words), words.size(), rules.learning.mastered_count(sentences),
		sentences.size(), pending, rules.profile.coins, rules.profile.points
	]

func apply_active_ranger_visuals():
	var rid := "shaoyu"
	if is_instance_valid(rangers):
		rid = rangers.active_ranger_id()
	else:
		rules.ensure_ranger_profile()
		rid = str(rules.profile.get("active_ranger", "shaoyu"))
	if is_instance_valid(player):
		if is_instance_valid(player.player_body) and player.player_body.has_method("set_ranger"):
			player.player_body.set_ranger(rid)
		if is_instance_valid(player.weapon_view) and player.weapon_view.has_method("refresh_ranger_sleeves"):
			player.weapon_view.refresh_ranger_sleeves()
	_update_ranger_skill_hud()
	_refresh_deploy_ranger_bar()

func _refresh_deploy_ranger_bar():
	if not is_instance_valid(deploy_ranger_bar) or not is_instance_valid(rangers):
		return
	var in_run: bool = rules.phase in ["active", "extracting"]
	var cur_id: String = rangers.active_ranger_id()
	var icons := {"shaoyu": "⚡", "qinghe": "🌿", "zhuying": "🗡"}
	for rid in deploy_ranger_buttons:
		var btn: Button = deploy_ranger_buttons[rid]
		if not is_instance_valid(btn):
			continue
		var r: Dictionary = Rangers.RANGERS.get(rid, {})
		var unlocked: bool = rangers.is_ranger_unlocked(rid)
		var is_cur: bool = (rid == cur_id)
		var ic: String = str(icons.get(rid, "◈"))
		if is_cur:
			btn.text = "★ %s %s" % [ic, str(r.name)]
		elif unlocked:
			btn.text = "%s %s · %s" % [ic, str(r.name), str(r.title).left(2)]
		else:
			btn.text = "🔒 %s (%d名望)" % [str(r.name), int(r.reputation_req)]
		btn.disabled = in_run
		btn.tooltip_text = "%s（%s）\n[V] %s：%s\n被动：%s" % [
			str(r.name), str(r.title), str(r.skill_name), str(r.skill_desc), str(r.passive_desc)
		]
		var acc: Color = r.get("accent", MINT)
		if is_cur:
			_style_mech_button(btn, acc.darkened(0.76), acc, Color("f6fffb"), acc.lightened(0.18), 4)
		elif unlocked:
			_style_mech_button(btn, Color("111d25"), Color("2e4c5a"), Color("d4e8f0"), acc.darkened(0.20), 3)
		else:
			_style_mech_button(btn, Color("0f1419"), Color("2b3942"), Color("7f949e"), Color("42545e"), 2)
	if is_instance_valid(deploy_ranger_info_lbl):
		var ar: Dictionary = rangers.active_ranger()
		var short_map := {
			"shaoyu": "[V] 天生神力 · 7.8m 震地击倒1.5s · 冷却30s",
			"qinghe": "[V] 青囊脉冲 · +40血/+35盾/瞬满弹匣/6s疾装 · 本草+35%",
			"zhuying": "[V] 竹影轻身 · 5.5s无声/+28%移速/石卫2.2m · 降噪55%",
		}
		deploy_ranger_info_lbl.text = str(short_map.get(cur_id, "[V] " + str(ar.skill_name)))
		var acc_c: Color = ar.get("accent", MINT)
		deploy_ranger_info_lbl.add_theme_color_override("font_color", acc_c.lightened(0.20))

func _refresh_menu(result = ""):
	_refresh_progress()
	_refresh_deploy_ranger_bar()
	var collected = rules.profile.collection.size()
	var total_collectibles = Rules.total_collectible_count()
	var ach_cnt: int = int(achievements.unlocked_count()) if is_instance_valid(achievements) else 0
	compendium_button.text = "奇珍·成就(%d)" % ach_cnt
	compendium_button.tooltip_text = "高阶奇珍 %d/%d · 成就与枪械挂件" % [collected, total_collectibles]
	if is_instance_valid(lore_codex_button) and is_instance_valid(lore_codex):
		var char_unlocked: int = lore_codex.unlocked_characters_count()
		var char_total: int = LoreCodexUI.DOSSIERS.size()
		var lc: Dictionary = lore_codex.total_chapter_counts()
		lore_codex_button.text = "◆ 角色小传（人物 %d/%d · 卷 %d/%d）" % [char_unlocked, char_total, int(lc.unlocked), int(lc.total)]
	var wh_count = rules.profile.warehouse.size()
	if is_instance_valid(warehouse_button):
		warehouse_button.text = "仓库 · %d" % wh_count
		warehouse_button.disabled = rules.phase in ["active", "extracting"]
	menu_title.text = result if result != "" else ("阿萨拉堡垒" if selected_nav_tab == "ahsarah" else ("剧情模式" if selected_nav_tab == "story" else "烟山行动"))

	var in_run: bool = rules.phase in ["active", "extracting"]
	var ah_unlocked: bool = rules.is_map_unlocked("ahsarah")
	var lm: Dictionary = _current_landmark_meta()
	var lm_id: String = str(lm.get("id", "yanshan_base"))
	var lm_open: bool = bool(lm.get("open", true))
	var ah_locked_preview: bool = (selected_nav_tab == "ahsarah" and lm_id == "ahsarah_fortress" and not ah_unlocked)

	var rail_col := Color("3ef0b4")
	if selected_nav_tab == "ahsarah":
		rail_col = Color("ffb238") if ah_unlocked else Color("8c7450")
	elif selected_nav_tab == "story":
		rail_col = Color("ffd76a")
	if is_instance_valid(sidebar_brand_rail):
		sidebar_brand_rail.color = rail_col
	if is_instance_valid(deploy_accent_rail):
		deploy_accent_rail.color = rail_col if (lm_open and not ah_locked_preview) else Color("688290")

	if is_instance_valid(deploy_title_lbl):
		var code_tag := str(lm.get("code", "SEC-01"))
		if in_run:
			deploy_title_lbl.text = "⏸ ACTIVE // %s · 行动暂停中" % rules.mode_label()
			deploy_title_lbl.add_theme_color_override("font_color", Color("ffd86b"))
		elif result != "":
			deploy_title_lbl.text = "◆ DEBRIEF // " + result
			deploy_title_lbl.add_theme_color_override("font_color", Color("ffd86b"))
		elif ah_locked_preview:
			deploy_title_lbl.text = "🔒 SEC-02A // 阿萨拉堡垒 · 尚未解锁"
			deploy_title_lbl.add_theme_color_override("font_color", Color("ffb84d"))
		else:
			deploy_title_lbl.text = "◈ %s // %s  ·  %s" % [code_tag, str(lm.get("title", "烟山基地")), str(lm.get("subtitle", ""))]
			var acc: Color = lm.get("accent", MINT)
			deploy_title_lbl.add_theme_color_override("font_color", acc.lightened(0.22))

	if is_instance_valid(deploy_status_lbl):
		if in_run:
			deploy_status_lbl.text = "STATUS: PAUSED // IN OPERATION"
			deploy_status_lbl.add_theme_color_override("font_color", Color("ffd86b"))
		elif ah_locked_preview or not lm_open:
			deploy_status_lbl.text = "STATUS: LOCKED // SECTOR STANDBY"
			deploy_status_lbl.add_theme_color_override("font_color", Color("8fa6b2"))
		elif selected_nav_tab == "story":
			deploy_status_lbl.text = "STATUS: ONLINE // STORY BRIEF"
			deploy_status_lbl.add_theme_color_override("font_color", Color("ffd76a"))
		else:
			deploy_status_lbl.text = "STATUS: DEPLOY READY // 3 CAMPS"
			deploy_status_lbl.add_theme_color_override("font_color", rail_col)

	if result == "":
		if ah_locked_preview:
			menu_summary.text = "🔒 【阿萨拉堡垒】尚未解锁：在烟山【机密行动】击败烟霞古洞循音石卫并开启「次元石壁」即可永久解锁！\n（家长或体验试玩也可点击下方按钮，在 ⚙ 设置中打开「阿萨拉试玩快捷开关」直接体验。）"
		else:
			menu_summary.text = str(lm.get("desc", ""))
		menu_status.text = "学习统计区分「独立答对」与「提示/练习」，真实反映掌握进度。"
		if profile_read_failed or profile_backup_failed or last_save_error != "":
			menu_summary.text = "⚠ 存档保护提醒：" + (last_save_error if last_save_error != "" else "存档读取或升级备份异常，已开启只读保护，原文件未被覆盖。") + "\n" + menu_summary.text
			menu_status.text = "⚠ 只读保护：" + (last_save_error if last_save_error != "" else "请检查存档目录权限。")
	_refresh_save_slot_ui()

	var unlocked_cnt: int = rules.unlocked_warehouse_count()
	var unlocked_val: int = rules.unlocked_warehouse_value()
	var locked_cnt: int = rules.locked_warehouse_count()
	sell_button.text = "出售未锁物资（%d件·%d币 | 已锁%d件）" % [unlocked_cnt, unlocked_val, locked_cnt]
	sell_button.disabled = unlocked_cnt == 0 or in_run

	var eq_optic: String = rules.active_optic()
	var eq_muzzle: String = rules.active_muzzle()
	var eq_grip: String = rules.active_grip()
	armory_progress.text = "等级 %d · %d/120 XP · 大红 %d 件 · 荣誉金杯 %d 座" % [
		rules.level(), rules.profile.xp % 120, rules.profile.red_extracted, int(rules.profile.get("trophies", 0))
	]

	for id in shop_buttons:
		var item = Rules.ITEMS[id]
		var slot = str(item.get("slot", ""))
		var is_mod: bool = slot in ["optic", "muzzle", "grip"]
		var is_rep: bool = id in Rules.REPEATABLE_ITEMS
		var owned = id in rules.profile.owned
		var equipped_now: bool = is_mod and ((slot == "optic" and eq_optic == id) or (slot == "muzzle" and eq_muzzle == id) or (slot == "grip" and eq_grip == id))
		var prereq_missing = (id == "magazine2" and not ("magazine" in rules.profile.owned))
		var suffix = ""
		if id == "reward_point":
			suffix = "%d币兑" % item.cost
		elif id == "honor_trophy":
			var tr_n: int = int(rules.profile.get("trophies", 0))
			suffix = ("已藏%d·%d币" % [tr_n, item.cost]) if tr_n > 0 else ("%d币" % item.cost)
		elif equipped_now:
			suffix = "已装配"
		elif owned and is_mod:
			suffix = "点换装"
		elif owned:
			suffix = "已装备"
		elif prereq_missing:
			suffix = "先扩容I"
		else:
			suffix = "%d币" % item.cost
		shop_buttons[id].text = "%s\n%s" % [item.title.split(" · ")[0], suffix]
		shop_buttons[id].tooltip_text = item.title
		var can_click: bool = false
		if is_rep:
			can_click = not in_run and rules.profile.coins >= item.cost
		elif owned and is_mod:
			can_click = not in_run
		else:
			can_click = not in_run and not owned and not prereq_missing and rules.profile.coins >= item.cost
		shop_buttons[id].disabled = not can_click

	# Toggle deployment drawer action buttons cleanly by state (Pause vs Story vs Confidential-Only Jingtang vs 3-Tier Chengzhuang vs Standard Base)
	var show_story_play: bool = (not in_run) and selected_nav_tab == "story" and lm_open
	var show_combat_deploy: bool = in_run or ((selected_nav_tab != "story") and lm_open and (not ah_locked_preview))
	var show_locked_back: bool = (not in_run) and (not show_story_play) and (not show_combat_deploy)
	var is_conf_only: bool = (not in_run) and bool(lm.get("confidential_only", false))
	var supports_ext: bool = (not in_run) and bool(lm.get("supports_extreme", false))

	if is_conf_only and is_instance_valid(deploy_status_lbl):
		deploy_status_lbl.text = "STATUS: CONFIDENTIAL ONLY // WORD PARTY RAID"
		deploy_status_lbl.add_theme_color_override("font_color", Color("ff9e4a"))
	elif supports_ext and is_instance_valid(deploy_status_lbl):
		deploy_status_lbl.text = "STATUS: 3-TIER PORT // 20·30·45m"
		deploy_status_lbl.add_theme_color_override("font_color", Color("5ef5e8"))

	if in_run:
		start_button.text = "▶ 继续%s" % rules.mode_label()
		start_button.position = Vector2(20, 96)
		start_button.size = Vector2(316, 44)
	elif supports_ext:
		start_button.text = "🔒 常规" if daily_review_required() else "▶ 常规 [20分·3营]"
		start_button.position = Vector2(20, 96)
		start_button.size = Vector2(198, 44)
	else:
		start_button.text = "🔒 普通行动" if daily_review_required() else "▶ 部署：普通行动 [15分·3营]"
		start_button.position = Vector2(20, 96)
		start_button.size = Vector2(304, 44)
	start_button.visible = in_run or (show_combat_deploy and not is_conf_only)
	if is_instance_valid(confidential_button):
		confidential_button.visible = show_combat_deploy and (not in_run)
		if is_conf_only:
			confidential_button.position = Vector2(20, 96)
			confidential_button.size = Vector2(540, 44)
			confidential_button.text = "🔒 机密行动（请先完成今日复习）" if daily_review_required() else "⚡ 部署：机密行动 [20分 · 鲸塘单词派对大副本]"
		elif supports_ext:
			confidential_button.position = Vector2(226, 96)
			confidential_button.size = Vector2(206, 44)
			confidential_button.text = "🔒 机密" if daily_review_required() else "⚡ 机密 [30分·4营]"
		else:
			confidential_button.position = Vector2(336, 96)
			confidential_button.size = Vector2(256, 44)
			confidential_button.text = "🔒 机密行动" if daily_review_required() else "⚡ 机密行动 [20分·3营]"
	if is_instance_valid(extreme_button):
		extreme_button.visible = show_combat_deploy and (not in_run) and supports_ext
		extreme_button.text = "🔒 极限" if daily_review_required() else "🔥 极限 [45分·5营·真龙]"
	practice_button.visible = show_combat_deploy and (not in_run) and (not is_conf_only)
	if supports_ext:
		practice_button.position = Vector2(672, 96)
		practice_button.size = Vector2(146, 44)
		practice_button.text = "⌖ 自由靶场"
	else:
		practice_button.position = Vector2(604, 96)
		practice_button.size = Vector2(214, 44)
		practice_button.text = "⌖ 自由靶场 [无敌训练]"
	if is_instance_valid(prologue_button):
		prologue_button.visible = show_story_play
	if is_instance_valid(story_deploy_normal_btn):
		var show_story_next: bool = show_story_play and bool(rules.profile.get("prologue_completed", false))
		story_deploy_normal_btn.visible = show_story_next
		if show_story_next:
			story_deploy_normal_btn.text = ("🔒 先完成今日复习 → 解锁普通行动" if daily_review_required() else "▶ 直接部署：烟山普通行动 [15分·3营]")
	if is_instance_valid(deploy_back_btn):
		deploy_back_btn.visible = show_locked_back
		if ah_locked_preview:
			deploy_back_btn.text = "⚙ 打开设置 · 开启阿萨拉试玩开关"
		else:
			deploy_back_btn.text = "↩ 返回已开放作战据点"
	abandon_button.visible = in_run
	unit_picker.disabled = in_run
	include_extra.disabled = unit_picker.disabled

	# Style Left 1/5 Gunmetal Sector Navigation Plates (00 剧情模式 / 01 烟山行动 / 02 阿萨拉行动)
	if is_instance_valid(nav_story_btn):
		nav_story_btn.disabled = in_run
		var sel_s := (selected_nav_tab == "story")
		nav_story_btn.text = ("▶ 00 // 剧情模式" if sel_s else "   00 // 剧情模式")
		_style_mech_button(
			nav_story_btn,
			Color("282414") if sel_s else Color("0f1820"),
			Color("c8a448") if sel_s else Color("243844"),
			Color("fff8dc") if sel_s else Color("9db4c0"),
			Color("ffd76a") if sel_s else Color("344d5c"),
			5 if sel_s else 3,
			true
		)
	if is_instance_valid(map_yanshan_btn) and is_instance_valid(map_ahsarah_btn):
		map_yanshan_btn.disabled = in_run
		map_ahsarah_btn.disabled = in_run
		var sel_y := (selected_nav_tab == "yanshan")
		var sel_a := (selected_nav_tab == "ahsarah")
		map_yanshan_btn.text = ("▶ 01 // 烟山行动" if sel_y else "   01 // 烟山行动")
		if ah_unlocked:
			map_ahsarah_btn.text = ("▶ 02 // 阿萨拉行动" if sel_a else "   02 // 阿萨拉行动")
		else:
			map_ahsarah_btn.text = ("▶ 02 // 🔒 阿萨拉行动" if sel_a else "   02 // 🔒 阿萨拉行动")
		_style_mech_button(
			map_yanshan_btn,
			Color("11342c") if sel_y else Color("0f1820"),
			Color("3ef0b4") if sel_y else Color("243844"),
			Color("f4fffa") if sel_y else Color("9db4c0"),
			Color("3ef0b4") if sel_y else Color("344d5c"),
			5 if sel_y else 3,
			true
		)
		_style_mech_button(
			map_ahsarah_btn,
			Color("3c2410") if sel_a else (Color("1a1610") if ah_unlocked else Color("11161b")),
			Color("ffb238") if sel_a else (Color("8a6632") if ah_unlocked else Color("34424c")),
			Color("fff4d6") if sel_a else (Color("e0c292") if ah_unlocked else Color("7e929c")),
			Color("ffb238") if sel_a else (Color("c88c38") if ah_unlocked else Color("4c5c66")),
			5 if sel_a else 3,
			true
		)
	if is_instance_valid(war_map):
		war_map.refresh_unlock_states()

func _sell():
	var value = rules.sell_all()
	if value > 0:
		play_sfx("cipher_unlock", -12)
	_save()
	refresh_camp_display_stand()
	_refresh_menu()
	var kept_locked: int = rules.locked_warehouse_count()
	menu_status.text = "已出售全部未锁物资，获得 +%d 枚货币！%s" % [value, ("（%d 件🔒锁存珍宝已安全保留）" % kept_locked) if kept_locked > 0 else ""]

func _buy(id: String):
	var item = Rules.ITEMS.get(id, {})
	var slot = str(item.get("slot", ""))
	if not (id in Rules.REPEATABLE_ITEMS) and id in rules.profile.owned and slot in ["optic", "muzzle", "grip"]:
		if rules.equip_attachment(slot, id):
			play_sfx("weapon_change", -12)
			_save()
			_refresh_menu()
			var now_eq: bool = rules.profile["equipped"].get(slot, "") == id
			menu_status.text = ("已装配配件：" if now_eq else "已卸下配件：") + item.title
		return
	if rules.purchase(id):
		play_sfx("loot_epic" if (id in Rules.REPEATABLE_ITEMS or id == "display_expand" or id == "safebox_upgrade") else "cipher_unlock", -11)
		_save()
		if id == "display_expand":
			refresh_camp_display_stand()
		_refresh_menu()
		menu_status.text = "已解锁装备：" + item.title
		if id == "reward_point":
			menu_status.text += "（线下奖励可与爸爸妈妈核对兑现！）"
		elif id == "honor_trophy":
			menu_status.text = "🏆 荣获【烟山荣誉金杯】！（累计收藏 %d 座，致敬资深烟山探险家！）" % int(rules.profile.get("trophies", 0))

func _build_weighted_queue() -> Array:
	return SrsScheduler.build_session_queue(rules.profile, pool)

func _refresh_terminal_title():
	if not is_instance_valid(terminal_title_label):
		return
	var prefix := "CHENGZHUANG · 诚庄河港" if is_chengzhuang_map() else ("JINGTANG · 鲸塘小学" if is_jingtang_map() else ("AHSARAH · 阿萨拉" if is_ahsarah_map() else "YANSHAN · 烟山"))
	if rules.prologue_mode:
		terminal_title_label.text = "YANSHAN · 烟山初行（单人序章）"
		terminal_title_label.add_theme_color_override("font_color", Color("ffd166"))
	elif is_chengzhuang_map() and rules.is_extreme():
		terminal_title_label.text = "CHENGZHUANG · 诚庄河港极限行动 (45分 · 估值×1.85 · 最强真龙)"
		terminal_title_label.add_theme_color_override("font_color", Color("ff6e82"))
	elif is_jingtang_map():
		terminal_title_label.text = "JINGTANG · 鲸塘小学机密行动 (单词派对大副本)"
		terminal_title_label.add_theme_color_override("font_color", Color("ffb25c"))
	elif rules.is_confidential():
		terminal_title_label.text = "%s机密行动 (估值×1.35)" % prefix
		terminal_title_label.add_theme_color_override("font_color", Color("ffd15c"))
	elif rules.combat_mode:
		terminal_title_label.text = "%s普通行动 (单兵轮攻)" % prefix
		terminal_title_label.add_theme_color_override("font_color", Color("66f5e4") if is_chengzhuang_map() else (Color("ffd48c") if is_ahsarah_map() else MINT))
	else:
		terminal_title_label.text = "%s自由靶场（纯训练）" % prefix
		terminal_title_label.add_theme_color_override("font_color", MINT)

func start_action(as_combat = false, op_tier: String = "normal"):
	if active_map_id == "jingtang" and (not as_combat or op_tier != "confidential"):
		_notice("🔒 【鲸塘中心小学】仅开放机密模式（无普通模式）！", Color("ff9e4a"))
		return
	var is_prologue_req: bool = (op_tier == "prologue")
	var eff_combat: bool = as_combat and not is_prologue_req
	var same_active_run: bool = (rules.phase in ["active", "extracting"]) and (bool(rules.combat_mode) == eff_combat) and (rules.operation_tier == op_tier)
	if not same_active_run:
		if rules.phase in ["active", "extracting"]:
			_end_run(false, "切换行动")
		run_started_ms = Time.get_ticks_msec()
		run_help_count = 0
		review_button.hide()
		review_overlay.hide()
		armory_panel.hide()
		if is_instance_valid(settings_panel):
			settings_panel.hide()
		tutorial_moved = false
		_leave_station()
		rules.active_map = active_map_id
		confidential_warden_slain_this_run = false
		if is_instance_valid(landscape) and landscape.has_method("refresh_dimensional_rift_visual"):
			landscape.refresh_dimensional_rift_visual(false, rules.is_ahsarah_permanently_unlocked())
		if is_instance_valid(shooting_range) and shooting_range.active:
			shooting_range.cleanup()
		if is_instance_valid(ballistics):
			ballistics.clear_all()
		rules.range_trial_mode = false
		rules.range_trial_weapon = ""
		rules.range_trial_loadout.clear()
		rules.start_run(eff_combat, op_tier)
		if is_instance_valid(prologue) and not is_prologue_req:
			prologue.set_active(false)
		exploration.reset()
		if is_instance_valid(wildlife):
			wildlife.reset()
		if is_instance_valid(cave_warden):
			cave_warden.reset()
		if is_instance_valid(mandel_event):
			mandel_event.reset_for_run()
		if is_instance_valid(jingtang_events):
			jingtang_events.reset_for_run()
		if is_instance_valid(sky_saintess):
			sky_saintess.reset_for_run()
		if is_instance_valid(chengzhuang_events):
			chengzhuang_events.reset_for_run()
		if is_instance_valid(chengzhuang_villagers):
			chengzhuang_villagers.reset_for_run()
		if is_instance_valid(dragon_boss):
			dragon_boss.reset_for_run(is_chengzhuang_map())
		if eff_combat and is_ahsarah_map() and is_instance_valid(achievements):
			achievements.record_stat("ahsarah_entered", 1)
		if eff_combat or is_prologue_req:
			var cur_rid: String = rangers.active_ranger_id() if is_instance_valid(rangers) else "shaoyu"
			if cur_rid == "qinghe":
				rules.inc_lore_stat("qinghe_runs", 1)
			elif cur_rid == "zhuying":
				rules.inc_lore_stat("zhuying_runs", 1)
			else:
				rules.inc_lore_stat("shaoyu_runs", 1)
		if is_prologue_req:
			rules.mark_lore_scene("prologue")
		elif active_map_id == "ahsarah":
			rules.inc_lore_stat("ahsarah_runs", 1)
			rules.mark_lore_scene("ahsarah_fortress")
		else:
			rules.inc_lore_stat("yanshan_runs", 1)
			rules.mark_lore_scene("yanshan_base")
		if is_instance_valid(cipher_terminal):
			cipher_terminal.reset()
		if is_instance_valid(loot_container_ui):
			loot_container_ui.reset()
		if is_instance_valid(rangers):
			rangers.reset_for_run(eff_combat, is_prologue_req)
		apply_active_ranger_visuals()
		player.medkits = rules.starter_medkits()
		player.grenades = rules.starter_grenades()
		player.stims = rules.starter_stims()
		player.stim_left = 0.0
		player.weapon_slot = 0
		time_left = rules.run_time_limit_seconds()
		next_question_left = 0.0
		station_prompt_timer_left = 0.0
		feedback_left = 0.0
		feedback_panel.hide()
		radio_left = 0.0
		if is_instance_valid(radio_panel):
			radio_panel.hide()
		intel_visible = false
		if is_instance_valid(intel_overlay):
			intel_overlay.hide()
		cn_voice_cd = 0.5
		hitmarker_left = 0.0
		hitmarker_label.hide()
		wrong_words = []
		bag_signature = "__dirty__"
		pool = []
		for word in words:
			if unit_picker.selected > 0 and word.unit != unit_picker.selected:
				continue
			if not include_extra.button_pressed and (not word.core or word.proper_name):
				continue
			pool.append(word)
		if pool.size() < 4:
			pool = words.duplicate()
		question_queue = _build_weighted_queue()
		player.position = active_layout.on_ground(active_layout.SPAWN) + Vector3.UP * 0.15
		player.reset_stance()
		player.yaw = 0.0
		player.pitch = 0.0
		player.ammo = rules.magazine(0)
		player.ammo_sidearm = rules.magazine(2)
		player.reserve_ammo = rules.starter_reserve_ammo()
		player.reload_left = 0.0
		player.cooldown = 0.0
		player.knife_cooldown = 0.0
		player.recoil = 0.0
		player.recoil_pitch_cur = 0.0
		player.recoil_yaw_cur = 0.0
		player.bloom_spread = 0.0
		player.fire_held = false
		player.burst_remaining = 0
		var p_st: Dictionary = rules.active_weapon_stats(0)
		player.fire_mode = str(p_st.get("default_mode", "auto"))
		ammo_respawn_timers.clear()
		var ammo_crate_idx := 0
		for node in pickup_nodes:
			# v0.8.1 #15 & v0.8.2_dev2 D2-2: Practice/Prologue hide field supply loot boxes;
			# Combat selectively enables scarce ground ammo crates (6 Normal / 4 Confidential, with respawn cooldown).
			var enable_pickup: bool = eff_combat or (not is_prologue_req and node.has_meta("tactical_item"))
			if eff_combat and str(node.get_meta("tactical_item", "")) == "ammo_crate":
				if rules.is_confidential():
					enable_pickup = (ammo_crate_idx % 3 == 0)
				else:
					enable_pickup = (ammo_crate_idx % 2 == 0)
				ammo_crate_idx += 1
			Props.set_enabled(node, enable_pickup)
		if is_instance_valid(loot_ui):
			loot_ui.reset_run()
		if is_instance_valid(world_loot):
			world_loot.reset_for_run()
		for node in crate_nodes:
			Props.set_enabled(node, eff_combat)
			var tier = int(node.get_meta("tier"))
			node.get_child(node.get_child_count() - 1).modulate = _crate_accent(tier)
			if node.has_meta("lid_node") and is_instance_valid(node.get_meta("lid_node")):
				node.get_meta("lid_node").rotation.x = 0.0
		for child in player.weapon_root.get_children():
			child.queue_free()
		player.weapon_view = attach_weapon(player.weapon_root)
		if is_instance_valid(player.player_body):
			player.player_body.refresh_weapon_visuals()
		player.set_third_person(bool(rules.setting("default_third_person", false)), true)
		if eff_combat:
			combat.begin()
		else:
			combat.stop()
			if not is_prologue_req:
				_next_question()
	if is_instance_valid(loot_ui):
		loot_ui.close_all_modals()
	if is_instance_valid(lore_codex) and lore_codex.busy:
		lore_codex.close()
	paused = false
	get_viewport().gui_release_focus()
	player.clear_movement_input()
	player.active = true
	player.camera.fov = 75
	menu.hide()
	_sync_menu_world_rendering()
	hud.show()
	combat_panel.show()
	_refresh_terminal_title()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _pick_smart_distractors(target: Dictionary, desired_count: int = 4) -> Array:
	var target_en: String = target.english.strip_edges()
	var target_is_phrase: bool = target.get("kind", "word") == "phrase" or (" " in target_en)
	var target_proper: bool = bool(target.get("proper_name", false))
	var target_first: String = target_en.substr(0, 1).to_lower()
	var target_len: int = target_en.length()
	var target_unit: int = int(target.get("unit", 0))

	var scored = []
	var source = pool if pool.size() >= desired_count else words
	for candidate in source:
		if candidate.english.to_lower() == target_en.to_lower() or candidate.chinese == target.chinese:
			continue
		var cand_en: String = candidate.english.strip_edges()
		var cand_is_phrase: bool = candidate.get("kind", "word") == "phrase" or (" " in cand_en)
		var s := distractor_rng.randf() * 1.15
		if cand_is_phrase == target_is_phrase:
			s += 4.2
		if bool(candidate.get("proper_name", false)) == target_proper:
			s += 3.0
		if int(candidate.get("unit", -1)) == target_unit:
			s += 1.4
		if cand_en.substr(0, 1).to_lower() == target_first:
			s += 1.2
		s += maxf(0.0, 2.0 - absf(float(cand_en.length() - target_len)) * 0.25)
		scored.append({"word": candidate, "score": s})

	scored.sort_custom(func(a, b): return a.score > b.score)
	var picked = [target]
	for entry in scored:
		var cand = entry.word
		var dup = false
		for c in picked:
			if cand.english.to_lower() == c.english.to_lower() or cand.chinese == c.chinese:
				dup = true
				break
		if not dup:
			picked.append(cand)
		if picked.size() == desired_count:
			break
	return picked

func flash_word_switch_banner():
	word_switch_flash = 0.48
	if is_instance_valid(question_panel):
		var st = question_panel.get_theme_stylebox("panel")
		if st is StyleBoxFlat:
			st.border_color = Color("ffd86b")
			st.set_border_width_all(2)

func _next_question():
	clear_question_help()
	if question_queue.is_empty():
		question_queue = _build_weighted_queue()
	question = question_queue.pop_back()
	if rules.answered > 0 and rules.answered % 6 == 0 and wrong_words.size() > 0:
		question = wrong_words.pick_random()
	choices = _pick_smart_distractors(question)
	choices.shuffle()
	answer_index = 0
	for i in choices.size():
		if choices[i].id == question.id:
			answer_index = i
	listening_mode = (is_english_voice_audible() and has_english_voice(str(question.get("english", ""))) and rules.answered >= 4 and rules.answered % 5 == 0)
	rules.open_question()
	next_question_left = 0.0
	station_prompt_timer_max = 10.0
	station_prompt_timer_left = station_prompt_timer_max if active_station >= 0 else 0.0
	_sync_question()
	if active_station >= 0:
		flash_word_switch_banner()
		if not paused:
			trigger_question_audio(true)
	elif listening_mode and not paused and not (combat.in_field() and combat.zone < 0):
		trigger_question_audio(true)

func _sync_question():
	if combat.in_field() and combat.zone >= 0:
		combat.show_question()
		return
	if active_station < 0:
		if combat.in_field():
			combat.show_question()
		else:
			question_label.text = "靠近绿色终端，按 [F] 启动识词靶场"
			if is_instance_valid(cloze_label):
				cloze_label.text = ""
			unit_label.text = (
				"A 绿洲前哨 → 水泥厂 / 巴克什集市 → B 堡垒停机坪  |  自由探索与识词"
				if is_ahsarah_map() else
				"A 山脚营地 → 林间前哨 → B 竹林撤离点  |  自由探索与识词"
			)
		return
	for i in choices.size():
		_fit_word(targets[i], choices[i].english)
		target_materials[i].albedo_color = Color("182e30")
	if listening_mode and rules.question_open:
		question_label.text = "🔊 听音辨词挑战 · 按 [X] 重播读音"
		if is_instance_valid(cloze_label):
			cloze_label.text = ""
	else:
		question_label.text = question.chinese
		if is_instance_valid(cloze_label):
			var cloze := cloze_for_word(str(question.get("id", "")))
			cloze_label.text = ("教材语境：%s  (p.%d)" % [cloze.cloze_text, int(cloze.textbook_page)]) if not cloze.is_empty() else ""
	unit_label.text = "%s · Unit %d · 第 %d 页  |  [X] 听标准发音" % [stations[active_station].title, question.unit, question.textbook_page]
	if not rules.question_open:
		target_materials[answer_index].albedo_color = Color("3b8a62")
		unit_label.text = "已结算 · 下一题即将出现"

func _fit_word(label: Label3D, word: String, height_limit = 138):
	label.text = word.replace("’", "'")
	label.font_size = 64
	var parts = label.text.split(" ")
	while label.font_size > 28:
		var fits = font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_CENTER, label.width, label.font_size).y <= height_limit
		for part in parts:
			if font.get_string_size(part, HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size).x > label.width - 55:
				fits = false
				break
		if fits:
			break
		label.font_size -= 2

func _activate_station(index: int):
	if combat.in_field() and (combat.zone >= 0 or index != 0):
		return
	if index < 0 or index >= stations.size() or player.position.distance_to(_interaction_position(stations[index])) > 3.2 or not _can_interact(stations[index]):
		return
	if active_station >= 0:
		stations[active_station].clear()
	active_station = index
	stations[index].set_boards_visible(true)
	targets = stations[index].targets
	target_materials = stations[index].materials
	var rolled_fresh := false
	if choices.is_empty() or not rules.question_open:
		_next_question()
		rolled_fresh = true
	station_prompt_timer_max = 10.0
	station_prompt_timer_left = station_prompt_timer_max if rules.question_open else 0.0
	_sync_question()
	if not rolled_fresh and not question.is_empty():
		flash_word_switch_banner()
		if not paused:
			trigger_question_audio(true)
	_notice(stations[index].title + " · 看中文或听读音射击对应英文靶牌（按 X 重听发音）", MINT)

func _leave_station():
	if active_station >= 0:
		stations[active_station].clear()
	active_station = -1
	station_prompt_timer_left = 0.0
	targets = []
	target_materials = []
	_sync_question()

func _interaction_position(node: Node3D) -> Vector3:
	return node.global_position + (Vector3(2, 0, 2) if node.has_meta("station_id") else Vector3.ZERO)

func _can_interact(node: Node3D) -> bool:
	if node.has_meta("world_loot_kind") or node.has_meta("mandel_role"):
		return true
	var endpoint = _interaction_position(node) + Vector3(0, 0.6, 0)
	var eye_from: Vector3 = player.get_eye_world_position() if player.has_method("get_eye_world_position") else player.camera.global_position
	var query = PhysicsRayQueryParameters3D.create(eye_from, endpoint, 3, [player.get_rid()])
	var hit = get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.collider == node or node.is_ancestor_of(hit.collider)

func show_hitmarker(is_crit: bool = false):
	hitmarker_left = 0.22
	hitmarker_label.text = "✦" if is_crit else "×"
	hitmarker_label.add_theme_color_override("font_color", GOLD if is_crit else MINT)
	hitmarker_label.show()

func use_ranger_skill() -> bool:
	if rules.phase not in ["active", "extracting"] or paused:
		return false
	if is_instance_valid(rangers):
		return rangers.activate_skill()
	return false

func melee_strike(camera: Camera3D):
	if rules.phase != "active" or paused:
		return
	var shooting_field = combat.in_field() and (combat.zone >= 0 or active_station < 0)
	if shooting_field:
		var hit_s: bool = combat.melee_strike(camera)
		if not hit_s and is_instance_valid(cave_warden) and cave_warden.is_mode_active():
			cave_warden.melee_strike(camera)
		if is_instance_valid(wildlife):
			wildlife.melee_strike(camera)
		return
	if active_station >= 0 and player.position.distance_to(stations[active_station].position) <= 15:
		var use_p_ray: bool = (camera == player.camera) and player.has_method("get_shoot_ray")
		var ray_m: Dictionary = player.get_shoot_ray(4.2) if use_p_ray else {"from": camera.global_position, "to": camera.global_position - camera.global_basis.z * 4.2}
		var query = PhysicsRayQueryParameters3D.create(ray_m.from, ray_m.to, 3, [player.get_rid()])
		var result = get_world_3d().direct_space_state.intersect_ray(query)
		if result and result.collider.get_meta("station_id", "") == stations[active_station].station_id and result.collider.has_meta("answer_index"):
			play_sfx("knife_hit", -10)
			resolve_answer(int(result.collider.get_meta("answer_index")))
			return
	if is_instance_valid(wildlife):
		wildlife.melee_strike(camera)

func deploy_smoke_emp(camera: Camera3D):
	if rules.phase != "active" or paused:
		return
	var use_p_emp: bool = (camera == player.camera) and player.has_method("get_shoot_ray")
	var ray_e: Dictionary = player.get_shoot_ray(14.0) if use_p_emp else {"from": camera.global_position, "dir": (-camera.global_basis.z).normalized()}
	var from: Vector3 = ray_e.from
	var dir: Vector3 = ray_e.dir
	var target := from + dir * 6.5
	var query := PhysicsRayQueryParameters3D.create(from, from + dir * 14.0, 1, [player.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		target = hit.position
	if combat.in_field():
		combat.deploy_smoke_emp(target)
	else:
		play_sfx("smoke_emp", -10)
		_notice("已投掷训练烟雾/EMP 手雷（实战中可瘫痪雾隐帮词兵与古洞循音石卫）", Color("7ceeff"))
	if is_instance_valid(cave_warden):
		cave_warden.on_smoke_emp(target)

func fire(camera: Camera3D):
	if rules.phase != "active" or paused:
		return
	rules.shots += 1
	active_shot_id += 1
	var stats: Dictionary = player.active_firearm_stats()
	var is_sup: bool = bool(stats.get("suppressed", false))
	var muzzle_pos: Vector3 = player.weapon_view.get_muzzle_world_position() if is_instance_valid(player.weapon_view) else camera.global_position

	# Notify acoustic stealth systems immediately using real Gunsmith suppressor/noise stats
	if not (is_instance_valid(shooting_range) and shooting_range.active):
		if is_instance_valid(cave_warden) and cave_warden.is_mode_active():
			cave_warden.on_gunshot(player.position, is_sup)
		if is_instance_valid(wildlife):
			wildlife.on_gunshot_near(player.position, is_sup)
		if is_instance_valid(chengzhuang_villagers) and not is_sup:
			chengzhuang_villagers.on_gunshot_near(player.position)

	if is_instance_valid(ballistics):
		ballistics.fire_shot(camera, muzzle_pos, stats, player.current_spread_deg, player.aiming)

func on_ballistic_hit(hit: Dictionary, proj: Dictionary, _dist: float, drop_cm: float) -> bool:
	if hit.is_empty():
		return false
	var collider = hit.get("collider", null)
	var hit_pos: Vector3 = hit.get("position", Vector3.ZERO)
	var stats: Dictionary = proj.get("stats", {})
	var muzzle_tag: String = "suppressor" if bool(stats.get("suppressed", false)) else rules.active_muzzle()
	var vel_now: float = (proj.get("vel", Vector3.ZERO) as Vector3).length()

	if is_instance_valid(shooting_range) and shooting_range.active:
		return shooting_range.on_projectile_hit(collider, hit_pos, drop_cm, vel_now)

	if is_instance_valid(dragon_boss) and dragon_boss.raid_active:
		if is_instance_valid(collider) and collider is Area3D and collider.has_meta("dragon_target"):
			if shot_answered_id != active_shot_id:
				shot_answered_id = active_shot_id
				dragon_boss.hit_bullet_area(collider, hit_pos)
			return true
		if shot_answered_id != active_shot_id:
			var hit_d: bool = dragon_boss.try_shoot_target(proj.get("camera", player.camera))
			if hit_d:
				shot_answered_id = active_shot_id
				return true
		return false

	if is_instance_valid(sky_saintess) and sky_saintess.raid_active:
		if is_instance_valid(collider) and collider is Area3D:
			if shot_answered_id != active_shot_id:
				shot_answered_id = active_shot_id
				sky_saintess.hit_bullet(collider)
				return true
		return false

	if is_instance_valid(jingtang_events) and jingtang_events.race_active:
		if is_instance_valid(collider) and collider is Area3D:
			if shot_answered_id != active_shot_id:
				shot_answered_id = active_shot_id
				jingtang_events.hit_bullet(collider)
				return true
		return false

	if is_instance_valid(prologue) and prologue.active:
		if is_instance_valid(collider) and collider is Area3D:
			if shot_answered_id != active_shot_id and prologue.hit_bullet(collider):
				shot_answered_id = active_shot_id
				return true
		return false

	if is_instance_valid(cave_warden) and cave_warden.is_mode_active():
		if is_instance_valid(collider) and collider is Area3D:
			if cave_warden.hit_bullet(collider):
				return true
		elif int(proj.get("pellet_idx", 0)) == 0:
			cave_warden.on_bullet_impact_sound(hit_pos)

	if is_instance_valid(wildlife):
		if is_instance_valid(collider) and collider is Area3D:
			if wildlife.hit_bullet(collider):
				return true

	var shooting_field: bool = combat.in_field() and (combat.zone >= 0 or active_station < 0)
	if shooting_field:
		if is_instance_valid(collider):
			if shot_answered_id != active_shot_id:
				if combat.hit_bullet(collider, muzzle_tag, hit_pos):
					shot_answered_id = active_shot_id
					return true
		return false

	if is_instance_valid(collider) and active_station >= 0 and player.position.distance_to(stations[active_station].position) <= 15.0:
		if collider.get_meta("station_id", "") == stations[active_station].station_id and collider.has_meta("answer_index"):
			if shot_answered_id != active_shot_id:
				shot_answered_id = active_shot_id
				resolve_answer(int(collider.get_meta("answer_index")))
				return true
	return false

func resolve_answer(index: int, mobile = false):
	if (not mobile and active_station < 0) or index < 0 or index >= choices.size():
		return
	var correct = index == answer_index
	var prev_score = rules.score
	# v0.8.2_dev1: Camp Station 0 warm-up during Combat Operations MUST NOT contaminate combat score, answered/correct, or extraction accuracy!
	var camp_warmup_in_combat: bool = (not mobile and combat.in_field())
	if camp_warmup_in_combat:
		if rules.phase != "active" or not rules.question_open:
			return
		rules.question_open = false
		var wid_w := str(question.get("id", ""))
		if wid_w != "":
			rules.learning.record_recognition(wid_w, correct, choices.size(), question_help_used, -1, "camp_warmup", recognition_modality())
	else:
		if question_help_used:
			run_help_count += 1
		var rec_scene := "combat_word" if mobile else "practice_station"
		var rec_mod := recognition_modality()
		if not rules.answer(correct, str(question.get("id", "")), choices.size(), question_help_used, rec_scene, rec_mod):
			return
	var gained = rules.score - prev_score

	hitmarker_left = 0.20
	hitmarker_label.text = "×" if correct else "✕"
	hitmarker_label.add_theme_color_override("font_color", MINT if correct else Color("ff6b6b"))
	hitmarker_label.show()
	play_sfx("hit_correct" if correct else "hit_wrong", -11)
	speak_english(question.english)

	if mobile:
		combat.record_field(correct)
		combat.hit_feedback(index, correct)
	elif correct:
		target_materials[index].albedo_color = Color("3b8a62")
	else:
		target_materials[index].albedo_color = Color("8d4b47")
		target_materials[answer_index].albedo_color = Color("3b8a62")

	if camp_warmup_in_combat:
		_notice("营地热身：%s（%s）· 实战撤离积分与清哨需击杀前哨敌军" % [question.english, question.chinese], GOLD)
	elif correct:
		if is_instance_valid(achievements):
			achievements.record_stat("best_streak", rules.streak, true)
		var streak_tag = (" · 🔥%d连击!" % rules.streak) if rules.streak >= 3 else ""
		if mobile and rules.streak >= 3 and combat.in_field():
			combat.heal(0, 6)
			streak_tag += "(+6盾)"
		if not (mobile and combat.zone >= 0 and combat.waves_done.get(combat.zone, 0) == combat.waves_target.get(combat.zone, -1)):
			_notice("命中正确！ +%d 分%s · %s（%s）" % [gained, streak_tag, question.english, question.chinese], MINT)
		if rules.correct % 3 == 0 and rules.can_loot():
			var chip_rarity = 3 if rules.streak >= 4 else 2
			rules.add_loot("战术知识芯片", 46 + maxi(0, rules.level() - 1) * 4, chip_rarity)
	else:
		var warning = "\n⚠ 敌方狂暴强化 7 秒 · 当前伤害 ×%.2f" % combat.damage_multiplier() if mobile else ""
		var cloze := cloze_for_word(str(question.get("id", "")))
		var example_line := ("\n例句：%s (p.%d)" % [cloze.english, int(cloze.textbook_page)]) if not cloze.is_empty() else ""
		_notice("正确答案：%s  —  %s%s%s" % [question.english, question.chinese, warning, example_line], Color("f5b995"))
		if question not in wrong_words:
			wrong_words.append(question)

	screen_flash.color = Color(0.3, 1, 0.65, 0.08) if correct else Color(1, 0.35, 0.2, 0.09)
	station_prompt_timer_left = 0.0
	next_question_left = 1.15 if correct else 1.40
	unit_label.text = "已结算 · 即将切换新题"

func _notice(text: String, color = GOLD):
	feedback_label.text = text
	feedback_label.add_theme_color_override("font_color", color)
	feedback_left = 3.4

func _refresh_bag_pills():
	var sig_parts = [str(rules.capacity()), str(rules.safe_box.size())]
	for item in rules.safe_box:
		sig_parts.append("S:%s:%d:%d" % [item.title, int(item.value), int(item.get("rarity", 1))])
	for item in rules.bag:
		sig_parts.append("%s:%d:%d" % [item.title, int(item.value), int(item.get("rarity", 1))])
	var sig = "|".join(sig_parts)
	if sig == bag_signature:
		return
	bag_signature = sig
	for child in bag_slots_box.get_children():
		child.queue_free()
	if rules.bag.is_empty() and rules.safe_box.is_empty():
		var empty_lbl = Label.new()
		empty_lbl.text = "序章任务：按 [J] 重温对话与英文线索，无物资压力！" if rules.prologue_mode else ("搜刮盲盒物资箱/草丛桥角秘藏（按 [B] 存入安全箱！）" if rules.can_loot() else "自由靶场纯训练：无物资掉落，按 [F] 开靶牌练识词！")
		empty_lbl.add_theme_font_size_override("font_size", 12)
		empty_lbl.add_theme_color_override("font_color", Color("89a89b"))
		bag_slots_box.add_child(empty_lbl)
		return
	var shown_list: Array = []
	for sit in rules.safe_box:
		shown_list.append({"item": sit, "safe": true})
	for bit in rules.bag:
		shown_list.append({"item": bit, "safe": false})
	for wrap in shown_list:
		var item: Dictionary = wrap.item
		var is_safe: bool = wrap.safe
		var r = clampi(int(item.get("rarity", 1)), 1, Rules.MAX_RARITY)
		var col: Color = Rules.RARITY_COLORS[r]
		var pill = PanelContainer.new()
		var st = StyleBoxFlat.new()
		st.bg_color = Color(0.24, 0.04, 0.07, 0.95) if r == 7 else Color(col.r * 0.17, col.g * 0.17, col.b * 0.19, 0.92)
		st.border_color = Color("ffd46e") if is_safe else col
		st.set_border_width_all(2 if (r >= 5 or is_safe) else 1)
		st.set_corner_radius_all(4)
		st.content_margin_left = 6
		st.content_margin_right = 6
		st.content_margin_top = 2
		st.content_margin_bottom = 2
		pill.add_theme_stylebox_override("panel", st)
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var lbl = Label.new()
		var prefix = ("🔒" if is_safe else "") + ("🔥" if r == 7 else ("✦" if r == 6 else ("◆" if r == 5 else "")))
		lbl.text = prefix + str(item.title)
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", col)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pill.add_child(lbl)
		bag_slots_box.add_child(pill)

func _process(delta):
	render_age += delta
	camp_display_clock += delta
	if is_instance_valid(achievements):
		achievements.update(delta)
	if is_instance_valid(rangers):
		rangers.update(delta)
	if is_instance_valid(cave_warden):
		cave_warden.update(delta)
	if is_instance_valid(prologue) and prologue.active:
		prologue.update(delta)
	if not camp_display_slots.is_empty():
		for slot in camp_display_slots:
			var mount: Node3D = slot.mount
			if is_instance_valid(mount) and mount.get_child_count() > 0:
				mount.rotation.y = camp_display_clock * 0.85
	if not is_instance_valid(player) or not is_instance_valid(stat_label):
		return
	if paused:
		return
	exploration.update(delta)
	if is_instance_valid(wildlife):
		wildlife.update(delta)
	if is_instance_valid(world_loot):
		world_loot.update(delta)
	if is_instance_valid(mandel_event):
		mandel_event.update(delta)
	if is_instance_valid(dragon_boss):
		dragon_boss.update(delta)
	combat.update(delta)
	if active_station >= 0 and player.position.distance_to(stations[active_station].position) > 15:
		_leave_station()
	if rules.phase in ["active", "extracting"] and not rules.prologue_mode:
		time_left -= delta
		if time_left <= 0:
			_end_run(false)
			return
	if rules.phase == "active" and next_question_left > 0 and not (combat.in_field() and combat.zone >= 0):
		next_question_left -= delta
		if next_question_left <= 0:
			_next_question()
	elif rules.phase == "active" and active_station >= 0 and rules.question_open and not (combat.in_field() and combat.zone >= 0) and not (is_instance_valid(exploration) and exploration.safe()):
		station_prompt_timer_left = maxf(0.0, station_prompt_timer_left - delta)
		if station_prompt_timer_left <= 0.0:
			_next_question()
			_notice("⏱ 靶场题目超时自动轮换新词！", Color("9cd6f0"))
	_update_prompt_timer_bar()
	if rules.phase == "extracting":
		if active_extraction_distance() > 4.2:
			rules.phase = "active"
			_next_question()
			_notice("已离开撤离信标范围，读条中断！")
		else:
			extract_pulse_clock -= delta
			if extract_pulse_clock <= 0:
				extract_pulse_clock = 1.0
				play_sfx("extract_pulse", -14)
			extraction_left -= delta
			if extraction_left <= 0:
				_end_run(true)
				return

	feedback_left = maxf(0, feedback_left - delta)
	feedback_label.visible = feedback_left > 0
	feedback_panel.visible = feedback_label.visible
	cn_voice_cd = maxf(0.0, cn_voice_cd - delta)
	if radio_left > 0.0:
		radio_left = maxf(0.0, radio_left - delta)
		if radio_left <= 0.0 and is_instance_valid(radio_panel):
			radio_panel.hide()
	screen_flash.color.a = maxf(0, screen_flash.color.a - delta * 0.22)

	if hitmarker_left > 0:
		hitmarker_left = maxf(0, hitmarker_left - delta)
		if hitmarker_left <= 0:
			hitmarker_label.hide()

	if word_switch_flash > 0.0:
		word_switch_flash = maxf(0.0, word_switch_flash - delta)
		if is_instance_valid(question_panel):
			var qst = question_panel.get_theme_stylebox("panel")
			if qst is StyleBoxFlat:
				var f_t := clampf(word_switch_flash / 0.48, 0.0, 1.0)
				qst.border_color = Color(0.55, 0.90, 0.74, 0.45).lerp(Color("ffd86b"), f_t)
				qst.set_border_width_all(2 if f_t > 0.25 else 1)

	if rules.combat_mode and not ammo_respawn_timers.is_empty():
		var ready_crates: Array = []
		for crate_n in ammo_respawn_timers.keys():
			if not is_instance_valid(crate_n):
				ready_crates.append(crate_n)
				continue
			var rem_t: float = float(ammo_respawn_timers[crate_n]) - float(delta)
			if rem_t <= 0.0:
				Props.set_enabled(crate_n, true)
				ready_crates.append(crate_n)
			else:
				ammo_respawn_timers[crate_n] = rem_t
		for done_c in ready_crates:
			ammo_respawn_timers.erase(done_c)

	var is_gun_hud: bool = (player.weapon_slot == 0 or player.weapon_slot == 2)
	var ads_fp: bool = player.aiming and is_gun_hud and player.effective_fp_view
	var scope_on: bool = player.is_scope_overlay_active()
	if is_instance_valid(scope_overlay):
		scope_overlay.visible = scope_on
		if scope_on:
			if is_instance_valid(scope_zoom_lbl):
				var breath_tag := " · 屏息锁定" if player.holding_breath else " · [Shift] 屏息"
				scope_zoom_lbl.text = "%.1f× · [滚轮/Alt] 变倍%s" % [player.active_zoom_factor(), breath_tag]
			if is_instance_valid(scope_breath_bar):
				scope_breath_bar.size.x = 160.0 * clampf(player.breath_stamina / 3.5, 0.0, 1.0)
				scope_breath_bar.color = GOLD if player.holding_breath else MINT

	crosshair_label.text = "◆" if player.weapon_slot == 1 else "·"
	crosshair_label.visible = (player.weapon_slot == 1)
	var show_dyn_ch := is_gun_hud and not ads_fp and not scope_on
	var gap := clampf(6.0 + player.current_spread_deg * 5.8, 5.0, 48.0)
	if crosshair_arms.size() == 4:
		for cr in crosshair_arms:
			cr.visible = show_dyn_ch
		if show_dyn_ch:
			crosshair_arms[0].position = Vector2(640.0 - gap - 10.0, 359.0)
			crosshair_arms[1].position = Vector2(640.0 + gap, 359.0)
			crosshair_arms[2].position = Vector2(639.0, 360.0 - gap - 10.0)
			crosshair_arms[3].position = Vector2(639.0, 360.0 + gap)

	var streak_str = (" 🔥%d" % rules.streak) if rules.streak >= 3 else ""
	fps_label.text = "%d" % Engine.get_frames_per_second() if render_age > 1.5 else "--"
	_refresh_terminal_title()
	var req_camps: int = rules.required_outposts()
	if rules.prologue_mode and is_instance_valid(prologue) and prologue.active:
		stat_label.text = "✨ 序章 · 斥候 %d/%d · 线索 %s" % [prologue.scouts_cleared, prologue.scouts.size(), "✓" if prologue.clue_solved else "…"]
		mission_label.text = "单人序章 · 备弹无限 · [J] 重查任务与英文线索\n[Esc] 可随时调减震动、独立音量与鼠标灵敏度"
		question_label.text = prologue.current_objective_text()
		if is_instance_valid(cloze_label):
			cloze_label.text = ""
		unit_label.text = prologue.current_subhint_text()
		if is_instance_valid(objective_chip) and is_instance_valid(objective_chip_label):
			objective_chip_label.text = "✨ 序章行动 · [J] 查看任务线索"
			objective_chip.show()
	elif rules.combat_mode:
		stat_label.text = "★%d/%d · 🎯%d%% · ⚑%d/%d · 🔑%d · ⏱%02d:%02d%s" % [
			rules.score, rules.extraction_score_required(), roundi(rules.accuracy() * 100),
			rules.outposts_cleared, req_camps, 1 if rules.boss_defeated else 0,
			int(time_left) / 60, int(time_left) % 60, streak_str
		]
		var z_total: int = active_layout.COMBAT_ZONES.size()
		var outpost_part = "营地 %d/%d(需%d) · 密钥 %d/1" % [rules.outposts_cleared, z_total, req_camps, 1 if rules.boss_defeated else 0]
		var extract_part = "信标已就绪" if rules.can_extract() else _extraction_blocker_short()
		var eco_part = wildlife.status_badge() if is_instance_valid(wildlife) else ("荒漠生灵 0/4 · 零号大坝 × 巴克什" if is_ahsarah_map() else "生灵 0/12 · 奇植 0/12")
		mission_label.text = "%s · 箱 %d/%d · 撤离：%s\n%s · %s" % [
			outpost_part, rules.crates.size(), crate_nodes.size(), extract_part, exploration.status_text(), eco_part
		]
		if is_instance_valid(objective_chip) and is_instance_valid(objective_chip_label):
			var m_line_top: String = mandel_event.status_hud_line() if is_instance_valid(mandel_event) else ""
			if rules.can_extract():
				var ext_name := "撤离码头" if is_chengzhuang_map() else "B 点信标"
				objective_chip_label.text = "★ 撤离已解锁 · 前往%s (%dm)" % [ext_name, roundi(active_extraction_distance())]
				objective_chip.show()
			elif m_line_top != "":
				objective_chip_label.text = m_line_top
				objective_chip.show()
			else:
				objective_chip.hide()
	else:
		stat_label.text = "靶场 · 已答 %d · 🎯%d%% · ★%d%s" % [
			rules.answered, roundi(rules.accuracy() * 100), rules.score, streak_str
		]
		var eco_part_p = wildlife.status_badge() if is_instance_valid(wildlife) else ("荒漠生灵 0/4 · 零号大坝 × 巴克什" if is_ahsarah_map() else "生灵 0/12 · 奇植 0/12")
		mission_label.text = "自由靶场 · 纯识词练枪（无物资 / 无首领 / 无战绩成就）\n%s · %s" % [
			exploration.status_text(), eco_part_p
		]
		if is_instance_valid(objective_chip):
			objective_chip.hide()
	_update_guide()
	_update_combat_hud()

	if rules.prologue_mode:
		bag_label.text = "✨ 序章 · [J]任务"
	elif rules.can_loot():
		bag_label.text = "🎒 %d/%d  🔒 %d/%d  💰%d [B]" % [rules.bag.size(), rules.capacity(), rules.safe_box.size(), rules.safe_box_slots(), rules.total_carried_value()]
	else:
		bag_label.text = "🎯 自由靶场 · 纯训练"
	_refresh_bag_pills()

	var cur_st: Dictionary = player.active_firearm_stats()
	var cur_wid: String = str(cur_st.get("weapon_id", "ys04_carbine"))
	var cur_wspec: Dictionary = WeaponCatalog.get_weapon(cur_wid)
	var cur_ld: Dictionary = cur_st.get("loadout", {})
	var mods := []
	mods.append(str(WeaponCatalog.get_part(str(cur_ld.get("optic", "optic_iron"))).get("name", "机械准星")).left(8))
	if str(cur_ld.get("muzzle", "muzzle_std")) != "muzzle_std":
		mods.append(str(WeaponCatalog.get_part(str(cur_ld.get("muzzle", ""))).get("name", "")).left(7))
	if str(cur_ld.get("tactical", "tac_none")) != "tac_none":
		mods.append("激光/电:" + ("开" if player.tactical_on else "关"))
	var optic_tag = " · ".join(mods)
	var mode_tag := "全自动" if player.fire_mode == "auto" else ("三连发" if player.fire_mode == "burst" else ("泵动" if player.fire_mode == "pump" else "半自动"))
	var active_tag = "[2] 战术匕首" if player.weapon_slot == 1 else (
		"[3] %s" % str(cur_wspec.get("name", "QSZ-92")) if player.weapon_slot == 2 else "[1] %s [%s]" % [str(cur_wspec.get("name", "YS-04")), mode_tag]
	)
	var cur_mag_ammo: int = player.ammo_sidearm if player.weapon_slot == 2 else player.ammo
	var reserve_str = "∞" if (player.weapon_slot == 2 or player.has_infinite_ammo()) else str(maxi(0, player.reserve_ammo))
	var ammo_line = "近战斩击" if player.weapon_slot == 1 else (
		"换弹中…" if player.reload_left > 0 else "弹药 %02d / 备弹 %s" % [cur_mag_ammo, reserve_str]
	)
	var stim_suffix = (" ⚡%.0fs" % player.stim_left) if player.stim_left > 0 else ""
	ammo_label.text = "%s · %s\n%s · [H]%d [G]%d [T]%d%s" % [
		active_tag, ammo_line, optic_tag, player.medkits, player.grenades, player.stims, stim_suffix
	]
	if is_instance_valid(weapon_glyph):
		weapon_glyph.set_knife(player.weapon_slot == 1)
	if is_instance_valid(weapon_mode_hud_lbl):
		weapon_mode_hud_lbl.text = active_tag
	if is_instance_valid(ammo_big_label):
		if player.weapon_slot == 1:
			ammo_big_label.text = "KNIFE"
			ammo_big_label.add_theme_color_override("font_color", Color("ffd86b"))
		elif player.reload_left > 0:
			ammo_big_label.text = "RLD…"
			ammo_big_label.add_theme_color_override("font_color", Color("ffd86b"))
		else:
			ammo_big_label.text = "%02d / %s" % [cur_mag_ammo, reserve_str]
			ammo_big_label.add_theme_color_override("font_color", Color("ff6b6b") if cur_mag_ammo <= 2 else CREAM)
	if is_instance_valid(slot_medkit):
		slot_medkit.update_state(player.medkits, 1.0, 0.0)
	if is_instance_valid(slot_emp):
		slot_emp.update_state(player.grenades, 1.0, 0.0)
	if is_instance_valid(slot_stim):
		slot_stim.update_state(player.stims, 1.0, player.stim_left)
	_update_ranger_skill_hud()
	_update_interaction()

func toggle_intel_overlay():
	if not is_instance_valid(intel_overlay) or paused:
		return
	intel_visible = not intel_visible
	intel_overlay.visible = intel_visible

func _update_ranger_skill_hud():
	if not is_instance_valid(skill_panel) or not is_instance_valid(rangers):
		return
	var ar: Dictionary = rangers.active_ranger()
	var acc: Color = ar.get("accent", Color("ffd15c"))
	var cd_max: float = maxf(1.0, rangers.effective_skill_cooldown())
	var cd_left: float = float(rangers.skill_cooldown_left)
	var ready_now: bool = cd_left <= 0.001
	var frac: float = 1.0 if ready_now else clampf(1.0 - (cd_left / cd_max), 0.0, 1.0)
	var buff_tag: String = rangers.active_buff_hud_tag()
	skill_bar_fill.size.x = 268.0 * frac
	if is_instance_valid(slot_skill):
		if slot_skill.has_method("set_custom_accent"):
			slot_skill.set_custom_accent(acc)
		slot_skill.update_state(1 if ready_now else 0, frac, cd_left)
	var st = skill_panel.get_theme_stylebox("panel")
	var icon_map := {"shaoyu": "⚡", "qinghe": "🌿", "zhuying": "🗡"}
	var ic: String = str(icon_map.get(str(ar.id), "⚡"))
	if ready_now:
		skill_label.text = "%s %s · [%s] %s · 就绪！" % [ic, str(ar.name), str(ar.skill_key), str(ar.skill_name)]
		skill_label.add_theme_color_override("font_color", acc.lightened(0.18))
		skill_bar_fill.color = acc
		if st is StyleBoxFlat:
			st.border_color = acc
			st.set_border_width_all(2)
	elif buff_tag != "":
		skill_label.text = "%s · 增益中（冷却 %.1fs）" % [buff_tag, cd_left]
		skill_label.add_theme_color_override("font_color", acc.lightened(0.28))
		skill_bar_fill.color = acc.lightened(0.15)
		if st is StyleBoxFlat:
			st.border_color = acc
			st.set_border_width_all(2)
	else:
		skill_label.text = "⏳ %s · [%s] %s · 冷却 %.1fs" % [str(ar.name), str(ar.skill_key), str(ar.skill_name), cd_left]
		skill_label.add_theme_color_override("font_color", Color("9cd8e8"))
		skill_bar_fill.color = Color("56d8ff")
		if st is StyleBoxFlat:
			st.border_color = Color(0.38, 0.72, 0.78, 0.55)
			st.set_border_width_all(1)

func _update_prompt_timer_bar():
	if not is_instance_valid(prompt_timer_bg) or not is_instance_valid(prompt_timer_fill):
		return
	if top_prompt_hidden:
		prompt_timer_bg.visible = false
		prompt_timer_fill.visible = false
		return
	var left := 0.0
	var limit := 10.0
	var active_bar := false
	if combat.in_field() and (combat.zone >= 0 or combat.preview_zone >= 0) and combat.prompt_reveal_left <= 0.0 and combat.prompt_timer_left > 0.0:
		left = combat.prompt_timer_left
		limit = maxf(1.0, combat.prompt_timer_max)
		active_bar = true
	elif active_station >= 0 and rules.question_open and station_prompt_timer_left > 0.0 and next_question_left <= 0.0:
		left = station_prompt_timer_left
		limit = maxf(1.0, station_prompt_timer_max)
		active_bar = true
	prompt_timer_bg.visible = active_bar
	prompt_timer_fill.visible = active_bar
	if active_bar:
		var frac := clampf(left / limit, 0.0, 1.0)
		prompt_timer_fill.size.x = 464.0 * frac
		prompt_timer_fill.color = Color("ff5c66") if left <= 2.8 else (GOLD if left <= 5.0 else MINT)

func _extraction_blocker_short() -> String:
	var req_sc: int = rules.extraction_score_required()
	if rules.score < req_sc:
		return "差%d分" % (req_sc - rules.score)
	if rules.combat_mode and not rules.boss_defeated:
		return "需败沧澜真龙" if is_chengzhuang_map() else "需败B区首领"
	if rules.combat_mode and rules.outposts_cleared < rules.required_outposts():
		return "需攻克%d/%d营" % [rules.outposts_cleared, rules.required_outposts()]
	if rules.combat_mode and not rules.accuracy_gate_met():
		return "正确率需≥%d%%" % roundi(rules.required_extract_accuracy() * 100)
	return "待就绪"

func _crate_progress(tier: int) -> String:
	var req = rules.crate_requirements(tier)
	var pct = roundi(req.accuracy * 100)
	if rules.crate_ready(tier):
		return "可拼写破译"
	if rules.answered < req.minimum:
		return "需答 %d 题/%d%%" % [req.minimum, pct]
	return "正确率需 %d%%" % pct

func _update_guide():
	if player.position.distance_to(active_layout.SPAWN) > 1.2:
		tutorial_moved = true
	var v_hint := "[V]天生神力震地"
	if is_instance_valid(rangers):
		var cur_r: String = str(rangers.active_ranger_id())
		if cur_r == "qinghe":
			v_hint = "[V]青囊脉冲急救"
		elif cur_r == "zhuying":
			v_hint = "[V]竹影轻身潜行"
	if rules.prologue_mode and is_instance_valid(prologue) and prologue.active:
		guide_label.text = "[J] 打开任务记录与英文线索  ·  [X] 听读音  ·  [Esc] 舒适设置"
	elif rules.can_extract():
		guide_label.text = "★ 撤离条件已全达标！前往B点绿色信标按 [F] 坚守5秒"
	elif combat.in_field() and combat.zone == 2 and is_instance_valid(combat.boss_unit) and not combat.boss_unit.defeated:
		guide_label.text = "首领战：破词盾露核心，[G]烟雾可致盲躲红圈"
	elif combat.in_field() and combat.zone >= 0:
		guide_label.text = "正确词兵：爆头1枪秒 / 词盾2枪灭 · %s" % v_hint
	elif combat.in_field():
		var m_line: String = mandel_event.status_hud_line() if is_instance_valid(mandel_event) else ""
		var b_str: String = rangers.bounty_hud_line() if is_instance_valid(rangers) else ""
		var n_zones: int = active_layout.COMBAT_ZONES.size()
		if m_line != "":
			guide_label.text = "%s · %s · 靠近%d处敌营开战" % [m_line, v_hint, n_zones]
		else:
			guide_label.text = ("%s · %s · 靠近%d处敌营开战" % [b_str, v_hint, n_zones]) if b_str != "" else ("靠近%d处敌营触发波次仇恨 · %s · 护盾靠[H/T]恢复" % [n_zones, v_hint])
	elif not tutorial_moved and active_station < 0:
		guide_label.text = "按 [F] 开启身旁营地终端，或沿山路探索"
	else:
		guide_label.text = "看中文射英文 · 答对+%d分 · 3连击额外+%d分" % [Rules.BASE_ANSWER_SCORE, Rules.STREAK_BONUS_SCORE]

func _update_combat_hud():
	if is_instance_valid(stance_widget) and is_instance_valid(player):
		stance_widget.set_state(player.stance, player.lean_dir, player.third_person)
	var view_tag := "3P" if (is_instance_valid(player) and player.third_person) else "1P"
	if combat.in_field():
		var max_sh = maxf(1.0, float(rules.max_shield()))
		shield_bar_fill.size.x = 214.0 * clampf(float(combat.shield) / max_sh, 0.0, 1.0)
		hp_bar_fill.size.x = 214.0 * clampf(float(combat.health) / float(Combat.MAX_HEALTH), 0.0, 1.0)
		hp_bar_fill.color = Color("6ae3a8") if combat.health > 55 else (Color("f4ca64") if combat.health > 28 else Color("ff5c66"))
		var threats = combat.active_threat_count()
		if combat.rage_hunt_left > 0.0:
			threat_banner.show()
			threat_label.text = "🔥 狂暴围剿 %.1fs · 敌伤 ×%.1f" % [combat.rage_hunt_left, combat.damage_multiplier()]
		elif threats > 0:
			threat_banner.show()
			threat_label.text = "⚠ 敌方火力锁定 ×%d" % threats
		else:
			threat_banner.hide()
		var buff_tag_hud: String = (" " + rangers.active_buff_hud_tag()) if (is_instance_valid(rangers) and rangers.active_buff_hud_tag() != "") else ""
		var water_tag_hud: String = (" 🌊涉水" if player.water_depth >= 0.28 else " 💧浅水") if (is_instance_valid(player) and player.in_water) else ""
		var alert_icon := (" 🔥×%.1f" % combat.damage_multiplier()) if combat.rage_hunt_left > 0.0 else (" ☁烟隐" if combat.player_in_smoke() else (" ⚠%d" % threats if threats > 0 else ""))
		combat_label.text = "🛡%d  ♥%d  ·  %s%s%s%s" % [roundi(combat.shield), combat.health, view_tag, water_tag_hud, buff_tag_hud, alert_icon]
	else:
		threat_banner.hide()
		shield_bar_fill.size.x = 214.0
		hp_bar_fill.size.x = 214.0
		hp_bar_fill.color = Color("6ae3a8")
		var buff_tag_p: String = (" " + rangers.active_buff_hud_tag()) if (is_instance_valid(rangers) and rangers.active_buff_hud_tag() != "") else ""
		var water_tag_p: String = (" 🌊涉水" if player.water_depth >= 0.28 else " 💧浅水") if (is_instance_valid(player) and player.in_water) else ""
		combat_label.text = "🛡MAX  ♥100  ·  %s%s%s" % [view_tag, water_tag_p, buff_tag_p]

func _extraction_blocker_text() -> String:
	var missing := []
	var req_sc: int = rules.extraction_score_required()
	if rules.score < req_sc:
		missing.append("还差 %d 积分（%d/%d）" % [req_sc - rules.score, rules.score, req_sc])
	if rules.combat_mode and rules.outposts_cleared < rules.required_outposts():
		missing.append("需攻克至少 %d 处营地（%d/%d）" % [rules.required_outposts(), rules.outposts_cleared, rules.required_outposts()])
	if rules.combat_mode and not rules.boss_defeated:
		missing.append("需击败北港「沧澜镇水真龙」" if is_chengzhuang_map() else "需击败 B 区首领夺取密钥")
	if rules.combat_mode and not rules.accuracy_gate_met():
		missing.append("识词正确率需 ≥ %d%%（当前 %d%%）" % [roundi(rules.required_extract_accuracy() * 100), roundi(rules.accuracy() * 100)])
	return " · ".join(missing)

func _update_interaction():
	closest_interaction = null
	var nearest = 3.2
	if cached_interactables.is_empty():
		var eco_nodes: Array = wildlife.flora_nodes if is_instance_valid(wildlife) else []
		var wl_nodes: Array = world_loot.interactable_nodes() if is_instance_valid(world_loot) else []
		var m_nodes: Array = mandel_event.interactable_nodes() if is_instance_valid(mandel_event) else []
		var npc_nodes: Array = [rangers.camp_npc_node] if (is_instance_valid(rangers) and is_instance_valid(rangers.camp_npc_node)) else []
		cached_interactables = pickup_nodes + crate_nodes + stations + exploration.nodes + eco_nodes + wl_nodes + m_nodes + npc_nodes
	for node in cached_interactables:
		if not is_instance_valid(node):
			continue
		if combat.in_field() and node.has_meta("station_id") and (combat.zone >= 0 or node != stations[0]):
			continue
		if not node.visible:
			continue
		var distance = player.position.distance_to(_interaction_position(node))
		if distance < nearest and _can_interact(node):
			closest_interaction = node
			nearest = distance

	if rules.prologue_mode and is_instance_valid(prologue) and prologue.active:
		var p_info: Dictionary = prologue.interaction_prompt_for(player.position)
		if not p_info.is_empty():
			interaction_panel.show()
			interaction_label.text = str(p_info.prompt)
		else:
			interaction_panel.show()
			interaction_label.text = "按 [J] 查看任务进度与英文线索 · 沿暖金路灯行进"
		return
	interaction_panel.show()
	if rules.phase == "extracting":
		interaction_label.text = "★ 撤离信标传输中 %.1f 秒 · 请留在光圈内！" % maxf(0, extraction_left)
	elif active_extraction_distance() < 3.8:
		interaction_label.text = "[F] 启动战术撤离（坚守 5 秒）" if rules.can_extract() else ("撤离锁定 · " + _extraction_blocker_text())
	elif is_chengzhuang_map() and is_instance_valid(chengzhuang_events) and chengzhuang_events.get_interact_hint() != "":
		interaction_label.text = chengzhuang_events.get_interact_hint()
	elif is_jingtang_map() and is_instance_valid(jingtang_events):
		var j_near: Dictionary = jingtang_events.find_nearest_interactable(player.position, 4.4)
		if not j_near.is_empty():
			interaction_label.text = "[F] " + str(j_near.title)
		elif closest_interaction:
			interaction_label.text = "[F] " + str(closest_interaction.get_meta("title", closest_interaction.get_meta("prompt", "互动")))
		else:
			interaction_panel.hide()
	elif closest_interaction:
		if closest_interaction.has_meta("tactical_item"):
			var kind = str(closest_interaction.get_meta("tactical_item"))
			var title = str(closest_interaction.get_meta("title", "战术补给"))
			if kind == "ammo_crate":
				interaction_label.text = "[F] 搜刮 %s（+%d 备弹 · 上限%d）" % [title, rules.ground_ammo_gain(), rules.max_reserve_ammo()]
			elif kind == "smoke_emp":
				interaction_label.text = "[F] 拾取 %s（+1）" % title
			else:
				interaction_label.text = "[F] 拾取 %s（+1）" % title
		elif closest_interaction.has_meta("world_loot_kind") and is_instance_valid(world_loot):
			interaction_label.text = world_loot.prompt_for(closest_interaction)
		elif closest_interaction.has_meta("mandel_role") and is_instance_valid(mandel_event):
			interaction_label.text = mandel_event.prompt_for(closest_interaction)
		elif closest_interaction.has_meta("camp_bounty_npc"):
			interaction_label.text = "[F] 找陈向导查看游侠档案与烟山名望委托"
		elif closest_interaction.has_meta("flora_id"):
			var fid := str(closest_interaction.get_meta("flora_id"))
			var f_verb := "温习植物" if (is_instance_valid(wildlife) and wildlife.collected_flora.has(fid)) else "辨识奇植"
			interaction_label.text = "[F] %s · %s (%s)" % [f_verb, closest_interaction.get_meta("en"), closest_interaction.get_meta("zh")]
		elif closest_interaction.has_meta("explore_id"):
			if closest_interaction.has_meta("pending_items") and not (closest_interaction.get_meta("pending_items") as Array).is_empty():
				var rem_e: Array = closest_interaction.get_meta("pending_items")
				interaction_label.text = "[F] 查看奖励物资（已开启·剩余 %d 件） · %s" % [rem_e.size(), str(closest_interaction.get_meta("prompt"))]
			else:
				interaction_label.text = "[F] " + closest_interaction.get_meta("prompt")
		elif closest_interaction.has_meta("station_id"):
			interaction_label.text = "[F] 开启识词靶场 · " + closest_interaction.title
		elif closest_interaction.has_meta("tier"):
			var title = closest_interaction.get_meta("title")
			var tier = int(closest_interaction.get_meta("tier"))
			if closest_interaction.has_meta("pending_items") and not (closest_interaction.get_meta("pending_items") as Array).is_empty():
				var rem_c: Array = closest_interaction.get_meta("pending_items")
				interaction_label.text = "[F] 搜刮（已开启·剩余 %d 件） · %s" % [rem_c.size(), title]
			elif title in rules.crates:
				interaction_label.text = title + " · 已搜空"
			elif rules.crate_ready(tier):
				var mode_hint = "三重破译(词+词组+句)" if tier >= 3 else ("词组+短句破译" if tier == 2 else "单词+词组破译")
				interaction_label.text = "[F] %s · %s" % [mode_hint, title]
			else:
				interaction_label.text = title + " · " + _crate_progress(tier)
		else:
			var sup_title = str(closest_interaction.get_meta("title", "野外物资箱"))
			if closest_interaction.has_meta("pending_items") and not (closest_interaction.get_meta("pending_items") as Array).is_empty():
				var rem_s: Array = closest_interaction.get_meta("pending_items")
				interaction_label.text = "[F] 搜刮（已开启·剩余 %d 件） · %s" % [rem_s.size(), sup_title]
			else:
				interaction_label.text = "[F] 单词拼写开盲盒 · " + sup_title
	else:
		interaction_panel.hide()
		var ext_short := "撤离码头" if is_chengzhuang_map() else "B点撤离信标"
		if rules.combat_mode:
			interaction_label.text = "%s %dm · %s" % [
				ext_short,
				roundi(active_extraction_distance()),
				"可撤离" if rules.can_extract() else _extraction_blocker_short()
			]
		elif rules.can_extract():
			interaction_label.text = "%s (%dm)" % [ext_short, roundi(active_extraction_distance())]
		else:
			interaction_label.text = ""

func interact():
	if rules.phase != "active" or paused:
		return
	if is_instance_valid(shooting_range) and shooting_range.active:
		shooting_range.reset_paper_wall()
		play_weapon_sfx("attach_hover", -6.0)
		return
	if rules.prologue_mode and is_instance_valid(prologue) and prologue.active:
		if prologue.try_interact(player.position):
			return
	if active_extraction_distance() < 3.8:
		if rules.request_extraction():
			extraction_left = Rules.EXTRACTION_SECONDS
			extract_pulse_clock = 0.05
			play_sfx("extract_pulse", -12)
			_notice("信标已激活！坚守 %.0f 秒完成撤离入库！" % Rules.EXTRACTION_SECONDS, MINT)
		else:
			play_sfx("hit_wrong", -14)
			_notice("无法撤离：" + _extraction_blocker_text())
		return
	if is_chengzhuang_map() and is_instance_valid(chengzhuang_events):
		if chengzhuang_events.try_interact():
			return
	if is_jingtang_map() and is_instance_valid(jingtang_events):
		var j_near: Dictionary = jingtang_events.find_nearest_interactable(player.position, 4.4)
		if not j_near.is_empty():
			if jingtang_events.interact(str(j_near.id)):
				return
	_update_interaction()
	if not is_instance_valid(closest_interaction):
		return
	if closest_interaction.has_meta("tactical_item"):
		var kind = str(closest_interaction.get_meta("tactical_item"))
		var title = str(closest_interaction.get_meta("title", "战术补给"))
		if kind == "ammo_crate":
			if player.has_infinite_ammo():
				_notice("当前自由靶场备弹无限 · " + title, MINT)
			else:
				var gain: int = rules.ground_ammo_gain()
				var cd: float = rules.ammo_crate_respawn_seconds()
				player.add_reserve_ammo(gain)
				ammo_respawn_timers[closest_interaction] = cd
				_notice("已补给 %s · 备弹 +%d（当前 %d/%d · %.0f秒后刷新）" % [title, gain, player.reserve_ammo, rules.max_reserve_ammo(), cd], GOLD)
		elif kind == "smoke_emp":
			player.grenades += 1
			_notice("拾取 %s · 按 [G] 投掷（当前 %d）" % [title, player.grenades], Color("7ceeff"))
		elif kind == "medkit":
			player.medkits += 1
			_notice("拾取 %s · 按 [H] 治疗（当前 %d）" % [title, player.medkits], Color("ff8080"))
		else:
			player.stims += 1
			_notice("拾取 %s · 按 [T] 使用（当前 %d）" % [title, player.stims], MINT)
		play_sfx("ammo_pickup", -10)
		Props.set_enabled(closest_interaction, false)
		return
	if closest_interaction.has_meta("camp_bounty_npc"):
		if is_instance_valid(rangers):
			rangers.open_npc_modal()
		return
	if closest_interaction.has_meta("world_loot_kind"):
		if is_instance_valid(world_loot):
			world_loot.interact(closest_interaction)
		return
	if closest_interaction.has_meta("mandel_role"):
		if is_instance_valid(mandel_event):
			mandel_event.interact(closest_interaction)
		return
	if closest_interaction.has_meta("flora_id"):
		if is_instance_valid(wildlife):
			wildlife.interact_flora(closest_interaction)
		return
	if closest_interaction.has_meta("explore_id"):
		exploration.open(closest_interaction)
		return
	if closest_interaction.has_meta("station_id"):
		_activate_station(stations.find(closest_interaction))
		return
	if closest_interaction.has_meta("tier"):
		cipher_terminal.open_for_crate(closest_interaction)
		return
	cipher_terminal.open_for_supply(closest_interaction)

func _end_run(success: bool, title = ""):
	if rules.phase not in ["active", "extracting"]:
		return
	if is_instance_valid(sky_saintess):
		sky_saintess.reset_for_run()
	if is_instance_valid(jingtang_events):
		jingtang_events.reset_for_run()
	if is_instance_valid(dragon_boss):
		dragon_boss.reset_for_run(false)
	if is_instance_valid(chengzhuang_events):
		chengzhuang_events.reset_for_run()
	if is_instance_valid(chengzhuang_villagers):
		chengzhuang_villagers.reset_for_run()
	var pre_wh = rules.profile.warehouse.size()
	var carried_value = rules.total_carried_value()
	var safe_val_before = rules.safe_box_value()
	var defeated_boss: bool = rules.boss_defeated
	if success:
		if not rules.finish_extraction():
			return
		play_sfx("loot_epic", -10)
	else:
		rules.abandon()
	var duration := maxf(0.0, (Time.get_ticks_msec() - run_started_ms) / 1000.0) if run_started_ms >= 0 else 0.0
	run_started_ms = -1
	# v0.9.9.7: Start a fresh 13-word max unlock cycle after finishing a real play session
	# (avoid punishing an immediate accidental misclick exit with 0 answers in < 30s).
	if success or rules.answered > 0 or duration >= 30.0:
		reset_review_unlock_cycle()
	var due_now := _pending_retest().size()
	var title_s := str(title)
	var end_reason: String = "extracted" if success else (title_s if title_s != "" else ("timeout" if time_left <= 0.0 else "ended"))
	rules.profile.last_run = {
		"wall_clock_seconds": duration,
		"mode": rules.mode_label(),
		"map": active_map_id,
		"extracted": success,
		"end_reason": end_reason,
		"help_points": run_help_count,
		"nemesis_cleared": rules.nemesis_cleared,
		"due_remaining": due_now
	}
	rules.record_session_telemetry({
		"ts": int(Time.get_unix_time_from_system()),
		"version": VERSION,
		"slot": active_save_slot,
		"map": active_map_id,
		"mode": rules.mode_label(),
		"duration_sec": snappedf(duration, 0.1),
		"answered": rules.answered,
		"correct": rules.correct,
		"accuracy_pct": roundi(rules.accuracy() * 100.0),
		"help_points": run_help_count,
		"extracted": success,
		"end_reason": end_reason
	})
	var saved := _save()
	if is_instance_valid(achievements):
		if int(rules.profile.get("red_extracted", 0)) > 0:
			achievements.record_stat("red_extracted", int(rules.profile.get("red_extracted", 0)), true)
		if success and is_ahsarah_map() and rules.combat_mode:
			achievements.record_stat("ahsarah_extracted", 1)
	var banked_count = rules.profile.warehouse.size() - pre_wh
	var safe_saved_count: int = rules.last_saved_safe_box_count
	if is_instance_valid(prologue) and prologue.active:
		prologue.set_active(false)
	rules.prologue_mode = false
	refresh_camp_display_stand()
	combat.stop()
	if is_instance_valid(mandel_event):
		mandel_event.close_modal()
	if is_instance_valid(cipher_terminal) and cipher_terminal.busy:
		cipher_terminal.reset()
	if is_instance_valid(loot_container_ui) and loot_container_ui.busy:
		loot_container_ui.reset()
	if is_instance_valid(rangers) and rangers.busy:
		rangers.close_npc_modal()
	if is_instance_valid(loot_ui):
		loot_ui.reset_run()
	paused = true
	player.clear_movement_input()
	player.active = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menu.show()
	_sync_menu_world_rendering()
	hud.hide()
	_refresh_menu(title if title != "" else ("成功撤离！" if success else "行动结束"))
	review_button.visible = not wrong_words.is_empty()
	var mode_badge: String = "【%s%s】" % [rules.mode_label(), "·估值×1.35" if rules.is_confidential() else ""]
	var header := ""
	if success:
		header = "%s 带回 %d 件物资（总估值 %d 币）！可在「我的仓库」单件出售或锁存展陈。\n" % [mode_badge, banked_count, carried_value]
	elif safe_saved_count > 0:
		var lost_place := "阿萨拉" if is_ahsarah_map() else "烟山"
		header = "%s 随身背包遗留%s，但 🔒 安全箱成功保住 %d 件重宝（%d 币）入库！\n" % [mode_badge, lost_place, safe_saved_count, safe_val_before]
	else:
		header = "%s 本局已结束，学习记录已整理入档。\n" % mode_badge
	var ind_cnt: int = rules.learning.run_independent
	var ast_cnt: int = rules.learning.run_assisted
	menu_summary.text = header + "挑战战绩 %d/%d（%d%%）· 最高 %d 连击 | 独立答对 %d · 提示/练习 %d · 下次待练 %d\n" % [
		rules.correct, rules.answered, roundi(rules.accuracy() * 100), rules.best_streak, ind_cnt, ast_cnt, due_now
	]
	menu_summary.text += "实际用时 %d 分 %02d 秒 · 宿敌攻克 %d 词 · 营地 %d/%d · 首领%s · 完美开箱 %d" % [
		int(duration) / 60, int(duration) % 60, rules.nemesis_cleared, rules.outposts_cleared, active_layout.COMBAT_ZONES.size(), "已败" if defeated_boss else "未败", rules.perfect_ciphers
	]
	if wrong_words.size() > 0:
		menu_status.text = "本局有 %d 条错词或借助提示的题目。" % wrong_words.size()
	else:
		menu_status.text = ""
	if not saved:
		menu_summary.text = "⚠ 警告：存档写入失败（" + (last_save_error if last_save_error != "" else "请检查磁盘/权限") + "），本次进度暂未持久化！\n" + menu_summary.text
		menu_status.text = "本局记录暂未写入存档。请检查存档位置与写入权限。"

func _input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		var code = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		var is_esc = (code == KEY_ESCAPE)
		if is_instance_valid(shooting_range) and shooting_range.active and (is_esc or code == KEY_TAB):
			exit_shooting_range_to_gunsmith()
			get_viewport().set_input_as_handled()
			return
		if is_instance_valid(gunsmith_ui) and gunsmith_ui.visible and is_esc:
			gunsmith_ui.close()
			get_viewport().set_input_as_handled()
			return
		if is_instance_valid(lore_codex) and lore_codex.busy and is_esc:
			if lore_codex.view_mode == "detail":
				lore_codex.show_faction_hub()
			else:
				lore_codex.close()
			get_viewport().set_input_as_handled()
			return
		if is_instance_valid(loot_ui) and loot_ui.any_modal_open():
			if is_esc:
				loot_ui.close_all_modals()
				get_viewport().set_input_as_handled()
				return
			if code == KEY_B and loot_ui.busy_bag:
				loot_ui.close_backpack()
				get_viewport().set_input_as_handled()
				return
			if code == KEY_I and loot_ui.busy_inspect:
				loot_ui.close_inspect()
				get_viewport().set_input_as_handled()
				return
		if is_instance_valid(prologue) and prologue.busy and is_esc:
			prologue.close_modal()
			get_viewport().set_input_as_handled()
			return
		if is_instance_valid(loot_container_ui) and loot_container_ui.busy and is_esc:
			loot_container_ui.close()
			get_viewport().set_input_as_handled()
			return
		if is_instance_valid(cipher_terminal) and cipher_terminal.busy and is_esc:
			cipher_terminal.close()
			get_viewport().set_input_as_handled()
			return
		if is_instance_valid(mandel_event) and mandel_event.busy and is_esc:
			mandel_event.close_modal()
			get_viewport().set_input_as_handled()
			return
		if is_instance_valid(rangers) and rangers.busy and is_esc:
			rangers.close_npc_modal()
			get_viewport().set_input_as_handled()
			return
		if is_instance_valid(chengzhuang_events) and chengzhuang_events.puzzle_active and code == KEY_X:
			chengzhuang_events.replay_puzzle_audio()
			get_viewport().set_input_as_handled()
			return
		if is_instance_valid(chengzhuang_events) and chengzhuang_events.scenic_active and (is_esc or code == KEY_SPACE or (code == KEY_F and chengzhuang_events.scenic_timer > 0.25)):
			chengzhuang_events.cancel_active_ui()
			get_viewport().set_input_as_handled()
			return
		if is_instance_valid(chengzhuang_events) and chengzhuang_events.is_busy() and (is_esc or (code == KEY_J and is_instance_valid(chengzhuang_events.journal_overlay) and chengzhuang_events.journal_overlay.visible)):
			chengzhuang_events.cancel_active_ui()
			get_viewport().set_input_as_handled()
			return
		if code == KEY_J and not paused and is_chengzhuang_map() and rules.phase in ["active", "extracting"]:
			if is_instance_valid(chengzhuang_events):
				chengzhuang_events.toggle_journal()
				get_viewport().set_input_as_handled()
				return
		if is_instance_valid(jingtang_events) and jingtang_events.is_dialogue_open() and is_esc:
			jingtang_events.close_dialogue()
			get_viewport().set_input_as_handled()
			return
		if is_instance_valid(jingtang_events) and jingtang_events.is_listening_open() and is_esc:
			jingtang_events.close_listening_drill()
			get_viewport().set_input_as_handled()
			return
		if is_instance_valid(jingtang_events) and jingtang_events.is_quest_log_open() and (is_esc or code == KEY_J):
			jingtang_events.close_quest_log()
			get_viewport().set_input_as_handled()
			return
		if is_instance_valid(jingtang_events) and is_instance_valid(jingtang_events.chalkboard_ui) and jingtang_events.chalkboard_ui.is_open() and is_esc:
			jingtang_events.chalkboard_ui.close_board()
			get_viewport().set_input_as_handled()
			return
		if code == KEY_J and not paused and is_jingtang_map() and rules.phase in ["active", "extracting"]:
			if is_instance_valid(jingtang_events):
				jingtang_events.toggle_quest_log()
				get_viewport().set_input_as_handled()
				return
		if is_instance_valid(exploration) and exploration.busy and is_esc:
			exploration.close()
			get_viewport().set_input_as_handled()
			return
		if is_instance_valid(settings_panel) and settings_panel.visible and is_esc:
			settings_panel.hide()
			get_viewport().set_input_as_handled()
			return
		if is_esc and rules.phase in ["active", "extracting"]:
			if paused:
				start_action(rules.combat_mode, rules.operation_tier)
			else:
				paused = true
				player.clear_movement_input()
				player.active = false
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
				menu.show()
				_sync_menu_world_rendering()
				hud.hide()
				_refresh_menu("行动暂停")
			get_viewport().set_input_as_handled()
		elif event.physical_keycode == KEY_F6 or event.keycode == KEY_F6:
			var next_low: bool = not landscape.low_quality
			landscape.set_low_quality(next_low)
			if is_instance_valid(chengzhuang_world) and chengzhuang_world.has_method("set_low_quality"):
				chengzhuang_world.set_low_quality(next_low)
			var quality_text = "画质：低负载 · 实时阴影关闭" if next_low else "画质：标准 · 近景实时阴影"
			_notice(quality_text, MINT)
			menu_status.text = quality_text
		elif event.physical_keycode == KEY_F12 or event.keycode == KEY_F12:
			_capture("yanshan-" + str(Time.get_unix_time_from_system()) + ".png")

func _capture(filename: String):
	var folder = OS.get_environment("DRZ_SCREENSHOT_DIR")
	if folder == "":
		folder = "user://screenshots"
	DirAccess.make_dir_recursive_absolute(folder)
	screenshot_path = folder.path_join(filename)
	var error = get_viewport().get_texture().get_image().save_png(screenshot_path)
	print("SCREENSHOT ", error, " ", screenshot_path)
