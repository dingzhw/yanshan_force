extends Node3D
## Yanshan Force v0.10.0_dev3 — "诚庄村河港" (Chengzhuang Village River Port) 240m x 280m 3D Water-Town World
## Combines handcrafted CC0-PBR Jiangnan water-town landmarks, 10 Poly Haven CC0 port props,
## existing Jiangnan trees/pillars/shaders, reflective animated emerald canal water, 6 walkable bridges,
## live spinning waterwheel, animated Canal Lock-Gate shortcut extraction & North Dragon Boss Harbor!

const ChengzhuangLayout = preload("res://scripts/chengzhuang_layout.gd")
const TacticalProps = preload("res://scripts/tactical_props.gd")

const PORT_GLB := "res://assets/slice/v010_chengzhuang_port.glb"
const JIANGNAN_GLB := "res://assets/slice/v060_jiangnan_assets.glb"
const LANDMARKS_GLB := "res://assets/slice/v085_landmarks.glb"

const TEX_COBBLE_DIFF := "res://assets/pbr_v010_port/cobblestone_floor_001_diff.jpg"
const TEX_COBBLE_NORM := "res://assets/pbr_v010_port/cobblestone_floor_001_nor_gl.jpg"
const TEX_MOSS_DIFF := "res://assets/pbr_v010_port/brick_moss_001_diff.jpg"
const TEX_MOSS_NORM := "res://assets/pbr_v010_port/brick_moss_001_nor_gl.jpg"
const TEX_PLANKS_DIFF := "res://assets/pbr_v010_port/weathered_brown_planks_diff.jpg"
const TEX_MUD_DIFF := "res://assets/pbr_v010_port/aerial_mud_1_diff.jpg"

var game
var rng := RandomNumberGenerator.new()
var sun_light: DirectionalLight3D = null
var world_env: WorldEnvironment = null
var low_quality: bool = false
var scene_templates: Dictionary = {}
var mesh_cache: Dictionary = {}
var tree_trunks: Array = []
var wangdao_deck_pos := ChengzhuangLayout.EXIT  # Compatibility alias

# Animated world props
var waterwheel_node: Node3D = null
var waterwheel_restored: bool = false
var lock_gate_leaf: Node3D = null
var lock_gate_unlocked: bool = false
var lock_gate_target_y: float = ChengzhuangLayout.LAND_Y - 1.2
var bobbing_boats: Array = []
var shortcut_extract_pad: Node3D = null
var shortcut_extract_ring_mat: StandardMaterial3D = null
var shortcut_extract_lbl: Label3D = null

# North Dragon Harbor dynamic arena elements (4 Octagonal Dragon Lantern Pavilions + Storm Barrier!)
var dragon_arena_root: Node3D = null
var dragon_storm_ring: MeshInstance3D = null
var dragon_pool_foam: MeshInstance3D = null
var dragon_light: OmniLight3D = null
var dragon_storm_active: bool = false
var sanctuary_pillars: Array = []
var sanctuary_pillar_mats: Array = []
var clock_sec: float = 0.0


func setup(main_game):
	game = main_game
	rng.seed = 2035103
	_atmosphere()
	_build_terrain_and_canals()
	_build_bridges_and_quays()
	_build_south_old_street()
	_build_central_granary_port()
	_build_west_rice_paddies_and_mill()
	_build_east_boatyard_and_lock_gate()
	_build_north_dragon_harbor()
	_build_watertown_foliage_and_props()
	_build_crates_and_extractions()


func _exit_tree():
	for k in scene_templates:
		var n = scene_templates[k]
		if is_instance_valid(n):
			n.free()
	scene_templates.clear()
	mesh_cache.clear()


func _process(delta: float):
	if is_instance_valid(game) and game.paused:
		return
	clock_sec += delta
	# 1. Spin West Waterwheel Mill continuously (faster once irrigation puzzle is restored!)
	if is_instance_valid(waterwheel_node):
		var spd := 1.45 if waterwheel_restored else 0.36
		waterwheel_node.rotation.x += delta * spd
	# 2. Smoothly lift East Canal Lock-Gate sluice leaf when unlocked
	if is_instance_valid(lock_gate_leaf):
		var ty := (ChengzhuangLayout.LAND_Y + 3.8) if lock_gate_unlocked else (ChengzhuangLayout.LAND_Y - 1.1)
		lock_gate_leaf.position.y = lerpf(lock_gate_leaf.position.y, ty, clampf(delta * 3.2, 0.0, 1.0))
	# 3. Gently bob moored Jiangnan black-awning sampans & barges on the emerald canal!
	for i in bobbing_boats.size():
		var rec: Dictionary = bobbing_boats[i]
		var bnode: Node3D = rec.node
		if is_instance_valid(bnode):
			var ph: float = rec.phase
			bnode.position.y = float(rec.base_y) + sin(clock_sec * 1.45 + ph) * 0.065
			bnode.rotation.z = sin(clock_sec * 1.1 + ph * 1.3) * 0.025
	# 4. Animate Dragon Harbor water foam & storm ward ring
	if is_instance_valid(dragon_pool_foam):
		dragon_pool_foam.rotation.y += delta * (0.95 if dragon_storm_active else 0.22)
	if dragon_storm_active and is_instance_valid(dragon_storm_ring):
		dragon_storm_ring.rotation.y -= delta * 0.42


func set_low_quality(low: bool):
	low_quality = low
	if is_instance_valid(sun_light):
		sun_light.shadow_enabled = not low


func _extract_mesh(path: String, node_name: String) -> Mesh:
	var key := path + "::" + node_name
	if mesh_cache.has(key):
		return mesh_cache[key]
	if not scene_templates.has(path):
		var packed = load(path)
		if packed == null:
			return null
		scene_templates[path] = packed.instantiate()
	var tpl: Node = scene_templates[path]
	var found := tpl.find_child(node_name, true, false)
	var out_mesh: Mesh = null
	if found is MeshInstance3D:
		out_mesh = found.mesh
	elif found != null:
		for ch in found.find_children("*", "MeshInstance3D", true, false):
			out_mesh = (ch as MeshInstance3D).mesh
			break
	mesh_cache[key] = out_mesh
	return out_mesh


func _place_glb_mesh(parent: Node3D, glb_path: String, node_name: String, pos: Vector3, yaw_deg: float = 0.0, sc: Variant = 1.0, shadow: bool = true) -> MeshInstance3D:
	var m: Mesh = _extract_mesh(glb_path, node_name)
	if m == null:
		return null
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.position = pos
	mi.rotation_degrees.y = yaw_deg
	if sc is Vector3:
		mi.scale = sc
	else:
		mi.scale = Vector3.ONE * float(sc)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _place_port(parent: Node3D, node_name: String, pos: Vector3, yaw_deg: float = 0.0, sc: Variant = 1.0, shadow: bool = true) -> MeshInstance3D:
	return _place_glb_mesh(parent, PORT_GLB, node_name, pos, yaw_deg, sc, shadow)


