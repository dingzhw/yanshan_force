extends Node3D
## Yanshan Force v0.10.0_dev2 — "鲸塘中心小学" (Jingtang Primary School) 3D Campus + Front County-Town Street
## Authentic modern non-Jiangnan Chinese county-town primary school:
##   - Walkable Front Township Street ('鲸塘镇校前街') with dark asphalt, white zebra crosswalk,
##     speed bumps, streetlamps, '前方学校 减速慢行' road sign, e-bikes & 8 SIDE-BY-SIDE Chinese shops across the street!
##   - Surrounding county-town residential buildings beyond campus walls (ZERO empty green prairie!)
##   - Modern flat-beam school gate -> Flagpole Plaza -> Tall Central 4-Story Orange-Tile Main Building
##     with realistic 1F LOBBY (ZERO Z-fighting floor!), Honor Wall & Left/Right Stairwells leading to 2F Classroom!
##   - Distributed lower 1-2 story orange-tile annex buildings behind the main building
##   - West 200m brick-red running track, soccer turf, East basketball court & dynamic '天穹圣殿' Boss Arena!

const JingtangLayout = preload("res://scripts/jingtang_layout.gd")
const TacticalProps = preload("res://scripts/tactical_props.gd")

const CAMPUS_GLB := "res://assets/slice/v010_jingtang_campus.glb"
const FLORA_GLB := "res://assets/slice/v061_nature_wildlife.glb"
const ORANGE_TILE_TEX := "res://assets/slice/jingtang_orange_tile_albedo.jpg"
const ORANGE_TILE_NORM := "res://assets/slice/jingtang_orange_tile_normal.jpg"
const PAVING_TEX := "res://assets/slice/jingtang_plaza_paving_albedo.jpg"
const TRACK_TEX := "res://assets/slice/jingtang_track_albedo.jpg"
const ASPHALT_TEX := "res://assets/slice/jingtang_street_asphalt.jpg"

var game
var rng := RandomNumberGenerator.new()
var sun_light: DirectionalLight3D = null
var world_env: WorldEnvironment = null
var lobby_light: OmniLight3D = null
var low_quality: bool = false
var scene_templates: Dictionary = {}
var mesh_cache: Dictionary = {}
var tree_trunks: Array = []
var tree_trunk_radii: Array = []
var wangdao_deck_pos := Vector3.ZERO  # Compatibility stub with SliceWorld

# Dynamic Sky Sanctuary holographic boss arena props (raised on West Playground during Miss Han's Raid!)
var sanctuary_root: Node3D = null
var sanctuary_ring: MeshInstance3D = null
var sanctuary_dome: MeshInstance3D = null
var sanctuary_pillars: Array = []
var sanctuary_pillar_mats: Array = []
var sanctuary_light: OmniLight3D = null
var sanctuary_active: bool = false
var sanctuary_clock: float = 0.0

func setup(main_game):
	game = main_game
	rng.seed = 2035102
	_atmosphere()
	_campus_ground_street_and_playground()
	_campus_architecture()
	_front_township_street_and_shops()
	_perimeter_walls_and_trees()
	_sky_sanctuary_arena()
	_campus_crates_and_extraction()

func _exit_tree():
	for k in scene_templates:
		var n = scene_templates[k]
		if is_instance_valid(n):
			n.free()
	scene_templates.clear()
	mesh_cache.clear()

func _process(delta: float):
	if not sanctuary_active or not is_instance_valid(sanctuary_root):
		return
	sanctuary_clock += delta
	if is_instance_valid(sanctuary_ring):
		sanctuary_ring.rotation.y += delta * 0.35
	if is_instance_valid(sanctuary_dome):
		sanctuary_dome.rotation.y -= delta * 0.12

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

func _place_campus(parent: Node3D, node_name: String, pos: Vector3, yaw_deg: float = 0.0, sc: float = 1.0, shadow: bool = true) -> MeshInstance3D:
	var m: Mesh = _extract_mesh(CAMPUS_GLB, node_name)
	if m == null:
		return null
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.position = pos
	mi.rotation_degrees.y = yaw_deg
	mi.scale = Vector3.ONE * sc
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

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

func _solid_mat(col: Color, rough: float = 0.78, metal: float = 0.0, tex_path: String = "", uv_scale: Vector3 = Vector3.ONE) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = rough
	mat.metallic = metal
	if tex_path != "":
		var t = load(tex_path)
		if t is Texture2D:
			mat.albedo_texture = t
			mat.uv1_scale = uv_scale
	return mat

