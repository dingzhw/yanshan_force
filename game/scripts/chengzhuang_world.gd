extends Node3D
## Yanshan Force v0.10.0_dev3 — "诚庄村河港" (Chengzhuang Village River Port) 240m x 280m 3D Water-Town World
## Combines handcrafted CC0-PBR Jiangnan water-town landmarks, 10 Poly Haven CC0 port props,
## existing Jiangnan trees/pillars/shaders, reflective animated emerald canal water, 6 walkable bridges,
## live spinning waterwheel, animated Canal Lock-Gate shortcut extraction & North Dragon Boss Harbor!

const ChengzhuangLayout = preload("res://scripts/chengzhuang_layout.gd")
const TacticalProps = preload("res://scripts/tactical_props.gd")
const SoftFlora = preload("res://scripts/soft_flora.gd")
const LAYER_BULLET_PASS := 2048

const PORT_GLB := "res://assets/slice/v010_chengzhuang_port.glb"
const PILLAR_GLB := "res://assets/slice/v0102_dragon_pillar.glb"
const JIANGNAN_GLB := "res://assets/slice/v060_jiangnan_assets.glb"
const NATURE_GLB := "res://assets/slice/v061_nature_wildlife.glb"
const LANDMARKS_GLB := "res://assets/slice/v085_landmarks.glb"

const TEX_COBBLE_DIFF := "res://assets/pbr_v010_port/cobblestone_floor_001_diff.jpg"
const TEX_COBBLE_NORM := "res://assets/pbr_v010_port/cobblestone_floor_001_nor_gl.jpg"
const TEX_MOSS_DIFF := "res://assets/pbr_v010_port/brick_moss_001_diff.jpg"
const TEX_MOSS_NORM := "res://assets/pbr_v010_port/brick_moss_001_nor_gl.jpg"
const TEX_PLANKS_DIFF := "res://assets/pbr_v010_port/weathered_brown_planks_diff.jpg"
const TEX_MUD_DIFF := "res://assets/pbr_v010_port/aerial_mud_1_diff.jpg"
const TEX_MUD_NORM := "res://assets/pbr_v010_port/aerial_mud_1_nor_gl.jpg"
const TEX_GRASS_DIFF := "res://assets/slice/ground_color.jpg"
const TEX_GRASS_NORM := "res://assets/slice/ground_normal.jpg"

var game
var rng := RandomNumberGenerator.new()
var sun_light: DirectionalLight3D = null
var world_env: WorldEnvironment = null
var low_quality: bool = false
var scene_templates: Dictionary = {}
var mesh_cache: Dictionary = {}
var foliage_shader: Shader = null
var foliage_mat_cache: Dictionary = {}
var tree_trunks: Array = []
var tree_trunk_radii: Array = []
var wangdao_deck_pos := ChengzhuangLayout.EXIT  # Compatibility alias

# Live interactive water shader & ripple pool (driven by player wading, jumps & bullet splashes!)
var water_shader_mat: ShaderMaterial = null
var ripple_slots: Array = []  # Array of Vector4(x, z, start_time, strength)
var ripple_cursor: int = 0
var splash_fx_nodes: Array = []
var wheel_foam_nodes: Array = []
var wheel_cascade_mats: Array = []
var wheel_spray_nodes: Array = []
var wheel_audio_3d: AudioStreamPlayer3D = null
var soft_flora_mats: Array = []
var soft_flora_spots: Array[Vector3] = []
var _flora_trail_pos := Vector3(9999.0, 9999.0, 9999.0)
var solid_prop_registry: Array = []  # Tracks placed solid props for automated zero-clipping QA!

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

# North Dragon Harbor dynamic arena elements (9 Monumental Dragon Pillars + 4 Lantern Pavilions + Storm Barrier!)
var dragon_arena_root: Node3D = null
var dragon_storm_ring: MeshInstance3D = null
var dragon_pool_foam: MeshInstance3D = null
var dragon_light: OmniLight3D = null
var dragon_storm_active: bool = false
var sanctuary_pillars: Array = []
var sanctuary_pillar_mats: Array = []
var dragon_pillars: Array = []  # 9 entries: {id, name, pos, height, perch_pos, crystal_pos, root, crystal_node, crystal_glow, crystal_mat, alive, energized}
var clock_sec: float = 0.0


func setup(main_game):
	game = main_game
	rng.seed = 2035103
	ripple_slots.clear()
	for _r in 6:
		ripple_slots.append(Vector4(9999.0, 9999.0, -99.0, 0.0))
	_atmosphere()
	_build_terrain_and_canals()
	_build_bridges_and_quays()
	_build_south_old_street()
	_build_central_granary_port()
	_build_west_rice_paddies_and_mill()
	_build_east_boatyard_and_lock_gate()
	_build_north_dragon_harbor()
	_build_perimeter_waterworks_and_outer_vista()
	_build_watertown_foliage_and_props()
	_build_crates_and_extractions()


func _exit_tree():
	for k in scene_templates:
		var n = scene_templates[k]
		if is_instance_valid(n):
			n.free()
	scene_templates.clear()
	mesh_cache.clear()


func register_water_ripple(world_pos: Vector3, strength: float = 1.0):
	if ripple_slots.is_empty():
		return
	ripple_slots[ripple_cursor] = Vector4(world_pos.x, world_pos.z, clock_sec, clampf(strength, 0.25, 2.2))
	ripple_cursor = (ripple_cursor + 1) % ripple_slots.size()
	if water_shader_mat != null:
		water_shader_mat.set_shader_parameter("u_ripples", PackedVector4Array(ripple_slots))


func spawn_water_splash(world_pos: Vector3, intensity: float = 1.0):
	## Spawns delicate expanding 3D surface spray ring + fine water droplets + live shader wave ripple!
	var surf_y: float = ChengzhuangLayout.water_surface_y_at(world_pos.x, world_pos.z)
	register_water_ripple(world_pos, intensity)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.34
	tm.outer_radius = 0.41
	tm.rings = 22
	tm.ring_segments = 6
	ring.mesh = tm
	ring.position = Vector3(world_pos.x, surf_y + 0.035, world_pos.z)
	ring.scale = Vector3(0.42, 0.10, 0.42)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.84, 0.96, 0.99, clampf(0.42 * intensity, 0.20, 0.56))
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	ring.material_override = rmat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	splash_fx_nodes.append({
		"node": ring, "mat": rmat, "kind": "ring",
		"age": 0.0, "life": 0.85 + 0.22 * intensity,
		"grow": 2.2 + 0.95 * intensity, "vel": Vector3.ZERO,
	})

	var drop_count: int = clampi(int(round(6.0 + 5.0 * intensity)), 6, 14)
	for _d in drop_count:
		var drop := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = rng.randf_range(0.030, 0.062) * clampf(intensity, 0.75, 1.30)
		sm.height = sm.radius * 2.2
		sm.radial_segments = 6
		sm.rings = 4
		drop.mesh = sm
		drop.position = Vector3(
			world_pos.x + rng.randf_range(-0.24, 0.24),
			surf_y + 0.06,
			world_pos.z + rng.randf_range(-0.24, 0.24)
		)
		var dmat := StandardMaterial3D.new()
		dmat.albedo_color = Color(0.84, 0.96, 1.0, 0.76)
		dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		drop.material_override = dmat
		drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(drop)
		var ang := rng.randf_range(0.0, TAU)
		var spd := rng.randf_range(0.85, 2.25) * clampf(intensity, 0.65, 1.45)
		splash_fx_nodes.append({
			"node": drop, "mat": dmat, "kind": "drop",
			"age": 0.0, "life": rng.randf_range(0.32, 0.55),
			"grow": 0.0,
			"vel": Vector3(cos(ang) * spd, rng.randf_range(1.6, 3.4) * clampf(intensity, 0.65, 1.38), sin(ang) * spd),
		})


func _process(delta: float):
	if is_instance_valid(game) and game.paused:
		return
	clock_sec += delta
	# 1. Spin West Waterwheel Mill continuously (top pours North into elevated timber flume -> West Rice Paddy!)
	var flow_rate := 1.65 if waterwheel_restored else 0.52
	if is_instance_valid(waterwheel_node):
		waterwheel_node.rotation.x -= delta * flow_rate
	for cmat in wheel_cascade_mats:
		if cmat is ShaderMaterial:
			(cmat as ShaderMaterial).set_shader_parameter("u_time", clock_sec)
			(cmat as ShaderMaterial).set_shader_parameter("u_flow", 1.0 if waterwheel_restored else 0.34)
	for i in wheel_spray_nodes.size():
		var rec_s: Dictionary = wheel_spray_nodes[i]
		var sn: MeshInstance3D = rec_s.node
		if is_instance_valid(sn):
			var cyc := fposmod(clock_sec * (2.6 if waterwheel_restored else 1.25) + float(rec_s.phase), 1.0)
			var orig: Vector3 = rec_s.origin
			var vel_s: Vector3 = rec_s.vel
			sn.position = orig + vel_s * cyc + Vector3(0.0, -3.4 * cyc * cyc, 0.0)
			var sc_s := (0.65 + 0.55 * sin(cyc * PI)) * (1.18 if waterwheel_restored else 0.62)
			sn.scale = Vector3.ONE * maxf(0.08, sc_s)
	if is_instance_valid(wheel_audio_3d):
		var target_db := -4.5 if waterwheel_restored else -14.5
		wheel_audio_3d.volume_db = lerpf(wheel_audio_3d.volume_db, target_db, clampf(delta * 2.5, 0.0, 1.0))
	# 1b. Update GPU SoftFlora interactive player bending (reeds, azaleas, rice stalks & riverbank wildflowers!)
	if not soft_flora_mats.is_empty() and is_instance_valid(game) and is_instance_valid(game.player):
		var p_now: Vector3 = game.player.position
		var p_vel: Vector3 = game.player.velocity
		if _flora_trail_pos.x > 5000.0:
			_flora_trail_pos = p_now
		else:
			_flora_trail_pos = _flora_trail_pos.lerp(p_now, clampf(delta * 3.0, 0.0, 1.0))
		SoftFlora.update_pusher(soft_flora_mats, p_now, p_vel, _flora_trail_pos, 1.42)
		if Vector2(p_vel.x, p_vel.z).length() > 1.35:
			for sp in soft_flora_spots:
				if absf(p_now.x - sp.x) < 1.25 and absf(p_now.z - sp.z) < 1.25:
					game.player.play_foliage_rustle()
					break
	# 2. Smoothly lift East Canal Lock-Gate sluice leaf when unlocked
	if is_instance_valid(lock_gate_leaf):
		var ty := (ChengzhuangLayout.LAND_Y + 3.8) if lock_gate_unlocked else (ChengzhuangLayout.LAND_Y - 1.1)
		lock_gate_leaf.position.y = lerpf(lock_gate_leaf.position.y, ty, clampf(delta * 3.2, 0.0, 1.0))
	# 3. Gently bob moored Jiangnan black-awning sampans & barges on the living canal waves!
	for i in bobbing_boats.size():
		var rec: Dictionary = bobbing_boats[i]
		var bnode: Node3D = rec.node
		if is_instance_valid(bnode):
			var ph: float = rec.phase
			bnode.position.y = float(rec.base_y) + sin(clock_sec * 1.55 + ph) * 0.055 + cos(clock_sec * 0.95 + ph * 0.7) * 0.025
			bnode.rotation.z = sin(clock_sec * 1.15 + ph * 1.3) * 0.028
			bnode.rotation.x = cos(clock_sec * 1.35 + ph * 0.9) * 0.016
	# 4. Animate Dragon Harbor water vortex & live water shader uniforms (player wake + ripples!)
	if water_shader_mat != null:
		water_shader_mat.set_shader_parameter("u_time", clock_sec)
		water_shader_mat.set_shader_parameter("u_dragon_storm", 1.0 if dragon_storm_active else 0.0)
		if is_instance_valid(game) and is_instance_valid(game.player):
			var pp: Vector3 = game.player.position
			var wd: float = float(game.player.water_depth) if "water_depth" in game.player else 0.0
			var hspd: float = Vector2(game.player.velocity.x, game.player.velocity.z).length()
			water_shader_mat.set_shader_parameter("u_player_wake", Vector4(pp.x, pp.z, clampf(wd * 2.5, 0.0, 1.0), clampf(hspd / 6.0, 0.0, 1.2)))
	if is_instance_valid(dragon_pool_foam):
		dragon_pool_foam.rotation.y += delta * (0.95 if dragon_storm_active else 0.22)
	if dragon_storm_active and is_instance_valid(dragon_storm_ring):
		dragon_storm_ring.rotation.y -= delta * 0.42
	# 4b. Spin & pulse all 9 Dragon Pillar Summit Resonance Crystals!
	for pinfo in dragon_pillars:
		var cnode: Node3D = pinfo.get("crystal_node")
		if is_instance_valid(cnode) and bool(pinfo.get("alive", true)):
			var pid: int = int(pinfo.get("id", 0))
			var energized: bool = bool(pinfo.get("energized", false))
			cnode.rotation.y += delta * (2.6 if energized else 0.95)
			cnode.position.y = float(pinfo.get("height", 14.0)) + 5.85 + sin(clock_sec * (3.8 if energized else 1.8) + float(pid) * 0.7) * 0.22
			var sc_c: float = (1.18 + sin(clock_sec * 8.0) * 0.10) if energized else 1.0
			cnode.scale = Vector3.ONE * sc_c
	# 5. Advance 3D water splash rings & flying droplets cleanly
	for idx in range(splash_fx_nodes.size() - 1, -1, -1):
		var fx: Dictionary = splash_fx_nodes[idx]
		var n: MeshInstance3D = fx.node
		if not is_instance_valid(n):
			splash_fx_nodes.remove_at(idx)
			continue
		fx.age = float(fx.age) + delta
		var t: float = float(fx.age) / maxf(0.05, float(fx.life))
		if t >= 1.0:
			n.queue_free()
			splash_fx_nodes.remove_at(idx)
			continue
		var mat: StandardMaterial3D = fx.mat
		if fx.kind == "ring":
			var sc: float = 0.45 + float(fx.grow) * t
			n.scale = Vector3(sc, 0.14, sc)
			mat.albedo_color.a = (1.0 - t) * (1.0 - t) * 0.65
		else:
			var v: Vector3 = fx.vel
			v.y -= 9.8 * delta
			fx.vel = v
			n.position += v * delta
			mat.albedo_color.a = (1.0 - t) * 0.85


func set_low_quality(low: bool):
	low_quality = low
	if is_instance_valid(sun_light):
		sun_light.shadow_enabled = not low


func _get_foliage_mat(src_mat: StandardMaterial3D, mat_key: String, has_vcol: bool) -> ShaderMaterial:
	var tex: Texture2D = src_mat.albedo_texture if src_mat != null else null
	var cid := mat_key + "::" + (str(tex.get_rid().get_id()) if tex != null else "notex")
	if foliage_mat_cache.has(cid):
		return foliage_mat_cache[cid]
	if foliage_shader == null:
		foliage_shader = Shader.new()
		foliage_shader.code = """shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform sampler2D leaf_tex : source_color, filter_linear_mipmap;
uniform float alpha_cut = 0.38;
uniform float sway_amp = 0.042;
uniform float use_baked_ao = 1.0;
uniform float warm_autumn = 0.0;
uniform float camera_dab = 0.0;

varying vec3 v_world_nrm;
varying vec3 v_vcol;
varying float v_instance_var;

void vertex() {
	v_world_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_vcol = mix(vec3(0.75, clamp(VERTEX.y / 5.5, 0.0, 1.0), 0.45), COLOR.rgb, use_baked_ao);
	vec3 origin_w = MODEL_MATRIX[3].xyz;
	v_instance_var = fract(sin(dot(origin_w.xz, vec2(12.9898, 78.233))) * 43758.5453);
	if (camera_dab > 0.5) {
		float dab_sz = 1.20 + COLOR.b * 2.20;
		float rot_ang = (COLOR.a - 0.5) * 1.60 + (v_instance_var - 0.5) * 0.45;
		vec2 q = vec2(UV.x - 0.5, 0.5 - UV.y) * dab_sz;
		float cr = cos(rot_ang);
		float sr = sin(rot_ang);
		vec2 qr = vec2(q.x * cr - q.y * sr, q.x * sr + q.y * cr);
		vec3 w_right = INV_VIEW_MATRIX[0].xyz;
		vec3 w_up = INV_VIEW_MATRIX[1].xyz;
		mat3 world_to_local = transpose(mat3(
			normalize(MODEL_MATRIX[0].xyz),
			normalize(MODEL_MATRIX[1].xyz),
			normalize(MODEL_MATRIX[2].xyz)
		));
		VERTEX += world_to_local * (w_right * qr.x + w_up * qr.y);
	}
	float flex = clamp(v_vcol.g * 0.72 + (1.0 - UV.y) * 0.28, 0.0, 1.0);
	float phase = TIME * 1.35 + origin_w.x * 0.37 + origin_w.z * 0.29 + VERTEX.y * 0.32;
	VERTEX.x += sin(phase) * sway_amp * flex;
	VERTEX.z += cos(phase * 0.85) * sway_amp * 0.65 * flex;
}

void fragment() {
	vec4 tex = texture(leaf_tex, UV);
	ALPHA = tex.a;
	ALPHA_SCISSOR_THRESHOLD = alpha_cut;
	NORMAL = normalize((VIEW_MATRIX * vec4(v_world_nrm, 0.0)).xyz);
	float core_ao = clamp(v_vcol.r, 0.24, 1.0);
	float crown_h = clamp(v_vcol.g, 0.0, 1.0);
	float vol_t = smoothstep(0.18, 0.94, core_ao * 0.70 + crown_h * 0.30);
	vec3 shadow_tint = mix(vec3(0.46, 0.66, 0.66), vec3(0.68, 0.62, 0.60), warm_autumn);
	vec3 crown_tint = mix(vec3(0.92, 1.00, 0.78), vec3(1.06, 0.96, 0.80), warm_autumn);
	vec3 var_tint = mix(vec3(0.94, 0.98, 0.95), vec3(1.04, 1.00, 0.89), v_instance_var);
	ALBEDO = tex.rgb * mix(shadow_tint, crown_tint, vol_t) * var_tint;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	SPECULAR = 0.0;
}
"""
	var sm := ShaderMaterial.new()
	sm.shader = foliage_shader
	if tex != null:
		sm.set_shader_parameter("leaf_tex", tex)
	var is_willow := "Willow" in mat_key
	var is_maple := "Maple" in mat_key
	var is_azalea := "Azalea" in mat_key
	var is_dab := "SumiDab" in mat_key
	sm.set_shader_parameter("alpha_cut", 0.34 if is_willow else (0.38 if is_dab else 0.40))
	sm.set_shader_parameter("sway_amp", 0.085 if is_willow else (0.022 if is_azalea else 0.040))
	sm.set_shader_parameter("use_baked_ao", 1.0 if has_vcol else 0.0)
	sm.set_shader_parameter("warm_autumn", 0.70 if is_maple else 0.0)
	sm.set_shader_parameter("camera_dab", 1.0 if is_dab else 0.0)
	foliage_mat_cache[cid] = sm
	return sm