func _add_solid_box(parent: Node3D, center: Vector3, dims: Vector3, yaw_deg: float = 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = center
	body.rotation_degrees.y = yaw_deg
	body.add_to_group("solid_props")
	parent.add_child(body)
	var col := CollisionShape3D.new()
	var shp := BoxShape3D.new()
	shp.size = dims
	col.shape = shp
	body.add_child(col)
	return body


func _pbr_mat(col: Color, rough: float, diff_path: String = "", norm_path: String = "", uv_sc: Vector3 = Vector3.ONE) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = rough
	if diff_path != "":
		var td = load(diff_path)
		if td is Texture2D:
			mat.albedo_texture = td
			mat.uv1_scale = uv_sc
	if norm_path != "":
		var tn = load(norm_path)
		if tn is Texture2D:
			mat.normal_enabled = true
			mat.normal_texture = tn
			mat.normal_scale = 0.65
	return mat


func _atmosphere():
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	# Luminous Jiangnan misty riverside morning sky (soft celadon-azure horizon & warm sun haze!)
	sky_mat.sky_top_color = Color("2e6da8")
	sky_mat.sky_horizon_color = Color("b8dce4")
	sky_mat.ground_bottom_color = Color("244a4c")
	sky_mat.ground_horizon_color = Color("86b4b8")
	sky_mat.sun_angle_max = 28.0
	sky.sky_material = sky_mat
	env.sky = sky
	var is_gl: bool = (RenderingServer.get_current_rendering_method() == "gl_compatibility")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_color = Color("cdeef2")
	env.ambient_light_energy = 0.36 if is_gl else 0.56
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.86 if is_gl else 1.00
	env.fog_enabled = true
	env.fog_light_color = Color("bedce2")
	env.fog_density = 0.0020
	world_env = WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	sun_light = DirectionalLight3D.new()
	sun_light.rotation_degrees = Vector3(-42.0, 32.0, 0.0)
	sun_light.light_color = Color("fff1d8")
	sun_light.light_energy = 1.08 if is_gl else 1.38
	sun_light.shadow_enabled = not low_quality
	sun_light.directional_shadow_max_distance = 170.0
	add_child(sun_light)


func _build_terrain_and_canals():
	# 1. Sculpted 240m x 280m Multi-Island Terrain Mesh (with smooth vertex colors for bluestone/grass/paddy/mud!)
	var cols := 120
	var rows := 140
	var dx := (ChengzhuangLayout.MAX_X - ChengzhuangLayout.MIN_X) / float(cols)
	var dz := (ChengzhuangLayout.MAX_Z - ChengzhuangLayout.MIN_Z) / float(rows)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var heights := PackedFloat32Array()
	heights.resize((cols + 1) * (rows + 1))
	for rz in range(rows + 1):
		var z := ChengzhuangLayout.MIN_Z + float(rz) * dz
		for cx in range(cols + 1):
			var x := ChengzhuangLayout.MIN_X + float(cx) * dx
			heights[rz * (cols + 1) + cx] = ChengzhuangLayout.terrain_height(x, z)

	for rz in range(rows):
		for cx in range(cols):
			var idx00 := rz * (cols + 1) + cx
			var idx10 := idx00 + 1
			var idx01 := (rz + 1) * (cols + 1) + cx
			var idx11 := idx01 + 1
			var x0 := ChengzhuangLayout.MIN_X + float(cx) * dx
			var x1 := x0 + dx
			var z0 := ChengzhuangLayout.MIN_Z + float(rz) * dz
			var z1 := z0 + dz
			var p00 := Vector3(x0, heights[idx00], z0)
			var p10 := Vector3(x1, heights[idx10], z0)
			var p01 := Vector3(x0, heights[idx01], z1)
			var p11 := Vector3(x1, heights[idx11], z1)
			for pt in [p00, p10, p11, p00, p11, p01]:
				st.set_color(_terrain_vertex_color(pt.x, pt.y, pt.z))
				st.set_uv(Vector2(pt.x * 0.16, pt.z * 0.16))
				st.add_vertex(pt)

	st.generate_normals()
	var terrain_mesh := st.commit()
	var terrain_mi := MeshInstance3D.new()
	terrain_mi.name = "ChengzhuangTerrain"
	terrain_mi.mesh = terrain_mesh
	var tmat := _pbr_mat(Color(0.96, 0.96, 0.94), 0.84, TEX_COBBLE_DIFF, TEX_COBBLE_NORM, Vector3(1.0, 1.0, 1.0))
	tmat.vertex_color_use_as_albedo = true
	terrain_mi.material_override = tmat
	add_child(terrain_mi)
	terrain_mi.create_trimesh_collision()

	# 1b. 360-degree Distant Jiangnan Misty Mountains Horizon Panorama (zero bare horizon!)
	var htex = load("res://assets/slice/horizon_mountains.png")
	if htex is Texture2D:
		var hor := MeshInstance3D.new()
		hor.name = "ChengzhuangHorizonRing"
		var hcyl := CylinderMesh.new()
		hcyl.top_radius = 205.0
		hcyl.bottom_radius = 205.0
		hcyl.height = 76.0
		hcyl.radial_segments = 48
		hcyl.cap_top = false
		hcyl.cap_bottom = false
		hor.mesh = hcyl
		hor.position = Vector3(0.0, 26.0, -45.0)
		var hmat := StandardMaterial3D.new()
		hmat.albedo_texture = htex
		hmat.albedo_color = Color(0.84, 0.94, 0.92, 0.95)
		hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		hmat.uv1_scale = Vector3(3.0, 0.96, 1.0)
		hmat.uv1_offset = Vector3(0.0, 0.02, 0.0)
		hor.material_override = hmat
		hor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(hor)

	# 2. Continuous Animated Reflective Emerald Jiangnan River & Canal Surface (Y = WATER_Y = 0.0!)
	var water_mi := MeshInstance3D.new()
	water_mi.name = "ChengzhuangRiverWater"
	var wplane := PlaneMesh.new()
	wplane.size = Vector2(260.0, 300.0)
	wplane.subdivide_width = 48
	wplane.subdivide_depth = 56
	water_mi.mesh = wplane
	water_mi.position = Vector3(0.0, ChengzhuangLayout.WATER_Y, -50.0)
	var is_gl: bool = (RenderingServer.get_current_rendering_method() == "gl_compatibility")
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;

uniform vec3 shallow_col : source_color = vec3(0.11, 0.44, 0.46);
uniform vec3 deep_col : source_color = vec3(0.05, 0.24, 0.30);
uniform vec3 sky_tint : source_color = vec3(0.62, 0.86, 0.90);

void fragment() {
	vec2 p = UV * 75.0;
	float w1 = sin(p.x * 1.4 + TIME * 1.35 + cos(p.y * 1.1 - TIME * 0.9)) * 0.5 + 0.5;
	float w2 = cos(p.y * 1.8 - TIME * 1.15 + sin(p.x * 0.9 + TIME * 0.8)) * 0.5 + 0.5;
	float ripple = mix(w1, w2, 0.5);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.8);
	vec3 col = mix(deep_col, shallow_col, ripple * 0.72 + 0.14);
	col = mix(col, sky_tint, fres * 0.42);
	ALBEDO = col;
	ROUGHNESS = 0.14 + ripple * 0.08;
	METALLIC = 0.12;
	SPECULAR = 0.75;
	ALPHA = 0.90;
}
"""
	if not is_gl:
		var smat := ShaderMaterial.new()
		smat.shader = sh
		water_mi.material_override = smat
	else:
		var wmat := StandardMaterial3D.new()
		wmat.albedo_color = Color(0.09, 0.40, 0.44, 0.90)
		wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		wmat.roughness = 0.14
		wmat.metallic = 0.14
		water_mi.material_override = wmat
	water_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water_mi)


func _terrain_vertex_color(x: float, y: float, z: float) -> Color:
	if y < 0.25:
		return Color(0.24, 0.30, 0.24)  # Submerged riverbed moss & silt
	if y < 0.92:
		return Color(0.46, 0.50, 0.44)  # Mossy stone waterfront embankment
	# North Dragon Harbor bluestone combat plaza
	if z < -108.0 and absf(x) < 42.0:
		return Color(0.76, 0.80, 0.84)
	# Road & village main street flagstones
	var rd := ChengzhuangLayout.road_distance(x, z)
	if rd < 5.5 or (z > 42.0 and z < 66.0 and absf(x) < 42.0):
		return Color(0.84, 0.85, 0.86)
	# West Rice-Paddy lush emerald terrace fields!
	if x < -50.0 and z > -85.0 and z < 18.0:
		return Color(0.42, 0.64, 0.32)
	# Central Port bluestone courtyard
	if absf(x) < 32.0 and z > -82.0 and z < 18.0:
		return Color(0.78, 0.79, 0.76)
	# East Boatyard timber-earth yard
	if x > 48.0 and z > -95.0 and z < 18.0:
		return Color(0.74, 0.68, 0.58)
	return Color(0.50, 0.64, 0.40)  # Lush Jiangnan grassy village perimeter


func _build_bridges_and_quays():
	var root := Node3D.new()
	root.name = "BridgesAndQuays"
	add_child(root)

	# Place all 7 bridges / causeways cleanly aligned with ChengzhuangLayout.BRIDGES!
	for b in ChengzhuangLayout.BRIDGES:
		var cx: float = b.cx
		var cz: float = b.cz
		var is_ns: bool = (b.type == "ns")
		var span: float = b.half_l * 2.0
		var w: float = b.half_w * 2.0
		# Our cz_wooden_footbridge is 14m long along X x 4.2m wide; scale smoothly to span & width!
		var yaw := 90.0 if is_ns else 0.0
		var sx := span / 14.0
		var sz := w / 4.2
		var sy := maxf(0.82, float(b.arch) / 0.85)
		_place_port(root, "cz_wooden_footbridge", Vector3(cx, ChengzhuangLayout.LAND_Y - 0.06, cz), yaw, Vector3(sx, sy, sz), true)
		_build_smooth_bridge_collider(root, b)

		# Bridge name signpost at south/west entrance for unmistakable water-town orientation!
		var sign_pos := Vector3(cx + (w * 0.52 if is_ns else -span * 0.48), ChengzhuangLayout.LAND_Y + 2.15, cz + (span * 0.48 if is_ns else w * 0.52))
		var lbl := Label3D.new()
		lbl.text = str(b.title)
		lbl.font = game.font
		lbl.font_size = 34
		lbl.pixel_size = 0.0055
		lbl.modulate = Color("fff0c2")
		lbl.outline_size = 6
		lbl.outline_modulate = Color("122428")
		lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		lbl.position = sign_pos
		lbl.visibility_range_end = 42.0
		root.add_child(lbl)

	# Mossy stone waterfront quay walls lining Central Port & South Ferry for crisp vertical masonry look!
	var quay_mat := _pbr_mat(Color(0.84, 0.86, 0.82), 0.78, TEX_MOSS_DIFF, TEX_MOSS_NORM, Vector3(6.0, 1.0, 1.0))
	var quay_strips := [
		[Vector3(-18.0, 0.55, 36.2), Vector3(26.0, 1.15, 0.9)],
		[Vector3( 18.0, 0.55, 36.2), Vector3(26.0, 1.15, 0.9)],
		[Vector3(-18.0, 0.55, 19.8), Vector3(26.0, 1.15, 0.9)],
		[Vector3( 18.0, 0.55, 19.8), Vector3(26.0, 1.15, 0.9)],
		[Vector3(-33.8, 0.55,  3.0), Vector3(0.9, 1.15, 28.0)],
		[Vector3( 33.8, 0.55,  3.0), Vector3(0.9, 1.15, 28.0)],
		[Vector3(-33.8, 0.55, -52.0), Vector3(0.9, 1.15, 62.0)],
		[Vector3( 33.8, 0.55, -52.0), Vector3(0.9, 1.15, 62.0)],
	]
	for qs in quay_strips:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = qs[1]
		mi.mesh = bm
		mi.position = qs[0]
		mi.material_override = quay_mat
		root.add_child(mi)


func _build_smooth_bridge_collider(parent: Node3D, b: Dictionary):
	# Build a continuous, zero-lip 16-segment walkable arch surface extending 1.8m smoothly into both banks!
	# Eliminates step lips & underside trimesh traps so players walk smoothly across all 7 bridges with 0 jumps!
	var cx: float = float(b.cx)
	var cz: float = float(b.cz)
	var is_ns: bool = (str(b.type) == "ns")
	var hl: float = float(b.half_l)
	var hw: float = float(b.half_w)
	var arch: float = float(b.arch)
	var ext := 1.8
	var total_hl := hl + ext
	var segs := 18
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in segs:
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var s0 := lerpf(-total_hl, total_hl, t0)
		var s1 := lerpf(-total_hl, total_hl, t1)
		var u0 := clampf((s0 + hl) / (hl * 2.0), 0.0, 1.0)
		var u1 := clampf((s1 + hl) / (hl * 2.0), 0.0, 1.0)
		var y0: float = ChengzhuangLayout.LAND_Y + sin(u0 * PI) * arch
		var y1: float = ChengzhuangLayout.LAND_Y + sin(u1 * PI) * arch
		if absf(s0) > hl:
			y0 -= ((absf(s0) - hl) / ext) * 0.14
		if absf(s1) > hl:
			y1 -= ((absf(s1) - hl) / ext) * 0.14
		var p00 := Vector3(cx - hw, y0, cz + s0) if is_ns else Vector3(cx + s0, y0, cz - hw)
		var p01 := Vector3(cx + hw, y0, cz + s0) if is_ns else Vector3(cx + s0, y0, cz + hw)
		var p10 := Vector3(cx - hw, y1, cz + s1) if is_ns else Vector3(cx + s1, y1, cz - hw)
		var p11 := Vector3(cx + hw, y1, cz + s1) if is_ns else Vector3(cx + s1, y1, cz + hw)
		st.add_vertex(p00); st.add_vertex(p01); st.add_vertex(p11)
		st.add_vertex(p00); st.add_vertex(p11); st.add_vertex(p10)
	var mesh := st.commit()
	var body := StaticBody3D.new()
	body.name = "BridgeSmoothRamp_" + str(b.id)
	var col := CollisionShape3D.new()
	var trishape := mesh.create_trimesh_shape()
	if trishape is ConcavePolygonShape3D:
		(trishape as ConcavePolygonShape3D).backface_collision = true
	col.shape = trishape
	body.add_child(col)
	parent.add_child(body)
	# Subtle side railing curbs along main span so player stays cleanly on the bridge deck!
	var rail_len := hl * 1.88
	var rail_h := arch + 1.35
	var rail_y := ChengzhuangLayout.LAND_Y + rail_h * 0.5
	for side in [-1.0, 1.0]:
		var rpos := Vector3(cx + side * (hw + 0.22), rail_y, cz) if is_ns else Vector3(cx, rail_y, cz + side * (hw + 0.22))
		var rdim := Vector3(0.35, rail_h, rail_len) if is_ns else Vector3(rail_len, rail_h, 0.35)
		_add_solid_box(parent, rpos, rdim)


func _build_south_old_street():
	var root := Node3D.new()
	root.name = "SouthWaterTownStreet"
	add_child(root)

	# Row of authentic whitewashed Ma-Tou-Qiang Jiangnan waterfront shops framing South Old Street!
	var south_houses := [
		["cz_watertown_house_a", Vector3(-34.0, ChengzhuangLayout.LAND_Y, 68.5), 180.0, 1.0],
		["cz_watertown_house_b", Vector3(-16.0, ChengzhuangLayout.LAND_Y, 69.0), 180.0, 1.0],
		["cz_watertown_house_a", Vector3( 16.0, ChengzhuangLayout.LAND_Y, 68.5), 180.0, 1.0],
		["cz_watertown_house_b", Vector3( 34.0, ChengzhuangLayout.LAND_Y, 69.0), 180.0, 1.0],
		["cz_watertown_house_b", Vector3(-22.0, ChengzhuangLayout.LAND_Y, 43.0), 0.0,   0.95],
		["cz_watertown_house_a", Vector3( 22.0, ChengzhuangLayout.LAND_Y, 43.0), 0.0,   0.95],
	]
	for h in south_houses:
		_place_port(root, str(h[0]), h[1], float(h[2]), float(h[3]), true)
		var dims := Vector3(9.2, 6.5, 6.8) if str(h[0]) == "cz_watertown_house_a" else Vector3(7.4, 6.0, 6.2)
		_add_solid_box(root, h[1] + Vector3(0, 3.2, 0), dims * float(h[3]), float(h[2]))

	# Wooden Ferry Piers + Moored Black-Awning Sampans (乌篷船!) bobbing right along South Canal!
	_place_port(root, "cz_wooden_pier_mod", Vector3(-26.0, 0.0, 38.0), 0.0, 1.0, true)
	_place_port(root, "cz_wooden_pier_mod", Vector3( 14.0, 0.0, 38.0), 0.0, 1.0, true)
	_spawn_bobbing_boat(root, "cz_sampan_boat", Vector3(-16.0, -0.08, 32.8), 86.0, 1.12, 0.0)
	_spawn_bobbing_boat(root, "cz_sampan_boat", Vector3( 16.5, -0.08, 32.5), -94.0, 1.08, 1.7)
	_spawn_bobbing_boat(root, "cz_sampan_boat", Vector3( 32.0, -0.08, 25.0), 92.0, 1.05, 3.1)

	# Village Welcome Archway Sign above South Street Spawn
	var welcome := Label3D.new()
	welcome.text = "诚庄村古河港 · CHENGZHUANG RIVER PORT\n南岸渡口 · 找老船工周伯了解水乡异变"
	welcome.font = game.font
	welcome.font_size = 40
	welcome.pixel_size = 0.0062
	welcome.modulate = Color("fff2c4")
	welcome.outline_size = 8
	welcome.outline_modulate = Color("0c2024")
	welcome.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	welcome.position = Vector3(0.0, ChengzhuangLayout.LAND_Y + 4.4, 52.0)
	welcome.visibility_range_end = 56.0
	root.add_child(welcome)

	# Poly Haven CC0 waterfront cargo details around South Ferry & Boatman Zhou
	_place_port(root, "cz_barrel_cluster", Vector3(9.5, ChengzhuangLayout.LAND_Y, 54.0), 25.0, 1.05)
	_place_port(root, "cz_wicker_basket", Vector3(7.6, ChengzhuangLayout.LAND_Y, 55.2), 12.0, 1.15)
	_place_port(root, "cz_grain_sacks", Vector3(-9.5, ChengzhuangLayout.LAND_Y, 52.0), -18.0, 1.1)
	_place_port(root, "cz_wine_pot", Vector3(11.2, ChengzhuangLayout.LAND_Y, 56.5), 0.0, 1.0)
	_place_port(root, "cz_lifebuoy", Vector3(-22.5, ChengzhuangLayout.LAND_Y, 46.5), 40.0, 1.0)
	_place_port(root, "cz_dock_lantern", Vector3(4.2, ChengzhuangLayout.LAND_Y, 54.8), 0.0, 1.25)


func _build_central_granary_port():
	var root := Node3D.new()
	root.name = "CentralGranaryPort"
	add_child(root)

	# Iconic Walkable 2-Story 诚庄大粮仓 at (0, LAND_Y, -14)!
	var gp := ChengzhuangLayout.GRANARY_POS
	_place_port(root, "cz_granary_hall", gp, 0.0, 1.0, true)
	# Exact 4-wall hollow collision leaving WIDE 4.2m South & North walkthrough doorways!
	_add_solid_box(root, gp + Vector3(-7.85, 3.0, 0.0), Vector3(0.55, 6.0, 12.0))
	_add_solid_box(root, gp + Vector3( 7.85, 3.0, 0.0), Vector3(0.55, 6.0, 12.0))
	for sz in [-5.85, 5.85]:
		_add_solid_box(root, gp + Vector3(-5.05, 3.0, sz), Vector3(5.6, 6.0, 0.55))
		_add_solid_box(root, gp + Vector3( 5.05, 3.0, sz), Vector3(5.6, 6.0, 0.55))

	# Crisp 3D plaque title over Granary entrance
	var glbl := Label3D.new()
	glbl.text = "诚庄大粮仓 · GRAND GRANARY"
	glbl.font = game.font
	glbl.font_size = 44
	glbl.pixel_size = 0.0065
	glbl.modulate = Color("ffe088")
	glbl.outline_size = 8
	glbl.outline_modulate = Color("2e120a")
	glbl.position = gp + Vector3(0.0, 4.65, 6.45)
	root.add_child(glbl)

	# Interior grain sacks & warm granary lantern light
	_place_port(root, "cz_grain_sacks", gp + Vector3(-5.2, 0.28, -2.5), 18.0, 1.25)
	_place_port(root, "cz_grain_sacks", gp + Vector3( 5.0, 0.28,  2.2), -24.0, 1.25)
	_place_port(root, "cz_hand_truck",  gp + Vector3( 4.6, 0.28, -2.8), 42.0, 1.1)
	_place_port(root, "cz_barrel_cluster", gp + Vector3(-5.4, 0.28, 3.0), 0.0, 1.1)

	# Flanking Central Port Warehouse & Dockyard Props + Cargo Cranes + Moored River Barges!
	_place_port(root, "cz_watertown_house_a", Vector3(-22.5, ChengzhuangLayout.LAND_Y, 10.5), 90.0, 0.95)
	_add_solid_box(root, Vector3(-22.5, ChengzhuangLayout.LAND_Y + 3.2, 10.5), Vector3(6.6, 6.4, 8.8))
	_place_port(root, "cz_watertown_house_b", Vector3( 22.5, ChengzhuangLayout.LAND_Y, 10.5), -90.0, 0.95)
	_add_solid_box(root, Vector3( 22.5, ChengzhuangLayout.LAND_Y + 3.0, 10.5), Vector3(6.0, 6.0, 7.2))

	_place_port(root, "cz_cargo_crane", Vector3(-31.0, ChengzhuangLayout.LAND_Y, 2.0), -90.0, 1.0)
	_place_port(root, "cz_cargo_crane", Vector3( 31.0, ChengzhuangLayout.LAND_Y, -34.0), 90.0, 1.0)
	_place_port(root, "cz_wooden_pier_mod", Vector3(-36.5, 0.0, -32.0), 90.0, 0.95)
	_place_port(root, "cz_wooden_pier_mod", Vector3( 36.5, 0.0, -32.0), 90.0, 0.95)

	# Large canal grain barges moored along the East & West Branch Canals!
	_spawn_bobbing_boat(root, "cz_cargo_barge", Vector3(-40.0, -0.14,  6.0), 90.0, 1.0, 0.6)
	_spawn_bobbing_boat(root, "cz_cargo_barge", Vector3( 40.0, -0.14, -44.0), -90.0, 1.0, 2.4)
	_spawn_bobbing_boat(root, "cz_sampan_boat", Vector3(-40.0, -0.08, -58.0), 178.0, 1.1, 4.1)

	# Tactical waterfront cargo stacks (doubles as crisp combat cover!)
	for cpos in [
		Vector3(-9.5, ChengzhuangLayout.LAND_Y, 6.5),
		Vector3( 9.5, ChengzhuangLayout.LAND_Y, 5.5),
		Vector3(-12.0, ChengzhuangLayout.LAND_Y, -32.5),
		Vector3( 11.5, ChengzhuangLayout.LAND_Y, -33.5),
		Vector3(-10.0, ChengzhuangLayout.LAND_Y, -68.0),
		Vector3( 10.0, ChengzhuangLayout.LAND_Y, -68.0),
	]:
		_place_port(root, "cz_grain_sacks", cpos, rng.randf_range(0.0, 360.0), 1.35)
		_place_port(root, "cz_barrel_cluster", cpos + Vector3(1.5, 0.0, 0.4), rng.randf_range(0.0, 360.0), 1.1)
		_add_solid_box(root, cpos + Vector3(0.5, 0.65, 0.0), Vector3(2.8, 1.3, 1.8))


func _build_west_rice_paddies_and_mill():
	var root := Node3D.new()
	root.name = "WestRicePaddiesAndMill"
	add_child(root)

	# West Spinning Wooden Waterwheel Mill at (-72, LAND_Y, -16)!
	var mp := ChengzhuangLayout.WATERWHEEL_MILL_POS
	_place_port(root, "cz_waterwheel_mill", mp, 0.0, 1.0, true)
	_add_solid_box(root, mp + Vector3(0.0, 2.5, 0.0), Vector3(7.8, 5.0, 6.0))

	# Separate rotating wooden waterwheel centered cleanly on East axle (+4.55m, +2.15m)!
	var wheel_pivot := Node3D.new()
	wheel_pivot.name = "SpinningWaterwheelPivot"
	wheel_pivot.position = mp + Vector3(4.55, 2.15, 0.0)
	root.add_child(wheel_pivot)
	_place_port(wheel_pivot, "cz_waterwheel", Vector3.ZERO, 0.0, 1.0, true)
	waterwheel_node = wheel_pivot

	var mlbl := Label3D.new()
	mlbl.text = "诚庄古水车磨坊 · WATERWHEEL MILL"
	mlbl.font = game.font
	mlbl.font_size = 38
	mlbl.pixel_size = 0.006
	mlbl.modulate = Color("a8f5d8")
	mlbl.outline_size = 7
	mlbl.outline_modulate = Color("0c201a")
	mlbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	mlbl.position = mp + Vector3(0.0, 6.2, 0.0)
	mlbl.visibility_range_end = 50.0
	root.add_child(mlbl)

	# Mirror-Water Flooded Jiangnan Rice-Paddy Plots (raised earth bunds + emerald rice shoots!)
	var paddy_water_mat := StandardMaterial3D.new()
	paddy_water_mat.albedo_color = Color(0.18, 0.44, 0.34, 0.85)
	paddy_water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paddy_water_mat.roughness = 0.14
	var shoot_mat := StandardMaterial3D.new()
	shoot_mat.albedo_color = Color("529e38")
	shoot_mat.roughness = 0.72
	for plot in [
		Vector3(-64.0, ChengzhuangLayout.LAND_Y + 0.03, 6.0),
		Vector3(-82.0, ChengzhuangLayout.LAND_Y + 0.03, 6.0),
		Vector3(-84.0, ChengzhuangLayout.LAND_Y + 0.03, -64.0),
		Vector3(-64.0, ChengzhuangLayout.LAND_Y + 0.03, -72.0),
	]:
		var pm := MeshInstance3D.new()
		var pbm := BoxMesh.new()
		pbm.size = Vector3(13.5, 0.06, 11.5)
		pm.mesh = pbm
		pm.position = plot
		pm.material_override = paddy_water_mat
		pm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(pm)
		# Crisp rows of lush green rice paddy seedlings
		var rmm := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		var sb := BoxMesh.new()
		sb.size = Vector3(0.24, 0.52, 0.24)
		mm.mesh = sb
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.instance_count = 36
		for ri in 6:
			for ci in 6:
				var sx := -5.2 + float(ci) * 2.08 + rng.randf_range(-0.2, 0.2)
				var sz := -4.4 + float(ri) * 1.76 + rng.randf_range(-0.2, 0.2)
				mm.set_instance_transform(ri * 6 + ci, Transform3D(Basis(), Vector3(sx, 0.26, sz)))
		rmm.multimesh = mm
		rmm.position = plot
		rmm.material_override = shoot_mat
		rmm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(rmm)

	# Farmhouse & dockside rice baskets near West Mill
	_place_port(root, "cz_watertown_house_b", Vector3(-86.0, ChengzhuangLayout.LAND_Y, -14.0), 90.0, 0.92)
	_add_solid_box(root, Vector3(-86.0, ChengzhuangLayout.LAND_Y + 2.8, -14.0), Vector3(5.8, 5.6, 7.0))
	_place_port(root, "cz_wicker_basket", Vector3(-66.5, ChengzhuangLayout.LAND_Y, -14.5), 14.0, 1.2)
	_place_port(root, "cz_grain_sacks", Vector3(-65.5, ChengzhuangLayout.LAND_Y, -12.8), 45.0, 1.2)


func _build_east_boatyard_and_lock_gate():
	var root := Node3D.new()
	root.name = "EastBoatyardAndLockGate"
	add_child(root)

	# East Riverside Teahouse & Boatbuilder Houses
	_place_port(root, "cz_watertown_house_b", Vector3(62.0, ChengzhuangLayout.LAND_Y, 8.0), 180.0, 1.0)
	_add_solid_box(root, Vector3(62.0, ChengzhuangLayout.LAND_Y + 3.0, 8.0), Vector3(7.4, 6.0, 6.2))
	_place_port(root, "cz_watertown_house_a", Vector3(84.0, ChengzhuangLayout.LAND_Y, -6.0), -90.0, 1.0)
	_add_solid_box(root, Vector3(84.0, ChengzhuangLayout.LAND_Y + 3.2, -6.0), Vector3(6.8, 6.4, 9.2))

	# East Boatyard Timber Cranes, Boats under Repair, Hand Trucks & Wine Casks
	_place_port(root, "cz_cargo_crane", Vector3(74.0, ChengzhuangLayout.LAND_Y, -10.0), 180.0, 1.05)
	_place_port(root, "cz_sampan_boat", Vector3(80.0, ChengzhuangLayout.LAND_Y, -22.0), 15.0, 1.05)  # Dry-docked sampan!
	_place_port(root, "cz_hand_truck", Vector3(64.5, ChengzhuangLayout.LAND_Y, -14.5), 62.0, 1.1)
	_place_port(root, "cz_wine_pot", Vector3(57.5, ChengzhuangLayout.LAND_Y, 4.5), 0.0, 1.05)
	_place_port(root, "cz_barrel_cluster", Vector3(70.0, ChengzhuangLayout.LAND_Y, -14.0), 22.0, 1.15)
	_place_port(root, "cz_lifebuoy", Vector3(54.0, ChengzhuangLayout.LAND_Y, -24.0), 18.0, 1.0)

	# East Ancient Timber Canal Lock-Gate (木制古船闸) at (68, LAND_Y, -72)!
	var lgp := ChengzhuangLayout.LOCK_GATE_POS
	_place_port(root, "cz_canal_lock_gate", lgp, 0.0, 1.0, true)
	_add_solid_box(root, lgp + Vector3(-5.4, 2.75, 0.0), Vector3(3.4, 5.5, 5.6))
	_add_solid_box(root, lgp + Vector3( 5.4, 2.75, 0.0), Vector3(3.4, 5.5, 5.6))

	# Liftable heavy timber sluice gate leaf (includes solid blocker collider while closed, lifts cleanly +4.2m when unlocked!)
	lock_gate_leaf = Node3D.new()
	lock_gate_leaf.name = "CanalLockGateLeaf"
	lock_gate_leaf.position = Vector3(lgp.x, ChengzhuangLayout.LAND_Y - 1.1, lgp.z)
	root.add_child(lock_gate_leaf)
	_place_port(lock_gate_leaf, "cz_lock_gate_leaf", Vector3.ZERO, 0.0, 1.0, true)
	_add_solid_box(lock_gate_leaf, Vector3(0.0, 2.35, 0.0), Vector3(7.4, 4.7, 1.15))

	# Walkable catwalk plank deck spanning lock chamber cleanly at LAND_Y + 0.12m
	var deck := MeshInstance3D.new()
	var dbm := BoxMesh.new()
	dbm.size = Vector3(10.6, 0.24, 15.5)
	deck.mesh = dbm
	deck.position = Vector3(lgp.x, ChengzhuangLayout.LAND_Y, lgp.z)
	deck.material_override = _pbr_mat(Color(0.86, 0.74, 0.58), 0.72, TEX_PLANKS_DIFF, "", Vector3(3.0, 1.0, 4.0))
	root.add_child(deck)
	deck.create_trimesh_collision()

	var lglbl := Label3D.new()
	lglbl.text = "东岸古船闸 · CANAL LOCK GATE\n解开船闸英语密码可开启捷径撤离点！"
	lglbl.font = game.font
	lglbl.font_size = 38
	lglbl.pixel_size = 0.006
	lglbl.modulate = Color("ffd97d")
	lglbl.outline_size = 7
	lglbl.outline_modulate = Color("1e140a")
	lglbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	lglbl.position = lgp + Vector3(0.0, 9.8, 0.0)
	lglbl.visibility_range_end = 56.0
	root.add_child(lglbl)


func _build_north_dragon_harbor():
	dragon_arena_root = Node3D.new()
	dragon_arena_root.name = "NorthDragonHarbor"
	add_child(dragon_arena_root)

	var hc := ChengzhuangLayout.BOSS_ARENA_CENTER

	# 1. Crisp Masoned Bluestone Quay Curb Ringing the 16.5m Deep Dragon Pool!
	var rim_mat := _pbr_mat(Color(0.80, 0.84, 0.86), 0.72, TEX_MOSS_DIFF, TEX_MOSS_NORM, Vector3(2.0, 1.0, 1.0))
	for i in 24:
		var ang := (float(i) / 24.0) * TAU
		var px := hc.x + cos(ang) * (ChengzhuangLayout.DRAGON_POOL_RADIUS + 0.55)
		var pz := hc.z + sin(ang) * (ChengzhuangLayout.DRAGON_POOL_RADIUS + 0.55)
		var seg := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(4.5, 1.25, 1.1)
		seg.mesh = bm
		seg.position = Vector3(px, 0.62, pz)
		seg.rotation.y = -ang + PI * 0.5
		seg.material_override = rim_mat
		dragon_arena_root.add_child(seg)

	# 2. Swirling Luminous Turquoise Dragon-Pool Water Foam Ring (always visible hinting at the lurking Dragon!)
	dragon_pool_foam = MeshInstance3D.new()
	var fm := TorusMesh.new()
	fm.inner_radius = 9.5
	fm.outer_radius = 12.2
	fm.rings = 32
	dragon_pool_foam.mesh = fm
	dragon_pool_foam.position = Vector3(hc.x, ChengzhuangLayout.WATER_Y + 0.06, hc.z)
	dragon_pool_foam.scale = Vector3(1.0, 0.14, 1.0)
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.24, 0.90, 0.96, 0.52)
	fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fmat.emission_enabled = true
	fmat.emission = Color("26e6f5")
	fmat.emission_energy_multiplier = 1.4
	dragon_pool_foam.material_override = fmat
	dragon_pool_foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dragon_arena_root.add_child(dragon_pool_foam)

	# 3. 4 Octagonal Dragon Lantern Pavilions at BOSS_SAFE_PILLARS (with Phase 3 Pure-Audio Shelter Domes!)
	sanctuary_pillars.clear()
	sanctuary_pillar_mats.clear()
	for i in ChengzhuangLayout.BOSS_SAFE_PILLARS.size():
		var pp: Vector3 = ChengzhuangLayout.BOSS_SAFE_PILLARS[i]
		var p_node := Node3D.new()
		p_node.name = "DragonLanternPavilion_%d" % i
		p_node.position = pp
		dragon_arena_root.add_child(p_node)
		_place_port(p_node, "cz_dragon_lantern_pavilion", Vector3.ZERO, float(i) * 45.0, 1.0, true)

		# Translucent protective energy shelter dome (shown during Dragon Phase 3 Pure-Audio Ultimate!)
		var dome := MeshInstance3D.new()
		var dm := SphereMesh.new()
		dm.radius = 3.25
		dm.height = 5.4
		dome.mesh = dm
		dome.position = Vector3(0.0, 2.2, 0.0)
		var d_mat := StandardMaterial3D.new()
		d_mat.albedo_color = Color(0.20, 0.88, 0.96, 0.24)
		d_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		d_mat.emission_enabled = true
		d_mat.emission = Color("28e2ff")
		d_mat.emission_energy_multiplier = 1.5
		d_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		dome.material_override = d_mat
		dome.visible = false
		dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p_node.add_child(dome)

		var lbl := Label3D.new()
		lbl.text = ""
		lbl.font = game.font
		lbl.font_size = 76
		lbl.pixel_size = 0.009
		lbl.modulate = Color("fff6cf")
		lbl.outline_size = 10
		lbl.outline_modulate = Color("08222a")
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.position = Vector3(0.0, 7.2, 0.0)
		p_node.add_child(lbl)

		p_node.set_meta("dome", dome)
		p_node.set_meta("label", lbl)
		p_node.set_meta("dome_mat", d_mat)
		sanctuary_pillars.append(p_node)
		sanctuary_pillar_mats.append(d_mat)

	# 4. 4 Monumental Carved Stone Dragon Pillars framing the Harbor Entrance & North Overlook!
	for dpos in [
		Vector3(-9.5, ChengzhuangLayout.LAND_Y + 0.05, -112.0),
		Vector3( 9.5, ChengzhuangLayout.LAND_Y + 0.05, -112.0),
		Vector3(-12.0, ChengzhuangLayout.LAND_Y + 0.05, -170.0),
		Vector3( 12.0, ChengzhuangLayout.LAND_Y + 0.05, -170.0),
	]:
		_place_glb_mesh(dragon_arena_root, LANDMARKS_GLB, "arena_dragon_pillar", dpos, 0.0, 1.15, true)
		_add_solid_box(dragon_arena_root, dpos + Vector3(0.0, 2.2, 0.0), Vector3(1.6, 4.4, 1.6))

	# 5. Dragon Harbor Storm Ward Ring (glows dramatically once Dragon Boss erupts!)
	dragon_storm_ring = MeshInstance3D.new()
	var srm := TorusMesh.new()
	srm.inner_radius = 29.8
	srm.outer_radius = 30.8
	srm.rings = 48
	dragon_storm_ring.mesh = srm
	dragon_storm_ring.position = Vector3(hc.x, ChengzhuangLayout.LAND_Y + 0.35, hc.z)
	dragon_storm_ring.scale = Vector3(1.0, 0.25, 1.0)
	var srmat := StandardMaterial3D.new()
	srmat.albedo_color = Color("2ae6ff")
	srmat.emission_enabled = true
	srmat.emission = Color("20d8ff")
	srmat.emission_energy_multiplier = 2.6
	dragon_storm_ring.material_override = srmat
	dragon_storm_ring.visible = false
	dragon_arena_root.add_child(dragon_storm_ring)

	dragon_light = OmniLight3D.new()
	dragon_light.position = Vector3(hc.x, 12.0, hc.z)
	dragon_light.light_color = Color("3ce8ff")
	dragon_light.light_energy = 1.8
	dragon_light.omni_range = 48.0
	dragon_arena_root.add_child(dragon_light)

	var hlbl := Label3D.new()
	hlbl.text = "盘龙古渡 · 龙潭深水港\n靠近深水龙潭将惊醒「沧澜镇水真龙」"
	hlbl.font = game.font
	hlbl.font_size = 44
	hlbl.pixel_size = 0.0068
	hlbl.modulate = Color("8ef8ff")
	hlbl.outline_size = 8
	hlbl.outline_modulate = Color("061c24")
	hlbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	hlbl.position = Vector3(0.0, ChengzhuangLayout.LAND_Y + 5.8, -112.0)
	hlbl.visibility_range_end = 68.0
	dragon_arena_root.add_child(hlbl)


func _build_watertown_foliage_and_props():
	var root := Node3D.new()
	root.name = "WatertownFoliageAndRocks"
	add_child(root)

	# 1. Lush Weeping Willows & Jiangnan Camphors lining all canals & embankments (reusing v060_jiangnan_assets.glb!)
	var willow_spots := [
		Vector3(-30.0, 0, 38.5), Vector3(-8.5, 0, 38.5), Vector3(8.5, 0, 38.5), Vector3(31.0, 0, 38.5),
		Vector3(-56.0, 0, 38.0), Vector3(56.0, 0, 38.0),
		Vector3(-31.5, 0, 17.5), Vector3(31.5, 0, 17.5),
		Vector3(-31.5, 0, -24.0), Vector3(31.5, 0, -24.0),
		Vector3(-31.5, 0, -56.0), Vector3(31.5, 0, -56.0),
		Vector3(-50.0, 0, -2.0), Vector3(-50.0, 0, -40.0), Vector3(-88.0, 0, -48.0),
		Vector3(50.0, 0, -2.0), Vector3(50.0, 0, -48.0), Vector3(88.0, 0, -44.0),
		Vector3(-34.0, 0, -112.0), Vector3(34.0, 0, -112.0),
		Vector3(-36.0, 0, -152.0), Vector3(36.0, 0, -152.0),
		Vector3(-18.0, 0, -172.0), Vector3(18.0, 0, -172.0),
	]
	for wp in willow_spots:
		var gy := ChengzhuangLayout.height(wp.x, wp.z)
		if gy < 0.7:
			continue
		var pos := Vector3(wp.x, gy - 0.08, wp.z)
		var kind := "tree_willow" if rng.randf() < 0.72 else "tree_camphor"
		_place_glb_mesh(root, JIANGNAN_GLB, kind, pos, rng.randf_range(0.0, 360.0), rng.randf_range(0.88, 1.18), true)
		tree_trunks.append(pos)

	# 2. Floating Jiangnan Lotus Clusters across West Lotus Pond, South Canal corners & North Canal!
	var lotus_spots := [
		Vector3(-84.0, 0.02, -32.0), Vector3(-89.0, 0.02, -37.0), Vector3(-81.0, 0.02, -38.0),
		Vector3(-87.0, 0.02, -29.0), Vector3(-66.0, 0.02, 26.0), Vector3(-76.0, 0.02, 29.0),
		Vector3(-42.0, 0.02, -74.0), Vector3(-38.0, 0.02, -84.0),
		Vector3(-26.0, 0.02, -96.0), Vector3(-36.0, 0.02, -100.0), Vector3(24.0, 0.02, -97.0),
		Vector3(38.0, 0.02, -98.0), Vector3(56.0, 0.02, 27.0), Vector3(70.0, 0.02, 29.0),
	]
	for lp in lotus_spots:
		_place_port(root, "cz_lotus_cluster", lp, rng.randf_range(0.0, 360.0), rng.randf_range(0.95, 1.45), false)

	# 3. Waterside Reed & Cattail Clumps along banks & outer canal marshes
	var reed_spots := [
		Vector3(-34.0, 0.25, 22.0), Vector3(-56.0, 0.25, 22.0), Vector3(-72.0, 0.25, 22.0),
		Vector3(-46.5, 0.25, -4.0), Vector3(-46.5, 0.25, -36.0), Vector3(-46.5, 0.25, -66.0),
		Vector3(-78.0, 0.25, -24.0), Vector3(-94.0, 0.25, -34.0),
		Vector3(46.5, 0.25, -4.0), Vector3(46.5, 0.25, -46.0), Vector3(58.0, 0.25, -68.0),
		Vector3(-20.0, 0.25, -91.0), Vector3(20.0, 0.25, -91.0), Vector3(-44.0, 0.25, -104.0),
	]
	for rp in reed_spots:
		_place_port(root, "cz_reed_clump", rp, rng.randf_range(0.0, 360.0), rng.randf_range(0.9, 1.3), false)

	# 4. Poly Haven CC0 Mossy Shoreline Boulders framing outer river bends & Dragon Harbor rim!
	for rk in [
		Vector3(-92.0, 0.3, -96.0), Vector3(-76.0, 0.3, -112.0),
		Vector3( 92.0, 0.3, -64.0), Vector3( 90.0, 0.3, -112.0),
		Vector3(-38.0, 0.3, -168.0), Vector3( 38.0, 0.3, -168.0),
	]:
		_place_port(root, "cz_coast_rock", rk, rng.randf_range(0.0, 360.0), rng.randf_range(0.85, 1.25), true)


func _build_crates_and_extractions():
	# 5 Tiered Port Vault Supply Crates across all 5 zones!
	var crate_specs := [
		["南岸古街茶行木箱",   1, Vector3(-16.0, ChengzhuangLayout.LAND_Y, 54.0)],
		["大粮仓贡米秘库宝箱", 3, Vector3( -4.4, ChengzhuangLayout.LAND_Y + 0.28, -14.0)],
		["西岸水车磨坊珍藏箱", 2, Vector3(-72.0, ChengzhuangLayout.LAND_Y, -23.5)],
		["东岸造船坞红木保险箱", 2, Vector3(76.0, ChengzhuangLayout.LAND_Y, -18.0)],
		["盘龙渡口镇水秘宝匣", 3, Vector3( 16.0, ChengzhuangLayout.LAND_Y + 0.05, -120.0)],
	]
	for spec in crate_specs:
		var cnode: Node3D = game._make_crate(str(spec[0]), int(spec[1]), spec[2])
		TacticalProps.build_tiered_vault_crate(game, cnode, int(spec[1]))

	# Extraction Dock #1: South Sampan Ferry Primary Extraction Pad
	_make_extraction_pad(
		"ChengzhuangSouthExtract",
		ChengzhuangLayout.EXIT,
		Color("5ef2b6"),
		"南岸乌篷渡口撤离点\n达标后按 [F] 乘乌篷船满载撤离"
	)

	# Extraction Dock #2: East Canal Lock-Gate Shortcut Extraction Pad (initially amber-locked until Lock-Gate opened!)
	shortcut_extract_pad = _make_extraction_pad(
		"ChengzhuangShortcutExtract",
		ChengzhuangLayout.SHORTCUT_EXIT,
		Color("ffae42"),
		"东岸船闸捷径撤离点（未开启）\n解开古船闸英语密码后激活快速撤离！"
	)
	shortcut_extract_ring_mat = shortcut_extract_pad.get_meta("ring_mat")
	shortcut_extract_lbl = shortcut_extract_pad.get_meta("label")


func _make_extraction_pad(pad_name: String, pos: Vector3, col: Color, text: String) -> Node3D:
	var pad := Node3D.new()
	pad.name = pad_name
	pad.position = pos
	add_child(pad)

	var ring := MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 2.8
	rm.outer_radius = 3.25
	ring.mesh = rm
	ring.position = Vector3(0.0, 0.10, 0.0)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = col
	rmat.emission_enabled = true
	rmat.emission = col
	rmat.emission_energy_multiplier = 1.7
	ring.material_override = rmat
	pad.add_child(ring)

	var lbl := Label3D.new()
	lbl.text = text
	lbl.font = game.font
	lbl.font_size = 38
	lbl.pixel_size = 0.006
	lbl.modulate = col.lightened(0.25)
	lbl.outline_size = 7
	lbl.outline_modulate = Color("0a1c1c")
	lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	lbl.position = Vector3(0.0, 2.85, 0.0)
	lbl.visibility_range_end = 52.0
	pad.add_child(lbl)

	pad.set_meta("ring_mat", rmat)
	pad.set_meta("label", lbl)
	return pad


func _spawn_bobbing_boat(parent: Node3D, node_name: String, pos: Vector3, yaw_deg: float, sc: float, phase: float):
	var mi := _place_port(parent, node_name, pos, yaw_deg, sc, true)
	if mi != null:
		bobbing_boats.append({"node": mi, "base_y": pos.y, "phase": phase})


func set_waterwheel_restored(on: bool):
	waterwheel_restored = on


func unlock_canal_lock_gate(on: bool):
	lock_gate_unlocked = on
	if is_instance_valid(shortcut_extract_ring_mat):
		var col := Color("5ef2b6") if on else Color("ffae42")
		shortcut_extract_ring_mat.albedo_color = col
		shortcut_extract_ring_mat.emission = col
	if is_instance_valid(shortcut_extract_lbl):
		if on:
			shortcut_extract_lbl.text = "东岸船闸捷径撤离点（已激活！）\n达标后按 [F] 就近乘船撤离"
			shortcut_extract_lbl.modulate = Color("8ef5c8")
		else:
			shortcut_extract_lbl.text = "东岸船闸捷径撤离点（未开启）\n解开古船闸英语密码后激活快速撤离！"
			shortcut_extract_lbl.modulate = Color("ffd488")


func set_dragon_storm_active(on: bool, extreme_gold: bool = false):
	dragon_storm_active = on
	if is_instance_valid(dragon_storm_ring):
		dragon_storm_ring.visible = on
		var mat := dragon_storm_ring.material_override as StandardMaterial3D
		if mat != null:
			mat.albedo_color = Color("ffd85a") if extreme_gold else Color("2ae6ff")
			mat.emission = Color("ffc838") if extreme_gold else Color("20d8ff")
	if is_instance_valid(dragon_light):
		dragon_light.light_color = Color("ffd86b") if extreme_gold else Color("3ce8ff")
		dragon_light.light_energy = 5.4 if extreme_gold else (4.0 if on else 1.8)
	if is_instance_valid(world_env) and world_env.environment != null:
		if on and extreme_gold:
			world_env.environment.ambient_light_color = Color("ffd89c")
			world_env.environment.fog_light_color = Color("2a2640")
			world_env.environment.fog_density = 0.0028
		elif on:
			world_env.environment.ambient_light_color = Color("6ccae0")
			world_env.environment.fog_light_color = Color("18384c")
			world_env.environment.fog_density = 0.0026
		else:
			world_env.environment.ambient_light_color = Color("cdeef2")
			world_env.environment.fog_light_color = Color("bedce2")
			world_env.environment.fog_density = 0.0020


func set_safe_pillars(words_arr: Array, show_domes: bool):
	for i in sanctuary_pillars.size():
		var pn: Node3D = sanctuary_pillars[i]
		var dome: MeshInstance3D = pn.get_meta("dome")
		var lbl: Label3D = pn.get_meta("label")
		var dmat: StandardMaterial3D = pn.get_meta("dome_mat")
		if show_domes and i < words_arr.size():
			dome.visible = true
			lbl.text = str(words_arr[i])
			dmat.albedo_color = Color(0.20, 0.88, 0.98, 0.26)
			dmat.emission = Color("2ae4ff")
		else:
			dome.visible = false
			lbl.text = ""


func highlight_safe_pillar(correct_idx: int):
	for i in sanctuary_pillars.size():
		var pn: Node3D = sanctuary_pillars[i]
		var dmat: StandardMaterial3D = pn.get_meta("dome_mat")
		if i == correct_idx:
			dmat.albedo_color = Color(0.24, 1.0, 0.62, 0.40)
			dmat.emission = Color("44ff99")
		else:
			dmat.albedo_color = Color(1.0, 0.34, 0.26, 0.24)
			dmat.emission = Color("ff4c3b")
