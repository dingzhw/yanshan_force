extends CharacterBody3D
## First-person & Third-person full-body tactical controller (v0.9.3):
## - Real 3D articulated player body ('游侠·少羽') with 1P leg/torso body awareness & seamless [P]/[F5] 3P over-the-shoulder camera
## - Anti-wall-clipping 3P boom, zero-parallax crosshair shooting, smart 3P ADS optical scope snap
## - Tactical stances ([C] Crouch / [Z,Ctrl] Prone), hybrid [Q/E] cover lean, dual weapons ([1] YS-04 / [2] Knife), [V] Ranger Skill

const PlayerBody = preload("res://scripts/player_body.gd")

const STANCE_STAND := 0
const STANCE_CROUCH := 1
const STANCE_PRONE := 2
const LEAN_HOLD_THRESHOLD := 0.22
const LEAN_MAX_OFFSET := 0.36
const LEAN_MAX_ROLL := 0.22
const RELOAD_SECONDS := 1.45
const TP_DIST_STAND := 2.68
const TP_DIST_CROUCH := 2.32
const TP_DIST_PRONE := 2.18
const TP_DIST_ADS_IRON := 1.66
const TP_SHOULDER_X := 0.50

const MOVEMENT_KEYS = [
	KEY_W, KEY_A, KEY_S, KEY_D,
	KEY_UP, KEY_LEFT, KEY_DOWN, KEY_RIGHT,
	KEY_SHIFT, KEY_SPACE, KEY_Q, KEY_E
]

var game
var active = false
var camera: Camera3D
var collider: CollisionShape3D
var capsule: CapsuleShape3D
var weapon_root: Node3D
var pitch = 0.0
var yaw = 0.0
var recoil = 0.0
var ammo = 8
var reserve_ammo = -1
var medkits = 1
var grenades = 1
var stims = 1
var stim_left = 0.0
var reload_left = 0.0
var reload_sfx_stage := 0
var screen_shake := 0.0
var shake_clock := 0.0
var cooldown = 0.0
var knife_cooldown = 0.0
var quick_melee_left = 0.0
var quick_melee_return_slot = 0
var weapon_slot = 0  # 0 = Primary Firearm, 1 = Tactical Knife, 2 = Sidearm Pistol
var ammo_sidearm = 12
var fire_held = false
var burst_remaining = 0
var fire_mode = "auto"
var zoom_idx = 0
var tactical_on = true
var holding_breath = false
var breath_stamina = 3.5
var sway_clock = 0.0
var recoil_pitch_cur = 0.0
var recoil_yaw_cur = 0.0
var bloom_spread = 0.0
var current_spread_deg = 2.0
var shot_variant_idx = 0
var pump_sfx_timer = 0.0
var shell_clink_timer = 0.0
var active_reload_duration = 1.75
var slash_combo = 0
var footstep_clock = 0.0
var water_depth: float = 0.0
var in_water: bool = false
var prev_in_water: bool = false
var prev_on_floor: bool = true
var water_ripple_clock: float = 0.0
var last_water_sfx_id: String = ""
var foliage_rustle_cd: float = 0.0
var held_keys = {}
var aiming = false
var weapon_view
var player_body: Node3D
var third_person: bool = false
var cam_dist_cur: float = 0.0
var cam_shoulder_cur: float = 0.0
var cam_eye_offset: Vector3 = Vector3(0.0, 1.58, 0.0)
var effective_fp_view: bool = true

func active_firearm_stats() -> Dictionary:
	if not is_instance_valid(game) or game.rules == null:
		return {}
	return game.rules.active_weapon_stats(2 if weapon_slot == 2 else 0)

func active_zoom_factor() -> float:
	var st := active_firearm_stats()
	var zarr: Array = st.get("zoom_levels", [1.14])
	if zarr.is_empty():
		return 1.14
	var idx := clampi(zoom_idx, 0, zarr.size() - 1)
	return float(zarr[idx])

func is_scope_overlay_active() -> bool:
	if not (aiming and (weapon_slot == 0 or weapon_slot == 2) and effective_fp_view):
		return false
	var st := active_firearm_stats()
	return bool(st.get("scope_overlay", false)) and active_zoom_factor() >= 2.5

func refresh_weapon_loadout(refill_mags: bool = false):
	if not is_instance_valid(game):
		return
	var st_p: Dictionary = game.rules.active_weapon_stats(0)
	var st_s: Dictionary = game.rules.active_weapon_stats(2)
	var modes: Array = st_p.get("fire_modes", ["semi"]) if weapon_slot != 2 else st_s.get("fire_modes", ["semi"])
	if not (fire_mode in modes):
		fire_mode = str((st_p if weapon_slot != 2 else st_s).get("default_mode", modes[0]))
	zoom_idx = 0
	cooldown = 0.0
	reload_left = 0.0
	burst_remaining = 0
	bloom_spread = 0.0
	recoil = 0.0
	recoil_pitch_cur = 0.0
	recoil_yaw_cur = 0.0
	if refill_mags:
		ammo = int(st_p.get("mag_size", 10))
		ammo_sidearm = int(st_s.get("mag_size", 12))
	if is_instance_valid(weapon_view):
		weapon_view.refresh_loadout()
		weapon_view.set_tactical_enabled(tactical_on)
		weapon_view.set_empty_lockback((ammo_sidearm if weapon_slot == 2 else ammo) <= 0)
	if is_instance_valid(player_body) and player_body.has_method("rebuild_world_weapons"):
		player_body.rebuild_world_weapons()

# Tactical stance & cover lean state
var stance: int = STANCE_STAND
var current_eye_y: float = 1.58
var lean_dir: int = 0          # -1 = left (Q), 0 = center, +1 = right (E)
var lean_blend: float = 0.0    # smoothed [-1.0, +1.0]
var effective_lean: float = 0.0
var lean_hold_time := {KEY_Q: 0.0, KEY_E: 0.0}
var lean_activated_on_press := {KEY_Q: false, KEY_E: false}
var knockback_vel := Vector3.ZERO

func clear_movement_input():
	held_keys.clear()
	aiming = false
	fire_held = false
	burst_remaining = 0
	holding_breath = false
	lean_dir = 0
	lean_blend = 0.0
	effective_lean = 0.0
	lean_hold_time[KEY_Q] = 0.0
	lean_hold_time[KEY_E] = 0.0
	lean_activated_on_press[KEY_Q] = false
	lean_activated_on_press[KEY_E] = false
	knockback_vel = Vector3.ZERO
	velocity = Vector3.ZERO
	if is_instance_valid(camera):
		camera.fov = 75
		camera.rotation.z = 0.0
		camera.position.x = 0.0