func _polish_nature_mesh(src: Mesh) -> Mesh:
	if src == null or not (src is ArrayMesh):
		return src
	var mesh: Mesh = src.duplicate()
	for s in mesh.get_surface_count():
		var m := mesh.surface_get_material(s)
		if m is StandardMaterial3D:
			var sm := m as StandardMaterial3D
			var mname := sm.resource_name
			var has_vcol := (mesh is ArrayMesh) and ((mesh as ArrayMesh).surface_get_format(s) & Mesh.ARRAY_FORMAT_COLOR) != 0
			if ("SumiDab" in mname) or ("WillowCurtain" in mname) or ("MapleLeaf" in mname) or ("BambooLeaf" in mname) or ("Azalea" in mname):
				mesh.surface_set_material(s, _get_foliage_mat(sm, mname, has_vcol))
	return mesh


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
	if out_mesh != null and (path == NATURE_GLB or path == JIANGNAN_GLB):
		out_mesh = _polish_nature_mesh(out_mesh)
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


func _add_solid_box(parent: Node3D, center: Vector3, dims: Vector3, yaw_deg: float = 0.0, layer: int = 1, surface_mat: String = "") -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = center
	body.rotation_degrees.y = yaw_deg
	body.collision_layer = layer
	if surface_mat != "":
		body.set_meta("surface_mat", surface_mat)
	body.add_to_group("solid_props")
	parent.add_child(body)
	var col := CollisionShape3D.new()
	var shp := BoxShape3D.new()
	shp.size = dims
	col.shape = shp
	body.add_child(col)
	return body


func _add_solid_cylinder(parent: Node3D, center: Vector3, radius: float, height: float, layer: int = 1, surface_mat: String = "") -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = center
	body.collision_layer = layer
	if surface_mat != "":
		body.set_meta("surface_mat", surface_mat)
	body.add_to_group("solid_props")
	parent.add_child(body)
	var col := CollisionShape3D.new()
	var shp := CylinderShape3D.new()
	shp.radius = radius
	shp.height = height
	col.shape = shp
	body.add_child(col)
	return body


func _place_metal_drum(parent: Node3D, pos: Vector3, olive: bool = true) -> Node3D:
	## Weathered steel port oil drum with solid hoops & "metal_drum" acoustic/decal tag!
	var root := Node3D.new()
	root.name = "PortMetalDrum"
	root.position = pos
	parent.add_child(root)
	var dmat := StandardMaterial3D.new()
	dmat.albedo_texture = TacticalProps.steel_case_texture("supply" if olive else "std")
	dmat.albedo_color = Color("5d7362") if olive else Color("7d4838")
	dmat.metallic = 0.62
	dmat.roughness = 0.46
	var body_mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.31
	cyl.bottom_radius = 0.31
	cyl.height = 0.94
	cyl.radial_segments = 16
	body_mi.mesh = cyl
	body_mi.position = Vector3(0.0, 0.47, 0.0)
	body_mi.material_override = dmat
	root.add_child(body_mi)
	var hmat := TacticalProps.dark_steel_material()
	for ry in [0.05, 0.33, 0.63, 0.91]:
		var hoop := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.30
		tm.outer_radius = 0.326
		tm.rings = 14
		tm.ring_segments = 6
		hoop.mesh = tm
		hoop.position = Vector3(0.0, ry, 0.0)
		hoop.material_override = hmat
		root.add_child(hoop)
	var col_b := _add_solid_cylinder(root, Vector3(0.0, 0.47, 0.0), 0.33, 0.96, 1, "metal_drum")
	col_b.name = "MetalDrumCollider"
	solid_prop_registry.append({"kind": "cz_metal_drum", "pos": pos})
	return root


func _place_solid_port_prop(parent: Node3D, node_name: String, pos: Vector3, yaw_deg: float = 0.0, sc: float = 1.0, shadow: bool = true) -> MeshInstance3D:
	## Places a port prop AND automatically attaches an exact solid collider + accurate surface material tag!
	var mi := _place_port(parent, node_name, pos, yaw_deg, sc, shadow)
	if node_name == "cz_barrel_cluster":
		_add_solid_cylinder(parent, pos + Vector3(0.0, 0.54 * sc, 0.0), 0.36 * sc, 1.08 * sc, 1, "metal_drum")
	elif node_name == "cz_wicker_basket":
		_add_solid_cylinder(parent, pos + Vector3(0.0, 0.42 * sc, 0.0), 0.40 * sc, 0.84 * sc, 1, "wood")
	elif node_name == "cz_wine_pot":
		_add_solid_cylinder(parent, pos + Vector3(0.0, 0.44 * sc, 0.0), 0.44 * sc, 0.88 * sc, 1, "stone")
	elif node_name == "cz_grain_sacks":
		_add_solid_box(parent, pos + Vector3(0.0, 0.42 * sc, 0.0), Vector3(1.42 * sc, 0.84 * sc, 0.82 * sc), yaw_deg, 1, "dirt")
	elif node_name == "cz_hand_truck":
		_add_solid_box(parent, pos + Vector3(0.0, 0.68 * sc, 0.0), Vector3(0.76 * sc, 1.36 * sc, 0.82 * sc), yaw_deg, 1, "metal")
	elif node_name == "cz_dock_lantern":
		_add_solid_cylinder(parent, pos + Vector3(0.0, 1.08 * sc, 0.0), 0.28 * sc, 2.16 * sc, 1, "metal")
	elif node_name == "cz_cargo_crane":
		_add_solid_box(parent, pos + Vector3(0.0, 0.45 * sc, 0.0), Vector3(2.85 * sc, 0.90 * sc, 2.85 * sc), yaw_deg, 1, "stone")
		_add_solid_cylinder(parent, pos + Vector3(0.0, 3.0 * sc, 0.0), 0.34 * sc, 5.8 * sc, 1, "metal")
	elif node_name == "cz_market_stall":
		_add_solid_box(parent, pos + Vector3(0.0, 0.56 * sc, 0.0), Vector3(3.55 * sc, 1.12 * sc, 2.05 * sc), yaw_deg, 1, "wood")
		var rb := Basis(Vector3.UP, deg_to_rad(yaw_deg))
		for cpx in [-1.65, 1.65]:
			for cpz in [-0.85, 0.85]:
				_add_solid_cylinder(parent, pos + rb * Vector3(cpx * sc, 1.25 * sc, cpz * sc), 0.14 * sc, 2.50 * sc, 1, "wood")
	elif node_name == "cz_drying_net":
		_add_solid_box(parent, pos + Vector3(0.0, 1.15 * sc, 0.0), Vector3(3.45 * sc, 2.30 * sc, 0.95 * sc), yaw_deg, LAYER_BULLET_PASS, "wood")
	elif node_name == "cz_lifebuoy":
		_add_solid_box(parent, pos + Vector3(0.0, 0.42 * sc, 0.0), Vector3(0.80 * sc, 0.84 * sc, 0.28 * sc), yaw_deg, 1, "wood")
	solid_prop_registry.append({"kind": node_name, "pos": pos})
	return mi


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
	sun_light.directional_shadow_max_distance = 58.0 if is_gl else 78.0
	sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun_light.shadow_bias = 0.05
	add_child(sun_light)


func _build_terrain_and_canals():
	# 1. Sculpted 240m x 280m Multi-Island Terrain Mesh with 3-Channel Blended PBR (Bluestone / Lush Grass / Mossy Silt!)
	var cols := 130
	var rows := 152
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
				st.set_color(_terrain_splat_weights(pt.x, pt.y, pt.z))
				st.set_uv(Vector2(pt.x * 0.16, pt.z * 0.16))
				st.add_vertex(pt)

	st.generate_normals()
	var terrain_mesh := st.commit()
	var terrain_mi := MeshInstance3D.new()
	terrain_mi.name = "ChengzhuangTerrain"
	terrain_mi.mesh = terrain_mesh

	# Multi-channel PBR Terrain Shader (works identically on BOTH Forward+ and GL Compatibility!)
	# COLOR.r = Bluestone Flagstone Street/Courtyard, COLOR.g = Lush Jiangnan Grass, COLOR.b = Mossy Bank / Silty Bed
	var t_sh := Shader.new()
	t_sh.code = """
shader_type spatial;
render_mode cull_back;

uniform sampler2D tex_cobble : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_cobble_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_grass : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_grass_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_bank : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_mud : source_color, filter_linear_mipmap, repeat_enable;

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv_cob = v_world_pos.xz * 0.22;
	vec2 uv_grs = v_world_pos.xz * 0.14;
	vec2 uv_bnk = v_world_pos.xz * 0.26;
	vec2 uv_mud = v_world_pos.xz * 0.18;

	vec3 w = COLOR.rgb;
	float wsum = max(0.001, w.r + w.g + w.b);
	w /= wsum;

	vec3 c_cob = texture(tex_cobble, uv_cob).rgb * vec3(0.94, 0.96, 0.98);
	vec3 c_grs = texture(tex_grass, uv_grs).rgb * vec3(0.76, 0.96, 0.64);
	// Organic macro color variation on grass hillsides so perimeter never looks uniform or tiled!
	float macro = sin(v_world_pos.x * 0.045) * cos(v_world_pos.z * 0.052) * 0.09;
	c_grs *= (1.0 + macro);
	vec3 c_bnk = texture(tex_bank, uv_bnk).rgb * vec3(0.74, 0.80, 0.72);
	vec3 c_mud = texture(tex_mud, uv_mud).rgb * vec3(0.54, 0.56, 0.46);

	float wet_f = clamp((0.32 - v_world_pos.y) / 0.55, 0.0, 1.0);
	vec3 bank_or_mud = mix(c_bnk, c_mud, wet_f);

	vec3 alb = c_cob * w.r + c_grs * w.g + bank_or_mud * w.b;
	// Wet darkened shoreline band right along waterline (Y in [-0.1..+0.28])!
	float shore_wet = smoothstep(0.32, 0.02, v_world_pos.y);
	alb *= mix(1.0, 0.68, shore_wet);

	vec3 n_cob = texture(tex_cobble_n, uv_cob).rgb;
	vec3 n_grs = texture(tex_grass_n, uv_grs).rgb;
	ALBEDO = alb;
	NORMAL_MAP = normalize(mix(n_grs, n_cob, w.r));
	NORMAL_MAP_DEPTH = mix(0.45, 0.72, w.r);
	ROUGHNESS = mix(0.86, 0.34, shore_wet) - w.r * 0.06;
	METALLIC = 0.02;
}
"""
	var t_smat := ShaderMaterial.new()
	t_smat.shader = t_sh
	t_smat.set_shader_parameter("tex_cobble", load(TEX_COBBLE_DIFF))
	t_smat.set_shader_parameter("tex_cobble_n", load(TEX_COBBLE_NORM))
	t_smat.set_shader_parameter("tex_grass", load(TEX_GRASS_DIFF))
	t_smat.set_shader_parameter("tex_grass_n", load(TEX_GRASS_NORM))
	t_smat.set_shader_parameter("tex_bank", load(TEX_MOSS_DIFF))
	t_smat.set_shader_parameter("tex_mud", load(TEX_MUD_DIFF))
	terrain_mi.material_override = t_smat
	terrain_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(terrain_mi)

	# O(1) analytical HeightMapShape3D ground collider (exact 1m resolution across 240x280m,
	# eliminating 39,520-tri ConcavePolygonShape3D BVH collision stalls and GJK/EPA solver traps!)
	var hm_min_x := int(ChengzhuangLayout.MIN_X)
	var hm_max_x := int(ChengzhuangLayout.MAX_X)
	var hm_min_z := int(ChengzhuangLayout.MIN_Z)
	var hm_max_z := int(ChengzhuangLayout.MAX_Z)
	var hm_w := hm_max_x - hm_min_x + 1
	var hm_d := hm_max_z - hm_min_z + 1
	var hm_data := PackedFloat32Array()
	hm_data.resize(hm_w * hm_d)
	var hm_idx := 0
	for zi in range(hm_min_z, hm_max_z + 1):
		var zf := float(zi)
		for xi in range(hm_min_x, hm_max_x + 1):
			hm_data[hm_idx] = ChengzhuangLayout.terrain_height(float(xi), zf)
			hm_idx += 1
	var hm_shape := HeightMapShape3D.new()
	hm_shape.map_width = hm_w
	hm_shape.map_depth = hm_d
	hm_shape.map_data = hm_data
	var hm_body := StaticBody3D.new()
	hm_body.name = "ChengzhuangGroundCollision"
	hm_body.position = Vector3((float(hm_min_x) + float(hm_max_x)) * 0.5, 0.0, (float(hm_min_z) + float(hm_max_z)) * 0.5)
	var hm_col := CollisionShape3D.new()
	hm_col.shape = hm_shape
	hm_body.add_child(hm_col)
	add_child(hm_body)

	# 1b. 360-degree Distant Jiangnan Misty Mountains Horizon Panorama (zero bare horizon!)
	var htex = load("res://assets/slice/horizon_mountains.png")
	if htex is Texture2D:
		var hor := MeshInstance3D.new()
		hor.name = "ChengzhuangHorizonRing"
		var hcyl := CylinderMesh.new()
		hcyl.top_radius = 435.0
		hcyl.bottom_radius = 435.0
		hcyl.height = 148.0
		hcyl.radial_segments = 48
		hcyl.cap_top = false
		hcyl.cap_bottom = false
		hor.mesh = hcyl
		hor.position = Vector3(0.0, 52.0, -67.0)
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

	# 2. High-Detail Living 3D Animated Jiangnan River & Canal Surface (Works on BOTH Forward+ and GL Compatibility!)
	# Bake exact analytical water-depth field across full 240x314m map!
	var map_w := int(ChengzhuangLayout.MAX_X - ChengzhuangLayout.MIN_X)
	var map_d := int(ChengzhuangLayout.MAX_Z - ChengzhuangLayout.MIN_Z)
	var d_img := Image.create(map_w, map_d, false, Image.FORMAT_R8)
	for py in map_d:
		var wz := ChengzhuangLayout.MIN_Z + (float(py) + 0.5)
		for px in map_w:
			var wx := ChengzhuangLayout.MIN_X + (float(px) + 0.5)
			var th := ChengzhuangLayout.terrain_height(wx, wz)
			var depth := clampf((ChengzhuangLayout.WATER_Y - th) / 0.80, 0.0, 1.0)
			d_img.set_pixel(px, py, Color(depth, 0.0, 0.0, 1.0))
	var depth_tex := ImageTexture.create_from_image(d_img)

	var water_mi := MeshInstance3D.new()
	water_mi.name = "ChengzhuangRiverWater"
	var wplane := PlaneMesh.new()
	wplane.size = Vector2(float(map_w), float(map_d))
	wplane.subdivide_width = 84
	wplane.subdivide_depth = 108
	water_mi.mesh = wplane
	water_mi.position = Vector3(0.0, ChengzhuangLayout.WATER_Y, (ChengzhuangLayout.MIN_Z + ChengzhuangLayout.MAX_Z) * 0.5)

	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;

uniform sampler2D u_depth_map : filter_linear, repeat_disable;
uniform float u_time = 0.0;
uniform float u_dragon_storm = 0.0;
uniform vec4 u_player_wake = vec4(9999.0, 9999.0, 0.0, 0.0);
uniform vec4 u_ripples[6];

uniform vec3 shallow_col : source_color = vec3(0.11, 0.37, 0.38);
uniform vec3 deep_col : source_color = vec3(0.03, 0.14, 0.21);
uniform vec3 sky_refl : source_color = vec3(0.56, 0.78, 0.86);
uniform vec3 foam_col : source_color = vec3(0.88, 0.96, 0.98);

varying vec3 v_world_pos;
varying float v_wave_h;

