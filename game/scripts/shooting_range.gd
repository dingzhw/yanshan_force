extends Node3D
## Live Tactical Shooting Range (实弹试枪靶场 · v0.10.0_dev4).
## Launched 1-click from the 3D Gunsmith Workbench so players immediately test recoil, bullet drop,
## optic zoom, suppressor acoustics, shotgun spread, and bullet-hole grouping wall (弹着点散布纸靶),
## then press [Tab] or [Esc] to return straight to the Gunsmith Workbench!

const WeaponCatalog = preload("res://scripts/weapon_catalog.gd")

var game
var active := false
var range_root: Node3D
var steel_plates: Array[Dictionary] = []
var moving_drone: Node3D
const RANGE_ORIGIN := Vector3(0.0, 120.0, 0.0)
var drone_base_pos := Vector3(5.4, 2.2, -32.0)
var drone_t := 0.0
var paper_wall_pos := Vector3(-4.2, 1.8, -20.0)
var paper_hits: Array[Vector2] = []
var paper_markers: Array[MeshInstance3D] = []
var hud_label: Label
var stats_banner: Label
var range_hud: Control
var last_hit_text := "朝前方 15m/35m/65m/100m 钢靶或左侧 20m 散布墙实弹射击 · [F] 换新靶纸 · [Tab] 秒回改枪台"

func setup(main_game):
	game = main_game

func start_range(weapon_id: String, loadout: Dictionary):
	cleanup()
	active = true
	last_hit_text = "朝前方 15m/35m/65m/100m 钢靶或左侧 20m 散布墙实弹射击 · [F] 换新靶纸 · [Tab] 秒回改枪台"
	range_root = Node3D.new()
	range_root.name = "LiveShootingRange"
	range_root.position = RANGE_ORIGIN
	add_child(range_root)

	_build_range_arena()
	_build_range_hud(weapon_id, loadout)

	# Place player cleanly grounded on elevated isolated Firing Bay Bench facing -Z down the 120m ballistic lane!
	game.player.position = RANGE_ORIGIN
	game.player.yaw = 0.0
	game.player.pitch = 0.0
	game.player.velocity = Vector3.ZERO
	game.player.set_stance(game.player.STANCE_STAND)
	game.player.active = true
	game.player.select_weapon(0)
	if game.player.has_method("refresh_weapon_loadout"):
		game.player.refresh_weapon_loadout(true)
	game.paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func cleanup():
	active = false
	steel_plates.clear()
	paper_hits.clear()
	paper_markers.clear()
	moving_drone = null
	if is_instance_valid(range_root):
		range_root.queue_free()
		range_root = null
	if is_instance_valid(range_hud):
		range_hud.queue_free()
		range_hud = null

func _mk_static_box(parent: Node3D, pos: Vector3, sz: Vector3, col: Color, metal: float = 0.15, rough: float = 0.78, meta: Dictionary = {}) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.position = pos
	sb.collision_layer = 1
	for k in meta.keys():
		sb.set_meta(k, meta[k])
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = sz
	cs.shape = sh
	sb.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.metallic = metal
	mat.roughness = rough
	mi.material_override = mat
	sb.add_child(mi)
	parent.add_child(sb)
	return sb

func _mk_3d_sign(parent: Node3D, txt: String, pos: Vector3, px_sz: float = 0.012, col: Color = Color("eef7f4")) -> Label3D:
	var l := Label3D.new()
	l.text = txt
	l.position = pos
	l.pixel_size = px_sz
	l.font_size = 38
	l.modulate = col
	l.outline_size = 8
	l.outline_modulate = Color("0a1418")
	parent.add_child(l)
	return l

