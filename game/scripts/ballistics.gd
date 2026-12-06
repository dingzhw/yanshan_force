extends Node3D
## Physical Ballistics, Supersonic Tracers, Gravity Drop & 6-Material Impact Engine (v0.10.1).
## - 180..480 m/s swept-segment zero-tunneling flight
## - 35m zeroed realistic gravity drop (visible at 65m-120m, flattened by Heavy Match Barrel & DMR)
## - Glowing supersonic tracer ribbons (subdued when suppressed)
## - Multi-pellet shotgun spread (8 pellets) & high-velocity slug override
## - Surface-aligned procedural 128x128 RGBA impact decals (ZERO protruding cylinders!):
##     • metal / metal_drum: crimped brushed-silver rim + punched dark core + scorch halo + bright sparks + hollow drum/steel clang
##     • wood: jagged torn fibers & tan splinters + flying wood chips + dry woody thwack-crack
##     • wall: chipped white plaster exposing terracotta brick/mortar core + chalk dust puff + masonry crumble
##     • stone: pitted granite crater + pale chipped rim + radiating fracture cracks + rock chips + flinty crack
##     • dirt: organic dark soil divot + earthy clods + muffled soil thump
##     • water: live wave ripple + water droplets + canal splash (zero decal)
## - Friendly NPCs on LAYER_BULLET_PASS (2048) are excluded from BALLISTIC_MASK so bullets pass cleanly
##   without ever spawning floating air-wall decals!

const ChengzhuangLayout = preload("res://scripts/chengzhuang_layout.gd")

var game
var projectiles: Array[Dictionary] = []
var tracers_root: Node3D
var decals_root: Node3D
var sparks_root: Node3D
var bullet_holes: Array[MeshInstance3D] = []
var transient_fx: Array[Dictionary] = []

var force_physical_in_headless := false
var last_impact_material: String = ""
var last_impact_sfx: String = ""

const MAX_BULLET_HOLES := 72
const ZERO_DISTANCE := 35.0
const BASE_GRAVITY := 9.8
const MAX_FLIGHT_SECONDS := 1.45
const BALLISTIC_MASK := 1 | 2 | 4 | 16 | 32 | 64 | 128 | 256 | 512 | 1024

var _tracer_mat_std: StandardMaterial3D
var _tracer_mat_sup: StandardMaterial3D
var _spark_mat: StandardMaterial3D
var _water_mat: StandardMaterial3D
var _dust_mat: StandardMaterial3D
var _plaster_dust_mat: StandardMaterial3D
var _wood_chip_mat: StandardMaterial3D
var _stone_chip_mat: StandardMaterial3D
var _dirt_clod_mat: StandardMaterial3D

var _tracer_mesh: CylinderMesh
var _decal_quad_mesh: QuadMesh
var _puff_quad_mesh: QuadMesh
var _spark_mesh: BoxMesh
var _chip_mesh: BoxMesh
var _splash_mesh: SphereMesh
var _puff_tex: ImageTexture = null

var _decal_mats: Dictionary = {}  # mat_kind -> StandardMaterial3D


func setup(main_game):
	game = main_game


func _ready():
	tracers_root = Node3D.new()
	tracers_root.name = "BallisticTracers"
	add_child(tracers_root)

	decals_root = Node3D.new()
	decals_root.name = "BulletHoleDecals"
	add_child(decals_root)

	sparks_root = Node3D.new()
	sparks_root.name = "ImpactTransientFX"
	add_child(sparks_root)

	_tracer_mat_std = StandardMaterial3D.new()
	_tracer_mat_std.albedo_color = Color(1.0, 0.90, 0.56, 0.95)
	_tracer_mat_std.emission_enabled = true
	_tracer_mat_std.emission = Color("ffcb5c")
	_tracer_mat_std.emission_energy_multiplier = 4.6
	_tracer_mat_std.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_tracer_mat_std.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_tracer_mat_sup = StandardMaterial3D.new()
	_tracer_mat_sup.albedo_color = Color(0.65, 0.94, 0.92, 0.45)
	_tracer_mat_sup.emission_enabled = true
	_tracer_mat_sup.emission = Color("70f2dc")
	_tracer_mat_sup.emission_energy_multiplier = 1.6
	_tracer_mat_sup.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_tracer_mat_sup.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_spark_mat = StandardMaterial3D.new()
	_spark_mat.albedo_color = Color("ffe69a")
	_spark_mat.emission_enabled = true
	_spark_mat.emission = Color("ffaa38")
	_spark_mat.emission_energy_multiplier = 5.2
	_spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_water_mat = StandardMaterial3D.new()
	_water_mat.albedo_color = Color(0.84, 0.95, 1.0, 0.85)
	_water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_water_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_dust_mat = _make_soft_puff_mat(Color(0.76, 0.72, 0.64, 0.58))
	_plaster_dust_mat = _make_soft_puff_mat(Color(0.94, 0.92, 0.88, 0.68))

	_wood_chip_mat = StandardMaterial3D.new()
	_wood_chip_mat.albedo_color = Color("b68652")
	_wood_chip_mat.roughness = 0.86

	_stone_chip_mat = StandardMaterial3D.new()
	_stone_chip_mat.albedo_color = Color("6e7478")
	_stone_chip_mat.roughness = 0.90

	_dirt_clod_mat = StandardMaterial3D.new()
	_dirt_clod_mat.albedo_color = Color("52422e")
	_dirt_clod_mat.roughness = 0.95

	_tracer_mesh = CylinderMesh.new()
	_tracer_mesh.top_radius = 0.011
	_tracer_mesh.bottom_radius = 0.005
	_tracer_mesh.height = 1.0
	_tracer_mesh.radial_segments = 6

	# Flat surface-aligned QuadMesh (ZERO protruding cylinder thickness!)
	_decal_quad_mesh = QuadMesh.new()
	_decal_quad_mesh.size = Vector2(1.0, 1.0)
	_decal_quad_mesh.orientation = PlaneMesh.FACE_Y

	# Soft radial-Gaussian billboard quad for organic dust/chalk/sawdust impact clouds (ZERO hard sphere bubbles!)
	_puff_quad_mesh = QuadMesh.new()
	_puff_quad_mesh.size = Vector2(0.32, 0.32)

	_spark_mesh = BoxMesh.new()
	_spark_mesh.size = Vector3(0.016, 0.016, 0.17)

	_chip_mesh = BoxMesh.new()
	_chip_mesh.size = Vector3(0.036, 0.016, 0.058)

	_splash_mesh = SphereMesh.new()
	_splash_mesh.radius = 0.11
	_splash_mesh.height = 0.22