float wave_height(vec2 p, float t) {
	float w = 0.0;
	w += sin(dot(p, vec2(0.58, 0.36)) + t * 1.35) * 0.030;
	w += sin(dot(p, vec2(-0.31, 0.74)) - t * 1.18) * 0.022;
	w += sin(dot(p, vec2(0.86, -0.62)) + t * 1.82) * 0.014;
	return w;
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wh = wave_height(wp.xz, u_time);
	// Add gentle Dragon Pool swell & interactive player ripple lift directly in 3D vertex mesh!
	float d_dp = length(wp.xz - vec2(0.0, -156.0));
	if (d_dp < 15.0) {
		wh += sin(d_dp * 1.5 - u_time * (2.4 + u_dragon_storm * 3.4)) * (0.024 + u_dragon_storm * 0.055) * (1.0 - d_dp / 15.0);
	}
	float d_pl = length(wp.xz - u_player_wake.xy);
	if (u_player_wake.z > 0.05 && d_pl < 4.2) {
		wh += sin(d_pl * 4.8 - u_time * 7.2) * 0.024 * u_player_wake.z * (1.0 - d_pl / 4.2);
	}
	VERTEX.y += wh;
	v_wave_h = wh;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 detail_wave_grad(vec2 p, float t) {
	// Single-pass analytical height + exact (dh/dx, dh/dz) across 4 non-orthogonal river wave octaves!
	// ~3.5x faster than 3x finite-difference sampling while preserving silky organic Jiangnan ripples!
	float ph1 = dot(p, vec2(0.92,  0.41)) + t * 1.45;
	float ph2 = dot(p, vec2(-0.53, 1.08)) - t * 1.28;
	float ph3 = dot(p, vec2(1.62, -1.04)) + t * 1.98;
	float ph4 = dot(p, vec2(-2.28, 2.74)) - t * 2.65;
	float h = sin(ph1) * 0.28 + sin(ph2) * 0.24 + sin(ph3) * 0.15 + sin(ph4) * 0.08;
	float c1 = cos(ph1) * 0.28;
	float c2 = cos(ph2) * 0.24;
	float c3 = cos(ph3) * 0.15;
	float c4 = cos(ph4) * 0.08;
	float gx = c1 * 0.92 - c2 * 0.53 + c3 * 1.62 - c4 * 2.28;
	float gz = c1 * 0.41 + c2 * 1.08 - c3 * 1.04 + c4 * 2.74;
	return vec3(h, gx, gz);
}

void fragment() {
	vec2 map_uv = vec2((v_world_pos.x + 120.0) / 240.0, (v_world_pos.z + 224.0) / 314.0);
	float depth_n = texture(u_depth_map, clamp(map_uv, vec2(0.002), vec2(0.998))).r;

	vec3 wg = detail_wave_grad(v_world_pos.xz, u_time);
	float h0 = wg.x;
	float nx = -wg.y * 0.10;
	float nz = -wg.z * 0.10;

	// Accumulate interactive player wake + 6 dynamic splash ripples into crisp surface normals & delicate froth!
	float ripple_foam = 0.0;
	float ripple_sheen = 0.0;
	if (u_player_wake.z > 0.05) {
		vec2 dv = v_world_pos.xz - u_player_wake.xy;
		float dist = length(dv);
		if (dist > 0.12 && dist < 4.6) {
			float env = pow(1.0 - dist / 4.6, 1.5) * u_player_wake.z * (0.36 + u_player_wake.w * 0.72);
			float phase = dist * 7.2 - u_time * 8.2;
			float rw = sin(phase);
			float dr = cos(phase) * 0.34 * env;
			vec2 dir = dv / dist;
			nx -= dir.x * dr * 0.85;
			nz -= dir.y * dr * 0.85;
			float crest = smoothstep(0.76, 0.99, rw);
			ripple_sheen += crest * env * 0.42;
			// Delicate white froth right near the player's legs (dist < 1.15m), fading smoothly into pure water ripples!
			ripple_foam += crest * env * smoothstep(1.65, 0.35, dist) * 0.38;
		}
	}
	for (int i = 0; i < 6; i++) {
		vec4 rp = u_ripples[i];
		float age = u_time - rp.z;
		if (age >= 0.0 && age < 2.5 && rp.w > 0.05) {
			vec2 dv = v_world_pos.xz - rp.xy;
			float dist = length(dv);
			float radius = age * 2.9 + 0.22;
			float band = exp(-pow((dist - radius) * 3.1, 2.0));
			float fade = pow(1.0 - age / 2.5, 1.3) * rp.w * band;
			if (fade > 0.005 && dist > 0.06) {
				float dr = sin((dist - radius) * 15.0) * 0.45 * fade;
				vec2 dir = dv / dist;
				nx -= dir.x * dr * 0.85;
				nz -= dir.y * dr * 0.85;
				ripple_sheen += fade * 0.36;
				ripple_foam += fade * smoothstep(1.3, 0.15, age) * 0.34;
			}
		}
	}

	vec3 world_n = normalize(vec3(nx, 1.0, nz));
	NORMAL = normalize((VIEW_MATRIX * vec4(world_n, 0.0)).xyz);

	// Fresnel reflection + Beer-Lambert depth absorption + subtle organic river shimmer!
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, 3.6);
	float caustic = smoothstep(0.15, 0.78, h0 * 0.5 + 0.5) * (1.0 - depth_n * 0.72);

	vec3 water_base = mix(shallow_col, deep_col, smoothstep(0.05, 0.80, depth_n));
	water_base += vec3(0.05, 0.13, 0.12) * caustic;
	water_base += vec3(0.16, 0.32, 0.36) * clamp(ripple_sheen, 0.0, 0.55);

	// Swirling mystic jade vortex embedded seamlessly inside North Deep Dragon Pool!
	vec2 d_pool_v = v_world_pos.xz - vec2(0.0, -156.0);
	float d_pool = length(d_pool_v);
	if (d_pool < 14.2) {
		float ang = atan(d_pool_v.y, d_pool_v.x);
		float swirl = sin(ang * 4.0 + d_pool * 0.72 - u_time * (1.9 + u_dragon_storm * 3.2)) * 0.5 + 0.5;
		float ring_m = smoothstep(14.0, 8.2, d_pool) * smoothstep(1.5, 6.8, d_pool);
		vec3 jade_v = mix(vec3(0.10, 0.64, 0.70), vec3(0.28, 0.94, 0.98), u_dragon_storm);
		water_base = mix(water_base, jade_v, swirl * ring_m * (0.38 + u_dragon_storm * 0.42));
	}

	// Organic lapping white shoreline foam hugging EVERY bank, quay wall, pier & bridge abutment!
	float shore_band = smoothstep(0.28, 0.03, depth_n) * smoothstep(0.0, 0.04, depth_n);
	float foam_wave = sin(depth_n * 24.0 - u_time * 2.5 + h0 * 3.4) * 0.5 + 0.5;
	float shore_foam = shore_band * smoothstep(0.42, 0.82, foam_wave) * 0.64;
	float crest_foam = smoothstep(0.044, 0.068, v_wave_h) * 0.16;
	float total_foam = clamp(shore_foam + crest_foam + ripple_foam, 0.0, 0.78);

	vec3 col = mix(water_base, sky_refl, fresnel * 0.48);
	col = mix(col, foam_col, total_foam);

	ALBEDO = col;
	ROUGHNESS = mix(0.08, 0.56, total_foam);
	METALLIC = mix(0.10, 0.02, total_foam);
	SPECULAR = 0.76;
	// Translucent shallow shore gently reveals submerged mossy stones & sand; deeper canal is rich jade!
	ALPHA = clamp(smoothstep(0.01, 0.24, depth_n) * 0.86 + total_foam * 0.30 + fresnel * 0.14, 0.24, 0.94);
}
"""
	water_shader_mat = ShaderMaterial.new()
	water_shader_mat.shader = sh
	water_shader_mat.set_shader_parameter("u_depth_map", depth_tex)
	water_shader_mat.set_shader_parameter("u_ripples", PackedVector4Array(ripple_slots))
	water_mi.material_override = water_shader_mat
	water_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water_mi)


func _terrain_splat_weights(x: float, y: float, z: float) -> Color:
	# R = Bluestone Flagstone Street/Courtyard, G = Lush Jiangnan Grass, B = Mossy Stone Bank / Wet Riverbed Silt
	if y < 0.86:
		var bank_w := clampf((0.96 - y) / 0.42, 0.0, 1.0)
		return Color(0.12 * (1.0 - bank_w), 0.18 * (1.0 - bank_w), 0.70 + 0.30 * bank_w)
	# North Dragon Harbor bluestone combat plaza (full 88m x 88m 9-Pillar Sanctuary!)
	if z < -107.0 and z > -204.5 and absf(x) < 48.0:
		return Color(0.92, 0.05, 0.03)
	# Roads, bridge approaches & South Old Street flagstones
	var rd := ChengzhuangLayout.road_distance(x, z)
	if rd < 5.0 or (z > 40.0 and z < 66.0 and absf(x) < 46.0):
		var t := clampf((5.2 - rd) / 2.2, 0.0, 1.0) if rd < 5.0 else 0.92
		return Color(0.86 * t + 0.10, 0.78 * (1.0 - t) + 0.08, 0.06)
	# Central Port bluestone courtyard around Granary
	if absf(x) < 31.5 and z > -84.0 and z < 18.0:
		return Color(0.84, 0.10, 0.06)
	# East Boatyard timber-earth / flagstone working yard
	if x > 48.0 and x < 90.0 and z > -92.0 and z < 16.0:
		return Color(0.56, 0.24, 0.20)
	# West Rice-Paddy lush emerald terrace fields & village outer hills -> REAL GRASS, ZERO COBBLESTONE!
	return Color(0.03, 0.91, 0.06)


func _build_bridges_and_quays():
	var root := Node3D.new()
	root.name = "BridgesAndQuays"
	add_child(root)

	# Place all 7 bridges cleanly aligned bank-to-bank with deep riverbed abutments & pilings!
	for b in ChengzhuangLayout.BRIDGES:
		var cx: float = b.cx
		var cz: float = b.cz
		var is_ns: bool = (b.type == "ns")
		var span: float = b.half_l * 2.0
		var w: float = b.half_w * 2.0
		var yaw := 90.0 if is_ns else 0.0
		var sx := span / 14.0
		var sz := w / 4.2
		var is_stone: bool = (str(b.get("style", "wood")) == "stone")
		var base_arch := 0.95 if is_stone else 0.85
		var sy := maxf(0.82, float(b.arch) / base_arch)
		var mesh_name := "cz_stone_arch_bridge" if is_stone else "cz_wooden_footbridge"
		_place_port(root, mesh_name, Vector3(cx, ChengzhuangLayout.LAND_Y, cz), yaw, Vector3(sx, sy, sz), true)
		_build_smooth_bridge_collider(root, b)

		# Bridge name signpost at south/west entrance for unmistakable water-town orientation!
		var sign_pos := Vector3(cx + (w * 0.55 if is_ns else -span * 0.48), ChengzhuangLayout.LAND_Y + 2.20, cz + (span * 0.48 if is_ns else w * 0.55))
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

	# 4 Solid Walkable Jiangnan Timber Ferry Piers (deck flush at LAND_Y=1.10m + solid underwater pilings & corner lamp posts!)
	for pr in ChengzhuangLayout.WOODEN_PIERS:
		var bp: Vector3 = pr.bank_pos
		var pyaw: float = float(pr.yaw)
		_place_port(root, "cz_wooden_pier_mod", bp, pyaw, 1.0, true)
		# Solid walkable deck BoxCollider matching exact pier bounds!
		var pcx := 0.5 * (float(pr.min_x) + float(pr.max_x))
		var pcz := 0.5 * (float(pr.min_z) + float(pr.max_z))
		var psx := float(pr.max_x) - float(pr.min_x)
		var psz := float(pr.max_z) - float(pr.min_z)
		_add_solid_box(root, Vector3(pcx, ChengzhuangLayout.LAND_Y - 0.12, pcz), Vector3(psx, 0.24, psz), 0.0, 1, "wood")
		# 8 solid underwater timber pilings & mooring bollards so wading players NEVER pass through pier posts!
		var pr_basis := Basis(Vector3.UP, deg_to_rad(pyaw))
		for pz_loc in [0.8, 2.7, 4.6, 6.3]:
			var pz_f: float = float(pz_loc)
			var is_end: bool = (pz_f < 1.0 or pz_f > 6.0)
			for px_loc in [-1.82, 1.82]:
				var px_f: float = float(px_loc)
				var post_h: float = 3.8 if pz_f > 6.0 else (2.82 if is_end else 2.52)
				var post_y: float = (post_h * 0.5) - 2.10
				var world_p: Vector3 = bp + pr_basis * Vector3(px_f, post_y, pz_f)
				_add_solid_cylinder(root, world_p, 0.24, post_h, 1, "wood")

	# Crisp Mossy Stone Waterfront Quay Walls tightly meeting bridge abutments & framing piers/water-steps!
	var quay_mat := _pbr_mat(Color(0.84, 0.86, 0.82), 0.78, TEX_MOSS_DIFF, TEX_MOSS_NORM, Vector3(0.42, 0.42, 0.42))
	quay_mat.uv1_triplanar = true
	var quay_strips := [
		# South Canal South Bank (Z=36.4, flush to bridge_south_center [-3.8..+3.8], piers at -26 & +16, water-steps at -12 & +28!)
		[Vector3(-42.0, 0.22, 36.4), Vector3(26.0, 1.82, 0.95)],
		[Vector3(-19.0, 0.22, 36.4), Vector3( 9.2, 1.82, 0.95)],
		[Vector3( -7.2, 0.22, 36.4), Vector3( 5.8, 1.82, 0.95)],
		[Vector3(  9.0, 0.22, 36.4), Vector3( 9.8, 1.82, 0.95)],
		[Vector3( 22.2, 0.22, 36.4), Vector3( 7.6, 1.82, 0.95)],
		[Vector3( 42.5, 0.22, 36.4), Vector3(24.5, 1.82, 0.95)],
		# South Canal North Bank (Central Island Z=19.6, flush to bridge_south_center, water-step at -14!)
		[Vector3(-25.0, 0.22, 19.6), Vector3(17.6, 1.82, 0.95)],
		[Vector3( -7.8, 0.22, 19.6), Vector3( 7.8, 1.82, 0.95)],
		[Vector3( 19.0, 0.22, 19.6), Vector3(30.0, 1.82, 0.95)],
		# Central Island West Quay (X=-33.6, open at bridge_west_mill Z=-14 and pier_port_west Z=-34!)
		[Vector3(-33.6, 0.22,   4.5), Vector3(0.95, 1.82, 30.2)],
		[Vector3(-33.6, 0.22, -24.5), Vector3(0.95, 1.82, 14.2)],
		[Vector3(-33.6, 0.22, -63.0), Vector3(0.95, 1.82, 53.0)],
		# Central Island East Quay (X=+33.6, open at bridge_east_dock Z=-14, pier_port_east Z=-34 & water-step Z=4!)
		[Vector3( 33.6, 0.22,  13.2), Vector3(0.95, 1.82, 13.0)],
		[Vector3( 33.6, 0.22,  -4.5), Vector3(0.95, 1.82, 12.6)],
		[Vector3( 33.6, 0.22, -24.5), Vector3(0.95, 1.82, 14.2)],
		[Vector3( 33.6, 0.22, -63.0), Vector3(0.95, 1.82, 53.0)],
		# North Canal South Bank (Central Island Z=-89.6, flush to bridge_north_dragon [-4.2..+4.2], water-step at -16!)
		[Vector3(-26.0, 0.22, -89.6), Vector3(15.6, 1.82, 0.95)],
		[Vector3( -8.8, 0.22, -89.6), Vector3( 9.0, 1.82, 0.95)],
		[Vector3( 19.0, 0.22, -89.6), Vector3(29.8, 1.82, 0.95)],
		# North Canal North Bank (Dragon Harbor Promenade Z=-106.4, flush to bridge_north_dragon!)
		[Vector3(-23.0, 0.22, -106.4), Vector3(37.5, 1.82, 0.95)],
		[Vector3( 23.0, 0.22, -106.4), Vector3(37.5, 1.82, 0.95)],
	]
	for qs in quay_strips:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = qs[1]
		mi.mesh = bm
		mi.position = qs[0]
		mi.material_override = quay_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		# v0.10.1: Every stone waterfront quay wall is solid (ZERO knee-deep quay clipping!)
		_add_solid_box(root, qs[0], qs[1], 0.0, 1, "stone")

	# 8 Authentic Jiangnan Stone Water-Steps (河埠头石阶) so players can smoothly walk DOWN into water & climb back UP!
	var step_mat := _pbr_mat(Color(0.80, 0.84, 0.86), 0.72, TEX_COBBLE_DIFF, TEX_COBBLE_NORM, Vector3(2.0, 1.0, 2.0))
	var water_steps := [
		[Vector3(-12.0, 0.0,  36.4), 180.0],  # South Bank West -> descends North into South Canal
		[Vector3( 28.0, 0.0,  36.4), 180.0],  # South Bank East -> descends North into South Canal
		[Vector3(-14.0, 0.0,  19.6),   0.0],  # Central South Bank -> descends South into South Canal
		[Vector3( 33.6, 0.0,   4.0),  90.0],  # Central East Bank -> descends East into East Canal
		[Vector3(-46.4, 0.0,   2.0),  90.0],  # West Paddy Bank -> descends East into West Canal
		[Vector3(-46.4, 0.0, -52.0),  90.0],  # West North Bank -> descends East into West Canal
		[Vector3( 46.4, 0.0,   4.0), -90.0],  # East Teahouse Bank -> descends West into East Canal
		[Vector3(-16.0, 0.0, -89.6), 180.0],  # Central North Bank -> descends North into North Canal
	]
	for ws in water_steps:
		_build_stone_water_steps(root, ws[0], float(ws[1]), step_mat, quay_mat)


func _build_stone_water_steps(parent: Node3D, bank_edge: Vector3, yaw_deg: float, step_mat: StandardMaterial3D, cheek_mat: StandardMaterial3D):
	# 5 broad bluestone waterfront steps descending smoothly from LAND_Y (1.10m) into the river (-0.30m) + zero-snag ramp!
	var st_root := Node3D.new()
	st_root.position = Vector3(bank_edge.x, 0.0, bank_edge.z)
	st_root.rotation_degrees.y = yaw_deg
	parent.add_child(st_root)
	var step_w := 3.6
	for i in 5:
		var z_off := 0.35 + float(i) * 0.62
		var top_y := ChengzhuangLayout.LAND_Y - 0.10 - float(i) * 0.28
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(step_w, top_y + 0.85, 0.66)
		mi.mesh = bm
		mi.position = Vector3(0.0, (top_y - 0.85) * 0.5, z_off)
		mi.material_override = step_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		st_root.add_child(mi)
	for sx in [-step_w * 0.5 - 0.22, step_w * 0.5 + 0.22]:
		# Sculpted two-tier stepped stone cheek walls matching quay top (no awkward tall post sticking out into river!)
		var c_hi := MeshInstance3D.new()
		var b_hi := BoxMesh.new()
		b_hi.size = Vector3(0.42, 1.56, 1.55)
		c_hi.mesh = b_hi
		c_hi.position = Vector3(sx, 0.32, 0.72)
		c_hi.material_override = cheek_mat
		c_hi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		st_root.add_child(c_hi)
		_add_solid_box(st_root, Vector3(sx, 0.32, 0.72), Vector3(0.46, 1.58, 1.58), 0.0, 1, "stone")
		var c_lo := MeshInstance3D.new()
		var b_lo := BoxMesh.new()
		b_lo.size = Vector3(0.42, 0.98, 1.65)
		c_lo.mesh = b_lo
		c_lo.position = Vector3(sx, 0.03, 2.28)
		c_lo.material_override = cheek_mat
		c_lo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		st_root.add_child(c_lo)
		_add_solid_box(st_root, Vector3(sx, 0.03, 2.28), Vector3(0.46, 1.00, 1.68), 0.0, 1, "stone")
	# Smooth invisible walkable ramp collider over steps so player glides smoothly in/out of water with 0 jumps!
	var ramp := StaticBody3D.new()
	ramp.set_meta("surface_mat", "stone")
	ramp.position = Vector3(0.0, 0.36, 1.60)
	ramp.rotation_degrees.x = 24.0
	var rcol := CollisionShape3D.new()
	var rbox := BoxShape3D.new()
	rbox.size = Vector3(step_w, 0.20, 3.55)
	rcol.shape = rbox
	ramp.add_child(rcol)
	st_root.add_child(ramp)


func _build_smooth_bridge_collider(parent: Node3D, b: Dictionary):
	# Build 14 overlapping solid convex BoxShape3D deck planks following the exact bridge arch + 1.8m bank ramps!
	# Completely eliminates ConcavePolygonShape3D backface_collision capsule traps & physics solver stalls!
	var cx: float = float(b.cx)
	var cz: float = float(b.cz)
	var is_ns: bool = (str(b.type) == "ns")
	var hl: float = float(b.half_l)
	var hw: float = float(b.half_w)
	var arch: float = float(b.arch)
	var ext := 1.8
	var total_hl := hl + ext
	var segs := 14
	var thick := 0.34

	var b_mat := "stone" if str(b.get("style", "wood")) == "stone" else "wood"
	var body := StaticBody3D.new()
	body.name = "BridgeSmoothRamp_" + str(b.id)
	body.set_meta("surface_mat", b_mat)
	parent.add_child(body)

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
		var s_mid := 0.5 * (s0 + s1)
		var y_mid := 0.5 * (y0 + y1)
		var ds := s1 - s0
		var dy := y1 - y0
		var seg_len := sqrt(ds * ds + dy * dy) + 0.14
		var slope := atan2(dy, ds)

		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		if is_ns:
			box.size = Vector3(hw * 2.0, thick, seg_len)
			col.rotation.x = -slope
			var top_n := Vector3(0.0, cos(slope), -sin(slope))
			col.position = Vector3(cx, y_mid, cz + s_mid) - top_n * (thick * 0.5)
		else:
			box.size = Vector3(seg_len, thick, hw * 2.0)
			col.rotation.z = slope
			var top_n := Vector3(-sin(slope), cos(slope), 0.0)
			col.position = Vector3(cx + s_mid, y_mid, cz) - top_n * (thick * 0.5)
		col.shape = box
		body.add_child(col)
	# Tight side railings (Layer 2048 so bullets shoot cleanly over railings while player never clips rails!)
	# PLUS solid 4 corner abutment stone lantern piers (Layer 1, ZERO clipping into bridge end-pillars!)
	var rail_len := hl * 1.96
	var rail_h := arch + 1.45
	var rail_y := ChengzhuangLayout.LAND_Y + rail_h * 0.5
	for side in [-1.0, 1.0]:
		var rpos := Vector3(cx + side * (hw - 0.02), rail_y, cz) if is_ns else Vector3(cx, rail_y, cz + side * (hw - 0.02))
		var rdim := Vector3(0.42, rail_h, rail_len) if is_ns else Vector3(rail_len, rail_h, 0.42)
		_add_solid_box(parent, rpos, rdim, 0.0, LAYER_BULLET_PASS, b_mat)
		for end_s in [-1.0, 1.0]:
			var ppos := Vector3(cx + side * (hw - 0.02), ChengzhuangLayout.LAND_Y + 0.85, cz + end_s * hl) if is_ns else Vector3(cx + end_s * hl, ChengzhuangLayout.LAND_Y + 0.85, cz + side * (hw - 0.02))
			_add_solid_box(parent, ppos, Vector3(0.68, 1.78, 0.68), 0.0, 1, "stone")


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
		var dims := Vector3(9.4, 6.8, 7.0) if str(h[0]) == "cz_watertown_house_a" else Vector3(8.0, 6.4, 6.4)
		_add_solid_box(root, h[1] + Vector3(0, 3.4, 0), dims * float(h[3]), float(h[2]), 1, "wall")

	# Moored Black-Awning Sampans (乌篷船!) bobbing cleanly alongside our walkable South Ferry Wooden Piers!
	_spawn_bobbing_boat(root, "cz_sampan_boat", Vector3(-21.6, -0.30, 32.0),  88.0, 1.08, 0.0)
	_spawn_bobbing_boat(root, "cz_sampan_boat", Vector3( 20.6, -0.30, 32.0), -92.0, 1.06, 1.7)
	_spawn_bobbing_boat(root, "cz_sampan_boat", Vector3( 38.0, -0.30, 26.5),   4.0, 1.04, 3.1)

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

	# Vibrant waterfront market stalls, drying fishing nets & solid cargo props along South Ferry & Old Street!
	_place_solid_port_prop(root, "cz_market_stall",   Vector3(-12.5, ChengzhuangLayout.LAND_Y, 50.5), 180.0, 1.0)
	_place_solid_port_prop(root, "cz_market_stall",   Vector3( 12.5, ChengzhuangLayout.LAND_Y, 49.5), 180.0, 1.0)
	_place_solid_port_prop(root, "cz_drying_net",     Vector3(-33.0, ChengzhuangLayout.LAND_Y, 44.0),  12.0, 1.0)
	_place_solid_port_prop(root, "cz_drying_net",     Vector3( 33.0, ChengzhuangLayout.LAND_Y, 44.0), -14.0, 1.0)
	_place_solid_port_prop(root, "cz_barrel_cluster", Vector3(  9.5, ChengzhuangLayout.LAND_Y, 54.0),  25.0, 1.05)
	_place_solid_port_prop(root, "cz_wicker_basket",  Vector3(  7.6, ChengzhuangLayout.LAND_Y, 55.2),  12.0, 1.15)
	_place_solid_port_prop(root, "cz_grain_sacks",    Vector3( -9.5, ChengzhuangLayout.LAND_Y, 53.5), -18.0, 1.1)
	_place_solid_port_prop(root, "cz_wine_pot",       Vector3( 11.2, ChengzhuangLayout.LAND_Y, 56.5),   0.0, 1.0)
	_place_solid_port_prop(root, "cz_lifebuoy",       Vector3(-22.5, ChengzhuangLayout.LAND_Y, 46.5),  40.0, 1.0)
	_place_solid_port_prop(root, "cz_dock_lantern",   Vector3(  4.2, ChengzhuangLayout.LAND_Y, 54.8),   0.0, 1.0)
	_place_solid_port_prop(root, "cz_dock_lantern",   Vector3( -4.2, ChengzhuangLayout.LAND_Y, 54.8),   0.0, 1.0)
	_place_metal_drum(root, Vector3(11.4, ChengzhuangLayout.LAND_Y, 52.0), true)
	_place_metal_drum(root, Vector3(12.2, ChengzhuangLayout.LAND_Y, 52.6), false)


func _build_central_granary_port():
	var root := Node3D.new()
	root.name = "CentralGranaryPort"
	add_child(root)

	# Iconic Walkable 2-Story 诚庄大粮仓 at (0, LAND_Y, -14)!
	var gp := ChengzhuangLayout.GRANARY_POS
	_place_port(root, "cz_granary_hall", gp, 0.0, 1.0, true)
	# Exact 4-wall hollow collision leaving WIDE 4.2m South & North walkthrough doorways!
	_add_solid_box(root, gp + Vector3(-7.85, 3.0, 0.0), Vector3(0.55, 6.0, 12.0), 0.0, 1, "wall")
	_add_solid_box(root, gp + Vector3( 7.85, 3.0, 0.0), Vector3(0.55, 6.0, 12.0), 0.0, 1, "wall")
	for sz in [-5.85, 5.85]:
		_add_solid_box(root, gp + Vector3(-5.05, 3.0, sz), Vector3(5.6, 6.0, 0.55), 0.0, 1, "wall")
		_add_solid_box(root, gp + Vector3( 5.05, 3.0, sz), Vector3(5.6, 6.0, 0.55), 0.0, 1, "wall")
	# Solid raised stone interior floor slab (flush at LAND_Y + 0.28m) + smooth South/North entry ramps!
	var floor_slab := _add_solid_box(root, gp + Vector3(0.0, 0.14, 0.0), Vector3(15.6, 0.28, 12.0), 0.0, 1, "stone")
	floor_slab.name = "GranaryFloorSlab"
	for side_z in [1.0, -1.0]:
		var ramp_body := StaticBody3D.new()
		ramp_body.name = "GranaryEntryRamp_" + ("South" if side_z > 0.0 else "North")
		ramp_body.set_meta("surface_mat", "stone")
		ramp_body.position = gp + Vector3(0.0, 0.003, side_z * 6.673)
		ramp_body.rotation.x = side_z * 0.1974
		var rcol := CollisionShape3D.new()
		var rbox := BoxShape3D.new()
		rbox.size = Vector3(4.8, 0.28, 1.55)
		rcol.shape = rbox
		ramp_body.add_child(rcol)
		root.add_child(ramp_body)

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

	# Interior grain sacks & cargo props with exact solid colliders (ZERO clipping!)
	_place_solid_port_prop(root, "cz_grain_sacks",    gp + Vector3(-5.2, 0.28, -2.5),  18.0, 1.25)
	_place_solid_port_prop(root, "cz_grain_sacks",    gp + Vector3( 5.0, 0.28,  2.2), -24.0, 1.25)
	_place_solid_port_prop(root, "cz_hand_truck",     gp + Vector3( 4.6, 0.28, -2.8),  42.0, 1.1)
	_place_solid_port_prop(root, "cz_barrel_cluster", gp + Vector3(-5.4, 0.28,  3.0),   0.0, 1.1)

	# v0.10.1 Living Village Core Landmarks (Open Walk-In Teahouse, Climbable 2F Watchtower, Walk-In Opera Stage!)
	# 1) Open Walk-In 临河古茶棚 (Granny Liu's Riverside Teahouse at (-16.5, LAND_Y, 8.5))
	var thp := ChengzhuangLayout.TEAHOUSE_POS
	_place_port(root, "cz_teahouse_pavilion", thp, 0.0, 1.0, true)
	for px in [-4.8, -1.6, 1.6, 4.8]:
		for pz in [-3.6, 3.6]:
			_add_solid_cylinder(root, thp + Vector3(px, 2.0, pz), 0.24, 4.0, 1, "wood")
	_add_solid_box(root, thp + Vector3(3.2, 0.56, -1.8), Vector3(2.9, 1.12, 0.95), 0.0, 1, "wood")
	for tbl in [Vector3(-2.8, 0.45, 1.0), Vector3(0.2, 0.45, 1.2), Vector3(-1.4, 0.45, -1.6)]:
		_add_solid_cylinder(root, thp + tbl, 0.72, 0.90, 1, "wood")
	var th_lbl := Label3D.new()
	th_lbl.text = "临河古茶棚 · 柳阿婆茶肆"
	th_lbl.font = game.font
	th_lbl.font_size = 38
	th_lbl.pixel_size = 0.0058
	th_lbl.modulate = Color("ffe69a")
	th_lbl.outline_size = 7
	th_lbl.outline_modulate = Color("241208")
	th_lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	th_lbl.position = thp + Vector3(0.0, 5.2, 0.0)
	th_lbl.visibility_range_end = 48.0
	root.add_child(th_lbl)

	# 2) Climbable 2-Story 望江揽胜双层古亭 (2F balcony at +3.50m with smooth walkable timber staircase!)
	var wtp := ChengzhuangLayout.WATCHTOWER_POS
	_place_port(root, "cz_watchtower_pavilion", wtp, 0.0, 1.0, true)
	for px in [-3.6, 3.6]:
		for pz in [-3.6, 3.6]:
			_add_solid_cylinder(root, wtp + Vector3(px, 3.3, pz), 0.30, 6.6, 1, "wood")
	# Solid 2F balcony floor slabs (main west deck + NE stair arrival landing)
	_add_solid_box(root, wtp + Vector3(-0.95, 3.40, 0.0), Vector3(5.9, 0.24, 8.0), 0.0, 1, "wood")
	_add_solid_box(root, wtp + Vector3( 2.95, 3.40, -3.2), Vector3(2.2, 0.24, 1.8), 0.0, 1, "wood")
	# Smooth solid sloped staircase ramp climbing from South (+3.6) up North (-2.2) to 2F (+3.50m)!
	var wt_ramp := StaticBody3D.new()
	wt_ramp.name = "WatchtowerStairRamp"
	wt_ramp.set_meta("surface_mat", "wood")
	wt_ramp.position = wtp + Vector3(2.65, 1.65, 0.70)
	wt_ramp.rotation.x = 0.543
	wt_ramp.add_to_group("solid_props")
	var wtr_col := CollisionShape3D.new()
	var wtr_box := BoxShape3D.new()
	wtr_box.size = Vector3(1.85, 0.24, 6.75)
	wtr_col.shape = wtr_box
	wt_ramp.add_child(wtr_col)
	root.add_child(wt_ramp)
	# 2F protective balustrade railings (Layer 2048 so player stays safe on balcony while able to look/shoot over!)
	_add_solid_box(root, wtp + Vector3(-3.85, 4.02,  0.0), Vector3(0.24, 1.10, 7.9), 0.0, LAYER_BULLET_PASS)
	_add_solid_box(root, wtp + Vector3( 0.0,  4.02, -3.85), Vector3(7.9, 1.10, 0.24), 0.0, LAYER_BULLET_PASS)
	_add_solid_box(root, wtp + Vector3(-0.95, 4.02,  3.85), Vector3(5.9, 1.10, 0.24), 0.0, LAYER_BULLET_PASS)
	_add_solid_box(root, wtp + Vector3( 3.85, 4.02, -0.35), Vector3(0.24, 1.10, 7.2), 0.0, LAYER_BULLET_PASS)
	var wt_lbl := Label3D.new()
	wt_lbl.text = "望江揽胜古亭\n顺东侧木梯可登二楼俯瞰全村！"
	wt_lbl.font = game.font
	wt_lbl.font_size = 38
	wt_lbl.pixel_size = 0.0058
	wt_lbl.modulate = Color("8ef8e8")
	wt_lbl.outline_size = 7
	wt_lbl.outline_modulate = Color("0a1e22")
	wt_lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	wt_lbl.position = wtp + Vector3(0.0, 7.4, 0.0)
	wt_lbl.visibility_range_end = 56.0
	root.add_child(wt_lbl)

	# 3) Open Walk-In 水上古戏台水榭 at (-15.5, LAND_Y, -38.5)
	var osp := ChengzhuangLayout.OPERA_STAGE_POS
	_place_port(root, "cz_water_opera_stage", osp, 0.0, 1.0, true)
	_add_solid_box(root, osp + Vector3(0.0, 0.29, 0.0), Vector3(9.8, 0.58, 8.0), 0.0, 1, "wood")
	var os_ramp := StaticBody3D.new()
	os_ramp.name = "OperaStageEntryRamp"
	os_ramp.set_meta("surface_mat", "stone")
	os_ramp.position = osp + Vector3(0.0, 0.22, 4.72)
	os_ramp.rotation.x = 0.34
	os_ramp.add_to_group("solid_props")
	var osr_col := CollisionShape3D.new()
	var osr_box := BoxShape3D.new()
	osr_box.size = Vector3(3.6, 0.24, 1.85)
	osr_col.shape = osr_box
	os_ramp.add_child(osr_col)
	root.add_child(os_ramp)
	for px in [-4.3, 0.0, 4.3]:
		_add_solid_cylinder(root, osp + Vector3(px, 2.65, -3.55), 0.24, 4.2, 1, "wood")
	for px in [-4.3, 4.3]:
		_add_solid_cylinder(root, osp + Vector3(px, 2.65, 3.55), 0.24, 4.2, 1, "wood")
		_add_solid_cylinder(root, osp + Vector3(px, 2.65, 0.0), 0.22, 4.2, 1, "wood")
	_add_solid_box(root, osp + Vector3(0.0, 2.25, -3.45), Vector3(7.9, 3.2, 0.34), 0.0, 1, "wood")
	var os_lbl := Label3D.new()
	os_lbl.text = "诚庄水上古戏台"
	os_lbl.font = game.font
	os_lbl.font_size = 38
	os_lbl.pixel_size = 0.0058
	os_lbl.modulate = Color("ffd88a")
	os_lbl.outline_size = 7
	os_lbl.outline_modulate = Color("241008")
	os_lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	os_lbl.position = osp + Vector3(0.0, 6.2, 0.0)
	os_lbl.visibility_range_end = 52.0
	root.add_child(os_lbl)

	# Lively Central Village Market Stalls & Lanterns north of Granary
	_place_solid_port_prop(root, "cz_market_stall", Vector3(13.5, ChengzhuangLayout.LAND_Y, -34.0), -90.0, 1.0)
	_place_solid_port_prop(root, "cz_market_stall", Vector3(13.5, ChengzhuangLayout.LAND_Y, -41.5), -90.0, 1.0)
	_place_solid_port_prop(root, "cz_dock_lantern", Vector3(-6.2, ChengzhuangLayout.LAND_Y,   0.5),   0.0, 1.0)
	_place_solid_port_prop(root, "cz_dock_lantern", Vector3( 6.2, ChengzhuangLayout.LAND_Y,   0.5),   0.0, 1.0)
	_place_solid_port_prop(root, "cz_cargo_crane",  Vector3(-31.0, ChengzhuangLayout.LAND_Y,  2.0), -90.0, 1.0)
	_place_solid_port_prop(root, "cz_cargo_crane",  Vector3( 31.0, ChengzhuangLayout.LAND_Y, -34.0), 90.0, 1.0)
	_place_metal_drum(root, Vector3(-28.4, ChengzhuangLayout.LAND_Y,  4.4), true)
	_place_metal_drum(root, Vector3(-27.6, ChengzhuangLayout.LAND_Y,  4.9), false)
	_place_metal_drum(root, Vector3( 13.4, ChengzhuangLayout.LAND_Y, -68.2), true)

	# Large closed-hull canal grain barges & sampans moored cleanly along East & West Branch Canals (solid hull colliders!)
	_spawn_bobbing_boat(root, "cz_cargo_barge", Vector3(-40.0, -0.32,  5.0),  90.0, 1.0, 0.6)
	_spawn_bobbing_boat(root, "cz_cargo_barge", Vector3( 40.0, -0.32, -47.0), -90.0, 1.0, 2.4)
	_spawn_bobbing_boat(root, "cz_sampan_boat", Vector3(-40.5, -0.30, -45.0),  92.0, 1.06, 4.1)

	# Waterfront cargo stacks (solid cover near North Bridge Vanguard & Docks)
	for cpos in [
		Vector3(-12.0, ChengzhuangLayout.LAND_Y, -66.5),
		Vector3( 11.5, ChengzhuangLayout.LAND_Y, -66.5),
		Vector3( 62.0, ChengzhuangLayout.LAND_Y,  42.0),
		Vector3(-64.0, ChengzhuangLayout.LAND_Y, -48.0),
	]:
		_place_solid_port_prop(root, "cz_grain_sacks", cpos, rng.randf_range(0.0, 360.0), 1.30)
		_place_solid_port_prop(root, "cz_barrel_cluster", cpos + Vector3(1.5, 0.0, 0.4), rng.randf_range(0.0, 360.0), 1.1)


func _make_flowing_water_mat(speed_y: float = 2.6, foam_strength: float = 0.65) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never;
uniform float u_time = 0.0;
uniform float u_flow = 0.8;
uniform float u_speed = 2.6;
uniform float u_foam = 0.65;
void fragment() {
	vec2 uv = UV;
	float t = u_time * u_speed * (0.45 + 0.85 * u_flow);
	float streak1 = sin(uv.x * 20.0 + sin(uv.y * 9.0 - t * 1.4)) * 0.5 + 0.5;
	float streak2 = sin(uv.x * 36.0 - cos(uv.y * 15.0 - t * 2.2)) * 0.5 + 0.5;
	float edge_x = smoothstep(0.0, 0.24, uv.x) * smoothstep(1.0, 0.76, uv.x);
	float edge_y = smoothstep(0.0, 0.10, uv.y) * smoothstep(1.0, 0.88, uv.y);
	float foam = clamp((streak1 * 0.55 + streak2 * 0.45) * u_foam + (1.0 - smoothstep(0.0, 0.18, uv.y)) * 0.36 + smoothstep(0.82, 1.0, uv.y) * 0.44, 0.0, 1.0);
	vec3 water_c = vec3(0.24, 0.64, 0.68);
	vec3 foam_c = vec3(0.92, 0.98, 1.0);
	ALBEDO = mix(water_c, foam_c, foam * (0.55 + 0.45 * u_flow));
	ROUGHNESS = mix(0.14, 0.42, foam);
	SPECULAR = 0.78;
	ALPHA = clamp((0.52 + foam * 0.38) * edge_x * edge_y, 0.0, 0.90);
}
"""
	var sm := ShaderMaterial.new()
	sm.shader = sh
	sm.set_shader_parameter("u_speed", speed_y)
	sm.set_shader_parameter("u_foam", foam_strength)
	return sm