func _atmosphere():
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("3a82d6")
	sky_mat.sky_horizon_color = Color("b6daf5")
	sky_mat.ground_bottom_color = Color("6b706c")
	sky_mat.ground_horizon_color = Color("adb6b4")
	sky_mat.sun_angle_max = 26.0
	sky.sky_material = sky_mat
	env.sky = sky
	var is_gl: bool = (RenderingServer.get_current_rendering_method() == "gl_compatibility")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_color = Color("d8ecff")
	env.ambient_light_energy = 0.36 if is_gl else 0.58
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.84 if is_gl else 1.00
	env.fog_enabled = true
	env.fog_light_color = Color("cce2f5")
	env.fog_density = 0.0018
	world_env = WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	sun_light = DirectionalLight3D.new()
	sun_light.light_color = Color("fff5e0")
	sun_light.light_energy = 0.88 if is_gl else 1.42
	sun_light.shadow_enabled = true
	sun_light.shadow_bias = 0.04
	sun_light.directional_shadow_max_distance = 160.0
	sun_light.rotation_degrees = Vector3(-44.0, -34.0, 0.0)
	add_child(sun_light)

func _campus_ground_street_and_playground():
	var gnd_root := Node3D.new()
	gnd_root.name = "CampusGround"
	add_child(gnd_root)

	# Warm urban concrete-grey outer township base (replaces empty green prairie!)
	var town_base := MeshInstance3D.new()
	var t_plane := PlaneMesh.new()
	t_plane.size = Vector2(320.0, 320.0)
	town_base.mesh = t_plane
	town_base.position = Vector3(-5.0, -0.05, 16.0)
	town_base.material_override = _solid_mat(Color("9ea09c"), 0.92)
	gnd_root.add_child(town_base)

	# Continuous flat campus + front street physics ground plane (0..0)
	_add_solid_box(gnd_root, Vector3(-5.0, -0.5, 14.0), Vector3(190.0, 1.0, 190.0))

	# Main paved school courtyard & walkways (strictly inside campus Z in [-54..+56])
	var courtyard := MeshInstance3D.new()
	var c_plane := PlaneMesh.new()
	c_plane.size = Vector2(118.0, 110.0)
	courtyard.mesh = c_plane
	courtyard.position = Vector3(-7.0, 0.0, 1.0)
	courtyard.material_override = _solid_mat(Color("e6e2da"), 0.86, 0.0, PAVING_TEX, Vector3(32.0, 32.0, 1.0))
	gnd_root.add_child(courtyard)

	# Entrance avenue strip from School Gate (Z=+56) to Main Building canopy (Z=+13)
	var ave := MeshInstance3D.new()
	var ave_m := BoxMesh.new()
	ave_m.size = Vector3(11.5, 0.02, 43.0)
	ave.mesh = ave_m
	ave.position = Vector3(0.0, 0.01, 34.5)
	ave.material_override = _solid_mat(Color("d6c8b6"), 0.82, 0.0, PAVING_TEX, Vector3(4.0, 14.0, 1.0))
	gnd_root.add_child(ave)

	# West Playground: Brick-Red Running Track + Vibrant Green Soccer Turf!
	var track := MeshInstance3D.new()
	var tr_m := BoxMesh.new()
	tr_m.size = Vector3(38.0, 0.03, 62.0)
	track.mesh = tr_m
	track.position = Vector3(-42.0, 0.015, -2.0)
	track.material_override = _solid_mat(Color("c95a3e"), 0.80, 0.0, TRACK_TEX, Vector3(8.0, 14.0, 1.0))
	gnd_root.add_child(track)

	var turf := MeshInstance3D.new()
	var tf_m := BoxMesh.new()
	tf_m.size = Vector3(25.0, 0.04, 44.0)
	turf.mesh = tf_m
	turf.position = Vector3(-42.0, 0.025, -2.0)
	turf.material_override = _solid_mat(Color("3f9446"), 0.90)
	gnd_root.add_child(turf)

	var line_mat := _solid_mat(Color("f4f6f4"), 0.85)
	for lx in [-54.2, -29.8]:
		var ln := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.22, 0.015, 43.4)
		ln.mesh = bm
		ln.position = Vector3(lx, 0.05, -2.0)
		ln.material_override = line_mat
		gnd_root.add_child(ln)
	for lz in [-23.6, -2.0, 19.6]:
		var ln := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(24.6, 0.015, 0.22)
		ln.mesh = bm
		ln.position = Vector3(-42.0, 0.05, lz)
		ln.material_override = line_mat
		gnd_root.add_child(ln)
	var cc := MeshInstance3D.new()
	var cc_m := TorusMesh.new()
	cc_m.inner_radius = 4.35
	cc_m.outer_radius = 4.55
	cc.mesh = cc_m
	cc.position = Vector3(-42.0, 0.05, -2.0)
	cc.material_override = line_mat
	gnd_root.add_child(cc)

	# East side outdoor basketball court pad (Zone 0 Mistbound Ambush Arena!)
	var bball := MeshInstance3D.new()
	var bb_m := BoxMesh.new()
	bb_m.size = Vector3(16.0, 0.03, 24.0)
	bball.mesh = bb_m
	bball.position = Vector3(31.0, 0.015, 16.0)
	bball.material_override = _solid_mat(Color("34768a"), 0.78)
	gnd_root.add_child(bball)