func reset_stance():
	stance = STANCE_STAND
	current_eye_y = 1.58
	lean_dir = 0
	lean_blend = 0.0
	effective_lean = 0.0
	if is_instance_valid(capsule) and is_instance_valid(collider):
		capsule.height = 1.65
		collider.position.y = 0.85
	if is_instance_valid(camera):
		camera.position = Vector3(0.0, 1.58, 0.0)
		camera.rotation.z = 0.0

func _input(event):
	if not active:
		return
	if event is InputEventKey:
		var code = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		if code in MOVEMENT_KEYS:
			if event.pressed:
				if not event.echo and (code == KEY_Q or code == KEY_E):
					_on_lean_key_pressed(code)
				held_keys[code] = true
			else:
				held_keys.erase(code)
				if code == KEY_Q or code == KEY_E:
					_on_lean_key_released(code)
			get_viewport().set_input_as_handled()

func _on_lean_key_pressed(code: int):
	if game.paused:
		return
	var side := -1 if code == KEY_Q else 1
	lean_hold_time[code] = 0.0
	if lean_dir == side:
		lean_dir = 0
		lean_activated_on_press[code] = false
	else:
		lean_dir = side
		lean_activated_on_press[code] = true

func _on_lean_key_released(code: int):
	var side := -1 if code == KEY_Q else 1
	var held_t := float(lean_hold_time.get(code, 0.0))
	if bool(lean_activated_on_press.get(code, false)) and held_t >= LEAN_HOLD_THRESHOLD and lean_dir == side:
		lean_dir = 0
	lean_hold_time[code] = 0.0
	lean_activated_on_press[code] = false

func key_down(code: int) -> bool:
	return held_keys.has(code)

func _ready():
	collision_layer = 8
	collision_mask = 1 | 4 | 2048
	collider = CollisionShape3D.new()
	capsule = CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 1.65
	collider.shape = capsule
	collider.position.y = 0.85
	add_child(collider)
	camera = Camera3D.new()
	camera.position.y = 1.58
	camera.fov = 75
	camera.near = 0.06
	camera.far = 950.0
	add_child(camera)
	camera.current = true
	weapon_root = Node3D.new()
	camera.add_child(weapon_root)
	weapon_view = game.attach_weapon(weapon_root)
	player_body = PlayerBody.new()
	player_body.name = "PlayerBody"
	add_child(player_body)
	player_body.setup(game)
	get_window().focus_exited.connect(clear_movement_input)

func _unhandled_input(event):
	if not active:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sens_mult: float = float(game.rules.setting("mouse_sensitivity", 1.0)) if is_instance_valid(game) else 1.0
		var zoom_f := active_zoom_factor() if (aiming and (weapon_slot == 0 or weapon_slot == 2)) else 1.0
		var base_sens := (0.0023 / maxf(1.0, zoom_f * 0.80)) * sens_mult
		yaw -= event.relative.x * base_sens
		pitch = clampf(pitch - event.relative.y * base_sens, -1.35, 1.35)
	if event is InputEventMouseButton and event.pressed and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if event.button_index == MOUSE_BUTTON_LEFT:
			fire_held = true
			if weapon_slot != 1 and fire_mode == "burst":
				burst_remaining = 3
			shoot()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			if weapon_slot == 0 or weapon_slot == 2:
				aiming = true
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			quick_melee()
		elif event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			if aiming and (weapon_slot == 0 or weapon_slot == 2) and _cycle_optic_zoom(1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1):
				pass
			else:
				var next_w := 2 if weapon_slot == 0 else (1 if weapon_slot == 2 else 0)
				select_weapon(next_w)
	if event is InputEventMouseButton and not event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			fire_held = false
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			aiming = false
	if event is InputEventKey and event.pressed and not event.echo:
		var code = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		if code == KEY_R:
			reload()
		elif code == KEY_1:
			select_weapon(0)
		elif code == KEY_2:
			select_weapon(1)
		elif code == KEY_3:
			select_weapon(2)
		elif code == KEY_N:
			cycle_fire_mode()
		elif code == KEY_L:
			toggle_tactical_rail()
		elif code == KEY_Y:
			if is_instance_valid(weapon_view):
				weapon_view.trigger_inspect()
		elif code == KEY_ALT and aiming and (weapon_slot == 0 or weapon_slot == 2):
			_cycle_optic_zoom(1)
		elif code == KEY_V:
			use_ranger_skill()
		elif code == KEY_F:
			game.interact()
		elif code == KEY_X:
			game.replay_question_audio()
		elif code == KEY_C:
			toggle_crouch()
		elif code == KEY_Z or code == KEY_CTRL:
			toggle_prone()
		elif code == KEY_H:
			use_medkit()
		elif code == KEY_G:
			throw_smoke_emp()
		elif code == KEY_T:
			use_stim()
		elif code == KEY_B and is_instance_valid(game.loot_ui):
			game.loot_ui.toggle_backpack()
		elif code == KEY_I and is_instance_valid(game.loot_ui):
			game.loot_ui.inspect_best_in_bag()
		elif code == KEY_J and is_instance_valid(game.prologue) and game.prologue.active:
			game.prologue.open_task_log()
		elif code == KEY_P or code == KEY_F5:
			toggle_camera_view()
		elif code == KEY_F1 and is_instance_valid(game) and game.has_method("toggle_intel_overlay"):
			game.toggle_intel_overlay()

func toggle_crouch():
	if not active or game.paused:
		return
	if stance == STANCE_CROUCH:
		set_stance(STANCE_STAND)
	else:
		set_stance(STANCE_CROUCH)

func toggle_prone():
	if not active or game.paused:
		return
	if stance == STANCE_PRONE:
		set_stance(STANCE_STAND)
	else:
		set_stance(STANCE_PRONE)

func can_stand_to(target_stance: int) -> bool:
	if target_stance >= stance:
		return true  # Lowering stance never requires overhead room
	if not is_inside_tree() or get_world_3d() == null:
		return true
	var req_top := 1.72 if target_stance == STANCE_STAND else 1.16
	var space := get_world_3d().direct_space_state
	for off: Vector3 in [Vector3.ZERO, Vector3(0.20, 0, 0), Vector3(-0.20, 0, 0), Vector3(0, 0, 0.20), Vector3(0, 0, -0.20)]:
		var from_p: Vector3 = global_position + off + Vector3(0, 0.36, 0)
		var to_p: Vector3 = global_position + off + Vector3(0, req_top, 0)
		var q := PhysicsRayQueryParameters3D.create(from_p, to_p, 1 | 4, [get_rid()])
		if not space.intersect_ray(q).is_empty():
			return false
	return true