func _build_range_arena():
	# 135m outdoor tactical concrete & gravel shooting range bay
	_mk_static_box(range_root, Vector3(0, -0.25, -58), Vector3(34, 0.5, 140), Color("3c454a"), 0.05, 0.88)
	# Side berm walls & bullet-stop sand backstop at -122m
	_mk_static_box(range_root, Vector3(-16.5, 3.0, -58), Vector3(1.5, 6.5, 140), Color("4f5854"), 0.05, 0.90)
	_mk_static_box(range_root, Vector3(16.5, 3.0, -58), Vector3(1.5, 6.5, 140), Color("4f5854"), 0.05, 0.90)
	_mk_static_box(range_root, Vector3(0, 4.5, -122), Vector3(34, 9.5, 4.0), Color("685b48"), 0.02, 0.94)
	_mk_static_box(range_root, Vector3(0, 2.5, 6.5), Vector3(34, 5.5, 1.5), Color("323b42"), 0.12, 0.82)

	# Firing Bay Canopy & Wooden Bench Table
	_mk_static_box(range_root, Vector3(0, 3.4, -0.5), Vector3(14, 0.25, 5.5), Color("202c34"), 0.55, 0.48)
	_mk_static_box(range_root, Vector3(2.4, 0.82, -1.6), Vector3(2.2, 0.12, 0.9), Color("583d28"), 0.05, 0.72)
	_mk_3d_sign(range_root, "烟山战术实弹靶场 · BALLISTICS TEST RANGE", Vector3(0, 3.12, -3.45), 0.0046, Color("66efc5"))

	# Distance lane stripes & signs
	for dist in [15, 35, 65, 100]:
		var stripe := MeshInstance3D.new()
		var sb := BoxMesh.new()
		sb.size = Vector3(28.0, 0.02, 0.28)
		stripe.mesh = sb
		stripe.position = Vector3(0, 0.015, -float(dist))
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color("d8b85c") if dist == 35 else Color("8aa8a6")
		stripe.material_override = sm
		range_root.add_child(stripe)
		_mk_3d_sign(range_root, "%d M" % dist, Vector3(9.2, 1.15, -float(dist)), 0.011, Color("f6ce72"))

	# Reactive Steel Targets staggered cleanly across X (35m dead-center zeroing, 100m unobstructed left lane!)
	var plate_specs := [
		{"dist": 15.0, "x": 3.6, "sz": Vector3(0.62, 0.82, 0.08), "col": Color("58e2b8"), "label": "15m 近距钢靶", "lpx": 0.0065},
		{"dist": 35.0, "x": 0.0, "sz": Vector3(0.74, 1.05, 0.08), "col": Color("f6ce72"), "label": "35m 归零钢靶", "lpx": 0.0080},
		{"dist": 65.0, "x": 2.8, "sz": Vector3(0.92, 1.25, 0.08), "col": Color("f29a54"), "label": "65m 中远钢靶", "lpx": 0.010},
		{"dist": 100.0, "x": -4.2, "sz": Vector3(1.15, 1.55, 0.10), "col": Color("ff766e"), "label": "100m 狙击钢靶", "lpx": 0.012},
	]
	for idx in plate_specs.size():
		var ps: Dictionary = plate_specs[idx]
		var z_p := -float(ps["dist"])
		var pivot := Node3D.new()
		pivot.position = Vector3(float(ps["x"]), 0.0, z_p)
		range_root.add_child(pivot)
		# Stand post
		_mk_static_box(pivot, Vector3(0, 0.65, 0), Vector3(0.12, 1.3, 0.12), Color("242e36"), 0.72, 0.42)
		# Hinge pivot for reactive steel clang rock-back!
		var hinge := Node3D.new()
		hinge.position = Vector3(0, 1.30, 0)
		pivot.add_child(hinge)
		var sz: Vector3 = ps["sz"]
		var plate := _mk_static_box(hinge, Vector3(0, sz.y * 0.5, 0), sz, ps["col"], 0.85, 0.28, {
			"range_target": "steel",
			"plate_idx": idx,
			"dist": float(ps["dist"]),
		})
		plate.collision_layer = 1 | 2
		_mk_3d_sign(pivot, str(ps["label"]), Vector3(0, 1.48 + sz.y, 0), float(ps.get("lpx", 0.009)), ps["col"])
		steel_plates.append({"hinge": hinge, "rock": 0.0, "hits": 0, "dist": float(ps["dist"])})

	# 20m Left Ballistic Grouping Paper Wall (records persistent bullet holes + calculates MOA spread cm!)
	var wall_frame := _mk_static_box(range_root, paper_wall_pos + Vector3(0, 0, -0.09), Vector3(3.2, 3.2, 0.14), Color("26323a"), 0.50, 0.55)
	wall_frame.collision_layer = 1
	var paper := _mk_static_box(range_root, paper_wall_pos, Vector3(2.8, 2.8, 0.04), Color("eef2ea"), 0.0, 0.92, {
		"range_target": "paper",
		"dist": 20.0,
	})
	paper.collision_layer = 1 | 2
	# Concentric bullseye rings on paper wall
	for ring_spec in [[0.55, Color("203038")], [0.30, Color("288e7c")], [0.10, Color("e84848")]]:
		var rm := MeshInstance3D.new()
		var rc := CylinderMesh.new()
		rc.top_radius = float(ring_spec[0])
		rc.bottom_radius = float(ring_spec[0])
		rc.height = 0.012
		rc.radial_segments = 28
		rm.mesh = rc
		rm.rotation.x = PI * 0.5
		rm.position = paper_wall_pos + Vector3(0, 0, 0.024 + (0.004 if float(ring_spec[0]) < 0.35 else 0.0) + (0.004 if float(ring_spec[0]) < 0.15 else 0.0))
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = ring_spec[1]
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rm.material_override = rmat
		range_root.add_child(rm)
	_mk_3d_sign(range_root, "20m 散布弹着点白墙 ([F] 换新靶纸)", paper_wall_pos + Vector3(0, 1.72, 0), 0.010, Color("66efc5"))

	# 32m Moving Tactical Word-Shield Drone Target
	moving_drone = Node3D.new()
	moving_drone.position = drone_base_pos
	range_root.add_child(moving_drone)
	var db := _mk_static_box(moving_drone, Vector3.ZERO, Vector3(1.15, 0.72, 0.16), Color("1b525a"), 0.45, 0.35, {
		"range_target": "drone",
		"dist": 32.0,
	})
	db.collision_layer = 1 | 2
	_mk_3d_sign(moving_drone, "移动词盾靶 · PRECISION", Vector3(0, 0.0, 0.11), 0.009, Color("66efc5"))