func _front_township_street_and_shops():
	## Authentic Chinese county-town school-front street ('鲸塘镇校前街') + 8 side-by-side shops!
	var st_root := Node3D.new()
	st_root.name = "TownshipFrontStreet"
	add_child(st_root)

	# North Sidewalk directly outside school wall (Z = +56.3..+59.0)
	var n_walk := MeshInstance3D.new()
	var nwm := BoxMesh.new()
	nwm.size = Vector3(144.0, 0.04, 3.0)
	n_walk.mesh = nwm
	n_walk.position = Vector3(-5.0, 0.02, 57.6)
	n_walk.material_override = _solid_mat(Color("cbc6be"), 0.86, 0.0, PAVING_TEX, Vector3(32.0, 1.0, 1.0))
	st_root.add_child(n_walk)

	# Two-Lane Dark Asphalt County-Town Street ('校前街', Z = +59.0..+68.8)
	var road := MeshInstance3D.new()
	var r_m := BoxMesh.new()
	r_m.size = Vector3(156.0, 0.02, 10.0)
	road.mesh = r_m
	road.position = Vector3(-5.0, 0.01, JingtangLayout.STREET_CENTER_Z)
	road.material_override = _solid_mat(Color("8a8f96"), 0.88, 0.0, ASPHALT_TEX, Vector3(26.0, 2.0, 1.0))
	st_root.add_child(road)

	# South Shopfront Sidewalk Apron (Z = +68.8..+71.8)
	var s_walk := MeshInstance3D.new()
	var swm := BoxMesh.new()
	swm.size = Vector3(144.0, 0.04, 3.2)
	s_walk.mesh = swm
	s_walk.position = Vector3(-5.0, 0.02, 70.3)
	s_walk.material_override = _solid_mat(Color("cfc9c0"), 0.86, 0.0, PAVING_TEX, Vector3(32.0, 1.0, 1.0))
	st_root.add_child(s_walk)

	# Crisp Yellow Dashed Center Road Line
	var yel_mat := _solid_mat(Color("f4c438"), 0.72)
	for i in range(-14, 15):
		var dx := float(i) * 4.8
		if absf(dx) < 5.2:
			continue  # Leave space for school-gate zebra crosswalk!
		var dash := MeshInstance3D.new()
		var dm := BoxMesh.new()
		dm.size = Vector3(2.4, 0.015, 0.20)
		dash.mesh = dm
		dash.position = Vector3(dx, 0.028, JingtangLayout.STREET_CENTER_Z)
		dash.material_override = yel_mat
		st_root.add_child(dash)

	# Crisp White Painted School-Gate Zebra Crosswalk (directly linking Gate to the 8 Township Shops!)
	var wht_mat := _solid_mat(Color("f4f6f8"), 0.74)
	for zi in range(-4, 5):
		var zb := MeshInstance3D.new()
		var zm := BoxMesh.new()
		zm.size = Vector3(0.62, 0.016, 7.6)
		zb.mesh = zm
		zb.position = Vector3(float(zi) * 1.15, 0.028, JingtangLayout.STREET_CENTER_Z)
		zb.material_override = wht_mat
		st_root.add_child(zb)

	# Black-Yellow Rubber School-Zone Speed Bumps flanking the crosswalk
	var blk_mat := _solid_mat(Color("222428"), 0.78)
	for bx in [-10.5, 10.5]:
		for seg in range(10):
			var sb := MeshInstance3D.new()
			var sm := BoxMesh.new()
			sm.size = Vector3(0.42, 0.06, 0.86)
			sb.mesh = sm
			sb.position = Vector3(bx, 0.04, 59.6 + float(seg) * 0.90)
			sb.material_override = yel_mat if (seg % 2 == 0) else blk_mat
			st_root.add_child(sb)

	# The Signature Row of 8 Side-by-Side 2-Story Chinese County-Town Shops right across the street!
	_place_campus(st_root, "jt_township_shops_row", JingtangLayout.SHOPS_ROW_POS, 0.0, 1.0, true)
	# Solid shopfront row collider (stops player neatly on the south sidewalk at Z=+71.0!)
	_add_solid_box(st_root, JingtangLayout.SHOPS_ROW_POS + Vector3(0.0, 4.0, 0.0), Vector3(72.5, 8.0, 10.0))
	# Invisible street East/West end barriers so player walks freely along the whole 8-shop block without leaving town
	_add_solid_box(st_root, Vector3(-42.0, 2.5, 64.0), Vector3(1.0, 5.0, 16.0))
	_add_solid_box(st_root, Vector3(+42.0, 2.5, 64.0), Vector3(1.0, 5.0, 16.0))

	# Streetlamps, '前方学校 减速慢行' School-Zone Road Signs & Parked Commuter E-Bikes!
	for lx in [-26.0, -11.5, 11.5, 26.0]:
		_place_campus(st_root, "jt_street_lamp", Vector3(lx, 0.0, 58.3), 180.0, 1.0, false)
	for sx in [-14.2, 14.2]:
		_place_campus(st_root, "jt_school_road_sign", Vector3(sx, 0.0, 58.4), 0.0, 1.0, true)
	for ep in [
		[Vector3(-8.2, 0.0, 57.6), 18.0],
		[Vector3(-9.6, 0.0, 57.7), 6.0],
		[Vector3(16.2, 0.0, 69.8), -158.0],
		[Vector3(-22.5, 0.0, 69.8), 165.0],
		[Vector3(28.5, 0.0, 69.8), -170.0],
	]:
		_place_campus(st_root, "jt_commuter_ebike", ep[0], ep[1], 1.0, true)

	# Surrounding Chinese County-Town Residential Blocks outside East/West/North walls (ZERO empty green prairie!)
	var bg_blocks := [
		[Vector3(-56.0, 0.0, 76.2), 0.0],
		[Vector3(54.0, 0.0, 76.2), 0.0],
		[Vector3(69.0, 0.0, 32.0), 90.0],
		[Vector3(69.0, 0.0, 0.0), 90.0],
		[Vector3(69.0, 0.0, -32.0), 90.0],
		[Vector3(-82.0, 0.0, 26.0), -90.0],
		[Vector3(-82.0, 0.0, -12.0), -90.0],
		[Vector3(-34.0, 0.0, -70.0), 180.0],
		[Vector3(2.0, 0.0, -70.0), 180.0],
		[Vector3(36.0, 0.0, -70.0), 180.0],
	]
	for bb in bg_blocks:
		_place_campus(st_root, "jt_township_block_bg", bb[0], bb[1], 1.0, false)