func _hash01(x: float, y: float, seed_v: float) -> float:
	var v := sin(x * 127.1 + y * 311.7 + seed_v * 74.7) * 43758.5453123
	return v - floor(v)


func _make_soft_puff_mat(tint: Color) -> StandardMaterial3D:
	if _puff_tex == null:
		var ps := 48
		var pimg := Image.create(ps, ps, false, Image.FORMAT_RGBA8)
		var ph := float(ps) * 0.5
		for y in ps:
			var dy := (float(y) + 0.5 - ph) / ph
			for x in ps:
				var dx := (float(x) + 0.5 - ph) / ph
				var r := sqrt(dx * dx + dy * dy)
				var wisp := 0.82 + 0.18 * sin(atan2(dy, dx) * 5.0 + r * 4.0)
				var a := clampf(exp(-r * r * 3.8) * (1.0 - smoothstep(0.65, 1.0, r)) * wisp, 0.0, 1.0)
				pimg.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
		_puff_tex = ImageTexture.create_from_image(pimg)
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.albedo_texture = _puff_tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	return m


func _ensure_decal_material(kind: String) -> StandardMaterial3D:
	var canonical := "metal" if kind == "metal_drum" else kind
	if _decal_mats.has(canonical):
		return _decal_mats[canonical]

	var sz := 96
	var img := Image.create(sz, sz, true, Image.FORMAT_RGBA8)
	var half := float(sz) * 0.5

	for py in sz:
		var ny := (float(py) + 0.5 - half) / half
		for px in sz:
			var nx := (float(px) + 0.5 - half) / half
			var r := sqrt(nx * nx + ny * ny)
			var ang := atan2(ny, nx)
			var n1 := _hash01(floor(nx * 14.0), floor(ny * 14.0), 11.0)
			var n2 := sin(ang * 5.0 + 0.7) * 0.5 + sin(ang * 11.0 - 1.3) * 0.35 + cos(ang * 17.0 + 2.1) * 0.25
			var col := Color(0, 0, 0, 0)

			if canonical == "metal":
				# Jagged dark punched core + bright brushed-silver crimped metallic rim + subtle gunsmoke scorch
				var jag := 1.0 + n2 * 0.16 + (n1 - 0.5) * 0.10
				var rr := r / maxf(0.25, jag)
				if rr < 0.22:
					# Pitch-black deep punched entry cavity
					var shade := lerpf(0.02, 0.07, rr / 0.22)
					col = Color(shade, shade, shade + 0.01, 0.98)
				elif rr < 0.38:
					# Bright crimped brushed-steel glint rim (catches directional light!)
					var t := (rr - 0.22) / 0.16
					var rim_b := lerpf(0.84, 0.42, t) + 0.14 * cos(ang - 0.85)
					col = Color(clampf(rim_b, 0.2, 0.98), clampf(rim_b * 1.02, 0.2, 0.99), clampf(rim_b * 1.06, 0.2, 1.0), 0.94)
				elif rr < 0.84:
					# Soft radial soot/gunpowder burn ring fading seamlessly into surface
					var t := (rr - 0.38) / 0.46
					var alpha := pow(1.0 - t, 2.2) * (0.42 + 0.16 * n1)
					col = Color(0.08, 0.08, 0.09, alpha)

			elif canonical == "wood":
				# Elongated along timber grain (X) + torn pale-tan splinters radiating asymmetrically!
				var gx := nx * 0.76
				var gy := ny * 1.24
				var gr := sqrt(gx * gx + gy * gy)
				var grain_wave := sin(ny * 34.0 + n1 * 2.4) * 0.5 + 0.5
				var splinters := pow(maxf(0.0, cos(ang * 4.0 + 0.3) * 0.5 + cos(ang * 9.0 - 0.9) * 0.5), 2.0)
				var rr := gr / maxf(0.35, 0.88 + splinters * 0.32)
				if rr < 0.20:
					col = Color(0.06, 0.04, 0.025, 0.97)
				elif rr < 0.46:
					# Fresh exposed pale-ochre torn inner wood splinters!
					var t := (rr - 0.20) / 0.26
					var c_in := Color(0.22, 0.14, 0.08)
					var c_sp := Color(0.68, 0.50, 0.30).lerp(Color(0.46, 0.32, 0.18), grain_wave * 0.55)
					var mix_c := c_in.lerp(c_sp, clampf(t * 1.35, 0.0, 1.0))
					var alpha := clampf((1.0 - t * 0.45) * (0.72 + splinters * 0.35), 0.0, 0.94)
					col = Color(mix_c.r, mix_c.g, mix_c.b, alpha)
				elif gr < 0.86:
					# Fine jagged wood-grain splits trailing out along X grain
					var t := (gr - 0.46) / 0.40
					var streak := smoothstep(0.55, 0.92, splinters) * (1.0 - t)
					var bruise := pow(1.0 - t, 2.0) * 0.26
					var alpha := clampf(streak * 0.72 + bruise, 0.0, 0.80)
					var c_tr := Color(0.52, 0.38, 0.22) if streak > 0.25 else Color(0.18, 0.12, 0.07)
					col = Color(c_tr.r, c_tr.g, c_tr.b, alpha)

			elif canonical == "wall":
				# Chipped Jiangnan white plaster crater exposing terracotta brick & mortar + hairline cracks!
				var jag := 1.0 + n2 * 0.22 + (n1 - 0.5) * 0.14
				var rr := r / maxf(0.28, jag)
				var crack_val := 0.0
				for ci in 6:
					var c_ang := float(ci) * 1.047 + sin(float(ci) * 3.7) * 0.35
					var da := absf(wrapf(ang - c_ang + sin(r * 14.0 + float(ci)) * 0.08, -PI, PI))
					if r > 0.26 and r < 0.90 and da < (0.036 * (1.0 - r * 0.65)):
						crack_val = maxf(crack_val, (1.0 - da / 0.036) * (1.0 - r))
				if rr < 0.20:
					col = Color(0.08, 0.06, 0.06, 0.96)
				elif rr < 0.44:
					# Exposed terracotta brick & shadowed grey mortar inside chipped plaster!
					var t := (rr - 0.20) / 0.24
					var brick_c := Color(0.46, 0.28, 0.22).lerp(Color(0.36, 0.34, 0.32), 0.35 + 0.35 * n1)
					col = Color(brick_c.r, brick_c.g, brick_c.b, lerpf(0.95, 0.86, t))
				elif rr < 0.62:
					# Crisp chalky broken white-plaster lip!
					var t := (rr - 0.44) / 0.18
					var lip := lerpf(0.84, 0.66, t)
					col = Color(lip, lip * 0.98, lip * 0.94, lerpf(0.84, 0.12, t))
				elif crack_val > 0.02:
					col = Color(0.16, 0.15, 0.14, clampf(crack_val * 1.45, 0.0, 0.85))
				elif r < 0.88:
					# Faint chalk dust halo
					var dust_a := pow(1.0 - (r - 0.58) / 0.30, 2.0) * 0.16
					col = Color(0.82, 0.80, 0.76, maxf(0.0, dust_a))

			elif canonical == "stone":
				# Deep pitted dark granite core + pale pulverized limestone collar + sharp star fracture cracks!
				var jag := 1.0 + n2 * 0.20 + (n1 - 0.5) * 0.12
				var rr := r / maxf(0.28, jag)
				var crack_v := 0.0
				for ci in 7:
					var c_ang := float(ci) * 0.897 + cos(float(ci) * 2.9) * 0.28
					var da := absf(wrapf(ang - c_ang + sin(r * 16.0 + float(ci) * 2.0) * 0.09, -PI, PI))
					if r > 0.24 and r < 0.92 and da < (0.042 * (1.0 - r * 0.60)):
						crack_v = maxf(crack_v, (1.0 - da / 0.042) * (1.0 - r * 0.85))
				if rr < 0.22:
					col = Color(0.07, 0.075, 0.08, 0.97)
				elif rr < 0.48:
					var t := (rr - 0.22) / 0.26
					var rim := lerpf(0.68, 0.48, t) + (n1 - 0.5) * 0.12
					col = Color(rim, rim * 0.99, rim * 0.95, lerpf(0.92, 0.45, t))
				elif crack_v > 0.02:
					col = Color(0.12, 0.13, 0.14, clampf(crack_v * 1.55, 0.0, 0.88))
				elif r < 0.86:
					var da2 := pow(1.0 - (r - 0.45) / 0.41, 2.2) * 0.24
					col = Color(0.62, 0.62, 0.58, maxf(0.0, da2))

			else:
				# "dirt": Soft organic dark-umbrian soil impact divot + scattered clods!
				var jag := 1.0 + n2 * 0.24 + (n1 - 0.5) * 0.18
				var rr := r / maxf(0.30, jag)
				if rr < 0.30:
					var shade := lerpf(0.09, 0.18, rr / 0.30)
					col = Color(shade * 1.15, shade * 0.92, shade * 0.68, 0.88)
				elif rr < 0.85:
					var t := (rr - 0.30) / 0.55
					var clod := smoothstep(0.62, 0.88, n1) * (1.0 - t)
					var alpha := pow(1.0 - t, 1.8) * 0.56 + clod * 0.32
					col = Color(0.24, 0.18, 0.12, clampf(alpha, 0.0, 0.84))

			img.set_pixel(px, py, col)

	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.render_priority = 2
	if canonical == "metal":
		mat.metallic = 0.72
		mat.roughness = 0.32
	elif canonical == "wood":
		mat.metallic = 0.0
		mat.roughness = 0.88
	elif canonical == "wall":
		mat.metallic = 0.0
		mat.roughness = 0.94
	elif canonical == "stone":
		mat.metallic = 0.04
		mat.roughness = 0.86
	else:
		mat.metallic = 0.0
		mat.roughness = 0.96
	_decal_mats[canonical] = mat
	return mat