func _build_range_hud(weapon_id: String, loadout: Dictionary):
	range_hud = Control.new()
	range_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	range_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.ui.add_child(range_hud)

	var top := Panel.new()
	top.position = Vector2(210, 12)
	top.size = Vector2(860, 56)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.032, 0.062, 0.080, 0.88)
	sb.border_color = Color(0.40, 0.90, 0.76, 0.55)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	top.add_theme_stylebox_override("panel", sb)
	range_hud.add_child(top)

	var w := WeaponCatalog.get_weapon(weapon_id)
	var st := WeaponCatalog.compute_stats(weapon_id, loadout)
	stats_banner = Label.new()
	stats_banner.position = Vector2(14, 6)
	stats_banner.size = Vector2(832, 22)
	stats_banner.add_theme_font_size_override("font_size", 14)
	stats_banner.add_theme_color_override("font_color", Color("66efc5"))
	stats_banner.text = "🎯 实弹试枪靶场 · %s | 初速 %dm/s · 射速 %dRPM · 噪距 %dm · [N]切连发 · [L]激光/手电 · [Shift]屏息 · [Tab]回改枪台" % [
		str(w.get("name", weapon_id)), int(round(float(st["muzzle_velocity"]))), int(round(float(st["rpm"]))), int(round(float(st["noise_radius"])))
	]
	top.add_child(stats_banner)

	hud_label = Label.new()
	hud_label.position = Vector2(14, 30)
	hud_label.size = Vector2(832, 22)
	hud_label.add_theme_font_size_override("font_size", 13)
	hud_label.add_theme_color_override("font_color", Color("f6ce72"))
	hud_label.text = last_hit_text
	top.add_child(hud_label)