func _campus_architecture():
	var arch_root := Node3D.new()
	arch_root.name = "CampusArchitecture"
	add_child(arch_root)

	# 1) Modern Non-Jiangnan School Gate at (0, 0, 56) — clear 8.6m open gateway to Front Street!
	_place_campus(arch_root, "jt_school_gate", JingtangLayout.SCHOOL_GATE, 0.0, 1.0, true)
	_add_solid_box(arch_root, Vector3(-5.2, 2.7, 56.0), Vector3(1.8, 5.4, 1.8))
	_add_solid_box(arch_root, Vector3(5.2, 2.7, 56.0), Vector3(1.8, 5.4, 1.8))
	_add_solid_box(arch_root, Vector3(9.6, 1.8, 55.4), Vector3(4.8, 3.6, 4.2))
	_add_solid_box(arch_root, Vector3(-9.4, 1.4, 56.0), Vector3(6.8, 2.8, 0.8))

	# 2) Flag-Raising Dais & Pole + Campus Noticeboard
	_place_campus(arch_root, "jt_flagpole_plaza", JingtangLayout.FLAGPOLE_POS, 0.0, 1.0, true)
	_add_solid_box(arch_root, JingtangLayout.FLAGPOLE_POS + Vector3(0, 0.35, 0), Vector3(4.4, 0.70, 4.4))
	_place_campus(arch_root, "jt_campus_noticeboard", JingtangLayout.NOTICEBOARD_POS, -18.0, 1.0, true)
	_add_solid_box(arch_root, JingtangLayout.NOTICEBOARD_POS + Vector3(0, 1.3, 0), Vector3(4.4, 2.6, 0.7), -18.0)

	# 3) Central Tall 4-Story Orange-Tile Main Teaching Building at (0, 0, 6)
	#    1F Center is a REALISTIC 1F LOBBY (Honor Wall + Left/Right Stairwell Landings -> 2F Classroom!)
	_place_campus(arch_root, "jt_main_building", JingtangLayout.MAIN_BUILDING, 0.0, 1.0, true)
	var mb := JingtangLayout.MAIN_BUILDING
	# Left & Right solid 4-story wings
	_add_solid_box(arch_root, mb + Vector3(-11.75, 8.0, 0.0), Vector3(8.5, 16.0, 12.2))
	_add_solid_box(arch_root, mb + Vector3(11.75, 8.0, 0.0), Vector3(8.5, 16.0, 12.2))
	# Back (North) wall of 1F lobby + solid upper floors 2..4 above lobby ceiling
	_add_solid_box(arch_root, mb + Vector3(0.0, 8.0, -5.75), Vector3(15.2, 16.0, 0.55))
	_add_solid_box(arch_root, mb + Vector3(0.0, 9.8, 0.0), Vector3(15.4, 12.2, 12.2))
	# Front (South) walls flanking wide 5.2m open doorway (X in [-2.6..+2.6] open!)
	_add_solid_box(arch_root, mb + Vector3(-5.05, 2.0, 5.75), Vector3(4.9, 4.0, 0.55))
	_add_solid_box(arch_root, mb + Vector3(5.05, 2.0, 5.75), Vector3(4.9, 4.0, 0.55))
	# Walkable 1F Lobby terrazzo floor collider (top at exact Y=0.16m)
	_add_solid_box(arch_root, mb + Vector3(0.0, 0.08, 0.0), Vector3(15.2, 0.16, 12.0))
	# Colliders on upper stair balustrades so student stops cleanly right at stairwell entry to press [F]
	_add_solid_box(arch_root, mb + Vector3(-5.65, 1.5, -1.6), Vector3(2.6, 3.0, 5.8))
	_add_solid_box(arch_root, mb + Vector3(+5.65, 1.5, -1.6), Vector3(2.6, 3.0, 5.8))

	# Gentle warm 1F Lobby light (soft energy — ZERO white glare!)
	var is_gl: bool = (RenderingServer.get_current_rendering_method() == "gl_compatibility")
	lobby_light = OmniLight3D.new()
	lobby_light.position = mb + Vector3(0.0, 3.25, 0.5)
	lobby_light.light_color = Color("fff6e4")
	lobby_light.light_energy = 1.05 if is_gl else 1.30
	lobby_light.omni_range = 14.0
	arch_root.add_child(lobby_light)

	var door_lbl := Label3D.new()
	door_lbl.text = "教学主楼 · 一楼门厅\n入大厅走左右楼梯按 [F] 前往二楼【五年级（1）班教室】"
	door_lbl.font = game.font
	door_lbl.font_size = 34
	door_lbl.pixel_size = 0.0060
	door_lbl.modulate = Color("fff2b8")
	door_lbl.outline_size = 7
	door_lbl.outline_modulate = Color("2a1a10")
	door_lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	door_lbl.position = mb + Vector3(0.0, 4.35, 7.6)
	door_lbl.visibility_range_end = 42.0
	arch_root.add_child(door_lbl)

	# 4) Distributed Lower 1-2 Story Orange-Tile Rear Annexes behind Main Building!
	_place_campus(arch_root, "jt_annex_2f", JingtangLayout.ANNEX_LAB_2F, 0.0, 1.0, true)
	_add_solid_box(arch_root, JingtangLayout.ANNEX_LAB_2F + Vector3(0, 4.0, 0), Vector3(18.4, 8.0, 9.9))

	_place_campus(arch_root, "jt_annex_1f_hall", JingtangLayout.ANNEX_HALL_1F, 0.0, 1.0, true)
	_add_solid_box(arch_root, JingtangLayout.ANNEX_HALL_1F + Vector3(0, 2.4, 0), Vector3(16.4, 4.8, 9.4))

	_place_campus(arch_root, "jt_annex_1f_sports", JingtangLayout.ANNEX_SPORTS_1F, 0.0, 1.0, true)
	_add_solid_box(arch_root, JingtangLayout.ANNEX_SPORTS_1F + Vector3(0, 2.1, 0), Vector3(12.4, 4.2, 7.9))

	# 5) Outdoor Basketball Stanchions on East Basketball Court
	_place_campus(arch_root, "jt_basketball_hoop", Vector3(31.0, 0.0, 5.2), 180.0, 1.0, true)
	_place_campus(arch_root, "jt_basketball_hoop", Vector3(31.0, 0.0, 26.8), 0.0, 1.0, true)
	_add_solid_box(arch_root, Vector3(31.0, 1.6, 4.8), Vector3(1.5, 3.2, 1.5))
	_add_solid_box(arch_root, Vector3(31.0, 1.6, 27.2), Vector3(1.5, 3.2, 1.5))