func set_stance(target_stance: int, silent: bool = false) -> bool:
	var clamped := clampi(target_stance, STANCE_STAND, STANCE_PRONE)
	if clamped == stance:
		return true
	if not can_stand_to(clamped):
		if clamped == STANCE_STAND and stance == STANCE_PRONE and can_stand_to(STANCE_CROUCH):
			clamped = STANCE_CROUCH
		else:
			if not silent:
				game._notice("上方空间受限，无法起身！", Color("ffd27d"))
			return false
	stance = clamped
	if not silent:
		game.play_sound("land", -28)
	return true

func stance_label() -> String:
	var s_txt := "站立"
	if stance == STANCE_CROUCH:
		s_txt = "蹲伏"
	elif stance == STANCE_PRONE:
		s_txt = "卧倒"
	if lean_dir < 0:
		s_txt += "·左探"
	elif lean_dir > 0:
		s_txt += "·右探"
	return s_txt

func set_third_person(enabled: bool, silent: bool = false):
	third_person = enabled
	if not third_person:
		cam_dist_cur = 0.0
		cam_shoulder_cur = 0.0
		effective_fp_view = true
	else:
		effective_fp_view = false
	if is_instance_valid(player_body):
		player_body.set_first_person(effective_fp_view)
	if is_instance_valid(weapon_root):
		weapon_root.visible = effective_fp_view
	if not silent and is_instance_valid(game):
		game.play_sfx("weapon_change", -18)
		game._notice("📷 已切换至【第三人称越肩视角】（[P]/[F5] 切回 · 装配瞄具右键自动切镜）" if third_person else "📷 已切换至【第一人称视角】（低头可见真实身体 · [P]/[F5] 切第三人称）", game.MINT)

func toggle_camera_view():
	if not active or game.paused:
		return
	set_third_person(not third_person)

func get_eye_world_position() -> Vector3:
	if is_inside_tree():
		return to_global(cam_eye_offset)
	return global_position + Vector3(0.0, current_eye_y, 0.0)

func get_aim_target_position() -> Vector3:
	# Always return Shaoyu's REAL torso/head in world space (never the 3P camera behind him!)
	var eye_p := get_eye_world_position()
	return eye_p - Vector3(0.0, 0.14, 0.0)

func get_shoot_ray(max_dist: float = 155.0) -> Dictionary:
	# Zero-parallax center-crosshair ray: starts at the player plane along camera optical axis!
	var cam_pos := camera.global_position if is_instance_valid(camera) else get_eye_world_position()
	var dir := (-camera.global_basis.z).normalized() if is_instance_valid(camera) else (-global_basis.z).normalized()
	var skip_d := maxf(0.0, cam_dist_cur - 0.12) if not effective_fp_view else 0.0
	var origin := cam_pos + dir * skip_d
	return {"from": origin, "to": origin + dir * max_dist, "dir": dir}

func evasion_profile_multiplier() -> float:
	var mult := 1.0
	if stance == STANCE_CROUCH:
		mult *= 0.78
	elif stance == STANCE_PRONE:
		mult *= 0.56
	if absf(effective_lean) > 0.25:
		mult *= 0.80
	return mult

func apply_knockback(impulse: Vector3):
	knockback_vel += Vector3(impulse.x, 0.0, impulse.z)
	if impulse.y > 0.0 and is_on_floor():
		velocity.y = maxf(velocity.y, impulse.y)

func has_infinite_ammo() -> bool:
	return not game.rules.combat_mode or reserve_ammo < 0

func add_reserve_ammo(amount: int):
	if amount <= 0 or has_infinite_ammo():
		return
	var cap: int = game.rules.max_reserve_ammo()
	if cap <= 0:
		cap = game.rules.magazine() * 3
	reserve_ammo = mini(reserve_ammo + amount, cap)

func _cycle_optic_zoom(delta_step: int) -> bool:
	var st := active_firearm_stats()
	var zarr: Array = st.get("zoom_levels", [1.14])
	if zarr.size() <= 1:
		return false
	zoom_idx = (zoom_idx + delta_step + zarr.size()) % zarr.size()
	if is_instance_valid(game) and game.has_method("play_weapon_sfx"):
		game.play_weapon_sfx("fire_mode_click", -8.0)
	if is_instance_valid(game):
		game._notice("🔭 变倍瞄具切换至 %.1f× 光学倍率" % active_zoom_factor(), game.MINT)
	return true

func cycle_fire_mode():
	if weapon_slot == 1:
		return
	var st := active_firearm_stats()
	var modes: Array = st.get("fire_modes", ["semi"])
	if modes.size() <= 1:
		return
	var idx := modes.find(fire_mode)
	fire_mode = str(modes[(idx + 1) % modes.size()])
	burst_remaining = 0
	if is_instance_valid(game) and game.has_method("play_weapon_sfx"):
		game.play_weapon_sfx("fire_mode_click", -6.0)
	var m_cn := "全自动连发" if fire_mode == "auto" else ("三连发" if fire_mode == "burst" else "半自动单发")
	if is_instance_valid(game):
		game._notice("⚙ 快慢机切换：%s（[N] 切换）" % m_cn, game.MINT)

func toggle_tactical_rail():
	if weapon_slot == 1:
		return
	var st := active_firearm_stats()
	if not bool(st.get("has_laser", false)) and not bool(st.get("has_flashlight", false)):
		return
	tactical_on = not tactical_on
	if is_instance_valid(weapon_view):
		weapon_view.set_tactical_enabled(tactical_on)
	if is_instance_valid(game) and game.has_method("play_weapon_sfx"):
		game.play_weapon_sfx("fire_mode_click", -8.0)
	var kind := "强光战术手电" if bool(st.get("has_flashlight", false)) else "3D 战术激光"
	if is_instance_valid(game):
		game._notice("🔦 %s：%s" % [kind, "已开启" if tactical_on else "已关闭"], game.MINT)

func select_weapon(slot: int):
	var target := clampi(slot, 0, 2)
	if weapon_slot == target:
		return
	weapon_slot = target
	quick_melee_left = 0.0
	fire_held = false
	burst_remaining = 0
	zoom_idx = 0
	reload_left = 0.0
	if weapon_slot == 1:
		aiming = false
	else:
		var st := active_firearm_stats()
		var modes: Array = st.get("fire_modes", ["semi"])
		if not (fire_mode in modes):
			fire_mode = str(st.get("default_mode", modes[0]))
	if is_instance_valid(weapon_view):
		weapon_view.set_weapon_slot(weapon_slot)
		weapon_view.set_tactical_enabled(tactical_on)
		weapon_view.set_empty_lockback((ammo_sidearm if weapon_slot == 2 else ammo) <= 0)
	game.play_sound("weapon_change", -18)