func reset_paper_wall():
	paper_hits.clear()
	for m in paper_markers:
		if is_instance_valid(m):
			m.queue_free()
	paper_markers.clear()
	last_hit_text = "✓ 已更换全新 20m 散布靶纸 — 开火测试你的改枪压枪散布吧！"
	if is_instance_valid(hud_label):
		hud_label.text = last_hit_text

func on_projectile_hit(collider: Node, hit_pos: Vector3, drop_cm: float, speed_ms: float) -> bool:
	if not active or not is_instance_valid(collider) or not collider.has_meta("range_target"):
		return false
	var kind := str(collider.get_meta("range_target", ""))
	var dist := float(collider.get_meta("dist", 20.0))
	if kind == "steel":
		var pidx := int(collider.get_meta("plate_idx", 0))
		if pidx >= 0 and pidx < steel_plates.size():
			steel_plates[pidx]["rock"] = 1.0
			steel_plates[pidx]["hits"] = int(steel_plates[pidx]["hits"]) + 1
		if game.has_method("play_weapon_sfx"):
			game.play_weapon_sfx("impact_metal", -4.0)
		last_hit_text = "⚡ 命中 %.0fm 钢靶！弹速 %.0f m/s · 弹道下坠 %+.1f cm · 命中反馈清晰！" % [dist, speed_ms, drop_cm]
	elif kind == "paper":
		var world_wall := RANGE_ORIGIN + paper_wall_pos
		var rel := Vector2(hit_pos.x - world_wall.x, hit_pos.y - world_wall.y)
		paper_hits.append(rel)
		if paper_hits.size() > 60:
			paper_hits.pop_front()
		var dot := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.024
		sm.height = 0.012
		dot.mesh = sm
		dot.position = Vector3(hit_pos.x - RANGE_ORIGIN.x, hit_pos.y - RANGE_ORIGIN.y, paper_wall_pos.z + 0.036)
		var dmat := StandardMaterial3D.new()
		dmat.albedo_color = Color("ff4444") if rel.length() < 0.14 else Color("141a1e")
		dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		dot.material_override = dmat
		range_root.add_child(dot)
		paper_markers.append(dot)
		var group_cm := _compute_grouping_cm()
		last_hit_text = "🎯 20m 散布墙第 %d 发 · 偏心 %.1f cm · 弹着散布圈直径 %.1f cm（越改枪越密集！）" % [paper_hits.size(), rel.length() * 100.0, group_cm]
	elif kind == "drone":
		if game.has_method("play_weapon_sfx"):
			game.play_weapon_sfx("impact_metal", -5.0)
		last_hit_text = "✨ 命中 32m 移动词盾靶！开镜追踪与提前量极佳！"
	if is_instance_valid(hud_label):
		hud_label.text = last_hit_text
	return true

func _compute_grouping_cm() -> float:
	if paper_hits.size() < 2:
		return 0.0
	var max_d := 0.0
	for i in paper_hits.size():
		for j in range(i + 1, paper_hits.size()):
			max_d = maxf(max_d, paper_hits[i].distance_to(paper_hits[j]))
	return max_d * 100.0

func _process(delta: float):
	if not active:
		return
	drone_t += delta
	if is_instance_valid(moving_drone):
		moving_drone.position.x = drone_base_pos.x + sin(drone_t * 1.15) * 2.6
		moving_drone.position.y = drone_base_pos.y + sin(drone_t * 2.3) * 0.28
	for sp in steel_plates:
		var r: float = float(sp["rock"])
		if r > 0.0:
			r = maxf(0.0, r - delta * 4.2)
			sp["rock"] = r
			var h: Node3D = sp["hinge"]
			if is_instance_valid(h):
				h.rotation.x = -sin(r * PI) * 0.42