func _perimeter_walls_and_trees():
	var wall_root := Node3D.new()
	wall_root.name = "CampusPerimeter"
	add_child(wall_root)

	var orange_wall_mat := _solid_mat(Color("e6c8b6"), 0.62, 0.04, ORANGE_TILE_TEX, Vector3(16.0, 1.2, 1.0))
	var orange_norm = load(ORANGE_TILE_NORM)
	if orange_norm is Texture2D:
		orange_wall_mat.normal_enabled = true
		orange_wall_mat.normal_texture = orange_norm
		orange_wall_mat.normal_scale = 0.65
	var cap_mat := _solid_mat(Color("ebe4d8"), 0.56)

	var wall_segs := [
		[Vector3(-7.0, 1.25, -54.0), Vector3(120.0, 2.5, 0.55)],
		[Vector3(-66.0, 1.25, 1.0), Vector3(0.55, 2.5, 112.0)],
		[Vector3(52.0, 1.25, 1.0), Vector3(0.55, 2.5, 112.0)],
		[Vector3(-39.5, 1.25, 56.0), Vector3(53.0, 2.5, 0.55)],
		[Vector3(32.5, 1.25, 56.0), Vector3(39.0, 2.5, 0.55)],
	]
	for seg in wall_segs:
		var pos: Vector3 = seg[0]
		var sz: Vector3 = seg[1]
		var w := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = sz
		w.mesh = bm
		w.position = pos
		w.material_override = orange_wall_mat
		wall_root.add_child(w)
		var cap := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(sz.x + 0.14, 0.18, sz.z + 0.14)
		cap.mesh = cm
		cap.position = pos + Vector3(0, sz.y * 0.5 + 0.09, 0)
		cap.material_override = cap_mat
		wall_root.add_child(cap)
		_add_solid_box(wall_root, pos + Vector3(0, 1.2, 0), Vector3(sz.x, 5.0, sz.z))

	# Campus & Streetfront Camphor Shade Trees
	var tree_mesh: Mesh = _extract_mesh(FLORA_GLB, "tree_camphor")
	var leaf_mat_a := _solid_mat(Color("3b7e40"), 0.88)
	var leaf_mat_b := _solid_mat(Color("4c9448"), 0.86)
	var leaf_mesh := SphereMesh.new()
	leaf_mesh.radial_segments = 12
	leaf_mesh.rings = 8
	var tree_spots := [
		Vector3(-14.5, 0.0, 48.0), Vector3(16.5, 0.0, 48.0),
		Vector3(-18.5, 0.0, 26.0), Vector3(19.5, 0.0, 26.0),
		Vector3(-21.5, 0.0, 5.0), Vector3(21.5, 0.0, 5.0),
		Vector3(-30.0, 0.0, -45.0), Vector3(-6.0, 0.0, -46.0),
		Vector3(21.0, 0.0, -46.0), Vector3(44.0, 0.0, -10.0),
		Vector3(44.0, 0.0, 16.0), Vector3(44.0, 0.0, 42.0),
		Vector3(-60.0, 0.0, 34.0), Vector3(-60.0, 0.0, -34.0),
		# Streetfront shade trees lining school outer sidewalk!
		Vector3(-22.0, 0.0, 57.9), Vector3(22.0, 0.0, 57.9),
		Vector3(-36.0, 0.0, 57.9), Vector3(36.0, 0.0, 57.9),
	]
	for i in tree_spots.size():
		var tp: Vector3 = tree_spots[i]
		if tp.z < 55.0:
			tree_trunks.append(tp)
		var sc: float = 0.72 + float(i % 3) * 0.12
		if tree_mesh != null:
			var tm := MeshInstance3D.new()
			tm.mesh = tree_mesh
			tm.position = tp
			tm.rotation_degrees.y = float((i * 73) % 360)
			tm.scale = Vector3.ONE * sc
			wall_root.add_child(tm)
		for crown in [
			[Vector3(0.0, 4.4 * sc, 0.0), Vector3(2.5, 1.85, 2.4) * sc, leaf_mat_a],
			[Vector3(-1.3 * sc, 3.8 * sc, 0.8 * sc), Vector3(1.85, 1.45, 1.80) * sc, leaf_mat_b],
			[Vector3(1.4 * sc, 3.9 * sc, -0.7 * sc), Vector3(1.90, 1.50, 1.85) * sc, leaf_mat_b],
			[Vector3(0.2 * sc, 5.2 * sc, -0.2 * sc), Vector3(1.75, 1.35, 1.75) * sc, leaf_mat_b],
		]:
			var lf := MeshInstance3D.new()
			lf.mesh = leaf_mesh
			lf.position = tp + crown[0]
			lf.scale = crown[1]
			lf.material_override = crown[2]
			wall_root.add_child(lf)
		if tp.z < 55.0:
			var planter := MeshInstance3D.new()
			var pm := BoxMesh.new()
			pm.size = Vector3(2.2, 0.36, 2.2)
			planter.mesh = pm
			planter.position = tp + Vector3(0, 0.18, 0)
			planter.material_override = orange_wall_mat
			wall_root.add_child(planter)
		_add_solid_box(wall_root, tp + Vector3(0, 1.2, 0), Vector3(1.1, 2.4, 1.1))