func resolve_surface_material(collider: Object, hit_pos: Vector3, hit_norm: Vector3) -> String:
	## Resolves exact physical surface category: "metal_drum", "metal", "wood", "wall", "stone", or "dirt".
	if is_instance_valid(collider) and collider is Node:
		var node := collider as Node
		# 1. Explicit surface_mat metadata on collider or up to 2 ancestor prop roots
		var cur: Node = node
		for _depth in 3:
			if cur == null:
				break
			if cur.has_meta("surface_mat"):
				var tag := str(cur.get_meta("surface_mat", "")).strip_edges().to_lower()
				if tag != "":
					return tag
			cur = cur.get_parent()

		# 2. Smart terrain surface lookup (bluestone village road/plaza -> stone vs grassy hillside -> dirt!)
		var lname := String(node.name).to_lower()
		var pname := String(node.get_parent().name).to_lower() if node.get_parent() != null else ""
		var combined := lname + " " + pname

		if lname == "chengzhuanggroundcollision":
			if is_instance_valid(game) and is_instance_valid(game.chengzhuang_world) and game.chengzhuang_world.has_method("_terrain_splat_weights"):
				var w: Color = game.chengzhuang_world._terrain_splat_weights(hit_pos.x, hit_pos.y, hit_pos.z)
				if w.r >= 0.45:
					return "stone"
			return "dirt"

		if node.has_meta("range_target"):
			var rt := str(node.get_meta("range_target", ""))
			if rt == "paper":
				return "wall"
			return "metal"
		if node.has_meta("boss_part") or node.has_meta("boss_weakpoint"):
			return "metal"

		# 3. Reliable keyword matching on collider & parent hierarchy names
		if ("fuel_drum" in combined) or ("metal_drum" in combined) or ("oildrum" in combined):
			return "metal_drum"
		if ("steel" in combined) or ("iron" in combined) or ("metal" in combined) or ("crane" in combined) or ("vault" in combined) or ("armory" in combined) or ("crate_tier" in combined):
			return "metal"
		if ("tree" in combined) or ("wood" in combined) or ("pier" in combined) or ("boat" in combined) or ("sampan" in combined) or ("barge" in combined) or ("plank" in combined) or ("mill" in combined) or ("flume" in combined) or ("stall" in combined) or ("teahouse" in combined) or ("watchtower" in combined) or ("opera" in combined) or ("barrel" in combined) or ("basket" in combined) or ("desk" in combined) or ("tent" in combined) or ("log" in combined) or ("crate" in combined):
			return "wood"
		if ("house" in combined) or ("wall" in combined) or ("granary" in combined) or ("campus" in combined) or ("classroom" in combined) or ("building" in combined) or ("brick" in combined) or ("plaster" in combined) or ("shop" in combined) or ("shrine" in combined):
			return "wall"
		if ("rock" in combined) or ("stone" in combined) or ("quay" in combined) or ("pillar" in combined) or ("weir" in combined) or ("culvert" in combined) or ("bridge" in combined) or ("cliff" in combined) or ("cave" in combined) or ("dam" in combined) or ("stele" in combined) or ("bench" in combined) or ("curb" in combined) or ("rim" in combined) or ("step" in combined) or ("scenery" in combined):
			return "stone"
		if ("ground" in combined) or ("terrain" in combined) or ("bund" in combined) or ("grass" in combined) or ("sand" in combined) or ("soil" in combined) or ("dirt" in combined) or ("sack" in combined) or ("paddy" in combined) or ("field" in combined):
			return "dirt"

		# 4. Inspect sibling visual mesh metallic factor if parent holds a MeshInstance3D
		if node.get_parent() is MeshInstance3D:
			var mi := node.get_parent() as MeshInstance3D
			var m := mi.material_override
			if m == null and mi.mesh != null and mi.mesh.get_surface_count() > 0:
				m = mi.mesh.surface_get_material(0)
			if m is StandardMaterial3D and (m as StandardMaterial3D).metallic >= 0.45:
				return "metal"

	return "dirt" if hit_norm.y >= 0.72 else "stone"