func _build_west_rice_paddies_and_mill():
	var root := Node3D.new()
	root.name = "WestRicePaddiesAndMill"
	add_child(root)

	# West Spinning Wooden Waterwheel Mill at (-72, LAND_Y, -16)!
	var mp := ChengzhuangLayout.WATERWHEEL_MILL_POS
	_place_port(root, "cz_waterwheel_mill", mp, 0.0, 1.0, true)
	_add_solid_box(root, mp + Vector3(0.10, 2.70, 0.15), Vector3(8.35, 5.4, 6.55), 0.0, 1, "wood")
	for post_z in [2.2, 4.6]:
		_add_solid_cylinder(root, mp + Vector3(4.75, 1.8, post_z), 0.24, 4.8, 1, "wood")

	# Separate rotating wooden waterwheel (12 angled bamboo scoop buckets!) dipping into the Millrace at X=-67.45!
	var wheel_pivot := Node3D.new()
	wheel_pivot.name = "SpinningWaterwheelPivot"
	wheel_pivot.position = mp + Vector3(4.55, 1.52, 0.0)
	root.add_child(wheel_pivot)
	_place_port(wheel_pivot, "cz_waterwheel", Vector3.ZERO, 0.0, 1.0, true)
	waterwheel_node = wheel_pivot
	# Solid box preventing player from walking inside the spinning wooden wheel!
	_add_solid_box(root, mp + Vector3(4.55, 1.52, 0.0), Vector3(1.65, 5.4, 5.4), 0.0, 1, "wood")

	# Elevated 13.5m Wooden Irrigation Flume (cz_water_flume) clearing north mill eaves (Z=-20.1) & pouring into West Rice Paddy!
	var flume_origin := Vector3(mp.x + 5.15, ChengzhuangLayout.LAND_Y, mp.z - 4.10)  # (-66.85, 1.10, -20.10)
	_place_port(root, "cz_water_flume", flume_origin, 180.0, 1.0, true)
	for tx in [0.4, 3.6, 6.8, 10.0, 13.1]:
		_add_solid_box(root, Vector3(flume_origin.x - tx, ChengzhuangLayout.LAND_Y + 1.0, flume_origin.z), Vector3(0.68, 2.2, 1.78), 0.0, 1, "wood")
	# Short timber bridge catch-chute guiding water from wheel top (-66.85, 4.95, -17.55) into flume hopper (-66.85, 4.55, -20.10)
	var chute_mat := _pbr_mat(Color(0.56, 0.40, 0.25), 0.72, TEX_PLANKS_DIFF)
	var catch_chute := MeshInstance3D.new()
	var ccb := BoxMesh.new()
	ccb.size = Vector3(1.10, 0.14, 2.75)
	catch_chute.mesh = ccb
	catch_chute.position = Vector3(flume_origin.x, ChengzhuangLayout.LAND_Y + 3.68, mp.z - 2.82)
	catch_chute.rotation_degrees.x = 9.0
	catch_chute.material_override = chute_mat
	root.add_child(catch_chute)

	# Live Animated Waterwheel Cascade Curtains + Flume Flowing Ribbon + Paddy Outflow Waterfall + 3D Arcing Spray!
	wheel_foam_nodes.clear()
	wheel_cascade_mats.clear()
	wheel_spray_nodes.clear()
	var mat_scoop_fall := _make_flowing_water_mat(3.4, 0.78)
	var mat_flume_flow := _make_flowing_water_mat(2.5, 0.54)
	var mat_paddy_spout := _make_flowing_water_mat(3.8, 0.82)
	wheel_cascade_mats.append(mat_scoop_fall)
	wheel_cascade_mats.append(mat_flume_flow)
	wheel_cascade_mats.append(mat_paddy_spout)

	# 1) Top scoop pouring ribbon from wheel apex into catch-chute
	var scoop_sheet := MeshInstance3D.new()
	var ssm := PlaneMesh.new()
	ssm.size = Vector2(0.78, 2.65)
	scoop_sheet.mesh = ssm
	scoop_sheet.position = Vector3(flume_origin.x, ChengzhuangLayout.LAND_Y + 3.80, mp.z - 2.75)
	scoop_sheet.rotation_degrees.x = 9.0
	scoop_sheet.material_override = mat_scoop_fall
	scoop_sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(scoop_sheet)

	# 2) Organic feathered waterfall splash veil off the wheel's rising scoop side back into the millrace
	var side_curtain := MeshInstance3D.new()
	var scm := QuadMesh.new()
	scm.size = Vector2(0.86, 3.65)
	side_curtain.mesh = scm
	side_curtain.position = Vector3(mp.x + 5.12, ChengzhuangLayout.WATER_Y + 1.98, mp.z - 1.72)
	side_curtain.rotation_degrees = Vector3(8.0, 90.0, 0.0)
	side_curtain.material_override = mat_scoop_fall
	side_curtain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(side_curtain)

	# 3) Flowing water stream racing all 13.5m down the elevated timber aqueduct!
	var flume_water := MeshInstance3D.new()
	var fwm := PlaneMesh.new()
	fwm.size = Vector2(0.62, 13.55)
	flume_water.mesh = fwm
	flume_water.position = Vector3(flume_origin.x - 6.75, ChengzhuangLayout.LAND_Y + 2.78, flume_origin.z)
	flume_water.rotation_degrees = Vector3(-6.75, 90.0, 0.0)
	flume_water.material_override = mat_flume_flow
	flume_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(flume_water)

	# 4) Cascading end-spout waterfall pouring from aqueduct lip (X=-80.35, Y=3.02, Z=-20.1) directly into West Rice Paddy!
	var spout_fall := MeshInstance3D.new()
	var spm := QuadMesh.new()
	spm.size = Vector2(0.76, 2.05)
	spout_fall.mesh = spm
	spout_fall.position = Vector3(flume_origin.x - 13.65, ChengzhuangLayout.LAND_Y + 1.02, flume_origin.z)
	spout_fall.rotation_degrees = Vector3(0.0, 90.0, 14.0)
	spout_fall.material_override = mat_paddy_spout
	spout_fall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(spout_fall)

	# 5) 18 live arcing 3D fine water mist droplets at both wheel splashdown & paddy waterfall splash pool!
	var spray_mat := StandardMaterial3D.new()
	spray_mat.albedo_color = Color(0.80, 0.96, 1.0, 0.62)
	spray_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spray_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var drop_mesh := SphereMesh.new()
	drop_mesh.radius = 0.052
	drop_mesh.height = 0.095
	drop_mesh.radial_segments = 6
	drop_mesh.rings = 4
	for si in 10:
		var dn := MeshInstance3D.new()
		dn.mesh = drop_mesh
		dn.material_override = spray_mat
		dn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(dn)
		wheel_spray_nodes.append({
			"node": dn,
			"origin": Vector3(mp.x + 5.05 + rng.randf_range(-0.35, 0.35), ChengzhuangLayout.LAND_Y + 3.45, mp.z - 1.55 + rng.randf_range(-0.6, 0.5)),
			"vel": Vector3(rng.randf_range(0.15, 0.85), rng.randf_range(0.4, 1.25), rng.randf_range(-1.45, -0.45)),
			"phase": float(si) / 10.0,
		})
	for si in 8:
		var dn2 := MeshInstance3D.new()
		dn2.mesh = drop_mesh
		dn2.material_override = spray_mat
		dn2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(dn2)
		wheel_spray_nodes.append({
			"node": dn2,
			"origin": Vector3(flume_origin.x - 13.75, ChengzhuangLayout.LAND_Y + 0.25, flume_origin.z),
			"vel": Vector3(rng.randf_range(-1.3, 0.4), rng.randf_range(1.1, 2.2), rng.randf_range(-0.9, 0.9)),
			"phase": float(si) / 8.0 + 0.17,
		})

	# 6) 3D Spatial Looping Waterwheel Cascade Audio (soft trickle -> rushing cascade when restored!)
	var cascade_path := "res://assets/sfx/waterwheel_cascade.wav"
	if DisplayServer.get_name() != "headless" and ResourceLoader.exists(cascade_path):
		var cascade_stream = load(cascade_path)
		if cascade_stream != null:
			if cascade_stream is AudioStreamWAV:
				(cascade_stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
				(cascade_stream as AudioStreamWAV).loop_end = int(round(3.2 * 22050.0))
			wheel_audio_3d = AudioStreamPlayer3D.new()
			wheel_audio_3d.stream = cascade_stream
			wheel_audio_3d.position = mp + Vector3(4.5, 2.0, -2.0)
			wheel_audio_3d.unit_size = 7.5
			wheel_audio_3d.max_distance = 36.0
			wheel_audio_3d.volume_db = -14.5
			root.add_child(wheel_audio_3d)
			wheel_audio_3d.play()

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

	# Stone-curbed Millrace Sluice Channel & South Vaulted Stone Outflow Culvert (Z=-8.0) with SOLID triplanar bluestone!
	var mr_stone_mat := _pbr_mat(Color(0.84, 0.86, 0.80), 0.78, TEX_MOSS_DIFF, TEX_MOSS_NORM, Vector3(0.45, 0.45, 0.45))
	mr_stone_mat.uv1_triplanar = true
	for mrs in [
		[Vector3(-65.05, 0.28, -19.5), Vector3(0.75, 1.68, 22.8)],  # East millrace bluestone curb (flush with lawn!)
		[Vector3(-69.85, 0.28, -26.5), Vector3(0.75, 1.68, 11.2)],  # West millrace north curb
		[Vector3(-69.85, 0.28, -10.5), Vector3(0.75, 1.68,  5.2)],  # West millrace south curb
		[Vector3(-67.45, 0.72,  -7.85), Vector3(5.5, 0.86, 0.95)],  # South stone sluice outflow lintel headwall!
		[Vector3(-68.90, 0.10,  -7.85), Vector3(1.1, 1.25, 0.95)],  # Culvert left stone pier
		[Vector3(-66.00, 0.10,  -7.85), Vector3(1.1, 1.25, 0.95)],  # Culvert right stone pier
	]:
		var mrm := MeshInstance3D.new()
		var mrb := BoxMesh.new()
		mrb.size = mrs[1]
		mrm.mesh = mrb
		mrm.position = mrs[0]
		mrm.material_override = mr_stone_mat
		root.add_child(mrm)
		_add_solid_box(root, mrs[0], mrs[1], 0.0, 1, "stone")

	# Authentic Raised Grassy Mud-Bund Flooded Outer-Ring Jiangnan Rice-Paddy Terraces (SOLID walkable bunds + lush SoftFlora rice!)
	var bund_mat := _pbr_mat(Color(0.74, 0.80, 0.60), 0.90, TEX_MUD_DIFF, TEX_MUD_NORM, Vector3(0.55, 0.55, 0.55))
	bund_mat.uv1_triplanar = true
	var paddy_sh := Shader.new()
	paddy_sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque;
uniform float u_p_scale = 1.0;
void fragment() {
	vec2 uv = UV * 26.0 * u_p_scale;
	float w = sin(uv.x + TIME * 1.3 + cos(uv.y * 1.1 - TIME * 0.9)) * 0.5 + 0.5;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 col = mix(vec3(0.16, 0.36, 0.24), vec3(0.62, 0.84, 0.88), fres * 0.52 + w * 0.12);
	ALBEDO = col;
	ROUGHNESS = 0.09 + w * 0.05;
	METALLIC = 0.14;
	SPECULAR = 0.85;
	ALPHA = 0.78;
}
"""
	var paddy_water_mat := ShaderMaterial.new()
	paddy_water_mat.shader = paddy_sh
	var raw_tuft_mesh: Mesh = _extract_mesh(PORT_GLB, "cz_rice_tuft")
	var tuft_mesh: Mesh = SoftFlora.make_bendable_mesh(raw_tuft_mesh, 0.65, 0.04, 1.05, soft_flora_mats) if raw_tuft_mesh != null else null
	for pd in ChengzhuangLayout.RICE_PADDIES:
		var pcx: float = float(pd.cx)
		var pcz: float = float(pd.cz)
		var hx: float = float(pd.hx)
		var hz: float = float(pd.hz)
		var plot := Vector3(pcx, ChengzhuangLayout.LAND_Y + 0.05, pcz)
		var pm := MeshInstance3D.new()
		var pbm := PlaneMesh.new()
		pbm.size = Vector2(hx * 2.0, hz * 2.0)
		pm.mesh = pbm
		pm.position = plot + Vector3(0.0, 0.03, 0.0)
		pm.material_override = paddy_water_mat
		pm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(pm)
		for bspec in [
			[Vector3(0, 0.11, -hz - 0.28), Vector3(hx * 2.0 + 1.15, 0.24, 0.62)],
			[Vector3(0, 0.11,  hz + 0.28), Vector3(hx * 2.0 + 1.15, 0.24, 0.62)],
			[Vector3(-hx - 0.28, 0.11, 0), Vector3(0.62, 0.24, hz * 2.0)],
			[Vector3( hx + 0.28, 0.11, 0), Vector3(0.62, 0.24, hz * 2.0)],
		]:
			var bm_i := MeshInstance3D.new()
			var bx := BoxMesh.new()
			bx.size = bspec[1]
			bm_i.mesh = bx
			bm_i.position = Vector3(pcx, ChengzhuangLayout.LAND_Y, pcz) + bspec[0]
			bm_i.material_override = bund_mat
			bm_i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(bm_i)
			# Solid walkable earthen bund collider so boots step ON TOP of the rice-paddy dike (ZERO ankle clipping!)
			_add_solid_box(root, Vector3(pcx, ChengzhuangLayout.LAND_Y, pcz) + bspec[0], bspec[1], 0.0, 1, "dirt")
		if tuft_mesh != null:
			var rmm := MultiMeshInstance3D.new()
			var mm := MultiMesh.new()
			mm.mesh = tuft_mesh
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.instance_count = 64
			for ri in 8:
				for ci in 8:
					var sx := -(hx - 0.85) + float(ci) * ((hx * 2.0 - 1.7) / 7.0) + rng.randf_range(-0.20, 0.20)
					var sz := -(hz - 0.80) + float(ri) * ((hz * 2.0 - 1.6) / 7.0) + rng.randf_range(-0.20, 0.20)
					var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * rng.randf_range(1.25, 1.68))
					mm.set_instance_transform(ri * 8 + ci, Transform3D(basis, Vector3(sx, 0.0, sz)))
			rmm.multimesh = mm
			rmm.position = Vector3(pcx, ChengzhuangLayout.LAND_Y, pcz)
			rmm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			rmm.visibility_range_end = 95.0
			root.add_child(rmm)

	# West Farmhouse relocated cleanly to dry village lane (-67.0, 6.5) well clear of outer rice paddies + solid mill props!
	_place_port(root, "cz_watertown_house_b", Vector3(-67.0, ChengzhuangLayout.LAND_Y, 6.5), 90.0, 0.92)
	_add_solid_box(root, Vector3(-67.0, ChengzhuangLayout.LAND_Y + 3.0, 6.5), Vector3(6.8, 6.0, 8.2), 0.0, 1, "wall")
	_place_solid_port_prop(root, "cz_wicker_basket", Vector3(-75.5, ChengzhuangLayout.LAND_Y, -11.8), 14.0, 1.2)
	_place_solid_port_prop(root, "cz_grain_sacks", Vector3(-74.0, ChengzhuangLayout.LAND_Y, -10.2), 45.0, 1.2)
	_place_solid_port_prop(root, "cz_drying_net", Vector3(-54.5, ChengzhuangLayout.LAND_Y, -6.0), 12.0, 1.0)


func _build_east_boatyard_and_lock_gate():
	var root := Node3D.new()
	root.name = "EastBoatyardAndLockGate"
	add_child(root)

	# East Riverside Houses
	_place_port(root, "cz_watertown_house_b", Vector3(62.0, ChengzhuangLayout.LAND_Y, 8.0), 180.0, 1.0)
	_add_solid_box(root, Vector3(62.0, ChengzhuangLayout.LAND_Y + 3.2, 8.0), Vector3(8.6, 6.4, 7.1), 0.0, 1, "wall")
	_place_port(root, "cz_watertown_house_a", Vector3(84.0, ChengzhuangLayout.LAND_Y, -6.0), -90.0, 1.0)
	_add_solid_box(root, Vector3(84.0, ChengzhuangLayout.LAND_Y + 3.4, -6.0), Vector3(7.8, 6.8, 9.9), 0.0, 1, "wall")

	# Open Walk-In East Boatbuilding Workshop (东岸船坞木作坊) at BOATSHOP_POS (62, LAND_Y, -14), open West toward canal!
	var bsp := ChengzhuangLayout.BOATSHOP_POS
	_place_port(root, "cz_open_boatshop", bsp, -90.0, 1.0, true)
	for bpx in [-3.3, 3.3]:
		for bpz in [-4.8, 0.0, 4.8]:
			_add_solid_cylinder(root, bsp + Vector3(bpx, 2.15, bpz), 0.24, 4.1, 1, "wood")
	_add_solid_box(root, bsp + Vector3(3.45, 2.05, 0.0), Vector3(0.45, 3.8, 10.0), 0.0, 1, "wood")
	_add_solid_box(root, bsp + Vector3(2.2, 0.56, -2.4), Vector3(1.05, 0.96, 3.45), 0.0, 1, "wood")
	_add_solid_box(root, bsp + Vector3(0.2, 0.52, 2.4), Vector3(1.55, 1.05, 3.85), 0.0, 1, "wood")
	var bslbl := Label3D.new()
	bslbl.text = "东岸船坞木作坊 · BOATBUILDING WORKSHOP"
	bslbl.font = game.font
	bslbl.font_size = 34
	bslbl.pixel_size = 0.0056
	bslbl.modulate = Color("ffe6b0")
	bslbl.outline_size = 7
	bslbl.outline_modulate = Color("241608")
	bslbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	bslbl.position = bsp + Vector3(0.0, 6.4, 0.0)
	bslbl.visibility_range_end = 44.0
	root.add_child(bslbl)

	# East Boatyard Timber Cranes, Dry-Docked Sampan on Timber Keel Cradle, Hand Trucks, Metal Drums & Wine Casks (ALL SOLID!)
	_place_solid_port_prop(root, "cz_cargo_crane", Vector3(74.0, ChengzhuangLayout.LAND_Y, -10.0), 180.0, 1.05)
	var dd_boat := _place_port(root, "cz_sampan_boat", Vector3(80.0, ChengzhuangLayout.LAND_Y + 0.16, -22.0), 15.0, 1.02)
	if dd_boat != null:
		_add_solid_box(dd_boat, Vector3(0.0, 0.86, 0.0), Vector3(5.95, 1.72, 1.92), 0.0, 1, "wood")
		_add_solid_box(dd_boat, Vector3(3.38, 0.58, 0.42), Vector3(1.10, 1.16, 0.92), 0.0, 1, "wood")
	solid_prop_registry.append({"kind": "cz_sampan_boat", "pos": Vector3(80.0, ChengzhuangLayout.LAND_Y + 0.16, -22.0)})
	var cradle_mat := _pbr_mat(Color(0.55, 0.40, 0.26), 0.74, TEX_PLANKS_DIFF)
	for c_off in [Vector3(-1.35, 0.12, 0.36), Vector3(1.35, 0.12, -0.36)]:
		var cb := MeshInstance3D.new()
		var cbx := BoxMesh.new()
		cbx.size = Vector3(0.45, 0.26, 1.65)
		cb.mesh = cbx
		cb.position = Vector3(80.0, ChengzhuangLayout.LAND_Y, -22.0) + c_off
		cb.rotation_degrees.y = 15.0
		cb.material_override = cradle_mat
		root.add_child(cb)
	_place_solid_port_prop(root, "cz_hand_truck", Vector3(55.5, ChengzhuangLayout.LAND_Y, -18.5), 62.0, 1.1)
	_place_solid_port_prop(root, "cz_wine_pot", Vector3(57.5, ChengzhuangLayout.LAND_Y, 4.5), 0.0, 1.05)
	_place_solid_port_prop(root, "cz_barrel_cluster", Vector3(70.0, ChengzhuangLayout.LAND_Y, -14.0), 22.0, 1.15)
	_place_solid_port_prop(root, "cz_drying_net", Vector3(52.5, ChengzhuangLayout.LAND_Y, -38.0), 82.0, 1.0)
	_place_solid_port_prop(root, "cz_lifebuoy", Vector3(54.0, ChengzhuangLayout.LAND_Y, -24.0), 18.0, 1.0)
	_place_metal_drum(root, Vector3(68.2, ChengzhuangLayout.LAND_Y, -12.6), false)
	_place_metal_drum(root, Vector3(69.1, ChengzhuangLayout.LAND_Y, -12.1), true)
	_place_metal_drum(root, Vector3(56.0, ChengzhuangLayout.LAND_Y,  44.5), false)

	# East Ancient Timber Canal Lock-Gate (木制古船闸) at (68, LAND_Y, -72)!
	var lgp := ChengzhuangLayout.LOCK_GATE_POS
	_place_port(root, "cz_canal_lock_gate", lgp, 0.0, 1.0, true)
	_add_solid_box(root, lgp + Vector3(-5.4, 2.75, 0.0), Vector3(3.6, 5.6, 5.8), 0.0, 1, "stone")
	_add_solid_box(root, lgp + Vector3( 5.4, 2.75, 0.0), Vector3(3.6, 5.6, 5.8), 0.0, 1, "stone")

	# Liftable heavy timber sluice gate leaf (includes solid blocker collider while closed, lifts cleanly +4.2m when unlocked!)
	lock_gate_leaf = Node3D.new()
	lock_gate_leaf.name = "CanalLockGateLeaf"
	lock_gate_leaf.position = Vector3(lgp.x, ChengzhuangLayout.LAND_Y - 1.1, lgp.z)
	root.add_child(lock_gate_leaf)
	_place_port(lock_gate_leaf, "cz_lock_gate_leaf", Vector3.ZERO, 0.0, 1.0, true)
	_add_solid_box(lock_gate_leaf, Vector3(0.0, 2.35, 0.0), Vector3(7.4, 4.7, 1.15), 0.0, 1, "metal")

	# Walkable catwalk plank deck spanning lock chamber cleanly at LAND_Y + 0.12m (solid BoxShape3D, zero trimesh!)
	var deck := MeshInstance3D.new()
	var dbm := BoxMesh.new()
	dbm.size = Vector3(10.6, 0.24, 15.5)
	deck.mesh = dbm
	deck.position = Vector3(lgp.x, ChengzhuangLayout.LAND_Y, lgp.z)
	deck.material_override = _pbr_mat(Color(0.86, 0.74, 0.58), 0.72, TEX_PLANKS_DIFF, "", Vector3(3.0, 1.0, 4.0))
	root.add_child(deck)
	_add_solid_box(root, Vector3(lgp.x, ChengzhuangLayout.LAND_Y, lgp.z), Vector3(10.6, 0.24, 15.5), 0.0, 1, "wood")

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

	# 1. Crisp Masoned Bluestone Quay Curb Ringing the 16.5m Deep Dragon Pool (WITH SOLID COLLIDERS!)
	var rim_mat := _pbr_mat(Color(0.80, 0.84, 0.86), 0.72, TEX_MOSS_DIFF, TEX_MOSS_NORM, Vector3(0.45, 0.45, 0.45))
	rim_mat.uv1_triplanar = true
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
		seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dragon_arena_root.add_child(seg)
		_add_solid_box(dragon_arena_root, Vector3(px, 0.62, pz), Vector3(4.5, 1.25, 1.1), rad_to_deg(-ang + PI * 0.5), 1, "stone")

	# 2. Subtle Dragon-Pool Foam Node (main swirling jade vortex now flows organically inside the real water shader!)
	dragon_pool_foam = MeshInstance3D.new()
	var fm := TorusMesh.new()
	fm.inner_radius = ChengzhuangLayout.DRAGON_POOL_RADIUS - 0.8
	fm.outer_radius = ChengzhuangLayout.DRAGON_POOL_RADIUS - 0.1
	fm.rings = 40
	dragon_pool_foam.mesh = fm
	dragon_pool_foam.position = Vector3(hc.x, ChengzhuangLayout.WATER_Y + 0.04, hc.z)
	dragon_pool_foam.scale = Vector3(1.0, 0.08, 1.0)
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.72, 0.95, 0.98, 0.34)
	fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dragon_pool_foam.material_override = fmat
	dragon_pool_foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dragon_arena_root.add_child(dragon_pool_foam)

	# 3. 4 Octagonal Dragon Lantern Pavilions at BOSS_SAFE_PILLARS (Outer R=41m Ring, 8 SOLID columns & open shelter center!)
	sanctuary_pillars.clear()
	sanctuary_pillar_mats.clear()
	for i in ChengzhuangLayout.BOSS_SAFE_PILLARS.size():
		var pp: Vector3 = ChengzhuangLayout.BOSS_SAFE_PILLARS[i]
		var p_node := Node3D.new()
		p_node.name = "DragonLanternPavilion_%d" % i
		p_node.position = pp
		dragon_arena_root.add_child(p_node)
		var pav_yaw := float(i) * 45.0
		_place_port(p_node, "cz_dragon_lantern_pavilion", Vector3.ZERO, pav_yaw, 1.0, true)
		var pav_rad := deg_to_rad(pav_yaw)
		for ci in 8:
			var ca := (float(ci) / 8.0) * TAU + PI / 8.0 + pav_rad
			_add_solid_cylinder(p_node, Vector3(cos(ca) * 2.35, 2.05, -sin(ca) * 2.35), 0.24, 3.85, 1, "wood")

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

	# 4. 9 Monumental Carved Dragon Pillars (九根盘龙神柱 · R=31.5m Ring, 11.5m-17.5m stepped heights!)
	# Each pillar mounts a solid granite pedestal + bronze-coiled shaft (true tactical cover against dragon breath!)
	# + broad lotus perch capital + rotating Summit Resonance Crystal (镇龙灵晶, destructible by player gunfire!)
	dragon_pillars.clear()
	var m_pbase := _extract_mesh(PILLAR_GLB, "cz_dragon_pillar_base")
	var m_pshaft := _extract_mesh(PILLAR_GLB, "cz_dragon_pillar_shaft")
	var m_pcap := _extract_mesh(PILLAR_GLB, "cz_dragon_pillar_capital")
	var m_pcrys := _extract_mesh(PILLAR_GLB, "cz_pillar_crystal")
	for pd in ChengzhuangLayout.DRAGON_PILLARS:
		var pid: int = int(pd.id)
		var ppos: Vector3 = pd.pos
		var ph: float = float(pd.height)
		var p_root := Node3D.new()
		p_root.name = "DragonSanctuaryPillar_%d" % pid
		p_root.position = ppos
		dragon_arena_root.add_child(p_root)

		var face_yaw := atan2(hc.x - ppos.x, hc.z - ppos.z)
		if m_pbase != null:
			var mi_b := MeshInstance3D.new()
			mi_b.mesh = m_pbase
			mi_b.rotation.y = face_yaw
			p_root.add_child(mi_b)
		if m_pshaft != null:
			var shaft_h := maxf(4.0, ph - 1.80 - 1.50)
			var mi_s := MeshInstance3D.new()
			mi_s.mesh = m_pshaft
			mi_s.position = Vector3(0.0, 1.80, 0.0)
			mi_s.scale = Vector3(1.0, shaft_h / 10.0, 1.0)
			mi_s.rotation.y = face_yaw + float(pid) * 0.45
			p_root.add_child(mi_s)
		if m_pcap != null:
			var mi_c := MeshInstance3D.new()
			mi_c.mesh = m_pcap
			mi_c.position = Vector3(0.0, ph, 0.0)
			mi_c.rotation.y = face_yaw
			p_root.add_child(mi_c)

		# Solid cover colliders (Layer 1, "stone" -> blocks both player clipping AND dragon hydro-breath rays!)
		_add_solid_box(p_root, Vector3(0.0, 0.92, 0.0), Vector3(3.95, 1.85, 3.95), rad_to_deg(face_yaw), 1, "stone")
		_add_solid_cylinder(p_root, Vector3(0.0, 1.80 + (ph - 1.80) * 0.5, 0.0), 1.38, maxf(3.0, ph - 1.80), 1, "stone")
		_add_solid_cylinder(p_root, Vector3(0.0, ph - 0.80, 0.0), 2.75, 1.65, 1, "stone")
		solid_prop_registry.append({"kind": "dragon_pillar", "pos": ppos})

		# Floating Rotating Summit Resonance Crystal (镇龙灵晶 — floats cleanly ABOVE the perched Yinglong!)
		var crys_root := Node3D.new()
		crys_root.name = "PillarCrystal_%d" % pid
		crys_root.position = Vector3(0.0, ph + 5.85, 0.0)
		p_root.add_child(crys_root)
		if m_pcrys != null:
			var mi_k := MeshInstance3D.new()
			mi_k.mesh = m_pcrys
			crys_root.add_child(mi_k)
		var glow_halo := MeshInstance3D.new()
		var gsm := SphereMesh.new()
		gsm.radius = 0.88
		gsm.height = 1.76
		glow_halo.mesh = gsm
		var c_mat := StandardMaterial3D.new()
		c_mat.albedo_color = Color(0.24, 0.92, 1.0, 0.16)
		c_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		c_mat.emission_enabled = true
		c_mat.emission = Color("2ae6ff")
		c_mat.emission_energy_multiplier = 2.0
		c_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		glow_halo.material_override = c_mat
		glow_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		crys_root.add_child(glow_halo)

		var perch_w := ppos + Vector3(0.0, ph, 0.0)
		var crys_w := ppos + Vector3(0.0, ph + 5.85, 0.0)
		dragon_pillars.append({
			"id": pid,
			"name": str(pd.name),
			"pos": ppos,
			"height": ph,
			"perch_pos": perch_w,
			"crystal_pos": crys_w,
			"root": p_root,
			"crystal_node": crys_root,
			"crystal_halo": glow_halo,
			"crystal_mat": c_mat,
			"alive": true,
			"energized": false,
		})

	# 5. Dragon Harbor Storm Ward Ring (R=44m, glows dramatically once Dragon Boss erupts!)
	dragon_storm_ring = MeshInstance3D.new()
	var srm := TorusMesh.new()
	srm.inner_radius = ChengzhuangLayout.CLOUD_ARENA_RADIUS - 0.5
	srm.outer_radius = ChengzhuangLayout.CLOUD_ARENA_RADIUS + 0.6
	srm.rings = 64
	dragon_storm_ring.mesh = srm
	dragon_storm_ring.position = Vector3(hc.x, ChengzhuangLayout.LAND_Y + 0.35, hc.z)
	dragon_storm_ring.scale = Vector3(1.0, 0.28, 1.0)
	var srmat := StandardMaterial3D.new()
	srmat.albedo_color = Color("2ae6ff")
	srmat.emission_enabled = true
	srmat.emission = Color("20d8ff")
	srmat.emission_energy_multiplier = 2.6
	dragon_storm_ring.material_override = srmat
	dragon_storm_ring.visible = false
	dragon_arena_root.add_child(dragon_storm_ring)

	dragon_light = OmniLight3D.new()
	dragon_light.position = Vector3(hc.x, 18.0, hc.z)
	dragon_light.light_color = Color("3ce8ff")
	dragon_light.light_energy = 2.2
	dragon_light.omni_range = 68.0
	dragon_arena_root.add_child(dragon_light)

	var hlbl := Label3D.new()
	hlbl.text = "盘龙古渡 · 九柱龙潭深水港\n靠近深水龙潭将惊醒「沧澜镇水应龙」"
	hlbl.font = game.font
	hlbl.font_size = 44
	hlbl.pixel_size = 0.0068
	hlbl.modulate = Color("8ef8ff")
	hlbl.outline_size = 8
	hlbl.outline_modulate = Color("061c24")
	hlbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	hlbl.position = Vector3(0.0, ChengzhuangLayout.LAND_Y + 5.8, -112.0)
	hlbl.visibility_range_end = 74.0
	dragon_arena_root.add_child(hlbl)


func _outer_vista_height(x: float, z: float) -> float:
	## 100% continuous Jiangnan outer countryside heightfield:
	## Equals ChengzhuangLayout.terrain_height(x, z) to 0.000m along EVERY border vertex (X=+-120, Z=+90, Z=-224),
	## then smoothly flows into meandering outer riverbanks & gentle rolling mulberry hills!
	var cx_in := clampf(x, ChengzhuangLayout.MIN_X, ChengzhuangLayout.MAX_X)
	var cz_in := clampf(z, ChengzhuangLayout.MIN_Z, ChengzhuangLayout.MAX_Z)
	var d_out := maxf(0.0, maxf(absf(x) - ChengzhuangLayout.MAX_X, maxf(z - ChengzhuangLayout.MAX_Z, ChengzhuangLayout.MIN_Z - z)))

	# Border-matched base land height (smoothly joins inner edge_d lift without ANY step!)
	var edge_d_b := maxf(absf(cx_in) - 103.0, maxf(cz_in - 76.0, -205.5 - cz_in))
	var base := ChengzhuangLayout.LAND_Y + clampf(edge_d_b * 0.022, 0.0, 0.42) + sin(x * 0.055) * cos(z * 0.048) * 0.14 * exp(-d_out * 0.025)
	var hill_ramp := ChengzhuangLayout._smoothstep(6.0, 65.0, d_out)
	var hills := (sin(x * 0.014 + 0.6) * cos(z * 0.013) * 0.5 + 0.5) * clampf(d_out * 0.050, 0.0, 14.5) * hill_ramp
	hills += sin(x * 0.030 - z * 0.024) * clampf(d_out * 0.014, 0.0, 3.6) * hill_ramp
	base += hills

	# Carve seamless meandering continuations matching INNER canal exact widths (half-width 6.2..9.6m!) at X=+-120!
	var wf := 0.0
	var meander_s := ChengzhuangLayout._smoothstep(4.0, 150.0, maxf(0.0, absf(x) - 120.0))
	var s_cz := 28.0 + sin((absf(x) - 120.0) * 0.014) * 16.0 * meander_s
	wf = maxf(wf, 1.0 - ChengzhuangLayout._smoothstep(6.2, 9.6 + meander_s * 4.2, absf(z - s_cz)))
	if x < 0.0:
		var meander_n := ChengzhuangLayout._smoothstep(4.0, 150.0, maxf(0.0, -x - 120.0))
		var n_cz := -98.0 + sin((-x - 120.0) * 0.013) * 15.0 * meander_n
		wf = maxf(wf, 1.0 - ChengzhuangLayout._smoothstep(6.2, 9.6 + meander_n * 4.2, absf(z - n_cz)))
	if x > 48.0:
		var meander_e := ChengzhuangLayout._smoothstep(4.0, 140.0, maxf(0.0, x - 120.0))
		var e_cz := -72.0 + sin((x - 120.0) * 0.016) * 12.0 * meander_e
		wf = maxf(wf, 1.0 - ChengzhuangLayout._smoothstep(3.2, 6.2 + meander_e * 3.5, absf(z - e_cz)))
	# Broad misty outer river basin far North behind Dragon Harbor (Z < -228)
	if z < ChengzhuangLayout.MIN_Z - 4.0:
		var n_cx := sin((z - ChengzhuangLayout.MIN_Z + 4.0) * 0.012) * 26.0
		wf = maxf(wf, (1.0 - ChengzhuangLayout._smoothstep(14.0, 26.0, absf(x - n_cx))) * ChengzhuangLayout._smoothstep(ChengzhuangLayout.MIN_Z - 4.0, ChengzhuangLayout.MIN_Z - 40.0, z))

	var outer_h := lerpf(base, ChengzhuangLayout.CANAL_BED_Y, clampf(wf, 0.0, 1.0))
	if d_out < 12.0:
		# Exact analytical blend over first 12m outside border -> 0.000m vertical seam!
		var inner_h := ChengzhuangLayout.terrain_height(x, z)
		var bt := ChengzhuangLayout._smoothstep(0.0, 12.0, d_out)
		return lerpf(inner_h, outer_h, bt)
	return outer_h


func _append_outer_skirt_ring(st: SurfaceTool, gx_min: float, gx_max: float, gz_min: float, gz_max: float, hole_min_x: float, hole_max_x: float, hole_min_z: float, hole_max_z: float, step: float):
	var nx := int(round((gx_max - gx_min) / step))
	var nz := int(round((gz_max - gz_min) / step))
	for iz in nz:
		var z0 := gz_min + float(iz) * step
		var z1 := z0 + step
		var cz := 0.5 * (z0 + z1)
		for ix in nx:
			var x0 := gx_min + float(ix) * step
			var x1 := x0 + step
			var cx := 0.5 * (x0 + x1)
			if cx > hole_min_x and cx < hole_max_x and cz > hole_min_z and cz < hole_max_z:
				continue
			var p00 := Vector3(x0, _outer_vista_height(x0, z0), z0)
			var p10 := Vector3(x1, _outer_vista_height(x1, z0), z0)
			var p11 := Vector3(x1, _outer_vista_height(x1, z1), z1)
			var p01 := Vector3(x0, _outer_vista_height(x0, z1), z1)
			for pt in [p00, p10, p11, p00, p11, p01]:
				# Gently tuck the 4m overlap apron slightly beneath inner ChengzhuangTerrain -> 0 T-junction cracks & 0 Z-fighting!
				var v: Vector3 = pt
				if absf(v.x) < ChengzhuangLayout.MAX_X - 0.5 and v.z > ChengzhuangLayout.MIN_Z + 0.5 and v.z < ChengzhuangLayout.MAX_Z - 0.5:
					v.y -= 0.045
				st.set_uv(Vector2(v.x * 0.16, v.z * 0.16))
				st.add_vertex(v)


func _build_perimeter_waterworks_and_outer_vista():
	var root := Node3D.new()
	root.name = "PerimeterWaterworksAndOuterVista"
	add_child(root)

	# 1. Natural Bluestone Weir Dams & Twin-Arch Culvert Gate FLUSH with East/West perimeter fence at X = +-102.5 (ZERO flank bypass!)
	var weir_fall_mat := _make_flowing_water_mat(3.0, 0.72)
	wheel_cascade_mats.append(weir_fall_mat)

	# South Canal West Weir Dam at (-102.5, 28) + animated overflow sheet
	_place_port(root, "cz_weir_dam", Vector3(-102.5, 0.0, 28.0), 90.0, 1.0, true)
	_add_solid_box(root, Vector3(-102.5, 1.2, 28.0), Vector3(3.4, 3.4, 19.6), 0.0, 1, "stone")
	var w_sheet1 := MeshInstance3D.new()
	var wq1 := QuadMesh.new()
	wq1.size = Vector2(14.2, 1.95)
	w_sheet1.mesh = wq1
	w_sheet1.position = Vector3(-103.85, 0.08, 28.0)
	w_sheet1.rotation_degrees = Vector3(-28.0, -90.0, 0.0)
	w_sheet1.material_override = weir_fall_mat
	w_sheet1.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(w_sheet1)

	# South Canal East Twin-Arch Stone Culvert Gate at (+102.5, 28) (flush with East fence, seamless view into outer river!)
	_place_port(root, "cz_culvert_gate", Vector3(102.5, 0.0, 28.0), 90.0, 1.0, true)
	_add_solid_box(root, Vector3(102.5, 1.6, 28.0), Vector3(2.4, 4.4, 19.6), 0.0, LAYER_BULLET_PASS, "stone")
	_add_solid_box(root, Vector3(102.5, 1.5, 20.4), Vector3(4.8, 4.6, 2.8), 0.0, 1, "stone")
	_add_solid_box(root, Vector3(102.5, 1.5, 35.6), Vector3(4.8, 4.6, 2.8), 0.0, 1, "stone")

	# North Canal West Weir Dam at (-102.5, -98) + animated overflow sheet
	_place_port(root, "cz_weir_dam", Vector3(-102.5, 0.0, -98.0), 90.0, 1.0, true)
	_add_solid_box(root, Vector3(-102.5, 1.2, -98.0), Vector3(3.4, 3.4, 19.6), 0.0, 1, "stone")
	var w_sheet2 := MeshInstance3D.new()
	w_sheet2.mesh = wq1
	w_sheet2.position = Vector3(-103.85, 0.08, -98.0)
	w_sheet2.rotation_degrees = Vector3(-28.0, -90.0, 0.0)
	w_sheet2.material_override = weir_fall_mat
	w_sheet2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(w_sheet2)

	# East Lock-Gate Spillway Weir Dam at (+102.5, -72) + animated overflow sheet
	_place_port(root, "cz_weir_dam", Vector3(102.5, 0.0, -72.0), -90.0, Vector3(0.68, 1.0, 1.0), true)
	_add_solid_box(root, Vector3(102.5, 1.2, -72.0), Vector3(3.2, 3.4, 13.6), 0.0, 1, "stone")
	var w_sheet3 := MeshInstance3D.new()
	var wq3 := QuadMesh.new()
	wq3.size = Vector2(9.6, 1.95)
	w_sheet3.mesh = wq3
	w_sheet3.position = Vector3(103.85, 0.08, -72.0)
	w_sheet3.rotation_degrees = Vector3(-28.0, 90.0, 0.0)
	w_sheet3.material_override = weir_fall_mat
	w_sheet3.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(w_sheet3)

	# Distant decorative North Vista Culvert Bridge framing the outer basin far beyond Pillar P0 & north fence!
	_place_port(root, "cz_culvert_gate", Vector3(0.0, 0.0, -230.0), 0.0, 1.15, false)

	# 2. Continuous Gap-Free Jiangnan Cedar-Stake & Woven Bamboo Perimeter Fences (4.45m pitch on 4.70m panels = 0.25m post overlap!)
	var fence_tx: Array = []
	var fz := -203.2
	while fz <= 73.8:
		if not (fz > 20.2 and fz < 35.8) and not (fz > -105.8 and fz < -90.2):
			var gy_w := ChengzhuangLayout.terrain_height(-102.5, fz)
			if gy_w > 0.35:
				fence_tx.append(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-102.5, gy_w, fz)))
		if not (fz > 20.2 and fz < 35.8) and not (fz > -76.5 and fz < -67.5):
			var gy_e := ChengzhuangLayout.terrain_height(102.5, fz)
			if gy_e > 0.35:
				fence_tx.append(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(102.5, gy_e, fz)))
		fz += 4.45
	var fx := -100.2
	while fx <= 100.8:
		var gy_s := ChengzhuangLayout.terrain_height(fx, 75.5)
		if gy_s > 0.35:
			fence_tx.append(Transform3D(Basis.IDENTITY, Vector3(fx, gy_s, 75.5)))
		var gy_n := ChengzhuangLayout.terrain_height(fx, -205.5)
		if gy_n > 0.35:
			fence_tx.append(Transform3D(Basis.IDENTITY, Vector3(fx, gy_n, -205.5)))
		fx += 4.45
	_add_multimesh_batch(root, "PerimeterBambooFences", PORT_GLB, "cz_bamboo_weir_fence", fence_tx, false, 185.0)
	# Exact centerline boundary colliders (LAYER_BULLET_PASS, centered DEAD ON X=+-102.5 & Z=+75.5/-205.5 -> ZERO fence clipping!)
	_add_solid_box(root, Vector3(-102.5, 2.2, -65.0), Vector3(0.72, 4.4, 282.5), 0.0, LAYER_BULLET_PASS, "wood")
	_add_solid_box(root, Vector3( 102.5, 2.2, -65.0), Vector3(0.72, 4.4, 282.5), 0.0, LAYER_BULLET_PASS, "wood")
	_add_solid_box(root, Vector3(0.0, 2.2,   75.5), Vector3(206.0, 4.4, 0.72), 0.0, LAYER_BULLET_PASS, "wood")
	_add_solid_box(root, Vector3(0.0, 2.2, -205.5), Vector3(206.0, 4.4, 0.72), 0.0, LAYER_BULLET_PASS, "wood")

	# 3. Seamless 880m x 896m Outer Jiangnan River-Town Vista (MATCHING world-space PBR grass/bank/mud + smooth 4m near collar!)
	var vista_root := Node3D.new()
	vista_root.name = "ChengzhuangOuterVista"
	root.add_child(vista_root)

	# 3a. Matching Extended Emerald River Horizon Wings (seam-matched shallow/deep colors & wave motion!)
	var ext_water_sh := Shader.new()
	ext_water_sh.code = """shader_type spatial;
render_mode blend_mix, depth_draw_opaque;
varying vec3 v_wp;
void vertex() {
	v_wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float w1 = sin(dot(v_wp.xz, vec2(0.92, 0.41)) + TIME * 1.45) * 0.5 + 0.5;
	float w2 = sin(dot(v_wp.xz, vec2(-0.53, 1.08)) - TIME * 1.28) * 0.5 + 0.5;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.4);
	vec3 shallow_c = vec3(0.11, 0.37, 0.38);
	vec3 deep_c = vec3(0.03, 0.14, 0.21);
	vec3 sky_c = vec3(0.56, 0.78, 0.86);
	float dist_f = clamp((length(v_wp.xz - vec2(0.0, -67.0)) - 145.0) / 290.0, 0.0, 1.0);
	vec3 base_c = mix(deep_c, shallow_c, 0.42 + w1 * 0.22 + w2 * 0.10);
	vec3 col = mix(base_c, sky_c, clamp(fres * 0.48 + dist_f * 0.42, 0.0, 0.88));
	ALBEDO = col;
	ROUGHNESS = 0.09 + w2 * 0.04;
	METALLIC = 0.10;
	SPECULAR = 0.76;
}
"""
	var ext_water_mat := ShaderMaterial.new()
	ext_water_mat.shader = ext_water_sh
	for wwing in [
		[Vector3(-280.0, -0.01, -96.0), Vector2(320.5, 896.0)],  # West horizon river wing
		[Vector3( 280.0, -0.01, -96.0), Vector2(320.5, 896.0)],  # East horizon river wing
		[Vector3(   0.0, -0.01, -384.0), Vector2(240.5, 320.5)], # North horizon river wing
		[Vector3(   0.0, -0.01,  221.0), Vector2(240.5, 262.5)], # South horizon river wing
	]:
		var wm := MeshInstance3D.new()
		var wp := PlaneMesh.new()
		wp.size = wwing[1]
		wm.mesh = wp
		wm.position = wwing[0]
		wm.material_override = ext_water_mat
		wm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vista_root.add_child(wm)

	# 3b. Two-Tier Outer Countryside Skirt Mesh (4m fine bank collar [-184..184]x[-288..160] + 16m distant hills!)
	# Exact integer grid alignment (0 cracks) + 4m tucked apron beneath inner border + matching world-space PBR shader!
	var st_near := SurfaceTool.new()
	st_near.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_outer_skirt_ring(st_near, -184.0, 184.0, -288.0, 160.0, -116.0, 116.0, -220.0, 86.0, 4.0)
	st_near.generate_normals()
	var outer_near_mesh := st_near.commit()

	var st_far := SurfaceTool.new()
	st_far.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_outer_skirt_ring(st_far, -440.0, 440.0, -544.0, 352.0, -184.0, 184.0, -288.0, 160.0, 16.0)
	st_far.generate_normals()
	var outer_far_mesh := st_far.commit()

	var outer_sh := Shader.new()
	outer_sh.code = """shader_type spatial;