func _sky_sanctuary_arena():
	sanctuary_root = Node3D.new()
	sanctuary_root.name = "SkySanctuaryArena"
	sanctuary_root.position = JingtangLayout.BOSS_ARENA_CENTER
	sanctuary_root.visible = false
	add_child(sanctuary_root)

	sanctuary_ring = MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 19.6
	rm.outer_radius = 20.3
	rm.rings = 48
	sanctuary_ring.mesh = rm
	sanctuary_ring.position = Vector3(0.0, 0.25, 0.0)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color("3ad8ff")
	rmat.emission_enabled = true
	rmat.emission = Color("2cc8ff")
	rmat.emission_energy_multiplier = 2.4
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sanctuary_ring.material_override = rmat
	sanctuary_root.add_child(sanctuary_ring)

	sanctuary_dome = MeshInstance3D.new()
	var dm := TorusMesh.new()
	dm.inner_radius = 19.8
	dm.outer_radius = 20.2
	dm.rings = 48
	sanctuary_dome.mesh = dm
	sanctuary_dome.position = Vector3(0.0, 11.5, 0.0)
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color("ffd86b")
	dmat.emission_enabled = true
	dmat.emission = Color("ffd052")
	dmat.emission_energy_multiplier = 2.0
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sanctuary_dome.material_override = dmat
	sanctuary_root.add_child(sanctuary_dome)

	# Translucent Holographic Arena Barrier Curtain sealing the West Playground Raid Arena!
	var curtain := MeshInstance3D.new()
	curtain.name = "SanctuaryBarrierCurtain"
	var cm := CylinderMesh.new()
	cm.top_radius = 20.2
	cm.bottom_radius = 20.2
	cm.height = 11.4
	cm.radial_segments = 48
	cm.cap_top = false
	cm.cap_bottom = false
	curtain.mesh = cm
	curtain.position = Vector3(0.0, 5.7, 0.0)
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.24, 0.78, 1.0, 0.09)
	cmat.emission_enabled = true
	cmat.emission = Color("32c4ff")
	cmat.emission_energy_multiplier = 1.15
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	curtain.material_override = cmat
	sanctuary_root.add_child(curtain)
	sanctuary_root.set_meta("curtain_mat", cmat)

	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.42, 0.90, 1.0, 0.55)
	pmat.emission_enabled = true
	pmat.emission = Color("3cc8ff")
	pmat.emission_energy_multiplier = 1.8
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for i in 8:
		var ang := float(i) * (TAU / 8.0)
		var py := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.16
		pm.bottom_radius = 0.28
		pm.height = 11.5
		py.mesh = pm
		py.position = Vector3(cos(ang) * 20.0, 5.75, sin(ang) * 20.0)
		py.material_override = pmat
		sanctuary_root.add_child(py)

	sanctuary_pillars.clear()
	sanctuary_pillar_mats.clear()
	for i in JingtangLayout.BOSS_SAFE_PILLARS.size():
		var wpos: Vector3 = JingtangLayout.BOSS_SAFE_PILLARS[i]
		var lpos: Vector3 = wpos - JingtangLayout.BOSS_ARENA_CENTER
		var p_node := Node3D.new()
		p_node.name = "SafePillar_%d" % i
		p_node.position = lpos
		sanctuary_root.add_child(p_node)

		var base_m := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 3.2
		bm.bottom_radius = 3.4
		bm.height = 0.22
		base_m.mesh = bm
		base_m.position = Vector3(0, 0.11, 0)
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = Color(0.16, 0.53, 0.78, 0.45)
		bmat.emission_enabled = true
		bmat.emission = Color("28a4f0")
		bmat.emission_energy_multiplier = 1.6
		bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		base_m.material_override = bmat
		p_node.add_child(base_m)

		var dome := MeshInstance3D.new()
		var sm := CylinderMesh.new()
		sm.top_radius = 3.2
		sm.bottom_radius = 3.2
		sm.height = 5.4
		dome.mesh = sm
		dome.position = Vector3(0, 2.7, 0)
		var d_mat := StandardMaterial3D.new()
		d_mat.albedo_color = Color(0.22, 0.84, 1.0, 0.22)
		d_mat.emission_enabled = true
		d_mat.emission = Color("36c8ff")
		d_mat.emission_energy_multiplier = 1.4
		d_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		d_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		dome.material_override = d_mat
		dome.visible = false
		p_node.add_child(dome)

		var lbl := Label3D.new()
		lbl.name = "WordLabel"
		lbl.text = ""
		lbl.font = game.font
		lbl.font_size = 76
		lbl.pixel_size = 0.0085
		lbl.modulate = Color("fff6cf")
		lbl.outline_size = 10
		lbl.outline_modulate = Color("0c2038")
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.position = Vector3(0, 3.8, 0)
		p_node.add_child(lbl)

		p_node.set_meta("dome", dome)
		p_node.set_meta("label", lbl)
		p_node.set_meta("base_mat", bmat)
		p_node.set_meta("dome_mat", d_mat)
		sanctuary_pillars.append(p_node)
		sanctuary_pillar_mats.append(d_mat)

	sanctuary_light = OmniLight3D.new()
	sanctuary_light.position = Vector3(0.0, 8.5, 0.0)
	sanctuary_light.light_color = Color("7ce2ff")
	sanctuary_light.light_energy = 3.5
	sanctuary_light.omni_range = 36.0
	sanctuary_root.add_child(sanctuary_light)