func sfx_for_material(mat_kind: String) -> String:
	match mat_kind:
		"metal_drum":
			return "impact_metal_drum"
		"metal":
			return "impact_metal"
		"wood":
			return "impact_wood"
		"wall":
			return "impact_wall"
		"dirt":
			return "impact_dirt"
		"water":
			return "impact_water"
		_:
			return "impact_stone"


func clear_all():
	for p in projectiles:
		if is_instance_valid(p.get("tracer")):
			(p["tracer"] as Node).queue_free()
	projectiles.clear()
	for h in bullet_holes:
		if is_instance_valid(h):
			h.queue_free()
	bullet_holes.clear()
	for fx in transient_fx:
		if is_instance_valid(fx.get("node")):
			(fx["node"] as Node).queue_free()
	transient_fx.clear()


func fire_shot(
	camera: Camera3D,
	muzzle_world_pos: Vector3,
	stats: Dictionary,
	spread_deg: float,
	is_ads: bool
) -> Array[Dictionary]:
	var use_p_ray: bool = is_instance_valid(game) and is_instance_valid(game.player) and (camera == game.player.camera) and game.player.has_method("get_shoot_ray")
	var ray_info: Dictionary = game.player.get_shoot_ray(155.0) if use_p_ray else {"from": camera.global_position, "dir": -camera.global_transform.basis.z}
	var origin: Vector3 = ray_info["from"]
	var fwd: Vector3 = (ray_info["dir"] as Vector3).normalized()
	var right: Vector3 = camera.global_transform.basis.x
	var up: Vector3 = camera.global_transform.basis.y

	var vel_speed: float = maxf(120.0, float(stats.get("muzzle_velocity", 320.0)))
	var grav_mag: float = BASE_GRAVITY * float(stats.get("gravity_scale", 1.0))
	var pellets: int = maxi(1, int(stats.get("pellet_count", 1)))
	var pellet_sp: float = float(stats.get("pellet_spread_deg", 0.0))
	var suppressed: bool = bool(stats.get("suppressed", false))

	var is_headless := (DisplayServer.get_name() == "headless") and not force_physical_in_headless
	var is_detached_cam: bool = is_instance_valid(game) and is_instance_valid(game.player) and (camera != game.player.camera)
	var eff_spread := spread_deg
	if is_headless or is_detached_cam:
		eff_spread = 0.0
		if is_detached_cam:
			grav_mag = 0.0
	elif is_ads and pellets == 1 and _is_aiming_at_word_target(origin, fwd):
		eff_spread = minf(eff_spread, 0.06)

	var zero_t := ZERO_DISTANCE / vel_speed
	var zero_pitch_rad := atan((0.5 * grav_mag * zero_t * zero_t) / ZERO_DISTANCE) if grav_mag > 0.01 else 0.0

	var spawned: Array[Dictionary] = []

	for pi in pellets:
		var ang_x := 0.0
		var ang_y := 0.0
		if pellets > 1:
			if pi == 0:
				ang_x = randf_range(-0.35, 0.35)
				ang_y = randf_range(-0.35, 0.35)
			else:
				var ring_r := pellet_sp * sqrt(float(pi) / float(pellets))
				var theta := float(pi) * 2.39996 + randf_range(-0.18, 0.18)
				ang_x = cos(theta) * ring_r
				ang_y = sin(theta) * ring_r
		elif eff_spread > 0.005:
			var r_deg := eff_spread * sqrt(randf())
			var th := randf() * TAU
			ang_x = cos(th) * r_deg
			ang_y = sin(th) * r_deg

		var dir := (fwd + right * tan(deg_to_rad(ang_x)) + up * tan(deg_to_rad(ang_y) + zero_pitch_rad)).normalized()
		var tracer: MeshInstance3D = null
		if DisplayServer.get_name() != "headless":
			tracer = MeshInstance3D.new()
			tracer.mesh = _tracer_mesh
			tracer.material_override = _tracer_mat_sup if suppressed else _tracer_mat_std
			tracer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			tracers_root.add_child(tracer)

		var proj := {
			"pos": origin,
			"start_pos": origin,
			"visual_from": muzzle_world_pos if muzzle_world_pos.length_squared() > 0.001 else origin,
			"vel": dir * vel_speed,
			"speed0": vel_speed,
			"grav": grav_mag,
			"age": 0.0,
			"stats": stats,
			"is_ads": is_ads,
			"pellet_idx": pi,
			"pellet_count": pellets,
			"suppressed": suppressed,
			"tracer": tracer,
			"camera": camera,
			"done": false,
			"hit_result": {},
		}
		projectiles.append(proj)
		spawned.append(proj)

	if is_headless:
		for _sub in 24:
			if projectiles.is_empty():
				break
			_step_projectiles(0.02)
	else:
		_step_projectiles(0.014)

	return spawned