render_mode cull_back;
uniform sampler2D tex_grass : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_bank : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_mud : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 v_world_pos;
void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 uv_grs = v_world_pos.xz * 0.14;
	vec2 uv_bnk = v_world_pos.xz * 0.26;
	vec2 uv_mud = v_world_pos.xz * 0.18;

	vec3 c_grs = texture(tex_grass, uv_grs).rgb * vec3(0.76, 0.96, 0.64);
	float macro = sin(v_world_pos.x * 0.045) * cos(v_world_pos.z * 0.052) * 0.09;
	c_grs *= (1.0 + macro);
	vec3 c_bnk = texture(tex_bank, uv_bnk).rgb * vec3(0.74, 0.80, 0.72);
	vec3 c_mud = texture(tex_mud, uv_mud).rgb * vec3(0.54, 0.56, 0.46);

	// Exact same riverbank & wet shoreline transition as inner ChengzhuangTerrain!
	float wet_f = clamp((0.32 - v_world_pos.y) / 0.55, 0.0, 1.0);
	vec3 bank_or_mud = mix(c_bnk, c_mud, wet_f);
	float bank_w = clamp((0.96 - v_world_pos.y) / 0.48, 0.0, 1.0);
	vec3 near_alb = mix(c_grs, bank_or_mud, bank_w);

	float shore_wet = smoothstep(0.32, 0.02, v_world_pos.y);
	near_alb *= mix(1.0, 0.68, shore_wet);

	// Beyond 165m, smoothly blend into painterly Jiangnan celadon-olive hills so distant slopes never tile!
	float d_out = max(0.0, max(abs(v_world_pos.x) - 120.0, max(v_world_pos.z - 90.0, -224.0 - v_world_pos.z)));
	float far_t = smoothstep(45.0, 210.0, d_out);
	vec3 far_hill = mix(vec3(0.26, 0.36, 0.22), vec3(0.22, 0.34, 0.26), smoothstep(1.5, 9.0, v_world_pos.y));
	far_hill *= (1.0 + sin(v_world_pos.x * 0.025) * cos(v_world_pos.z * 0.028) * 0.08);
	vec3 alb = mix(near_alb, mix(far_hill, bank_or_mud, bank_w * 0.7), far_t);

	ALBEDO = alb;
	ROUGHNESS = mix(0.88, 0.36, shore_wet);
	METALLIC = 0.02;
}
"""
	var outer_smat := ShaderMaterial.new()
	outer_smat.shader = outer_sh
	outer_smat.set_shader_parameter("tex_grass", load(TEX_GRASS_DIFF))
	outer_smat.set_shader_parameter("tex_bank", load(TEX_MOSS_DIFF))
	outer_smat.set_shader_parameter("tex_mud", load(TEX_MUD_DIFF))

	for o_pair in [["OuterJiangnanNearCollar", outer_near_mesh], ["OuterJiangnanFarSkirt", outer_far_mesh]]:
		var outer_mi := MeshInstance3D.new()
		outer_mi.name = str(o_pair[0])
		outer_mi.mesh = o_pair[1]
		outer_mi.material_override = outer_smat
		outer_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vista_root.add_child(outer_mi)

	# 3c. Natural Outer Riverbank Dressing (reeds, weeping willows & shoreline boulders framing ALL 4 outer canal banks!)
	var ob_willows: Array = []
	var ob_reeds: Array = []
	var ob_rocks: Array = []
	var obrng := RandomNumberGenerator.new()
	obrng.seed = 2035888
	var bank_anchors := [
		# South Canal East outer banks (beyond culvert gate at X=+102.5)
		Vector2(109.0, 18.8), Vector2(119.0, 18.5), Vector2(131.0, 18.2), Vector2(146.0, 19.5),
		Vector2(109.0, 37.2), Vector2(119.0, 37.5), Vector2(131.0, 37.8), Vector2(146.0, 38.8),
		# South Canal West outer banks (beyond weir dam at X=-102.5)
		Vector2(-109.0, 18.8), Vector2(-120.0, 18.5), Vector2(-134.0, 18.2),
		Vector2(-109.0, 37.2), Vector2(-120.0, 37.5), Vector2(-134.0, 38.2),
		# North Canal West outer banks
		Vector2(-109.0, -107.2), Vector2(-122.0, -107.5), Vector2(-109.0, -88.8), Vector2(-122.0, -88.5),
		# East Spillway outer banks
		Vector2(109.0, -78.2), Vector2(121.0, -78.0), Vector2(109.0, -65.8), Vector2(121.0, -66.0),
	]
	for bi in bank_anchors.size():
		var bp2: Vector2 = bank_anchors[bi]
		var by := _outer_vista_height(bp2.x, bp2.y)
		if by > 0.40:
			ob_willows.append(Transform3D(Basis(Vector3.UP, obrng.randf_range(0.0, TAU)).scaled(Vector3.ONE * obrng.randf_range(1.05, 1.48)), Vector3(bp2.x, by - 0.16, bp2.y)))
		var water_side := -2.2 if (bp2.y > 30.0 or (bp2.y > -92.0 and bp2.y < -80.0) or (bp2.y > -69.0 and bp2.y < -60.0)) else 2.2
		var ry := minf(_outer_vista_height(bp2.x, bp2.y + water_side), 0.18)
		ob_reeds.append(Transform3D(Basis(Vector3.UP, obrng.randf_range(0.0, TAU)).scaled(Vector3.ONE * obrng.randf_range(1.0, 1.45)), Vector3(bp2.x + obrng.randf_range(-1.8, 1.8), ry - 0.12, bp2.y + water_side)))
		if bi % 2 == 0 and by > 0.25:
			ob_rocks.append(Transform3D(Basis(Vector3.UP, obrng.randf_range(0.0, TAU)).scaled(Vector3.ONE * obrng.randf_range(0.75, 1.15)), Vector3(bp2.x + obrng.randf_range(-1.5, 1.5), by - 0.10, bp2.y + water_side * 0.55)))
	_add_multimesh_batch(vista_root, "OuterBankWillows", NATURE_GLB, "tree_willow",   ob_willows, false, 280.0)
	_add_multimesh_batch(vista_root, "OuterBankReeds",   PORT_GLB,   "cz_reed_clump", ob_reeds,   false, 220.0)
	_add_multimesh_batch(vista_root, "OuterBankRocks",   PORT_GLB,   "cz_coast_rock", ob_rocks,   false, 240.0)

	# 3d. Distant Outer-Countryside Whitewashed Houses & Lush Tree Groves (GPU MultiMesh, 0 draw-call bloat!)
	var v_house_a: Array = []
	var v_house_b: Array = []
	var v_trees: Array = []
	var vrng := RandomNumberGenerator.new()
	vrng.seed = 2035999
	for _i in 68:
		var ang := vrng.randf_range(0.0, TAU)
		var rad := vrng.randf_range(148.0, 295.0)
		var hx := cos(ang) * rad
		var hz := -50.0 + sin(ang) * rad * 1.12
		if hx > -128.0 and hx < 128.0 and hz > -232.0 and hz < 98.0:
			continue
		var hy := _outer_vista_height(hx, hz)
		if hy < 0.75 or hy > 8.5:
			continue
		var xform := Transform3D(Basis(Vector3.UP, vrng.randf_range(0.0, TAU)).scaled(Vector3.ONE * vrng.randf_range(0.85, 1.25)), Vector3(hx, hy - 0.15, hz))
		if v_house_a.size() <= v_house_b.size():
			v_house_a.append(xform)
		else:
			v_house_b.append(xform)
	for _j in 150:
		var ang2 := vrng.randf_range(0.0, TAU)
		var rad2 := vrng.randf_range(134.0, 325.0)
		var tx := cos(ang2) * rad2
		var tz := -50.0 + sin(ang2) * rad2 * 1.15
		if tx > -124.0 and tx < 124.0 and tz > -228.0 and tz < 94.0:
			continue
		var ty := _outer_vista_height(tx, tz)
		if ty < 0.55:
			continue
		v_trees.append(Transform3D(Basis(Vector3.UP, vrng.randf_range(0.0, TAU)).scaled(Vector3.ONE * vrng.randf_range(1.25, 2.20)), Vector3(tx, ty - 0.25, tz)))
	_add_multimesh_batch(vista_root, "VistaDistantHousesA", PORT_GLB, "cz_watertown_house_a", v_house_a, false, 420.0)
	_add_multimesh_batch(vista_root, "VistaDistantHousesB", PORT_GLB, "cz_watertown_house_b", v_house_b, false, 420.0)
	_add_multimesh_batch(vista_root, "VistaDistantTrees",   NATURE_GLB, "tree_camphor",       v_trees,   false, 440.0)


func _add_multimesh_batch(parent: Node3D, batch_name: String, glb_path: String, node_name: String, transforms: Array, cast_shadow: bool, vis_end: float = 0.0, override_mesh: Mesh = null):
	if transforms.is_empty():
		return
	var m: Mesh = override_mesh if override_mesh != null else _extract_mesh(glb_path, node_name)
	if m == null:
		return
	var mm := MultiMesh.new()
	mm.mesh = m
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = batch_name
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if vis_end > 0.0:
		mmi.visibility_range_end = vis_end
	parent.add_child(mmi)


func _build_canopy_shade_discs(parent: Node3D):
	if tree_trunks.is_empty():
		return
	var quad := QuadMesh.new()
	quad.size = Vector2(4.6, 4.6)
	quad.orientation = PlaneMesh.FACE_Y
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, cull_disabled;
void fragment(){
	vec2 d = UV * 2.0 - 1.0;
	float r = length(d);
	float soft = 1.0 - smoothstep(0.22, 0.96, r);
	ALBEDO = vec3(0.05, 0.09, 0.06);
	ALPHA = soft * 0.28;
}
"""
	var smat := ShaderMaterial.new()
	smat.shader = sh
	var mm := MultiMesh.new()
	mm.mesh = quad
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = tree_trunks.size()
	for i in tree_trunks.size():
		var tp: Vector3 = tree_trunks[i]
		var tr := float(tree_trunk_radii[i]) if i < tree_trunk_radii.size() else 0.34
		var sc := clampf(tr * 3.2, 0.85, 1.50)
		var gy := ChengzhuangLayout.terrain_height(tp.x, tp.z) + 0.045
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(sc, 1.0, sc)), Vector3(tp.x + 0.35, gy, tp.z + 0.35)))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "TreeCanopyShadeDiscs"
	mmi.multimesh = mm
	mmi.material_override = smat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = 135.0
	parent.add_child(mmi)