func use_ranger_skill() -> bool:
	if not active or game.paused:
		return false
	if is_instance_valid(game) and game.has_method("use_ranger_skill"):
		return game.use_ranger_skill()
	return false

func quick_melee():
	if not active or game.paused or knife_cooldown > 0:
		return
	var was_gun: bool = (weapon_slot == 0 or weapon_slot == 2)
	if was_gun:
		quick_melee_return_slot = weapon_slot
		weapon_slot = 1
		reload_left = 0.0
		aiming = false
		fire_held = false
		quick_melee_left = 0.36
		if is_instance_valid(weapon_view):
			weapon_view.set_weapon_slot(1)
	_perform_knife_slash()

func throw_smoke_emp():
	if not active or game.paused:
		return
	if grenades <= 0:
		game._notice("烟雾/EMP 手雷已耗尽！")
		return
	if not is_instance_valid(game.combat):
		return
	grenades -= 1
	game.deploy_smoke_emp(camera)

func use_stim():
	if not active or game.paused or stims <= 0:
		return
	stims -= 1
	stim_left = 10.0
	if is_instance_valid(game.combat):
		game.combat.heal(12, 18)
	game.play_sfx("heal_shield", -12)
	game._notice("已注射肾上腺素能量饮 · 移速提升+24%% 并持续回盾（剩余 %d）" % stims, game.MINT)

func use_medkit():
	if not active or game.paused or medkits <= 0:
		return
	if not is_instance_valid(game.combat) or not game.combat.in_field():
		game._notice("当前无需使用医疗包。")
		return
	if game.combat.health >= game.combat.MAX_HEALTH and game.combat.shield >= game.rules.max_shield():
		game._notice("生命与护盾已满！")
		return
	medkits -= 1
	var h_mult: float = game.rangers.heal_bonus_multiplier() if (is_instance_valid(game) and is_instance_valid(game.rangers)) else 1.0
	var hp_gain: int = roundi(45.0 * h_mult)
	var sh_gain: int = roundi(25.0 * h_mult)
	game.combat.heal(hp_gain, sh_gain)
	game.play_sfx("heal_shield", -10)
	var bonus_tag := "【本草通识 +35%】" if h_mult > 1.05 else ""
	game._notice("已使用应急医疗包%s · 生命+%d 护盾+%d（剩余 %d 个）" % [bonus_tag, hp_gain, sh_gain, medkits], game.MINT)

func instant_refill_magazine() -> int:
	var mag: int = game.rules.magazine()
	reload_left = 0.0
	reload_sfx_stage = 0
	var before: int = int(ammo)
	if has_infinite_ammo():
		ammo = mag
	else:
		var need: int = maxi(0, mag - int(ammo))
		var take: int = mini(need, maxi(0, int(reserve_ammo)))
		if take < need:
			# Qinghe's tactical field pulse also fabricates emergency rounds so mag always tops off!
			ammo = mag
			reserve_ammo = maxi(0, int(reserve_ammo) - take)
		else:
			ammo = int(ammo) + take
			reserve_ammo = int(reserve_ammo) - take
	return maxi(0, int(ammo) - before)