func _is_aiming_at_word_target(origin: Vector3, fwd: Vector3) -> bool:
	if not is_instance_valid(game) or get_world_3d() == null:
		return false
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(origin, origin + fwd * 180.0, BALLISTIC_MASK & (~1), [game.player.get_rid()])
	q.collide_with_areas = true
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return false
	var col = hit.get("collider", null)
	if not is_instance_valid(col):
		return false
	return col.has_meta("target_id") or col.has_meta("enemy_idx") or col.has_meta("dragon_orb") or col.has_meta("dragon_target") or col.has_meta("saintess_part") or col.has_meta("boss_weakpoint")


func _physics_process(delta: float):
	if not projectiles.is_empty():
		_step_projectiles(delta)
	_update_transient_fx(delta)


func _step_projectiles(delta: float):
	if not is_instance_valid(game) or get_world_3d() == null:
		return
	var space := get_world_3d().direct_space_state
	var exclude := [game.player.get_rid()] if is_instance_valid(game.player) else []
	var is_cz: bool = game.has_method("is_chengzhuang_map") and bool(game.is_chengzhuang_map())
	var water_y := 0.0

	for i in range(projectiles.size() - 1, -1, -1):
		var p: Dictionary = projectiles[i]
		p["age"] = float(p["age"]) + delta
		var prev_pos: Vector3 = p["pos"]
		var vel: Vector3 = p["vel"]
		vel.y -= float(p["grav"]) * delta
		var next_pos: Vector3 = prev_pos + vel * delta
		p["vel"] = vel
		p["pos"] = next_pos

		# Check Chengzhuang canal/river water surface crossing for live water splashes & wave ripples!
		if is_cz and prev_pos.y > water_y and next_pos.y <= water_y:
			var t_w := (prev_pos.y - water_y) / maxf(0.001, prev_pos.y - next_pos.y)
			var w_pos := prev_pos.lerp(next_pos, t_w)
			var in_w := false
			if game.active_layout != null and game.active_layout.has_method("water_depth_at"):
				in_w = float(game.active_layout.water_depth_at(w_pos.x, w_pos.z, water_y - 0.05)) > 0.04
			if in_w:
				last_impact_material = "water"
				last_impact_sfx = "impact_water"
				_spawn_water_splash(w_pos)
				if is_instance_valid(game.chengzhuang_world) and game.chengzhuang_world.has_method("spawn_water_splash"):
					game.chengzhuang_world.spawn_water_splash(w_pos, 0.92)
				if game.has_method("play_weapon_sfx") and int(p["pellet_idx"]) == 0:
					var w_dist := (p["start_pos"] as Vector3).distance_to(w_pos)
					var w_vol := clampf(-6.5 - w_dist * 0.12, -21.0, -5.5)
					game.play_weapon_sfx("impact_water", w_vol, 0.08)
				_retire_projectile(i)
				continue

		# Swept continuous segment raycast across ALL solid world, enemy, wildlife & boss hit layers
		# (EXCLUDES LAYER_BULLET_PASS = 2048 so friendly NPCs, villagers & bamboo gaps never catch bullets!)
		var q := PhysicsRayQueryParameters3D.create(prev_pos, next_pos, BALLISTIC_MASK, exclude)
		q.collide_with_areas = true
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			var hit_pos: Vector3 = hit["position"]
			var hit_norm: Vector3 = hit.get("normal", Vector3.UP)
			var col = hit.get("collider", null)
			var dist := (p["start_pos"] as Vector3).distance_to(hit_pos)
			var t_flight := float(p["age"])
			var drop_cm := -0.5 * float(p["grav"]) * t_flight * t_flight * 100.0
			p["hit_result"] = hit

			var handled_gameplay := false
			if is_instance_valid(game) and game.has_method("on_ballistic_hit"):
				handled_gameplay = game.on_ballistic_hit(hit, p, dist, drop_cm)

			if not handled_gameplay:
				var mat_kind := resolve_surface_material(col, hit_pos, hit_norm)
				var sfx_id := sfx_for_material(mat_kind)
				last_impact_material = mat_kind
				last_impact_sfx = sfx_id
				var incoming_dir := vel.normalized() if vel.length_squared() > 0.001 else Vector3.FORWARD
				_spawn_surface_impact(hit_pos, hit_norm, mat_kind, true, incoming_dir)
				if int(p["pellet_idx"]) == 0 and game.has_method("play_weapon_sfx"):
					var atten_vol := clampf(-5.5 - dist * 0.13, -21.0, -4.5)
					if mat_kind == "metal_drum":
						atten_vol += 1.5
					game.play_weapon_sfx(sfx_id, atten_vol, 0.08)
			else:
				_spawn_surface_impact(hit_pos, hit_norm, "metal", false)

			_retire_projectile(i)
			continue

		# Update glowing 3D tracer ribbon orientation & stretch!
		var tr: MeshInstance3D = p.get("tracer", null)
		if is_instance_valid(tr):
			var seg_from: Vector3 = (p["visual_from"] as Vector3) if float(p["age"]) < 0.03 else prev_pos
			var seg_vec: Vector3 = next_pos - seg_from
			var seg_len: float = clampf(seg_vec.length(), 0.25, 4.2)
			if seg_vec.length_squared() > 0.0001:
				var seg_dir := seg_vec.normalized()
				var tail_pos := next_pos - seg_dir * seg_len
				var mid := tail_pos.lerp(next_pos, 0.5)
				tr.global_position = mid
				var up_ref := Vector3.UP if absf(seg_dir.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
				var bx := up_ref.cross(seg_dir).normalized()
				var bz := seg_dir.cross(bx).normalized()
				tr.global_basis = Basis(bx, seg_dir, bz)
				tr.scale = Vector3(1.0, seg_len, 1.0)

		if float(p["age"]) >= MAX_FLIGHT_SECONDS or next_pos.y < -30.0:
			_retire_projectile(i)


func _retire_projectile(idx: int):
	var p: Dictionary = projectiles[idx]
	var tr: MeshInstance3D = p.get("tracer", null)
	if is_instance_valid(tr):
		tr.queue_free()
	projectiles.remove_at(idx)


func _spawn_surface_impact(pos: Vector3, normal: Vector3, mat_kind: String, add_decal: bool = true, incoming_dir: Vector3 = Vector3.FORWARD):
	if DisplayServer.get_name() == "headless":
		return
	var n := normal.normalized() if normal.length_squared() > 0.001 else Vector3.UP
	var canonical := "metal" if mat_kind == "metal_drum" else mat_kind

	# 1. Surface-aligned flat procedural RGBA impact decal (ZERO cylinder protrusion!)
	if add_decal:
		var hole := MeshInstance3D.new()
		hole.mesh = _decal_quad_mesh
		hole.material_override = _ensure_decal_material(canonical)
		hole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		decals_root.add_child(hole)
		# Tiny micro-offset prevents Z-fighting while looking 100% flush to every wall/tree/rock/drum!
		hole.global_position = pos + n * (0.004 + float(bullet_holes.size() % 5) * 0.0005)
		var ref := Vector3.FORWARD if absf(n.dot(Vector3.FORWARD)) < 0.92 else Vector3.RIGHT
		var bx := ref.cross(n).normalized()
		var bz := n.cross(bx).normalized()
		# Random in-plane spin (wood kept aligned loosely near vertical grain!)
		var spin := randf_range(-0.35, 0.35) if canonical == "wood" else randf_range(0.0, TAU)
		var c_s := cos(spin)
		var s_s := sin(spin)
		var rx := bx * c_s + bz * s_s
		var rz := -bx * s_s + bz * c_s
		var decal_sz := 0.115
		match canonical:
			"metal":
				decal_sz = randf_range(0.095, 0.125)
			"wood":
				decal_sz = randf_range(0.115, 0.150)
			"wall":
				decal_sz = randf_range(0.135, 0.175)
			"stone":
				decal_sz = randf_range(0.120, 0.155)
			_:
				decal_sz = randf_range(0.145, 0.195)
		hole.global_basis = Basis(rx * decal_sz, n, rz * decal_sz)
		bullet_holes.append(hole)
		while bullet_holes.size() > MAX_BULLET_HOLES:
			var old := bullet_holes.pop_front() as MeshInstance3D
			if is_instance_valid(old):
				old.queue_free()

	# 2. Material-specific debris particles, splinters, sparks & dust clouds!
	var refl := incoming_dir.bounce(n).normalized() if incoming_dir.length_squared() > 0.01 else n
	if canonical == "metal":
		for _k in 6:
			var sp := MeshInstance3D.new()
			sp.mesh = _spark_mesh
			sp.material_override = _spark_mat
			sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sp.scale = Vector3.ONE * randf_range(0.50, 0.85)
			sparks_root.add_child(sp)
			sp.global_position = pos + n * 0.025
			var rv := (n.lerp(refl, 0.45) * randf_range(3.2, 6.8) + Vector3(randf_range(-2.6, 2.6), randf_range(0.6, 3.4), randf_range(-2.6, 2.6)))
			transient_fx.append({
				"node": sp, "vel": rv, "grav": 12.5,
				"life": randf_range(0.13, 0.22), "max_life": 0.22, "grow": false, "spin": true,
			})
	elif canonical == "wood":
		for _k in 5:
			var wc := MeshInstance3D.new()
			wc.mesh = _chip_mesh
			wc.material_override = _wood_chip_mat
			wc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			wc.scale = Vector3(randf_range(0.55, 1.05), randf_range(0.45, 0.85), randf_range(0.75, 1.35))
			sparks_root.add_child(wc)
			wc.global_position = pos + n * 0.025
			var rv := (n * randf_range(1.6, 4.2) + Vector3(randf_range(-1.9, 1.9), randf_range(0.6, 2.8), randf_range(-1.9, 1.9)))
			transient_fx.append({
				"node": wc, "vel": rv, "grav": 11.0,
				"life": randf_range(0.24, 0.38), "max_life": 0.38, "grow": false, "spin": true,
			})
		var puff := MeshInstance3D.new()
		puff.mesh = _puff_quad_mesh
		puff.material_override = _dust_mat
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		puff.scale = Vector3.ONE * 0.55
		sparks_root.add_child(puff)
		puff.global_position = pos + n * 0.04
		transient_fx.append({
			"node": puff, "vel": n * 1.1 + Vector3(0.0, 0.6, 0.0), "grav": 1.2,
			"life": 0.22, "max_life": 0.22, "grow": true, "spin": false,
		})
	elif canonical == "wall":
		for _k in 4:
			var pf := MeshInstance3D.new()
			pf.mesh = _puff_quad_mesh
			pf.material_override = _plaster_dust_mat
			pf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pf.scale = Vector3.ONE * randf_range(0.50, 0.88)
			sparks_root.add_child(pf)
			pf.global_position = pos + n * 0.04
			var rv := (n * randf_range(1.2, 3.0) + Vector3(randf_range(-1.4, 1.4), randf_range(0.2, 1.6), randf_range(-1.4, 1.4)))
			transient_fx.append({
				"node": pf, "vel": rv, "grav": 1.8,
				"life": randf_range(0.24, 0.36), "max_life": 0.36, "grow": true, "spin": false,
			})
		for _c in 3:
			var ch := MeshInstance3D.new()
			ch.mesh = _chip_mesh
			ch.material_override = _stone_chip_mat
			ch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ch.scale = Vector3.ONE * randf_range(0.55, 0.88)
			sparks_root.add_child(ch)
			ch.global_position = pos + n * 0.025
			var cv := (n * randf_range(1.6, 3.6) + Vector3(randf_range(-1.8, 1.8), randf_range(0.4, 2.2), randf_range(-1.8, 1.8)))
			transient_fx.append({
				"node": ch, "vel": cv, "grav": 12.0,
				"life": randf_range(0.22, 0.34), "max_life": 0.34, "grow": false, "spin": true,
			})
	elif canonical == "stone":
		for _k in 4:
			var sc := MeshInstance3D.new()
			sc.mesh = _chip_mesh
			sc.material_override = _stone_chip_mat
			sc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sc.scale = Vector3.ONE * randf_range(0.55, 0.95)
			sparks_root.add_child(sc)
			sc.global_position = pos + n * 0.025
			var rv := (n * randf_range(2.0, 4.8) + Vector3(randf_range(-2.1, 2.1), randf_range(0.5, 2.8), randf_range(-2.1, 2.1)))
			transient_fx.append({
				"node": sc, "vel": rv, "grav": 12.5,
				"life": randf_range(0.22, 0.34), "max_life": 0.34, "grow": false, "spin": true,
			})
		# 2 flint sparks + gritty mineral dust
		for _s in 2:
			var fl := MeshInstance3D.new()
			fl.mesh = _spark_mesh
			fl.material_override = _spark_mat
			fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			fl.scale = Vector3.ONE * 0.52
			sparks_root.add_child(fl)
			fl.global_position = pos + n * 0.03
			transient_fx.append({
				"node": fl, "vel": n * 3.8 + Vector3(randf_range(-2.2, 2.2), randf_range(0.8, 2.6), randf_range(-2.2, 2.2)),
				"grav": 12.0, "life": 0.14, "max_life": 0.14, "grow": false, "spin": true,
			})
		for _d in 2:
			var pd := MeshInstance3D.new()
			pd.mesh = _puff_quad_mesh
			pd.material_override = _dust_mat
			pd.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pd.scale = Vector3.ONE * 0.65
			sparks_root.add_child(pd)
			pd.global_position = pos + n * 0.04
			transient_fx.append({
				"node": pd, "vel": n * 1.4 + Vector3(randf_range(-0.9, 0.9), 0.7, randf_range(-0.9, 0.9)),
				"grav": 2.0, "life": 0.26, "max_life": 0.26, "grow": true, "spin": false,
			})
	else:
		# "dirt": arcing dark earth clods + dusty ground puff
		for _k in 4:
			var cl := MeshInstance3D.new()
			cl.mesh = _chip_mesh
			cl.material_override = _dirt_clod_mat
			cl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			cl.scale = Vector3.ONE * randf_range(0.65, 1.15)
			sparks_root.add_child(cl)
			cl.global_position = pos + n * 0.03
			var rv := (n * randf_range(1.8, 4.2) + Vector3(randf_range(-1.6, 1.6), randf_range(1.0, 3.0), randf_range(-1.6, 1.6)))
			transient_fx.append({
				"node": cl, "vel": rv, "grav": 12.0,
				"life": randf_range(0.24, 0.40), "max_life": 0.40, "grow": false, "spin": true,
			})
		for _p in 2:
			var dp := MeshInstance3D.new()
			dp.mesh = _puff_quad_mesh
			dp.material_override = _dust_mat
			dp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			dp.scale = Vector3.ONE * 0.72
			sparks_root.add_child(dp)
			dp.global_position = pos + n * 0.05
			transient_fx.append({
				"node": dp, "vel": n * 1.3 + Vector3(randf_range(-0.9, 0.9), 0.9, randf_range(-0.9, 0.9)),
				"grav": 2.2, "life": 0.30, "max_life": 0.30, "grow": true, "spin": false,
			})


func _spawn_water_splash(pos: Vector3):
	if DisplayServer.get_name() == "headless":
		return
	for _k in 5:
		var drop := MeshInstance3D.new()
		drop.mesh = _splash_mesh
		drop.material_override = _water_mat
		drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		drop.scale = Vector3.ONE * randf_range(0.55, 1.15)
		sparks_root.add_child(drop)
		drop.global_position = pos + Vector3(randf_range(-0.1, 0.1), 0.08, randf_range(-0.1, 0.1))
		transient_fx.append({
			"node": drop,
			"vel": Vector3(randf_range(-1.4, 1.4), randf_range(3.2, 6.2), randf_range(-1.4, 1.4)),
			"grav": 13.5,
			"life": 0.42,
			"max_life": 0.42,
			"grow": true,
			"spin": false,
		})


func _update_transient_fx(delta: float):
	for i in range(transient_fx.size() - 1, -1, -1):
		var fx: Dictionary = transient_fx[i]
		fx["life"] = float(fx["life"]) - delta
		var nd: MeshInstance3D = fx["node"]
		if float(fx["life"]) <= 0.0 or not is_instance_valid(nd):
			if is_instance_valid(nd):
				nd.queue_free()
			transient_fx.remove_at(i)
			continue
		var v: Vector3 = fx["vel"]
		v.y -= float(fx["grav"]) * delta
		fx["vel"] = v
		nd.global_position += v * delta
		if bool(fx.get("spin", false)):
			nd.rotation += Vector3(delta * 11.0, delta * 9.0, delta * 7.0)
		var ratio := clampf(float(fx["life"]) / maxf(0.01, float(fx["max_life"])), 0.0, 1.0)
		if bool(fx["grow"]):
			nd.scale = Vector3.ONE * (0.38 + (1.0 - ratio) * 1.25)
		else:
			nd.scale = Vector3.ONE * (0.25 + ratio * 0.75)