func _build_watertown_foliage_and_props():
	var root := Node3D.new()
	root.name = "WatertownFoliageAndRocks"
	add_child(root)
	tree_trunks.clear()
	tree_trunk_radii.clear()
	soft_flora_spots.clear()

	var willow_tx: Array = []
	var camphor_tx: Array = []
	var maple_tx: Array = []
	var bamboo_tx: Array = []
	var azalea_tx: Array = []
	var egret_tx: Array = []
	var lotus_tx: Array = []
	var reed_tx: Array = []
	var flower_tx: Array = []
	var rock_tx: Array = []

	# 1. Lush Weeping Willows, Jiangnan Camphors & Maple Trees (EVERY tree has a SOLID trunk collider on Layer 1!)
	var willow_spots := [
		Vector3(-30.0, 0, 38.5), Vector3(-9.5, 0, 38.6), Vector3(12.2, 0, 38.6), Vector3(31.0, 0, 38.5),
		Vector3(-50.5, 0, 38.2), Vector3(50.5, 0, 38.2), Vector3(-69.0, 0, 38.2), Vector3(69.0, 0, 38.2),
		Vector3(-31.5, 0, 17.5), Vector3(31.5, 0, 17.5),
		Vector3(-31.5, 0, -24.0), Vector3(31.5, 0, -24.0),
		Vector3(-31.5, 0, -56.0), Vector3(31.5, 0, -56.0),
		Vector3(-49.5, 0, -2.0), Vector3(-49.5, 0, -40.0), Vector3(-88.0, 0, -44.0),
		Vector3(-76.0, 0, -28.0), Vector3(-92.0, 0, -6.0),
		Vector3(49.5, 0, -2.0), Vector3(49.5, 0, -48.0), Vector3(86.0, 0, -44.0),
		Vector3(56.0, 0, -82.0), Vector3(80.0, 0, -78.0), Vector3(84.0, 0, -60.0),
		Vector3(-52.0, 0, -114.0), Vector3(52.0, 0, -114.0),
		Vector3(-54.0, 0, -162.0), Vector3(54.0, 0, -162.0),
		Vector3(-24.0, 0, -200.0), Vector3(24.0, 0, -200.0),
	]
	for wp in willow_spots:
		var gy := ChengzhuangLayout.terrain_height(wp.x, wp.z)
		if gy < 0.72:
			continue
		var pos := Vector3(wp.x, gy - 0.14, wp.z)
		var is_willow := rng.randf() < 0.74
		var yaw_rad := rng.randf_range(0.0, TAU)
		var sc := rng.randf_range(0.95, 1.32)
		var xform := Transform3D(Basis(Vector3.UP, yaw_rad).scaled(Vector3.ONE * sc), pos)
		var trunk_r := (0.44 if is_willow else 0.52) * sc
		if is_willow:
			willow_tx.append(xform)
		else:
			camphor_tx.append(xform)
		tree_trunks.append(pos)
		tree_trunk_radii.append(trunk_r)
		_add_solid_cylinder(root, pos + Vector3(0.0, 2.3, 0.0), trunk_r, 4.6, 1, "wood")
		solid_prop_registry.append({"kind": "tree_trunk", "pos": pos})

	# 1b. Lush Perimeter Hillside Camphor, Willow, Maple & Bullet-Pass Bamboo Groves!
	var hill_groves := [
		Vector3(-96.0, 0,  64.0), Vector3(-99.0, 0,  42.0), Vector3(-98.0, 0,  16.0), Vector3(-99.0, 0, -14.0),
		Vector3(-98.0, 0, -44.0), Vector3(-96.0, 0, -74.0), Vector3(-92.0, 0, -108.0), Vector3(-84.0, 0, -134.0),
		Vector3(-68.0, 0, -148.0), Vector3(-62.0, 0, -184.0), Vector3(-36.0, 0, -199.0), Vector3(  0.0, 0, -201.0),
		Vector3( 36.0, 0, -199.0), Vector3( 62.0, 0, -184.0), Vector3( 68.0, 0, -148.0), Vector3( 86.0, 0, -130.0),
		Vector3( 94.0, 0, -104.0), Vector3( 98.0, 0, -78.0), Vector3( 98.0, 0, -46.0), Vector3( 98.0, 0, -16.0),
		Vector3( 98.0, 0,  14.0), Vector3( 98.0, 0,  44.0), Vector3( 95.0, 0,  64.0),
		Vector3(-74.0, 0,  68.0), Vector3(-50.0, 0,  71.0), Vector3( 50.0, 0,  71.0), Vector3( 74.0, 0,  68.0),
		Vector3( 52.0, 0, -98.0), Vector3( 74.0, 0, -96.0), Vector3( 92.0, 0, -86.0),
		Vector3(-56.0, 0, -98.0), Vector3(-76.0, 0, -96.0),
	]
	for i in hill_groves.size():
		var hp: Vector3 = hill_groves[i]
		var gy := ChengzhuangLayout.terrain_height(hp.x, hp.z)
		if gy < 0.72:
			continue
		var pos := Vector3(hp.x, gy - 0.16, hp.z)
		var yaw_rad := rng.randf_range(0.0, TAU)
		var sc := rng.randf_range(1.12, 1.58)
		var xform := Transform3D(Basis(Vector3.UP, yaw_rad).scaled(Vector3.ONE * sc), pos)
		var trunk_r2 := 0.52 * sc
		if i % 3 == 0:
			camphor_tx.append(xform)
			trunk_r2 = 0.52 * sc
		elif i % 3 == 1:
			willow_tx.append(xform)
			trunk_r2 = 0.44 * sc
		else:
			maple_tx.append(xform)
			trunk_r2 = 0.38 * sc
		tree_trunks.append(pos)
		tree_trunk_radii.append(trunk_r2)
		_add_solid_cylinder(root, pos + Vector3(0.0, 2.3, 0.0), trunk_r2, 4.6, 1, "wood")
		if i % 2 == 0:
			# Offset bamboo clump cleanly >= 3.2m from tree trunk (ZERO overlap!) & put collider on LAYER_BULLET_PASS!
			var bang := rng.randf_range(0.0, TAU)
			var bdist := rng.randf_range(3.2, 4.6)
			var bpos := pos + Vector3(cos(bang) * bdist, 0.0, sin(bang) * bdist)
			var bgy := ChengzhuangLayout.terrain_height(bpos.x, bpos.z)
			if bgy >= 0.72 and not ChengzhuangLayout.is_in_rice_paddy(bpos.x, bpos.z):
				var byaw := rng.randf_range(0.0, TAU)
				var bsc := rng.randf_range(1.0, 1.35)
				var bworld := Vector3(bpos.x, bgy - 0.12, bpos.z)
				bamboo_tx.append(Transform3D(Basis(Vector3.UP, byaw).scaled(Vector3.ONE * bsc), bworld))
				_add_solid_cylinder(root, bworld + Vector3(0.0, 2.2, 0.0), 0.64 * bsc, 4.4, LAYER_BULLET_PASS, "wood")

	# 1c. Riverside SoftFlora Bendable Azalea Shrubs, Wildflowers & White Jiangnan Egrets!
	for bp in [
		Vector3(-76.0, 0, -8.5), Vector3(-62.5, 0, -10.0), Vector3(-76.5, 0, 12.0),
		Vector3( 56.5, 0, -64.0), Vector3( 82.0, 0, -64.0), Vector3(-24.0, 0, -112.0), Vector3(24.0, 0, -112.0),
		Vector3(-24.0, 0, 14.0), Vector3(24.0, 0, 14.0), Vector3(-26.0, 0, 42.0), Vector3(26.0, 0, 42.0),
	]:
		var by := ChengzhuangLayout.terrain_height(bp.x, bp.z)
		if by >= 0.72:
			azalea_tx.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * rng.randf_range(0.95, 1.35)), Vector3(bp.x, by - 0.08, bp.z)))
			soft_flora_spots.append(Vector3(bp.x, by, bp.z))
	for ep in [
		Vector3(-77.5, 0, -26.0), Vector3(-47.5, 0, -58.0), Vector3(47.2, 0, -18.0), Vector3(-28.0, 0, -92.5),
	]:
		var ey := maxf(ChengzhuangLayout.terrain_height(ep.x, ep.z), -0.04)
		egret_tx.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * 1.15), Vector3(ep.x, ey, ep.z)))

	# 1d. Lush Riverbank Wildflower & Sedge Patches (SoftFlora GPU bending underfoot — NO clipping!)
	var wf_spots := [
		Vector3(-12.5, 0, 52.0), Vector3(11.5, 0, 52.5), Vector3(-22.0, 0, 46.5), Vector3(22.0, 0, 46.5),
		Vector3(-19.5, 0, 39.5), Vector3(19.5, 0, 39.5), Vector3(-31.0, 0, 42.0), Vector3(31.0, 0, 42.0),
		Vector3(-24.0, 0, 16.0), Vector3( 24.0, 0, 16.0), Vector3(-28.5, 0,  6.5), Vector3( 28.5, 0,  6.5),
		Vector3(-28.0, 0, -18.0), Vector3(28.0, 0, -18.0), Vector3(-27.0, 0, -42.0), Vector3(27.0, 0, -42.0),
		Vector3(-12.0, 0, -52.0), Vector3(12.0, 0, -52.0), Vector3(-28.0, 0, -68.0), Vector3(28.0, 0, -68.0),
		Vector3(-52.0, 0, 12.0), Vector3(-54.0, 0, -4.0), Vector3(-61.0, 0, -24.0), Vector3(-76.0, 0, -4.0),
		Vector3(-52.0, 0, -34.0), Vector3(-52.0, 0, -76.0), Vector3(-48.0, 0, -110.0), Vector3(-26.0, 0, -118.0),
		Vector3( 52.0, 0, 12.0), Vector3( 52.0, 0, -24.0), Vector3( 54.0, 0, -56.0), Vector3( 72.0, 0, -56.0),
		Vector3( 26.0, 0, -114.0), Vector3(-48.0, 0, -156.0), Vector3(48.0, 0, -156.0), Vector3(0.0, 0, -198.0),
	]
	for wfp in wf_spots:
		var wy := ChengzhuangLayout.terrain_height(wfp.x, wfp.z)
		if wy >= 0.78 and not ChengzhuangLayout.is_in_rice_paddy(wfp.x, wfp.z):
			flower_tx.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * rng.randf_range(0.95, 1.45)), Vector3(wfp.x, wy - 0.04, wfp.z)))
			soft_flora_spots.append(Vector3(wfp.x, wy, wfp.z))

	# 2. Floating Jiangnan Lotus Clusters across West Lotus Pond, South Canal corners & North Canal!
	var lotus_spots := [
		Vector3(-84.0, 0.02, -32.0), Vector3(-89.0, 0.02, -37.0), Vector3(-81.0, 0.02, -38.0),
		Vector3(-87.0, 0.02, -29.0), Vector3(-70.0, 0.02, 26.0), Vector3(-78.0, 0.02, 29.0),
		Vector3(-42.0, 0.02, -74.0), Vector3(-38.0, 0.02, -84.0),
		Vector3(-26.0, 0.02, -96.0), Vector3(-36.0, 0.02, -100.0), Vector3(24.0, 0.02, -97.0),
		Vector3(38.0, 0.02, -98.0), Vector3(46.0, 0.02, 27.5), Vector3(72.0, 0.02, 29.0),
	]
	for lp in lotus_spots:
		lotus_tx.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * rng.randf_range(0.95, 1.45)), lp))

	# 3. Waterside SoftFlora Bendable Reed & Cattail Clumps rooted cleanly into shallow canal edges!
	var reed_spots := [
		Vector3(-34.0, 0.0, 21.5), Vector3(-48.0, 0.0, 21.5), Vector3(-72.0, 0.0, 22.0),
		Vector3(-46.5, 0.0, -4.0), Vector3(-46.5, 0.0, -36.0), Vector3(-46.5, 0.0, -66.0),
		Vector3(-78.0, 0.0, -24.0), Vector3(-94.0, 0.0, -34.0), Vector3(-69.8, 0.0, -26.0),
		Vector3(46.5, 0.0, -4.0), Vector3(46.5, 0.0, -46.0), Vector3(58.0, 0.0, -68.0),
		Vector3(-20.0, 0.0, -91.0), Vector3(20.0, 0.0, -91.0), Vector3(-44.0, 0.0, -104.0),
	]
	for rp in reed_spots:
		var ry := minf(ChengzhuangLayout.terrain_height(rp.x, rp.z), 0.12)
		reed_tx.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * rng.randf_range(0.9, 1.3)), Vector3(rp.x, ry - 0.15, rp.z)))
		soft_flora_spots.append(Vector3(rp.x, maxf(ry, 0.0), rp.z))

	# 4. Sculpted Mossy Shoreline Boulders (WITH SOLID COLLIDERS!)
	for rk in [
		Vector3(-92.0, 0.0, -96.0), Vector3(-76.0, 0.0, -112.0),
		Vector3( 92.0, 0.0, -64.0), Vector3( 90.0, 0.0, -112.0),
		Vector3(-56.0, 0.0, -196.0), Vector3( 56.0, 0.0, -196.0),
	]:
		var by := ChengzhuangLayout.terrain_height(rk.x, rk.z)
		var rsc := rng.randf_range(0.85, 1.25)
		var ryaw := rng.randf_range(0.0, TAU)
		rock_tx.append(Transform3D(Basis(Vector3.UP, ryaw).scaled(Vector3.ONE * rsc), Vector3(rk.x, by, rk.z)))
		_add_solid_box(root, Vector3(rk.x, by + 0.55 * rsc, rk.z), Vector3(4.15 * rsc, 2.15 * rsc, 2.65 * rsc), rad_to_deg(ryaw), 1, "stone")
		solid_prop_registry.append({"kind": "cz_coast_rock", "pos": Vector3(rk.x, by, rk.z)})

	# Wrap soft ground flora (azaleas, reeds, wildflowers) in GPU SoftFlora bending shader!
	var bend_azalea := SoftFlora.make_bendable_mesh(_extract_mesh(NATURE_GLB, "prop_azalea_bush"), 1.05, 0.03, 0.78, soft_flora_mats)
	var bend_reed := SoftFlora.make_bendable_mesh(_extract_mesh(PORT_GLB, "cz_reed_clump"), 1.65, 0.05, 0.95, soft_flora_mats)
	var bend_flower := SoftFlora.make_bendable_mesh(_extract_mesh(PORT_GLB, "cz_wildflower_patch"), 0.65, 0.035, 0.58, soft_flora_mats)

	_add_multimesh_batch(root, "WillowsBatch",     NATURE_GLB, "tree_willow",         willow_tx,  false, 165.0)
	_add_multimesh_batch(root, "CamphorsBatch",    NATURE_GLB, "tree_camphor",        camphor_tx, false, 165.0)
	_add_multimesh_batch(root, "MaplesBatch",      NATURE_GLB, "tree_maple_tallow",   maple_tx,   false, 165.0)
	_add_multimesh_batch(root, "BambooBatch",      NATURE_GLB, "bamboo_clump",        bamboo_tx,  false, 145.0)
	_add_multimesh_batch(root, "AzaleaBatch",      NATURE_GLB, "prop_azalea_bush",    azalea_tx,  false, 115.0, bend_azalea)
	_add_multimesh_batch(root, "WildflowersBatch", PORT_GLB,   "cz_wildflower_patch", flower_tx,  false, 105.0, bend_flower)
	_add_multimesh_batch(root, "EgretsBatch",      NATURE_GLB, "animal_egret",        egret_tx,   false, 115.0)
	_add_multimesh_batch(root, "LotusBatch",       PORT_GLB,   "cz_lotus_cluster",    lotus_tx,   false, 115.0)
	_add_multimesh_batch(root, "ReedsBatch",       PORT_GLB,   "cz_reed_clump",       reed_tx,    false, 115.0, bend_reed)
	_add_multimesh_batch(root, "RocksBatch",       PORT_GLB,   "cz_coast_rock",       rock_tx,    true,  175.0)
	_build_canopy_shade_discs(root)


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
		# Attach exact solid hull + stern oar StaticBody3D directly to bobbing boat (ZERO hull or oar clipping!)
		if node_name == "cz_cargo_barge":
			_add_solid_box(mi, Vector3(0.0, 1.48, 0.0), Vector3(10.5, 2.95, 3.95), 0.0, 1, "wood")
		else:
			_add_solid_box(mi, Vector3(0.0, 0.86, 0.0), Vector3(5.95, 1.72, 1.92), 0.0, 1, "wood")
			_add_solid_box(mi, Vector3(3.38, 0.58, 0.42), Vector3(1.10, 1.16, 0.92), 0.0, 1, "wood")
		solid_prop_registry.append({"kind": node_name, "pos": pos})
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