func set_sky_sanctuary_active(on: bool, golden_overdrive: bool = false):
	sanctuary_active = on
	if is_instance_valid(sanctuary_root):
		sanctuary_root.visible = on
		if sanctuary_root.has_meta("curtain_mat"):
			var cm2: StandardMaterial3D = sanctuary_root.get_meta("curtain_mat")
			if is_instance_valid(cm2):
				cm2.albedo_color = Color(1.0, 0.84, 0.36, 0.11) if golden_overdrive else Color(0.24, 0.78, 1.0, 0.09)
				cm2.emission = Color("ffd45a") if golden_overdrive else Color("32c4ff")
	if is_instance_valid(sanctuary_light):
		sanctuary_light.light_color = Color("ffd66b") if golden_overdrive else Color("7ce2ff")
		sanctuary_light.light_energy = 5.2 if golden_overdrive else 3.5
	if is_instance_valid(world_env) and world_env.environment != null:
		if on and golden_overdrive:
			world_env.environment.ambient_light_color = Color("ffe6b0")
			world_env.environment.fog_light_color = Color("283458")
		elif on:
			world_env.environment.ambient_light_color = Color("9cd6ff")
			world_env.environment.fog_light_color = Color("648ec8")
		else:
			world_env.environment.ambient_light_color = Color("d8ecff")
			world_env.environment.fog_light_color = Color("cce2f5")