func _update_stance_and_lean(delta: float):
	if key_down(KEY_Q):
		lean_hold_time[KEY_Q] = float(lean_hold_time.get(KEY_Q, 0.0)) + delta
	if key_down(KEY_E):
		lean_hold_time[KEY_E] = float(lean_hold_time.get(KEY_E, 0.0)) + delta

	# Target capsule height & eye height (capsule bottom stays strictly at +0.025m in all stances!)
	var target_eye := 1.58
	var target_cap_h := 1.65
	if stance == STANCE_CROUCH:
		target_eye = 1.04
		target_cap_h = 1.09
	elif stance == STANCE_PRONE:
		target_eye = 0.46
		target_cap_h = 0.65

	var stance_lerp := minf(delta * 12.0, 1.0)
	current_eye_y = lerpf(current_eye_y, target_eye, stance_lerp)
	if is_instance_valid(capsule) and is_instance_valid(collider):
		capsule.height = lerpf(capsule.height, target_cap_h, stance_lerp)
		collider.position.y = capsule.height * 0.5 + 0.025

	var max_lean_scale := 0.45 if stance == STANCE_PRONE else 1.0
	var desired_lean := float(lean_dir) * max_lean_scale
	lean_blend = lerpf(lean_blend, desired_lean, minf(delta * 13.5, 1.0))

	# Clamp lateral lean offset against side walls/cover so camera never clips inside geometry
	var raw_lat := lean_blend * LEAN_MAX_OFFSET
	var clamped_lat := raw_lat
	if absf(raw_lat) > 0.015 and is_inside_tree() and get_world_3d() != null:
		var side_sign := signf(raw_lat)
		var side_vec := global_transform.basis.x.normalized() * side_sign
		var head_origin := global_position + Vector3(0.0, current_eye_y, 0.0)
		var probe_len := absf(raw_lat) + 0.25
		var rq := PhysicsRayQueryParameters3D.create(head_origin, head_origin + side_vec * probe_len, 1 | 4, [get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(rq)
		if not hit.is_empty():
			var safe_d := maxf(0.0, head_origin.distance_to(hit.position) - 0.24)
			clamped_lat = side_sign * minf(absf(raw_lat), safe_d)

	effective_lean = clamped_lat / LEAN_MAX_OFFSET
	cam_eye_offset = Vector3(clamped_lat, current_eye_y - absf(clamped_lat) * 0.13, 0.0)
	camera.position = cam_eye_offset
	camera.rotation.z = -effective_lean * LEAN_MAX_ROLL

func _physics_process(delta):
	if game.paused:
		velocity = Vector3.ZERO
		return
	cooldown = maxf(0, cooldown - delta)
	knife_cooldown = maxf(0, knife_cooldown - delta)
	if quick_melee_left > 0:
		quick_melee_left = maxf(0, quick_melee_left - delta)
		if quick_melee_left <= 0 and weapon_slot == 1:
			weapon_slot = quick_melee_return_slot
			if is_instance_valid(weapon_view):
				weapon_view.set_weapon_slot(weapon_slot)
	if pump_sfx_timer > 0.0:
		pump_sfx_timer = maxf(0.0, pump_sfx_timer - delta)
		if pump_sfx_timer <= 0.0 and is_instance_valid(game) and game.has_method("play_weapon_sfx"):
			game.play_weapon_sfx("shotgun_pump", -7.0)
	if shell_clink_timer > 0.0:
		shell_clink_timer = maxf(0.0, shell_clink_timer - delta)
		if shell_clink_timer <= 0.0 and is_instance_valid(game):
			game.play_sfx("shell_clink", -18.0)
	if stim_left > 0:
		stim_left = maxf(0, stim_left - delta)
		if is_instance_valid(game.combat) and game.combat.in_field() and game.combat.shield < game.rules.max_shield():
			game.combat.shield = minf(float(game.rules.max_shield()), game.combat.shield + 3.5 * delta)

	var st: Dictionary = active_firearm_stats()
	var is_gun := (weapon_slot == 0 or weapon_slot == 2)

	# Full-auto hold & 3-round burst continuous trigger driver!
	if active and is_gun and cooldown <= 0.0:
		if fire_mode == "auto" and fire_held and reload_left <= 0.0:
			shoot()
		elif fire_mode == "burst" and burst_remaining > 0 and reload_left <= 0.0:
			shoot()

	var rec_rec := float(st.get("recoil_recover", 11.2))
	recoil = lerpf(recoil, 0.0, minf(delta * rec_rec, 1.0))
	recoil_pitch_cur = lerpf(recoil_pitch_cur, 0.0, minf(delta * rec_rec, 1.0))
	recoil_yaw_cur = lerpf(recoil_yaw_cur, 0.0, minf(delta * rec_rec * 1.15, 1.0))
	bloom_spread = maxf(0.0, bloom_spread - delta * 6.5)

	if reload_left > 0 and is_gun:
		var rel_mult: float = game.rangers.reload_speed_multiplier() if (is_instance_valid(game) and is_instance_valid(game.rangers)) else 1.0
		reload_left -= delta * rel_mult
		var cur_mag_cap: int = int(st.get("mag_size", 10))
		var is_shell_rel := bool(st.get("shell_by_shell", false))
		var u_rel := clampf(1.0 - reload_left / maxf(0.15, active_reload_duration), 0.0, 1.0)
		if not is_shell_rel:
			if reload_sfx_stage < 1 and u_rel >= 0.50:
				reload_sfx_stage = 1
				game.play_sfx("reload_mag_in", -10)
			elif reload_sfx_stage < 2 and u_rel >= 0.78:
				reload_sfx_stage = 2
				game.play_sfx("reload_bolt", -10)
		if reload_left <= 0:
			reload_sfx_stage = 0
			if is_shell_rel:
				var cur_a: int = int(ammo_sidearm) if weapon_slot == 2 else int(ammo)
				if cur_a < cur_mag_cap and (has_infinite_ammo() or reserve_ammo > 0):
					if weapon_slot == 2:
						ammo_sidearm += 1
					else:
						ammo += 1
					if not has_infinite_ammo():
						reserve_ammo = maxi(0, reserve_ammo - 1)
					if is_instance_valid(game) and game.has_method("play_weapon_sfx"):
						game.play_weapon_sfx("shotgun_shell_insert", -7.0)
					var now_a: int = int(ammo_sidearm) if weapon_slot == 2 else int(ammo)
					if now_a < cur_mag_cap and (has_infinite_ammo() or reserve_ammo > 0):
						active_reload_duration = float(st.get("reload_time", 0.48))
						reload_left = active_reload_duration
					else:
						if is_instance_valid(game) and game.has_method("play_weapon_sfx"):
							game.play_weapon_sfx("shotgun_pump", -6.5)
			else:
				if weapon_slot == 2:
					ammo_sidearm = cur_mag_cap
				elif has_infinite_ammo():
					ammo = cur_mag_cap
				else:
					var need: int = cur_mag_cap - ammo
					var take: int = mini(need, maxi(0, reserve_ammo))
					ammo += take
					reserve_ammo -= take
			if is_instance_valid(weapon_view):
				weapon_view.set_empty_lockback((ammo_sidearm if weapon_slot == 2 else ammo) <= 0)
	if screen_shake > 0.0:
		screen_shake = maxf(0.0, screen_shake - delta * 2.4)
		shake_clock += delta * 46.0
	rotation.y = yaw + recoil_yaw_cur

	var direction = Vector2(
		float(key_down(KEY_D) or key_down(KEY_RIGHT)) - float(key_down(KEY_A) or key_down(KEY_LEFT)),
		float(key_down(KEY_S) or key_down(KEY_DOWN)) - float(key_down(KEY_W) or key_down(KEY_UP))
	).normalized()

	var ads_active := aiming and is_gun
	# Hold-Breath ([Shift] while ADS) stabilizes sniper/DMR sway by 85% for up to 3.5 seconds!
	if ads_active and key_down(KEY_SHIFT) and breath_stamina > 0.08:
		holding_breath = true
		breath_stamina = maxf(0.0, breath_stamina - delta)
	else:
		holding_breath = false
		breath_stamina = minf(3.5, breath_stamina + delta * 0.95)

	var wants_sprint := active and key_down(KEY_SHIFT) and direction.length() > 0.1 and not aiming
	if wants_sprint:
		lean_dir = 0
		if stance != STANCE_STAND:
			set_stance(STANCE_STAND, true)

	_update_stance_and_lean(delta)

	# Compute live breathing sway (reduced by Crouch/Prone, Bipod, Stock, and Hold-Breath!)
	sway_clock += delta
	var sway_amp := float(st.get("sway_amp", 0.0022))
	var bipod_deployed := bool(st.get("has_bipod", false)) and (stance == STANCE_CROUCH or stance == STANCE_PRONE)
	if stance == STANCE_PRONE:
		sway_amp *= 0.38
	elif stance == STANCE_CROUCH:
		sway_amp *= 0.65
	if bipod_deployed:
		sway_amp *= 0.30
	if holding_breath:
		sway_amp *= 0.15
	var sway_p := sin(sway_clock * 1.85) * sway_amp if ads_active else 0.0
	var sway_y := cos(sway_clock * 1.15) * sway_amp * 0.85 if ads_active else 0.0

	var reduce_shake: bool = bool(game.rules.setting("reduce_screen_shake", false)) if is_instance_valid(game) else false
	var max_pitch_down := -0.78 if stance == STANCE_PRONE else -1.35
	pitch = clampf(pitch, max_pitch_down, 1.35)
	var eff_shake := 0.0 if reduce_shake else screen_shake
	var shake_p := sin(shake_clock * 1.37) * eff_shake * eff_shake * 0.055 if eff_shake > 0.0 else 0.0
	var shake_r := cos(shake_clock * 1.91) * eff_shake * eff_shake * 0.048 if eff_shake > 0.0 else 0.0
	var cam_rec_p: float = float(recoil_pitch_cur) * (0.30 if reduce_shake else 1.0)
	camera.rotation.x = clampf(pitch + cam_rec_p + sway_p + shake_p, -1.45, 1.45)
	camera.rotation.y = sway_y
	camera.rotation.z = -effective_lean * LEAN_MAX_ROLL + shake_r

	# Live dynamic crosshair spread calculation (drives both Ballistics & dynamic HUD reticle!)
	var base_sp := float(st.get("ads_spread_deg", 0.18)) if ads_active else float(st.get("hip_spread_deg", 2.5))
	if not ads_active and bool(st.get("has_laser", false)) and not tactical_on:
		base_sp *= 1.95
	var move_sp := (Vector2(velocity.x, velocity.z).length() * (0.04 if ads_active else 0.24))
	if not is_on_floor():
		move_sp += 1.6
	if stance == STANCE_CROUCH:
		base_sp *= 0.78
	elif stance == STANCE_PRONE:
		base_sp *= 0.58
	current_spread_deg = clampf(base_sp + move_sp + bloom_spread * (0.28 if ads_active else 1.0), 0.04, 9.5)

	var zoom_f := active_zoom_factor()
	var use_optical_snap := third_person and ads_active and zoom_f >= 1.24
	effective_fp_view = (not third_person) or use_optical_snap

	var target_fov: float = 75.0
	if ads_active:
		if effective_fp_view:
			target_fov = clampf(72.0 / maxf(1.08, zoom_f), 11.5, 62.0)
		else:
			target_fov = 56.0
	var ads_t := maxf(0.10, float(st.get("ads_time", 0.22)))
	var fov_speed := clampf(3.6 / ads_t, 9.0, 26.0)
	camera.fov = lerpf(camera.fov, target_fov, minf(delta * fov_speed, 1))

	if is_instance_valid(weapon_view):
		weapon_view.set_scope_hidden(is_scope_overlay_active())
	if is_instance_valid(weapon_root):
		weapon_root.visible = effective_fp_view
	if is_instance_valid(player_body):
		player_body.set_first_person(effective_fp_view)

	if not effective_fp_view:
		# Smooth anti-wall-clipping over-the-shoulder Third-Person camera boom!
		var desired_dist := TP_DIST_ADS_IRON if ads_active else (TP_DIST_PRONE if stance == STANCE_PRONE else (TP_DIST_CROUCH if stance == STANCE_CROUCH else TP_DIST_STAND))
		var desired_sh := -TP_SHOULDER_X if lean_dir < 0 else TP_SHOULDER_X
		if ads_active:
			desired_sh *= 0.90
		var up_off := 0.28 if stance == STANCE_PRONE else (0.14 if stance == STANCE_CROUCH else (0.08 if ads_active else 0.18))
		var boom_rate := minf(delta * 14.0, 1.0)
		cam_shoulder_cur = lerpf(cam_shoulder_cur, desired_sh, boom_rate)

		var cam_pitch: float = camera.rotation.x
		var head_local := Vector3(cam_eye_offset.x, current_eye_y + up_off, 0.0)
		var pivot_local := head_local + Vector3(cam_shoulder_cur, 0.0, 0.0)
		var look_local := Vector3(0.0, sin(cam_pitch), -cos(cam_pitch)).normalized()
		var desired_local := pivot_local - look_local * desired_dist
		var resolved_dist := desired_dist

		if is_inside_tree() and get_world_3d() != null:
			var space := get_world_3d().direct_space_state
			var head_w := to_global(head_local)
			var pivot_w := to_global(pivot_local)
			var q_sh := PhysicsRayQueryParameters3D.create(head_w, pivot_w, 1 | 4 | 2048, [get_rid()])
			var hit_sh := space.intersect_ray(q_sh)
			if not hit_sh.is_empty():
				var sh_vec := pivot_w - head_w
				var sh_len := sh_vec.length()
				if sh_len > 0.01:
					var safe_sh := maxf(0.0, head_w.distance_to(hit_sh.position) - 0.20)
					pivot_w = head_w + sh_vec.normalized() * minf(sh_len, safe_sh)
			var cam_target_w := pivot_w + (to_global(desired_local) - to_global(pivot_local))
			var q_boom := PhysicsRayQueryParameters3D.create(pivot_w, cam_target_w, 1 | 4 | 2048, [get_rid()])
			var hit_boom := space.intersect_ray(q_boom)
			var final_w := cam_target_w
			if not hit_boom.is_empty():
				var pull_d := maxf(0.45, pivot_w.distance_to(hit_boom.position) - 0.24)
				resolved_dist = minf(desired_dist, pull_d)
				final_w = pivot_w + (cam_target_w - pivot_w).normalized() * resolved_dist
			if is_instance_valid(game) and game.active_layout != null:
				var min_gy: float = game.terrain_height(final_w.x, final_w.z) + 0.22
				if game.has_method("is_chengzhuang_map") and game.is_chengzhuang_map():
					min_gy = maxf(min_gy, float(game.active_layout.WATER_Y) + 0.24)
				if final_w.y < min_gy:
					final_w.y = min_gy
			camera.position = to_local(final_w)
			camera.rotation.z = -effective_lean * LEAN_MAX_ROLL * 0.42 + shake_r
		else:
			camera.position = desired_local
		cam_dist_cur = lerpf(cam_dist_cur, resolved_dist, boom_rate)
	else:
		cam_dist_cur = 0.0
		cam_shoulder_cur = 0.0

	var progress = clampf(reload_left / maxf(0.15, active_reload_duration), 0, 1) if is_gun else 0.0
	var target_pose = Vector3(0.0, -0.234, -0.44 if weapon_slot == 2 else -0.46) if ads_active else (Vector3(0.0, -0.145, -0.35) if weapon_slot == 1 else (Vector3(0.18, -0.235, -0.46) if weapon_slot == 2 else Vector3(0.21, -0.245, -0.58)))
	if not ads_active and is_gun and is_instance_valid(game.combat) and game.combat.zone >= 0:
		target_pose.y -= 0.075
	target_pose.y -= sin(progress * PI) * 0.042
	target_pose.x -= sin(progress * PI) * 0.035
	target_pose.z += recoil * 0.055
	var pose_speed := clampf(3.6 / maxf(0.10, float(st.get("ads_time", 0.22))), 10.0, 26.0)
	weapon_root.position = weapon_root.position.lerp(target_pose, minf(delta * pose_speed, 1))
	weapon_root.rotation.z = lerpf(weapon_root.rotation.z, -effective_lean * (0.04 if ads_active else 0.11), minf(delta * 14.0, 1.0))
	if is_instance_valid(weapon_view):
		weapon_view.animate(delta, progress, Vector2(velocity.x, velocity.z).length(), ads_active)
	if is_instance_valid(player_body):
		var local_v := basis.inverse() * velocity
		player_body.update_pose(delta, local_v, is_on_floor(), stance, effective_lean, pitch, ads_active, weapon_slot, recoil, progress)
	if not active or game.paused:
		velocity = Vector3.ZERO
		return

	var in_range_now: bool = is_instance_valid(game) and is_instance_valid(game.shooting_range) and game.shooting_range.active
	prev_in_water = in_water
	water_depth = 0.0
	if not in_range_now and is_instance_valid(game) and game.active_layout != null:
		if game.active_layout.has_method("water_depth_at"):
			water_depth = float(game.active_layout.water_depth_at(position.x, position.z, position.y))
		elif game.active_layout.has_method("is_in_stream") and game.active_layout.is_in_stream(position.x, position.z):
			var swy: float = float(game.active_layout.stream_water_y(position.z)) if game.active_layout.has_method("stream_water_y") else -0.1
			if position.y <= swy + 0.20:
				water_depth = clampf(swy - position.y + 0.14, 0.08, 0.35)
	in_water = water_depth > 0.04
	if water_depth >= 0.34 and stance == STANCE_PRONE:
		set_stance(STANCE_CROUCH, true)

	var sprinting := wants_sprint and stance == STANCE_STAND
	var speed = 6.1 if sprinting else 4.25
	if stance == STANCE_CROUCH:
		speed *= 0.62
	elif stance == STANCE_PRONE:
		speed *= 0.34
	if water_depth >= 0.28:
		speed *= 0.68  # Knee/waist-deep canal wading drag!
	elif in_water:
		speed *= 0.88  # Shallow ankle-water / rice paddy drag!
	if absf(effective_lean) > 0.15:
		speed *= 0.82
	if weapon_slot == 1:
		speed *= 1.12
	else:
		speed *= float(st.get("move_mult", 1.0))
		if ads_active:
			speed *= 0.84
	if "scout" in game.rules.profile.owned:
		speed *= 1.12
	if stim_left > 0:
		speed *= 1.24
	if is_instance_valid(game) and is_instance_valid(game.rangers):
		speed *= game.rangers.move_speed_multiplier()

	knockback_vel = knockback_vel.lerp(Vector3.ZERO, minf(delta * 8.5, 1.0))
	var move_direction = basis * Vector3(direction.x, 0, direction.y)
	velocity.x = lerpf(velocity.x, move_direction.x * speed, minf(delta * (8.5 if water_depth >= 0.28 else 12.0), 1)) + knockback_vel.x
	velocity.z = lerpf(velocity.z, move_direction.z * speed, minf(delta * (8.5 if water_depth >= 0.28 else 12.0), 1)) + knockback_vel.z
	var pre_land_vy: float = velocity.y
	if not is_on_floor():
		velocity.y -= (14.8 if in_water else 20.0) * delta
	elif key_down(KEY_SPACE):
		if stance != STANCE_STAND:
			set_stance(STANCE_STAND)
			held_keys.erase(KEY_SPACE)
		else:
			velocity.y = 5.45 if water_depth >= 0.28 else 6.2
			if in_water:
				_trigger_water_splash(1.25 if water_depth >= 0.28 else 0.80, true)
			else:
				game.play_sound("jump_a", -22)
	move_and_slide()
	var on_floor_now := is_on_floor()
	if in_water and (not prev_in_water or (on_floor_now and not prev_on_floor and pre_land_vy < -1.8)):
		var impact_amp := clampf(0.82 + absf(pre_land_vy) * 0.16, 0.82, 1.85)
		_trigger_water_splash(impact_amp, true)
	prev_on_floor = on_floor_now

	var in_range: bool = is_instance_valid(game) and is_instance_valid(game.shooting_range) and game.shooting_range.active
	if in_range:
		position.x = clampf(position.x, -14.0, 14.0)
		position.z = clampf(position.z, -10.0, 4.5)
	else:
		position.x = clampf(position.x, game.active_layout.MIN_X + 1.5, game.active_layout.MAX_X - 1.5)
		position.z = clampf(position.z, game.active_layout.MIN_Z + 1.5, game.active_layout.MAX_Z - 1.5)
		if game.has_method("is_chengzhuang_map") and game.is_chengzhuang_map():
			var clamped_cz: Vector3 = game.active_layout.clamp_walkable(position)
			position.x = clamped_cz.x
			position.z = clamped_cz.z
		if position.y < -5:
			position = Vector3(0, 2, 7)
	footstep_clock -= delta
	water_ripple_clock -= delta
	foliage_rustle_cd = maxf(0.0, foliage_rustle_cd - delta)
	if in_water and water_ripple_clock <= 0.0:
		water_ripple_clock = 1.45
		if is_instance_valid(game) and is_instance_valid(game.chengzhuang_world) and game.chengzhuang_world.has_method("register_water_ripple"):
			game.chengzhuang_world.register_water_ripple(position, 0.42 if water_depth >= 0.28 else 0.28)
	if on_floor_now and direction.length() > 0.1:
		var bob_amp := (0.003 if ads_active else 0.006) if stance != STANCE_STAND else (0.004 if ads_active else 0.010)
		weapon_root.position.y += sin(Time.get_ticks_msec() * 0.009) * bob_amp
		if footstep_clock <= 0:
			if in_water:
				var w_amp := (1.05 if sprinting else 0.72) if water_depth >= 0.28 else 0.48
				_trigger_water_splash(w_amp, false)
				footstep_clock = 0.36 if sprinting else 0.50
			else:
				var step_vol := -32 if stance == STANCE_PRONE else (-29 if stance == STANCE_CROUCH else -26)
				game.play_sound("land", step_vol)
				footstep_clock = 0.33 if speed > 5 else (0.62 if stance == STANCE_PRONE else 0.46)

func _trigger_water_splash(intensity: float = 1.0, heavy: bool = false):
	if not is_instance_valid(game):
		return
	if is_instance_valid(game.chengzhuang_world) and game.chengzhuang_world.has_method("spawn_water_splash"):
		game.chengzhuang_world.spawn_water_splash(position, intensity)
	var sfx_id := "water_enter_body" if heavy else ("wade_step_deep" if water_depth >= 0.28 else "wade_step_shallow")
	last_water_sfx_id = sfx_id
	var vol := (-7.5 if heavy else (-11.0 if water_depth >= 0.28 else -13.0)) + clampf((intensity - 0.8) * 2.5, -3.0, 2.5)
	if game.has_method("play_sfx"):
		game.play_sfx(sfx_id, vol)

func play_foliage_rustle():
	if foliage_rustle_cd > 0.0 or not is_instance_valid(game):
		return
	foliage_rustle_cd = 0.48
	if game.has_method("play_sfx"):
		game.play_sfx("foliage_rustle", -15.5)

func add_screen_shake(amount: float):
	if is_instance_valid(game) and bool(game.rules.setting("reduce_screen_shake", false)):
		screen_shake = 0.0
		return
	screen_shake = clampf(maxf(screen_shake, amount), 0.0, 1.2)

func reload():
	if weapon_slot == 1:
		return
	var st := active_firearm_stats()
	var mag_cap := int(st.get("mag_size", 10))
	var cur_a: int = int(ammo_sidearm) if weapon_slot == 2 else int(ammo)
	if reload_left <= 0 and cur_a < mag_cap:
		if weapon_slot == 0 and not has_infinite_ammo() and reserve_ammo <= 0:
			game.play_sfx("dry_fire", -8)
			game._notice("主武器备弹耗尽！按 [3] 秒切战术手枪，或 [2] 匕首近战补弹！", Color("ffd27d"))
			return
		active_reload_duration = float(st.get("reload_time", RELOAD_SECONDS))
		reload_left = active_reload_duration
		reload_sfx_stage = 0
		if bool(st.get("shell_by_shell", false)):
			if is_instance_valid(game) and game.has_method("play_weapon_sfx"):
				game.play_weapon_sfx("shotgun_shell_insert", -8.0)
		elif weapon_slot == 2 and is_instance_valid(game) and game.has_method("play_weapon_sfx"):
			game.play_weapon_sfx("reload_pistol_full", -9.0)
		else:
			game.play_sfx("reload_mag_out", -10)

func _perform_knife_slash():
	knife_cooldown = 0.38
	slash_combo += 1
	if is_instance_valid(weapon_view):
		weapon_view.trigger_knife_slash(slash_combo)
	if is_instance_valid(player_body):
		player_body.trigger_knife_slash(slash_combo)
	game.play_sfx("knife_slash", -8)
	game.melee_strike(camera)

func shoot():
	if not active or game.paused:
		return
	if weapon_slot == 1:
		if knife_cooldown <= 0:
			_perform_knife_slash()
		return
	var st := active_firearm_stats()
	# Shell-by-shell shotgun allows instant reload cancel to shoot!
	var cur_a: int = int(ammo_sidearm) if weapon_slot == 2 else int(ammo)
	if reload_left > 0:
		if bool(st.get("shell_by_shell", false)) and cur_a > 0:
			reload_left = 0.0
			reload_sfx_stage = 0
		else:
			return
	if cooldown > 0:
		return
	if cur_a <= 0:
		burst_remaining = 0
		if weapon_slot == 2 or has_infinite_ammo() or reserve_ammo > 0:
			reload()
		else:
			cooldown = 0.28
			game.play_sfx("dry_fire", -8)
			game._notice("主弹匣已空且无备弹！按 [3] 掏出战术手枪，或 [2] 匕首补弹", Color("ffd27d"))
		return

	if weapon_slot == 2:
		ammo_sidearm -= 1
		cur_a = ammo_sidearm
	else:
		ammo -= 1
		cur_a = ammo
	if burst_remaining > 0:
		burst_remaining -= 1

	cooldown = float(st.get("cooldown", 0.16))
	var bipod_on := bool(st.get("has_bipod", false)) and (stance == STANCE_CROUCH or stance == STANCE_PRONE)
	var stance_rec := 0.50 if stance == STANCE_PRONE else (0.72 if stance == STANCE_CROUCH else 1.0)
	if bipod_on:
		stance_rec *= 0.45

	var rv := float(st.get("recoil_v", 0.021)) * stance_rec
	var rh := float(st.get("recoil_h", 0.008)) * stance_rec
	# Authentic climb + organic horizontal sway + crisp visual kickback!
	recoil = minf(1.6, recoil + clampf(rv * 38.0, 0.35, 1.45))
	recoil_pitch_cur = minf(0.18, recoil_pitch_cur + rv * (0.85 if aiming else 1.10))
	recoil_yaw_cur = clampf(recoil_yaw_cur + randf_range(-rh, rh), -0.08, 0.08)
	# Subtle permanent muzzle rise on sustained full-auto (controlled smoothly by pulling mouse down!)
	var reduce_s: bool = bool(game.rules.setting("reduce_screen_shake", false)) if is_instance_valid(game) else false
	pitch = clampf(pitch + rv * (0.14 if reduce_s else 0.34), -1.35, 1.35)
	bloom_spread = minf(5.5, bloom_spread + clampf(rv * 52.0, 0.35, 2.2))

	if is_instance_valid(weapon_view):
		weapon_view.shot()
		weapon_view.set_empty_lockback(cur_a <= 0)
	if is_instance_valid(player_body):
		player_body.trigger_shot()

	var is_sup := bool(st.get("suppressed", false))
	var sfx_grp := str(st.get("sfx_group", "carbine"))
	add_screen_shake(clampf(rv * (4.5 if is_sup else 9.5), 0.08, 0.42))

	shot_variant_idx = (shot_variant_idx + 1) % 2
	if is_instance_valid(game) and game.has_method("play_weapon_sfx"):
		if is_sup:
			var sup_key := "shot_suppressed_pistol" if sfx_grp == "pistol" else ("shot_suppressed_smg" if sfx_grp == "smg" else "shot_suppressed_rifle")
			game.play_weapon_sfx(sup_key, -6.5, 0.04)
		else:
			var shot_key := "shot_%s_%d" % [sfx_grp, shot_variant_idx + 1]
			game.play_weapon_sfx(shot_key, -5.0, 0.045)
	else:
		game.play_sfx("shot_suppressed" if is_sup else "shot_rifle", -6)

	if bool(st.get("shell_by_shell", false)):
		pump_sfx_timer = 0.24
	shell_clink_timer = 0.34
	game.fire(camera)