func reset_dragon_pillar_crystals():
	for pinfo in dragon_pillars:
		pinfo.alive = true
		pinfo.energized = false
		var cnode: Node3D = pinfo.get("crystal_node")
		if is_instance_valid(cnode):
			cnode.visible = true
		var cmat: StandardMaterial3D = pinfo.get("crystal_mat")
		if cmat != null:
			cmat.albedo_color = Color(0.24, 0.92, 1.0, 0.16)
			cmat.emission = Color("2ae6ff")
			cmat.emission_energy_multiplier = 2.0


func set_pillar_crystal_alive(pid: int, alive: bool):
	if pid < 0 or pid >= dragon_pillars.size():
		return
	var pinfo: Dictionary = dragon_pillars[pid]
	pinfo.alive = alive
	if not alive:
		pinfo.energized = false
	var cnode: Node3D = pinfo.get("crystal_node")
	if is_instance_valid(cnode):
		cnode.visible = alive


func set_pillar_energized(pid: int, energized: bool, gold_mode: bool = false):
	if pid < 0 or pid >= dragon_pillars.size():
		return
	var pinfo: Dictionary = dragon_pillars[pid]
	pinfo.energized = energized and bool(pinfo.get("alive", true))
	var cmat: StandardMaterial3D = pinfo.get("crystal_mat")
	if cmat != null:
		if pinfo.energized:
			cmat.albedo_color = Color(1.0, 0.86, 0.28, 0.36) if gold_mode else Color(0.45, 0.98, 1.0, 0.36)
			cmat.emission = Color("ffd854") if gold_mode else Color("5cf6ff")
			cmat.emission_energy_multiplier = 3.8
		else:
			cmat.albedo_color = Color(0.24, 0.92, 1.0, 0.16)
			cmat.emission = Color("2ae6ff")
			cmat.emission_energy_multiplier = 2.0