func set_safe_pillars(words_arr: Array, show_domes: bool):
	for i in sanctuary_pillars.size():
		var pn: Node3D = sanctuary_pillars[i]
		var dome: MeshInstance3D = pn.get_meta("dome")
		var lbl: Label3D = pn.get_meta("label")
		var dmat: StandardMaterial3D = pn.get_meta("dome_mat")
		if show_domes and i < words_arr.size():
			dome.visible = true
			lbl.text = str(words_arr[i])
			dmat.albedo_color = Color(0.22, 0.84, 1.0, 0.24)
			dmat.emission = Color("36c8ff")
		else:
			dome.visible = false
			lbl.text = ""

func highlight_safe_pillar(correct_idx: int):
	for i in sanctuary_pillars.size():
		var pn: Node3D = sanctuary_pillars[i]
		var dmat: StandardMaterial3D = pn.get_meta("dome_mat")
		if i == correct_idx:
			dmat.albedo_color = Color(0.25, 1.0, 0.62, 0.36)
			dmat.emission = Color("44ff99")
		else:
			dmat.albedo_color = Color(1.0, 0.35, 0.28, 0.22)
			dmat.emission = Color("ff4c3b")

func _campus_crates_and_extraction():
	var crate_specs := [
		["一楼门厅图书角宝箱", 1, Vector3(-2.6, 0.16, 4.2)],
		["实验楼派对教具保险箱", 2, Vector3(-16.0, 0.0, -28.0)],
		["荣誉室校长金杯密箱", 3, Vector3(7.5, 0.0, -32.0)],
	]
	for spec in crate_specs:
		var cnode: Node3D = game._make_crate(str(spec[0]), int(spec[1]), spec[2])
		TacticalProps.build_tiered_vault_crate(game, cnode, int(spec[1]))

	# Golden Celebration Extraction Beacon at School Gate Plaza
	var ex_root := Node3D.new()
	ex_root.name = "JingtangExtractionPad"
	ex_root.position = JingtangLayout.EXIT
	add_child(ex_root)

	var ring := MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 2.7
	rm.outer_radius = 3.1
	ring.mesh = rm
	ring.position = Vector3(0, 0.08, 0)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color("5ef2b6")
	rmat.emission_enabled = true
	rmat.emission = Color("42e6a4")
	rmat.emission_energy_multiplier = 1.6
	ring.material_override = rmat
	ex_root.add_child(ring)

	var ex_lbl := Label3D.new()
	ex_lbl.text = "校门凯旋撤离点\n击败「天空圣斗士」后按 [F] 满载撤离"
	ex_lbl.font = game.font
	ex_lbl.font_size = 38
	ex_lbl.pixel_size = 0.006
	ex_lbl.modulate = Color("8ef5c8")
	ex_lbl.outline_size = 6
	ex_lbl.outline_modulate = Color("0c201a")
	ex_lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	ex_lbl.position = Vector3(0, 2.7, 0)
	ex_lbl.visibility_range_end = 44.0
	ex_root.add_child(ex_lbl)
