extends Node3D
## Tactical YS-04 Carbine & Held Combat Knife viewmodel (v0.8.2):
## - Rigid gun_pivot locking rifle, optics, muzzle, grips, bolt, muzzle flash & dangling 3D charm together (zero reload optic drift!)
## - Upgraded anodized gunmetal / matte carbon polymer PBR materials, reciprocating bolt carrier, brass shell ejection, star muzzle flash
## - Physically damped 2-axis swinging 3D Achievement Weapon Charm mounted beneath the forward rail!

const Achievements = preload("res://scripts/achievements.gd")
const WeaponCatalog = preload("res://scripts/weapon_catalog.gd")
const WeaponVisuals = preload("res://scripts/weapon_visuals.gd")

var game
var gun_pivot: Node3D
var weapon_mount: Node3D
var arms_anchor: Node3D
var rifle: Node3D
var rifle_meshes: Array[MeshInstance3D] = []
var attachments_root: Node3D
var att_nodes := {}
var optic_root: Node3D
var optic_housing: Node3D
var reticle_dot: MeshInstance3D
var support_grip: Node3D
var bolt_carrier: Node3D
var bolt_base_pos := Vector3(0.018, 0.165, -0.020)
var current_weapon_id := ""
var current_weapon_stats: Dictionary = {}
var current_handles: Dictionary = {}
var muzzle_tip_local := Vector3(0.0, 0.158, -0.375)
var eject_local := Vector3(0.022, 0.165, -0.020)

# Live 3D Tactical Laser & Flashlight ([L] toggle)
var tactical_enabled := true
var laser_beam: MeshInstance3D
var laser_dot: MeshInstance3D
var flashlight_spot: SpotLight3D
var laser_color_cur := Color(0, 0, 0, 0)
var has_flashlight_cur := false

# Volumetric Muzzle Flash (with side brake jets!) + Barrel Heat Smoke Wisps
var side_flash_jets: Node3D
var smoke_wisps: Array[Dictionary] = []
var smoke_mat: StandardMaterial3D
var barrel_heat := 0.0

# Physically swinging 3D Achievement Weapon Charm
var charm_anchor: Node3D
var charm_pendulum: Node3D
var charm_visual_root: Node3D
var equipped_charm_id := ""
var charm_angle := Vector2.ZERO
var charm_vel := Vector2.ZERO
var prev_world_yaw := 0.0
var prev_yaw_ready := false

# Brass & 12G Shotgun Hull casings pool
var shell_casings: Array = []
var shell_mat: StandardMaterial3D
var hull_12g_mat: StandardMaterial3D

# Skinned first-person arms nodes & knife attachment
var arms_root: Node3D
var arms_skeleton: Skeleton3D
var arms_mesh: MeshInstance3D
var right_arm_rig: Node3D
var left_hand_pivot: Node3D
var left_sleeve: MeshInstance3D
var knife_mount: BoneAttachment3D
var knife_root: Node3D
var slash_arc: MeshInstance3D
var slash_arc_mat: ShaderMaterial

var flash: Node3D
var light: OmniLight3D
var magazine: Node3D
var mag_base_pos := Vector3.ZERO
var shot_left := 0.0
var bolt_kick := 0.0
var empty_lockback := false
var recoil_z := 0.0
var recoil_rot_x := 0.0
var recoil_roll_z := 0.0
var inspect_left := 0.0
const INSPECT_DURATION := 2.4
var scope_hidden := false
var slash_left := 0.0
var slash_duration := 0.34
var slash_combo := 0
var slam_left := 0.0
const SLAM_DURATION := 0.50
var weapon_slot := 0  # 0 = Primary Firearm, 1 = Tactical Knife, 2 = Sidearm Pistol
var elapsed := 0.0
var aim_blend := 0.0

var left_hand_bone := -1
var right_index_bones: Array[int] = []
var pose_cache := {}

func _ready():
	var has_gilded = "gilded_skin" in game.rules.profile.owned
	var has_skin = has_gilded or ("forest_skin" in game.rules.profile.owned)

	gun_pivot = Node3D.new()
	gun_pivot.name = "GunPivot"
	add_child(gun_pivot)

	# Dedicated permanent mount for fp_arms.glb at 1:1 gun_pivot meters (never destroyed on weapon swap!)
	arms_anchor = Node3D.new()
	arms_anchor.name = "ArmsAnchor"
	gun_pivot.add_child(arms_anchor)

	# Dynamic mount for whichever of the 5 modular PBR firearms is active
	weapon_mount = Node3D.new()
	weapon_mount.name = "WeaponMount"
	gun_pivot.add_child(weapon_mount)
	rifle = weapon_mount

	attachments_root = Node3D.new()
	attachments_root.name = "AttachmentsRoot"
	gun_pivot.add_child(attachments_root)

	# Polished brass casing & crimson 12G shotgun hull materials
	shell_mat = StandardMaterial3D.new()
	shell_mat.albedo_color = Color("d8b252")
	shell_mat.metallic = 0.92
	shell_mat.roughness = 0.22

	hull_12g_mat = StandardMaterial3D.new()
	hull_12g_mat.albedo_color = Color("c82828")
	hull_12g_mat.metallic = 0.25
	hull_12g_mat.roughness = 0.42

	smoke_mat = StandardMaterial3D.new()
	smoke_mat.albedo_color = Color(0.78, 0.82, 0.84, 0.34)
	smoke_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_build_reflex_optic()
	_build_charm_mount()
	_setup_skinned_arms(has_skin)
	_setup_knife_attachment()
	_build_slash_arc()
	_build_muzzle_flash()
	_build_tactical_emitters()

	refresh_loadout()
	set_weapon_slot(0)

func _build_tactical_emitters():
	laser_beam = MeshInstance3D.new()
	var lc := CylinderMesh.new()
	lc.top_radius = 0.0014
	lc.bottom_radius = 0.0014
	lc.height = 1.0
	lc.radial_segments = 6
	laser_beam.mesh = lc
	laser_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	laser_beam.hide()
	gun_pivot.add_child(laser_beam)

	laser_dot = MeshInstance3D.new()
	var ds := SphereMesh.new()
	ds.radius = 0.022
	ds.height = 0.044
	laser_dot.mesh = ds
	laser_dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	laser_dot.hide()
	add_child(laser_dot)

	flashlight_spot = SpotLight3D.new()
	flashlight_spot.light_color = Color("fff5dc")
	flashlight_spot.light_energy = 5.2
	flashlight_spot.spot_range = 34.0
	flashlight_spot.spot_angle = 32.0
	flashlight_spot.spot_attenuation = 1.2
	flashlight_spot.visible = false
	gun_pivot.add_child(flashlight_spot)

func _build_muzzle_flash():
	flash = Node3D.new()
	flash.name = "MuzzleFlashRig"
	flash.position = muzzle_tip_local
	gun_pivot.add_child(flash)

	var core_mat := StandardMaterial3D.new()
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_mat.albedo_color = Color(1.0, 0.96, 0.78, 0.96)
	core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	core_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var fin_mat := StandardMaterial3D.new()
	fin_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fin_mat.albedo_color = Color(1.0, 0.76, 0.34, 0.88)
	fin_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fin_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var core := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.020
	sph.height = 0.095
	core.mesh = sph
	core.rotation.x = PI * 0.5
	core.material_override = core_mat
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flash.add_child(core)

	for rot_z in [0.0, PI * 0.333, PI * 0.666]:
		var fin := MeshInstance3D.new()
		var q := BoxMesh.new()
		q.size = Vector3(0.105, 0.013, 0.036)
		fin.mesh = q
		fin.rotation.z = rot_z
		fin.position = Vector3(0.0, 0.0, -0.020)
		fin.material_override = fin_mat
		fin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flash.add_child(fin)

	# Dual-chamber muzzle brake / compensator side gas jets!
	side_flash_jets = Node3D.new()
	flash.add_child(side_flash_jets)
	for sgn in [-1.0, 1.0]:
		var jet := MeshInstance3D.new()
		var jc := CylinderMesh.new()
		jc.top_radius = 0.018
		jc.bottom_radius = 0.004
		jc.height = 0.095
		jet.mesh = jc
		jet.rotation.z = sgn * -PI * 0.5
		jet.position = Vector3(sgn * 0.052, 0.0, 0.018)
		jet.material_override = fin_mat
		jet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		side_flash_jets.add_child(jet)
	side_flash_jets.hide()
	flash.hide()

	light = OmniLight3D.new()
	light.position = flash.position
	light.omni_range = 4.4
	light.light_color = Color("ffd28a")
	light.light_energy = 0.0
	gun_pivot.add_child(light)

func _build_charm_mount():
	# v0.8.5 Rear upper-receiver side mount directly below the left flank of the optic (on the tan receiver flank
	# z=+0.092, squarely between front left hand z=-0.064 and rear right grip hand z=+0.184, well above reload reach
	# y=+0.032) -> ZERO 3D or screen-space hand clipping in hip-fire, sprint, ADS, and reload!
	charm_anchor = Node3D.new()
	charm_anchor.name = "WeaponCharmAnchor"
	charm_anchor.position = Vector3(-0.022, 0.196, 0.092)
	gun_pivot.add_child(charm_anchor)

	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color("323b40")
	ring_mat.metallic = 0.88
	ring_mat.roughness = 0.24

	var brass_mat := StandardMaterial3D.new()
	brass_mat.albedo_color = Color("d4ad5a")
	brass_mat.metallic = 0.90
	brass_mat.roughness = 0.22

	# Flush rail clamp block bolted to upper receiver left flank directly below optic + compact brass stud
	var clamp_blk := MeshInstance3D.new()
	var cb := BoxMesh.new()
	cb.size = Vector3(0.009, 0.013, 0.024)
	clamp_blk.mesh = cb
	clamp_blk.position = Vector3(-0.002, 0.0, 0.0)
	clamp_blk.material_override = ring_mat
	clamp_blk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	charm_anchor.add_child(clamp_blk)

	var outrigger := MeshInstance3D.new()
	var ob := BoxMesh.new()
	ob.size = Vector3(0.015, 0.006, 0.009)
	outrigger.mesh = ob
	outrigger.position = Vector3(-0.011, -0.001, 0.0)
	outrigger.material_override = brass_mat
	outrigger.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	charm_anchor.add_child(outrigger)

	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.0046
	torus.outer_radius = 0.0074
	torus.rings = 14
	torus.ring_segments = 8
	ring.mesh = torus
	ring.position = Vector3(-0.018, -0.005, 0.0)
	ring.rotation.x = PI * 0.5
	ring.material_override = brass_mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	charm_anchor.add_child(ring)

	charm_pendulum = Node3D.new()
	charm_pendulum.name = "WeaponCharmPendulum"
	charm_pendulum.position = Vector3(-0.018, -0.008, 0.0)
	charm_anchor.add_child(charm_pendulum)

	charm_visual_root = Node3D.new()
	charm_visual_root.name = "WeaponCharmVisual"
	charm_visual_root.scale = Vector3.ONE * 1.16
	charm_pendulum.add_child(charm_visual_root)
	charm_anchor.hide()

func _rebuild_charm_mesh(charm_id: String):
	equipped_charm_id = charm_id
	if not is_instance_valid(charm_visual_root):
		return
	for ch in charm_visual_root.get_children():
		ch.queue_free()
	if charm_id == "" or not Achievements.CHARMS.has(charm_id):
		if is_instance_valid(charm_anchor):
			charm_anchor.hide()
		return
	var spec: Dictionary = Achievements.CHARMS[charm_id]
	var is_glowing: bool = str(spec.shape) in ["sonar", "star", "crosshair", "mini_mandel", "heart_africa"]
	var main_mat := StandardMaterial3D.new()
	main_mat.albedo_color = spec.color
	main_mat.metallic = 0.80
	main_mat.roughness = 0.22
	main_mat.metallic_specular = 0.65
	main_mat.emission_enabled = true
	main_mat.emission = spec.color
	main_mat.emission_energy_multiplier = 0.55 if is_glowing else 0.26
	var acc_mat := StandardMaterial3D.new()
	acc_mat.albedo_color = spec.accent
	acc_mat.metallic = 0.72
	acc_mat.roughness = 0.26
	acc_mat.emission_enabled = true
	acc_mat.emission = spec.color if is_glowing else spec.accent
	acc_mat.emission_energy_multiplier = 1.05 if is_glowing else 0.20

	# Delicate hanging chain link connecting ring to charm body
	var link := MeshInstance3D.new()
	var lc := CylinderMesh.new()
	lc.top_radius = 0.0016
	lc.bottom_radius = 0.0016
	lc.height = 0.015
	link.mesh = lc
	link.position = Vector3(0.0, -0.0075, 0.0)
	link.material_override = acc_mat
	link.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	charm_visual_root.add_child(link)

	var shape := str(spec.shape)
	var body := Node3D.new()
	body.position = Vector3(0.0, -0.026, 0.0)
	# Gently cant charm face toward the first-person camera on the left flank!
	body.rotation.y = 0.28
	charm_visual_root.add_child(body)

	match shape:
		"acorn", "crown":
			var nut := MeshInstance3D.new()
			var sp := SphereMesh.new()
			sp.radius = 0.011
			sp.height = 0.025
			nut.mesh = sp
			nut.material_override = main_mat
			nut.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			body.add_child(nut)
			var cap := MeshInstance3D.new()
			var cp := CylinderMesh.new()
			cp.top_radius = 0.013
			cp.bottom_radius = 0.011
			cp.height = 0.009
			cap.mesh = cp
			cap.position = Vector3(0, 0.009, 0)
			cap.material_override = acc_mat
			cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			body.add_child(cap)
		"roast", "tusk":
			var medallion := MeshInstance3D.new()
			var mc := CylinderMesh.new()
			mc.top_radius = 0.014
			mc.bottom_radius = 0.014
			mc.height = 0.005
			medallion.mesh = mc
			medallion.rotation.z = PI * 0.5
			medallion.material_override = main_mat
			medallion.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			body.add_child(medallion)
			for side in [-1.0, 1.0]:
				var rib := MeshInstance3D.new()
				var rb := BoxMesh.new()
				rb.size = Vector3(0.007, 0.018, 0.004)
				rib.mesh = rb
				rib.position = Vector3(0.0, 0.0, side * 0.008)
				rib.rotation.x = side * 0.35
				rib.material_override = acc_mat
				rib.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				body.add_child(rib)
		"bell":
			var bell := MeshInstance3D.new()
			var bc := SphereMesh.new()
			bc.radius = 0.012
			bc.height = 0.024
			bell.mesh = bc
			bell.material_override = main_mat
			bell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			body.add_child(bell)
			var band := MeshInstance3D.new()
			var bt := TorusMesh.new()
			bt.inner_radius = 0.010
			bt.outer_radius = 0.0135
			band.mesh = bt
			band.material_override = acc_mat
			band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			body.add_child(band)
		"koi", "feather", "blade":
			var fin := MeshInstance3D.new()
			var fb := BoxMesh.new()
			fb.size = Vector3(0.004, 0.032, 0.012)
			fin.mesh = fb
			fin.material_override = main_mat
			fin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			body.add_child(fin)
			var guard := MeshInstance3D.new()
			var gb := BoxMesh.new()
			gb.size = Vector3(0.007, 0.005, 0.020)
			guard.mesh = gb
			guard.position = Vector3(0.0, 0.010, 0.0)
			guard.material_override = acc_mat
			guard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			body.add_child(guard)
		"crosshair", "sonar":
			var ring_m := MeshInstance3D.new()
			var rt := TorusMesh.new()
			rt.inner_radius = 0.009
			rt.outer_radius = 0.014
			ring_m.mesh = rt
			ring_m.rotation.z = PI * 0.5
			ring_m.material_override = main_mat
			ring_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			body.add_child(ring_m)
			var core_m := MeshInstance3D.new()
			var cs := SphereMesh.new()
			cs.radius = 0.006
			cs.height = 0.012
			core_m.mesh = cs
			core_m.material_override = acc_mat
			core_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			body.add_child(core_m)
		"mini_mandel":
			# Miniature holographic cyan-gold quantum MandelBrick cube with armored chamfered frame!
			var m_core := MeshInstance3D.new()
			var mc_box := BoxMesh.new()
			mc_box.size = Vector3(0.017, 0.017, 0.017)
			m_core.mesh = mc_box
			m_core.rotation = Vector3(0.42, 0.55, 0.35)
			m_core.material_override = main_mat
			m_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			body.add_child(m_core)
			var m_ring := MeshInstance3D.new()
			var mr_tor := TorusMesh.new()
			mr_tor.inner_radius = 0.011
			mr_tor.outer_radius = 0.0145
			m_ring.mesh = mr_tor
			m_ring.rotation = Vector3(0.65, 0.25, 0.55)
			m_ring.material_override = acc_mat
			m_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			body.add_child(m_ring)
		"fiery_owl":
			# Spread-wing bronze Fiery Owl medallion crest with twin glowing crimson eyes!
			var owl_body := MeshInstance3D.new()
			var ob_sph := SphereMesh.new()
			ob_sph.radius = 0.0085
			ob_sph.height = 0.022
			owl_body.mesh = ob_sph
			owl_body.material_override = main_mat
			owl_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			body.add_child(owl_body)
			for sgn in [-1.0, 1.0]:
				var wing := MeshInstance3D.new()
				var wb := BoxMesh.new()
				wb.size = Vector3(0.004, 0.014, 0.016)
				wing.mesh = wb
				wing.position = Vector3(0.0, 0.003, sgn * 0.012)
				wing.rotation.x = sgn * -0.45
				wing.material_override = acc_mat
				wing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				body.add_child(wing)
				var eye := MeshInstance3D.new()
				var es := SphereMesh.new()
				es.radius = 0.0024
				es.height = 0.0048
				eye.mesh = es
				eye.position = Vector3(-0.0065, 0.005, sgn * 0.0034)
				var emat := StandardMaterial3D.new()
				emat.albedo_color = Color("ff3636")
				emat.emission_enabled = true
				emat.emission = Color("ff2a2a")
				emat.emission_energy_multiplier = 2.2
				eye.material_override = emat
				eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				body.add_child(eye)
		"heart_africa":
			# Brilliant multi-faceted crimson diamond cradled inside a delicate golden prong ring!
			var gem_top := MeshInstance3D.new()
			var gt := CylinderMesh.new()
			gt.top_radius = 0.0065
			gt.bottom_radius = 0.0125
			gt.height = 0.008
			gt.radial_segments = 8
			gem_top.mesh = gt
			gem_top.position = Vector3(0.0, 0.004, 0.0)
			gem_top.material_override = main_mat
			gem_top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			body.add_child(gem_top)
			var gem_bot := MeshInstance3D.new()
			var gb2 := CylinderMesh.new()
			gb2.top_radius = 0.0125
			gb2.bottom_radius = 0.0012
			gb2.height = 0.015
			gb2.radial_segments = 8
			gem_bot.mesh = gb2
			gem_bot.position = Vector3(0.0, -0.0075, 0.0)
			gem_bot.material_override = main_mat
			gem_bot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			body.add_child(gem_bot)
			var cradle := MeshInstance3D.new()
			var cr_t := TorusMesh.new()
			cr_t.inner_radius = 0.0112
			cr_t.outer_radius = 0.0140
			cradle.mesh = cr_t
			cradle.position = Vector3(0.0, 0.0005, 0.0)
			cradle.material_override = acc_mat
			cradle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			body.add_child(cradle)
		_:
			# Tactical dogtag / iron crown / mythic star
			var plate := MeshInstance3D.new()
			var pb := BoxMesh.new()
			pb.size = Vector3(0.004, 0.026, 0.018)
			plate.mesh = pb
			plate.material_override = main_mat
			plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			body.add_child(plate)
			var emblem := MeshInstance3D.new()
			var eb := BoxMesh.new()
			eb.size = Vector3(0.006, 0.012, 0.012)
			emblem.mesh = eb
			emblem.rotation.x = PI * 0.25
			emblem.material_override = acc_mat
			emblem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			body.add_child(emblem)

	if is_instance_valid(charm_anchor):
		charm_anchor.visible = weapon_slot == 0

func _setup_knife_attachment():
	if not is_instance_valid(arms_skeleton):
		return
	var r_hand_idx := arms_skeleton.find_bone("hand.R")
	if r_hand_idx < 0:
		return
	knife_mount = BoneAttachment3D.new()
	knife_mount.name = "RightHandKnifeMount"
	knife_mount.bone_name = "hand.R"
	arms_skeleton.add_child(knife_mount)
	var path := "res://assets/slice/tactical_knife.glb"
	if ResourceLoader.exists(path):
		if not game.scene_cache.has(path):
			game.scene_cache[path] = load(path)
		knife_root = game.scene_cache[path].instantiate()
		knife_mount.add_child(knife_root)
		for m in knife_root.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.extra_cull_margin = 1.5
			if mi.mesh != null:
				for s_idx in mi.mesh.get_surface_count():
					var km: Material = mi.mesh.surface_get_material(s_idx)
					if km is BaseMaterial3D:
						var kdup := (km as BaseMaterial3D).duplicate() as BaseMaterial3D
						if (int(mi.mesh.surface_get_format(s_idx)) & Mesh.ARRAY_FORMAT_COLOR) != 0:
							kdup.vertex_color_use_as_albedo = true
						kdup.metallic_specular = 0.28
						mi.set_surface_override_material(s_idx, kdup)
		knife_root.hide()

func get_muzzle_world_position() -> Vector3:
	if is_instance_valid(flash) and flash.is_inside_tree():
		return flash.global_position
	return global_position

func set_tactical_enabled(on: bool):
	tactical_enabled = on
	_sync_tactical_nodes()

func trigger_inspect():
	if weapon_slot == 1:
		return
	inspect_left = INSPECT_DURATION

func set_empty_lockback(locked: bool):
	empty_lockback = locked

func set_scope_hidden(hidden: bool):
	scope_hidden = hidden
	if is_instance_valid(gun_pivot):
		gun_pivot.visible = not hidden

func _sync_tactical_nodes():
	var is_gun := (weapon_slot == 0 or weapon_slot == 2) and not scope_hidden
	var show_l := is_gun and tactical_enabled and laser_color_cur.a > 0.1
	if is_instance_valid(laser_beam):
		laser_beam.visible = show_l
	if is_instance_valid(laser_dot) and not show_l:
		laser_dot.hide()
	if is_instance_valid(flashlight_spot):
		flashlight_spot.visible = is_gun and tactical_enabled and has_flashlight_cur

func refresh_loadout():
	var w_slot_q := 2 if weapon_slot == 2 else 0
	var wid: String = game.rules.active_weapon_id(w_slot_q)
	var loadout: Dictionary = game.rules.active_weapon_loadout(w_slot_q)
	current_weapon_id = wid

	for c in weapon_mount.get_children():
		c.queue_free()
	rifle_meshes.clear()
	att_nodes.clear()

	current_handles = WeaponVisuals.build_modular_weapon(wid, loadout, false, "")
	current_weapon_stats = current_handles["stats"]
	var wroot: Node3D = current_handles["root"]
	weapon_mount.add_child(wroot)

	for mi in current_handles["meshes"]:
		rifle_meshes.append(mi)

	bolt_carrier = current_handles.get("bolt", null)
	if is_instance_valid(bolt_carrier):
		bolt_base_pos = bolt_carrier.position
	magazine = current_handles.get("magazine", null)
	if is_instance_valid(magazine):
		mag_base_pos = magazine.position

	muzzle_tip_local = current_handles.get("muzzle_tip", Vector3(0.0, 0.158, -0.375))
	var socks: Dictionary = current_handles.get("sockets", {})
	var ej_n: Node3D = socks.get("eject", null)
	if is_instance_valid(ej_n):
		eject_local = ej_n.position

	# Populate legacy att_nodes aliases so existing QA assertions (economy.gd) stay 100% valid!
	var built_atts: Dictionary = current_handles.get("attachments", {})
	var optic_id: String = str(loadout.get("optic", "optic_iron"))
	var muzzle_id: String = str(loadout.get("muzzle", "muzzle_std"))
	var grip_id: String = str(loadout.get("grip", "grip_none"))

	for legacy_key in ["att_scope_2x", "att_suppressor", "att_compensator", "att_angled_grip"]:
		var dummy := Node3D.new()
		dummy.name = "Alias_" + legacy_key
		dummy.visible = false
		weapon_mount.add_child(dummy)
		att_nodes[legacy_key] = dummy
	if optic_id == "optic_prism_2x" and built_atts.has("optic"):
		att_nodes["att_scope_2x"] = built_atts["optic"]
	if muzzle_id == "muzzle_suppressor" and built_atts.has("muzzle"):
		att_nodes["att_suppressor"] = built_atts["muzzle"]
	if muzzle_id == "muzzle_comp" and built_atts.has("muzzle"):
		att_nodes["att_compensator"] = built_atts["muzzle"]
	if grip_id == "grip_angled" and built_atts.has("grip"):
		att_nodes["att_angled_grip"] = built_atts["grip"]

	# Hide old procedural box reflex housing (real 3D optics sit on Socket_Optic now!)
	if is_instance_valid(optic_housing):
		optic_housing.visible = false
	var op_sock: Node3D = socks.get("optic", null)
	if is_instance_valid(optic_root) and is_instance_valid(op_sock):
		optic_root.position = op_sock.position
	if is_instance_valid(reticle_dot):
		var show_dot := optic_id in ["optic_red_dot", "optic_holo", "optic_prism_2x"]
		reticle_dot.visible = show_dot
		var rcol := Color("4effc4") if optic_id == "optic_prism_2x" else (Color("5cffd6") if optic_id == "optic_red_dot" else Color("ff5c66"))
		reticle_dot.material_override = game._material(rcol, true)

	# Sync Muzzle Flash & Light position/scale with real barrel + muzzle device length
	if is_instance_valid(flash):
		flash.position = muzzle_tip_local
		var fsc := float(current_weapon_stats.get("flash_scale", 1.0))
		flash.scale = Vector3.ONE * fsc
		if is_instance_valid(side_flash_jets):
			side_flash_jets.visible = bool(current_weapon_stats.get("side_jets", false))
	if is_instance_valid(light):
		light.position = muzzle_tip_local

	# Sync 3D Tactical Laser & Flashlight emitters
	laser_color_cur = current_weapon_stats.get("laser_color", Color(0, 0, 0, 0))
	has_flashlight_cur = bool(current_weapon_stats.get("has_flashlight", false))
	var tac_sock: Node3D = socks.get("tactical", null)
	var tac_pos: Vector3 = tac_sock.position if is_instance_valid(tac_sock) else Vector3(0.024, 0.158, -0.22)
	if is_instance_valid(laser_beam) and laser_color_cur.a > 0.1:
		var lm := StandardMaterial3D.new()
		lm.albedo_color = Color(laser_color_cur.r, laser_color_cur.g, laser_color_cur.b, 0.62)
		lm.emission_enabled = true
		lm.emission = laser_color_cur
		lm.emission_energy_multiplier = 3.8
		lm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		laser_beam.material_override = lm
		var dm := StandardMaterial3D.new()
		dm.albedo_color = laser_color_cur
		dm.emission_enabled = true
		dm.emission = laser_color_cur
		dm.emission_energy_multiplier = 5.5
		dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		laser_dot.material_override = dm
	if is_instance_valid(flashlight_spot):
		flashlight_spot.position = tac_pos + Vector3(0.014, 0.0, -0.05)

	# Sync Achievement Charm anchor to weapon's Socket_Charm (strictly clear of hands on rear left flank)
	var ch_sock: Node3D = socks.get("charm", null)
	if is_instance_valid(charm_anchor) and is_instance_valid(ch_sock):
		var cp: Vector3 = ch_sock.position
		charm_anchor.position = Vector3(minf(cp.x, -0.022), cp.y, maxf(cp.z, 0.088))
	var desired_charm := str(game.rules.profile.get("equipped_charm", ""))
	if desired_charm != equipped_charm_id:
		_rebuild_charm_mesh(desired_charm)

	var is_gun := (weapon_slot == 0 or weapon_slot == 2)
	for mi in rifle_meshes:
		if is_instance_valid(mi):
			mi.visible = is_gun
	if is_instance_valid(charm_anchor):
		charm_anchor.visible = is_gun and equipped_charm_id != ""
	_sync_tactical_nodes()

func set_weapon_slot(slot: int):
	var next_slot := clampi(slot, 0, 2)
	var changed_firearm := (next_slot != weapon_slot) and (next_slot == 0 or next_slot == 2)
	weapon_slot = next_slot
	if changed_firearm:
		refresh_loadout()
	var is_gun := (weapon_slot == 0 or weapon_slot == 2)
	for mi in rifle_meshes:
		if is_instance_valid(mi):
			mi.visible = is_gun
	if is_instance_valid(optic_root):
		optic_root.visible = is_gun
	if is_instance_valid(attachments_root):
		attachments_root.visible = is_gun
	if is_instance_valid(charm_anchor):
		charm_anchor.visible = is_gun and equipped_charm_id != ""
	if is_instance_valid(knife_root):
		knife_root.visible = (weapon_slot == 1)
	if is_instance_valid(slash_arc) and is_gun:
		slash_arc.hide()
	if not is_gun:
		shot_left = 0.0
		inspect_left = 0.0
		if is_instance_valid(flash):
			flash.hide()
		if is_instance_valid(light):
			light.light_energy = 0.0
	_sync_tactical_nodes()
	_apply_arm_pose(aim_blend if is_gun else 0.0, 0.0, 0.0)

func trigger_knife_slash(combo_idx: int = 0):
	slash_combo = combo_idx % 2
	slash_left = slash_duration

func trigger_ground_slam():
	slam_left = SLAM_DURATION
	charm_vel.y += 14.0
	charm_vel.x += 4.5

func refresh_ranger_sleeves():
	if not is_instance_valid(arms_mesh) or arms_mesh.mesh == null:
		return
	var rid := "shaoyu"
	if is_instance_valid(game) and is_instance_valid(game.rangers):
		rid = game.rangers.active_ranger_id()
	var has_gilded: bool = is_instance_valid(game) and ("gilded_skin" in game.rules.profile.owned)
	var has_skin: bool = has_gilded or (is_instance_valid(game) and ("forest_skin" in game.rules.profile.owned))
	for surf_idx in arms_mesh.mesh.get_surface_count():
		var base_mat: Material = arms_mesh.mesh.surface_get_material(surf_idx)
		if base_mat is BaseMaterial3D:
			var bm := base_mat as BaseMaterial3D
			var mname: String = bm.resource_name
			if mname.begins_with("Mat_Sleeve"):
				var dup := bm.duplicate() as BaseMaterial3D
				if rid == "qinghe":
					dup.albedo_texture = null
					dup.albedo_color = Color("d8ede4")
					dup.roughness = 0.74
				elif rid == "zhuying":
					dup.albedo_texture = null
					dup.albedo_color = Color("242e33")
					dup.roughness = 0.68
				else:
					if has_skin and ResourceLoader.exists("res://assets/slice/arm_sleeve_forest.jpg"):
						dup.albedo_texture = load("res://assets/slice/arm_sleeve_forest.jpg")
						dup.albedo_color = Color(1.0, 1.0, 1.0)
					elif ResourceLoader.exists("res://assets/slice/arm_sleeve_shaoyu.jpg"):
						dup.albedo_texture = load("res://assets/slice/arm_sleeve_shaoyu.jpg")
						dup.albedo_color = Color(1.0, 1.0, 1.0)
					else:
						dup.albedo_color = Color("468490")
					dup.roughness = 0.78
				arms_mesh.set_surface_override_material(surf_idx, dup)
			elif mname.begins_with("Mat_Cuff"):
				var dup := bm.duplicate() as BaseMaterial3D
				if rid == "qinghe":
					dup.albedo_color = Color("287d5b")
				elif rid == "zhuying":
					dup.albedo_color = Color("20a49e")
				else:
					dup.albedo_color = Color("2d343d")
				dup.roughness = 0.66
				arms_mesh.set_surface_override_material(surf_idx, dup)
			elif mname.begins_with("Mat_Glove"):
				var dup := bm.duplicate() as BaseMaterial3D
				if rid == "qinghe":
					dup.albedo_color = Color("34423f")
				elif rid == "zhuying":
					dup.albedo_color = Color("1a2026")
				else:
					dup.albedo_color = Color("282e36")
				dup.roughness = 0.72
				arms_mesh.set_surface_override_material(surf_idx, dup)

func _setup_skinned_arms(has_skin: bool):
	var path := "res://assets/slice/fp_arms.glb"
	if not game.scene_cache.has(path):
		game.scene_cache[path] = load(path)
	arms_root = game.scene_cache[path].instantiate()
	arms_anchor.add_child(arms_root)

	var skels = arms_root.find_children("*", "Skeleton3D", true, false)
	if skels.size() > 0:
		arms_skeleton = skels[0] as Skeleton3D
		left_hand_bone = arms_skeleton.find_bone("hand.L")
		right_index_bones.clear()
		for bname in ["index_01.R", "index_02.R", "index_03.R"]:
			var bi := arms_skeleton.find_bone(bname)
			if bi >= 0:
				right_index_bones.append(bi)

	var meshes = arms_root.find_children("*", "MeshInstance3D", true, false)
	for m in meshes:
		var mi := m as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 1.5
		if arms_mesh == null:
			arms_mesh = mi

	refresh_ranger_sleeves()

	pose_cache.clear()
	var anim_players = arms_root.find_children("*", "AnimationPlayer", true, false)
	if anim_players.size() > 0 and is_instance_valid(arms_skeleton):
		var ap := anim_players[0] as AnimationPlayer
		ap.stop()
		for anim_name in ap.get_animation_list():
			var anim := ap.get_animation(anim_name)
			if anim == null:
				continue
			var bone_map := {}
			for t in anim.get_track_count():
				var tpath := anim.track_get_path(t)
				if tpath.get_subname_count() == 0:
					continue
				var bname := String(tpath.get_concatenated_subnames())
				var bidx := arms_skeleton.find_bone(bname)
				if bidx < 0:
					continue
				if not bone_map.has(bidx):
					bone_map[bidx] = {
						"pos": arms_skeleton.get_bone_rest(bidx).origin,
						"rot": arms_skeleton.get_bone_rest(bidx).basis.get_rotation_quaternion(),
					}
				var ttype := anim.track_get_type(t)
				if ttype == Animation.TYPE_POSITION_3D:
					bone_map[bidx]["pos"] = anim.position_track_interpolate(t, 0.0)
				elif ttype == Animation.TYPE_ROTATION_3D:
					bone_map[bidx]["rot"] = anim.rotation_track_interpolate(t, 0.0)
			pose_cache[String(anim_name)] = bone_map

	right_arm_rig = arms_root
	left_sleeve = arms_mesh
	left_hand_pivot = Node3D.new()
	add_child(left_hand_pivot)
	_apply_arm_pose(0.0, 0.0, 0.0)

func _blend_bone_maps(a: Dictionary, b: Dictionary, w: float) -> Dictionary:
	if w <= 0.0001 or b.is_empty():
		return a
	if w >= 0.9999 or a.is_empty():
		return b
	var out := {}
	for bidx in a.keys():
		var pa: Dictionary = a[bidx]
		if b.has(bidx):
			var pb: Dictionary = b[bidx]
			out[bidx] = {
				"pos": (pa["pos"] as Vector3).lerp(pb["pos"] as Vector3, w),
				"rot": (pa["rot"] as Quaternion).slerp(pb["rot"] as Quaternion, w),
			}
		else:
			out[bidx] = pa
	return out

func _apply_arm_pose(ads_w: float, dip: float, fire_w: float):
	if not is_instance_valid(arms_skeleton) or not pose_cache.has("pose_hip"):
		return
	var final_map: Dictionary
	if weapon_slot == 1 and pose_cache.has("pose_knife_idle"):
		var k_idle: Dictionary = pose_cache["pose_knife_idle"]
		final_map = k_idle
		if slash_left > 0.001:
			var t := clampf(1.0 - (slash_left / slash_duration), 0.0, 1.0)
			var w_name := "pose_knife_windup_a" if slash_combo == 0 else "pose_knife_windup_b"
			var s_name := "pose_knife_slash_a" if slash_combo == 0 else "pose_knife_slash_b"
			var k_wind: Dictionary = pose_cache.get(w_name, k_idle)
			var k_slash: Dictionary = pose_cache.get(s_name, k_idle)
			if t < 0.18:
				final_map = _blend_bone_maps(k_idle, k_wind, smoothstep(0.0, 0.18, t))
			elif t < 0.52:
				var u := clampf((t - 0.18) / 0.34, 0.0, 1.0)
				var snap := 1.0 - pow(1.0 - u, 2.6)
				final_map = _blend_bone_maps(k_wind, k_slash, snap)
			else:
				final_map = _blend_bone_maps(k_slash, k_idle, smoothstep(0.52, 1.0, t))
	else:
		var hip_map: Dictionary = pose_cache["pose_hip"]
		var ads_map: Dictionary = pose_cache.get("pose_ads", hip_map)
		var base_map := _blend_bone_maps(hip_map, ads_map, ads_w)

		final_map = base_map
		if dip > 0.002 and pose_cache.has("pose_reload_reach") and pose_cache.has("pose_reload_pull"):
			var reach_map: Dictionary = pose_cache["pose_reload_reach"]
			var pull_map: Dictionary = pose_cache["pose_reload_pull"]
			if dip < 0.28:
				final_map = _blend_bone_maps(base_map, reach_map, smoothstep(0.0, 0.28, dip))
			else:
				final_map = _blend_bone_maps(reach_map, pull_map, smoothstep(0.28, 1.0, dip))

	for bidx in final_map.keys():
		var entry: Dictionary = final_map[bidx]
		arms_skeleton.set_bone_pose_position(bidx, entry["pos"])
		arms_skeleton.set_bone_pose_rotation(bidx, entry["rot"])

	if (weapon_slot == 0 or weapon_slot == 2) and fire_w > 0.001 and pose_cache.has("pose_fire"):
		var fire_map: Dictionary = pose_cache["pose_fire"]
		for bidx in right_index_bones:
			if final_map.has(bidx) and fire_map.has(bidx):
				var r0: Quaternion = final_map[bidx]["rot"]
				var r1: Quaternion = fire_map[bidx]["rot"]
				arms_skeleton.set_bone_pose_rotation(bidx, r0.slerp(r1, fire_w))

	if left_hand_bone >= 0 and is_instance_valid(left_hand_pivot):
		var hand_in_skel := arms_skeleton.get_bone_global_pose(left_hand_bone).origin
		left_hand_pivot.position = gun_pivot.transform * (arms_anchor.transform * (arms_skeleton.transform * hand_in_skel))

func _build_reflex_optic():
	# Parented directly under gun_pivot -> rigidly locked to Picatinny rail during reload & recoil!
	optic_root = Node3D.new()
	optic_root.name = "ReflexOpticRoot"
	optic_root.position = Vector3(0.0, 0.212, 0.03)
	gun_pivot.add_child(optic_root)
	optic_housing = Node3D.new()
	optic_root.add_child(optic_housing)

	var upgraded = "red_dot" in game.rules.profile.owned
	var frame_color = Color("233833") if upgraded else Color("1d2328")
	var frame_mat = StandardMaterial3D.new()
	frame_mat.albedo_color = frame_color
	frame_mat.metallic = 0.78
	frame_mat.roughness = 0.28

	var base = game._mesh_box(optic_housing, Vector3(0, 0.0, 0), Vector3(0.036, 0.012, 0.075), frame_color)
	base.material_override = frame_mat
	base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side_x in [-0.019, 0.019]:
		var wall = game._mesh_box(optic_housing, Vector3(side_x, 0.022, 0), Vector3(0.004, 0.034, 0.056), frame_color)
		wall.material_override = frame_mat
		wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var top_hood = game._mesh_box(optic_housing, Vector3(0, 0.039, 0), Vector3(0.042, 0.004, 0.056), frame_color)
	top_hood.material_override = frame_mat
	top_hood.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var glass = MeshInstance3D.new()
	var quad = BoxMesh.new()
	quad.size = Vector3(0.034, 0.030, 0.002)
	glass.mesh = quad
	glass.position = Vector3(0, 0.022, -0.01)
	var glass_mat = StandardMaterial3D.new()
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.albedo_color = Color(0.28, 0.86, 0.80, 0.10)
	glass_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.material_override = glass_mat
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	optic_housing.add_child(glass)

	reticle_dot = MeshInstance3D.new()
	var dot_mesh = SphereMesh.new()
	dot_mesh.radius = 0.0024 if upgraded else 0.0030
	dot_mesh.height = dot_mesh.radius * 2.0
	reticle_dot.mesh = dot_mesh
	reticle_dot.position = Vector3(0, 0.022, -0.011)
	reticle_dot.material_override = game._material(Color("5cffd6") if upgraded else Color("ff5964"), true)
	reticle_dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	optic_root.add_child(reticle_dot)

func _build_slash_arc():
	slash_arc = MeshInstance3D.new()
	slash_arc.position = Vector3.ZERO
	var segs := 24
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var p0 := Vector3(0.28, 0.27, -0.15)
	var p1 := Vector3(-0.01, 0.15, -0.31)
	var p2 := Vector3(-0.35, -0.02, -0.16)
	var cam_eye := Vector3(0.0, 0.145, 0.35)
	for i in range(segs + 1):
		var u := float(i) / float(segs)
		var omt := 1.0 - u
		var p_out := omt * omt * p0 + 2.0 * omt * u * p1 + u * u * p2
		var tang := (2.0 * omt * (p1 - p0) + 2.0 * u * (p2 - p1)).normalized()
		var view_ray := (p_out - cam_eye).normalized()
		var inward := tang.cross(view_ray).normalized()
		var w_rib := 0.086 * pow(sin(u * PI), 0.82) + 0.006
		var p_in := p_out + inward * w_rib + Vector3(0.0, -0.01, 0.032) * sin(u * PI)
		verts.append(p_in)
		verts.append(p_out)
		uvs.append(Vector2(u, 0.0))
		uvs.append(Vector2(u, 1.0))
		if i < segs:
			var b := i * 2
			indices.append_array([b, b + 1, b + 3, b, b + 3, b + 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = indices
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	slash_arc.mesh = am
	slash_arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
uniform float sweep_head = 0.0;
uniform float opacity = 0.0;
void fragment() {
	float wake = smoothstep(sweep_head - 0.68, sweep_head, UV.x) * (1.0 - smoothstep(sweep_head, sweep_head + 0.045, UV.x));
	float outer_rim = pow(UV.y, 1.15);
	float edge_gleam = smoothstep(0.76, 1.0, UV.y);
	float tip_flash = smoothstep(sweep_head - 0.28, sweep_head, UV.x);
	vec3 ink_jade = vec3(0.14, 0.58, 0.52);
	vec3 celadon = vec3(0.48, 0.96, 0.82);
	vec3 gold = vec3(1.00, 0.93, 0.60);
	vec3 col = mix(ink_jade, celadon, outer_rim);
	col = mix(col, gold, clamp(edge_gleam * 0.65 + outer_rim * tip_flash * 0.82, 0.0, 1.0));
	ALBEDO = col;
	ALPHA = wake * (0.18 + 0.78 * outer_rim) * opacity;
}
"""
	slash_arc_mat = ShaderMaterial.new()
	slash_arc_mat.shader = sh
	am.surface_set_material(0, slash_arc_mat)
	slash_arc.hide()
	add_child(slash_arc)

func _eject_brass_shell():
	if DisplayServer.get_name() == "headless":
		return
	var stype := str(current_weapon_stats.get("shell_type", "brass_rifle"))
	var casing := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	if stype == "hull_12g":
		cm.top_radius = 0.0072
		cm.bottom_radius = 0.0076
		cm.height = 0.036
		casing.material_override = hull_12g_mat
	elif stype == "brass_smg":
		cm.top_radius = 0.0032
		cm.bottom_radius = 0.0034
		cm.height = 0.013
		casing.material_override = shell_mat
	else:
		cm.top_radius = 0.0034
		cm.bottom_radius = 0.0040
		cm.height = 0.022
		casing.material_override = shell_mat
	cm.radial_segments = 6
	casing.mesh = cm
	casing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	casing.position = eject_local + Vector3(0.010, 0.004, 0.0)
	casing.rotation = Vector3(0.3, 0.2, 1.2)
	add_child(casing)
	shell_casings.append({
		"node": casing,
		"vel": Vector3(randf_range(0.68, 1.08), randf_range(0.45, 0.78), randf_range(0.14, 0.34)),
		"spin": Vector3(randf_range(16.0, 28.0), randf_range(-20.0, 20.0), randf_range(18.0, 34.0)),
		"left": 0.48,
	})

func _spawn_barrel_smoke():
	if DisplayServer.get_name() == "headless":
		return
	var puff := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.014
	sm.height = 0.028
	puff.mesh = sm
	puff.material_override = smoke_mat
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	puff.position = muzzle_tip_local + Vector3(randf_range(-0.006, 0.006), 0.006, -0.015)
	gun_pivot.add_child(puff)
	smoke_wisps.append({
		"node": puff,
		"vel": Vector3(randf_range(-0.04, 0.04), randf_range(0.22, 0.38), randf_range(-0.18, -0.05)),
		"life": 0.42,
		"max_life": 0.42,
	})

func shot():
	shot_left = 0.055
	bolt_kick = 1.0
	inspect_left = 0.0
	barrel_heat = minf(1.0, barrel_heat + 0.28)
	var rv := float(current_weapon_stats.get("recoil_v", 0.021))
	var k_scale := clampf(rv / 0.021, 0.45, 2.2)
	recoil_z = minf(0.058, recoil_z + 0.024 * k_scale)
	recoil_rot_x = minf(0.15, recoil_rot_x + 0.046 * k_scale)
	recoil_roll_z = clampf(recoil_roll_z + randf_range(-0.028, 0.028) * k_scale, -0.06, 0.06)
	charm_vel.x += randf_range(-3.6, 3.6) * k_scale
	charm_vel.y += 8.6 * k_scale
	if is_instance_valid(flash):
		flash.rotation.z = randf_range(0.0, TAU)
	_eject_brass_shell()
	_spawn_barrel_smoke()

func _update_smoke(delta: float):
	barrel_heat = maxf(0.0, barrel_heat - delta * 0.45)
	for i in range(smoke_wisps.size() - 1, -1, -1):
		var sw: Dictionary = smoke_wisps[i]
		sw["life"] = float(sw["life"]) - delta
		var nd: MeshInstance3D = sw["node"]
		if float(sw["life"]) <= 0.0 or not is_instance_valid(nd):
			if is_instance_valid(nd):
				nd.queue_free()
			smoke_wisps.remove_at(i)
			continue
		nd.position += (sw["vel"] as Vector3) * delta
		var u := 1.0 - (float(sw["life"]) / maxf(0.01, float(sw["max_life"])))
		nd.scale = Vector3.ONE * (0.8 + u * 3.2)

func _update_live_laser():
	if not is_instance_valid(laser_beam) or not laser_beam.visible:
		if is_instance_valid(laser_dot):
			laser_dot.hide()
		return
	if not is_inside_tree() or get_world_3d() == null:
		return
	var socks: Dictionary = current_handles.get("sockets", {})
	var tac_sock: Node3D = socks.get("tactical", null)
	var start_local := (tac_sock.position if is_instance_valid(tac_sock) else Vector3(0.024, 0.158, -0.22)) + Vector3(0.014, 0.002, -0.042)
	var start_w := gun_pivot.to_global(start_local)
	var fwd_w := -gun_pivot.global_transform.basis.z.normalized()
	var end_w := start_w + fwd_w * 42.0
	var excl := [game.player.get_rid()] if is_instance_valid(game) and is_instance_valid(game.player) else []
	var q := PhysicsRayQueryParameters3D.create(start_w, end_w, 1 | 2 | 4, excl)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var dist := 42.0
	if not hit.is_empty():
		var hp: Vector3 = hit["position"]
		dist = clampf(start_w.distance_to(hp), 0.15, 42.0)
		if is_instance_valid(laser_dot):
			laser_dot.global_position = hp - fwd_w * 0.02
			laser_dot.show()
	else:
		if is_instance_valid(laser_dot):
			laser_dot.hide()
	laser_beam.position = start_local + Vector3(0.0, 0.0, -dist * 0.5)
	laser_beam.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	laser_beam.scale = Vector3(1.0, dist, 1.0)

func _update_shells(delta: float):
	for i in range(shell_casings.size() - 1, -1, -1):
		var sc: Dictionary = shell_casings[i]
		sc.left -= delta
		var nd: MeshInstance3D = sc.node
		if sc.left <= 0.0 or not is_instance_valid(nd):
			if is_instance_valid(nd):
				nd.queue_free()
			shell_casings.remove_at(i)
			continue
		sc.vel.y -= 4.8 * delta
		nd.position += sc.vel * delta
		nd.rotation += sc.spin * delta

func _update_charm_physics(delta: float, moving: float, reload_dip: float):
	if not is_instance_valid(charm_pendulum) or not is_instance_valid(charm_anchor) or not charm_anchor.visible:
		return
	var cur_yaw := global_rotation.y if is_inside_tree() else 0.0
	var yaw_vel := 0.0
	if prev_yaw_ready and delta > 0.0001:
		yaw_vel = clampf(wrapf(cur_yaw - prev_world_yaw, -PI, PI) / delta, -12.0, 12.0)
	prev_world_yaw = cur_yaw
	prev_yaw_ready = true

	# Spring-damper 2-axis pendulum responding to turning inertia, footstep bob, recoil & reload roll!
	# Clamp inward Z-swing (+0.16 max) so exterior left-side charm NEVER clips into receiver body!
	var stiffness := 34.0
	var damping := 5.8
	var target_x := clampf(-0.08 - reload_dip * 0.36 + yaw_vel * 0.060, -0.78, 0.14)
	var target_y := clampf(sin(elapsed * 7.5) * moving * 0.045, -0.35, 0.35)
	charm_vel.x += ((target_x - charm_angle.x) * stiffness - charm_vel.x * damping) * delta
	charm_vel.y += ((target_y - charm_angle.y) * stiffness - charm_vel.y * damping) * delta
	charm_angle.x = clampf(charm_angle.x + charm_vel.x * delta, -0.88, 0.16)
	charm_angle.y = clampf(charm_angle.y + charm_vel.y * delta, -0.74, 0.74)
	charm_pendulum.rotation = Vector3(charm_angle.y, 0.0, charm_angle.x)

func animate(delta: float, reload_progress: float, moving: float, aimed: bool):
	elapsed += delta
	shot_left = maxf(0, shot_left - delta)
	bolt_kick = maxf(0.0, bolt_kick - delta * 14.0)
	recoil_z = lerpf(recoil_z, 0.0, minf(delta * 20.0, 1.0))
	recoil_rot_x = lerpf(recoil_rot_x, 0.0, minf(delta * 18.0, 1.0))
	recoil_roll_z = lerpf(recoil_roll_z, 0.0, minf(delta * 16.0, 1.0))
	inspect_left = maxf(0.0, inspect_left - delta)
	slash_left = maxf(0, slash_left - delta)
	slam_left = maxf(0.0, slam_left - delta)
	_update_shells(delta)
	_update_smoke(delta)

	var is_gun := (weapon_slot == 0 or weapon_slot == 2)
	var firing := shot_left > 0 and is_gun and not scope_hidden
	if is_instance_valid(flash):
		flash.visible = firing
	var is_sup := bool(current_weapon_stats.get("suppressed", false))
	if is_instance_valid(light):
		light.light_energy = (0.35 if is_sup else 2.05) if firing else 0.0
	var ads_rate := 1.0 / maxf(0.08, float(current_weapon_stats.get("ads_time", 0.22)))
	aim_blend = move_toward(aim_blend, 1.0 if (aimed and is_gun) else 0.0, delta * ads_rate * 2.2)

	if is_gun:
		var reloading := reload_progress > 0.001
		var u := (1.0 - reload_progress) if reloading else 0.0
		var dip := sin(reload_progress * PI)
		var bolt_slap := 0.0
		if reloading and u > 0.74:
			bolt_slap = sin(clampf((u - 0.74) / 0.24, 0.0, 1.0) * PI)

		# Smooth [Y] 3D Weapon Inspect showcase tilt!
		var insp_rot := Vector3.ZERO
		var insp_pos := Vector3.ZERO
		if inspect_left > 0.0 and not aimed and not reloading:
			var it := 1.0 - (inspect_left / INSPECT_DURATION)
			var env := sin(clampf(it, 0.0, 1.0) * PI)
			insp_rot = Vector3(env * 0.16, sin(it * TAU) * 0.56 * env, sin(it * PI * 2.0) * 0.34 * env)
			insp_pos = Vector3(-0.075 * env, 0.032 * env, 0.055 * env)

		gun_pivot.rotation = Vector3(recoil_rot_x + dip * 0.075 - bolt_slap * 0.035, dip * 0.045, dip * -0.25 + recoil_roll_z) + insp_rot
		gun_pivot.position = Vector3(0.0, -bolt_slap * 0.006, recoil_z) + insp_pos

		# Reciprocating bolt carrier kicks backward on shot & locks back cleanly when magazine is empty!
		if is_instance_valid(bolt_carrier):
			var lock_back := 0.92 if (empty_lockback and not reloading) else 0.0
			var b_travel := maxf(maxf(bolt_kick, bolt_slap), lock_back) * 0.038
			bolt_carrier.position = bolt_base_pos + Vector3(0.0, 0.0, b_travel)

		# Realistic 3-phase magazine detach / swap / crisp seat (skip detach on tube-fed shotgun!)
		if is_instance_valid(magazine) and not bool(current_weapon_stats.get("shell_by_shell", false)):
			var mag_out := 0.0
			if reloading:
				if u < 0.30:
					mag_out = smoothstep(0.0, 0.30, u)
				elif u < 0.56:
					mag_out = 1.0
				elif u < 0.74:
					mag_out = 1.0 - smoothstep(0.56, 0.74, u)
				else:
					mag_out = 0.0
			magazine.position = mag_base_pos + Vector3(0.0, -mag_out * 0.16, mag_out * 0.055)
			magazine.rotation.x = -mag_out * 0.14

		var fire_w := clampf(shot_left / 0.055, 0.0, 1.0)
		_apply_arm_pose(aim_blend, dip, fire_w)
		_update_charm_physics(delta, moving, dip)
		_update_live_laser()

		var sway_m := float(current_weapon_stats.get("sway_amp", 0.0022)) / 0.0022
		var breath_x := sin(elapsed * 1.45) * (0.00035 if aimed else 0.0011) * sway_m
		var breath_y := cos(elapsed * 2.15) * (0.00035 if aimed else 0.0012) * sway_m
		position.x = sin(elapsed * 7.5) * moving * (0.0006 if aimed else 0.0036) + breath_x
		position.y = absf(sin(elapsed * 7.5)) * moving * (0.0005 if aimed else 0.0026) + breath_y
		position.z = 0.0
		rotation = rotation.lerp(Vector3.ZERO, minf(delta * 18.0, 1.0))
	else:
		gun_pivot.rotation = Vector3.ZERO
		gun_pivot.position = Vector3.ZERO
		_apply_arm_pose(0.0, 0.0, 0.0)
		var raw_t := clampf(1.0 - (slash_left / slash_duration), 0.0, 1.0) if slash_left > 0.0 else 0.0
		var cleave_env := sin(clampf((raw_t - 0.12) / 0.56, 0.0, 1.0) * PI) if slash_left > 0.0 else 0.0
		var dir_sign := -1.0 if slash_combo == 0 else 1.0
		position.x = sin(elapsed * 8.2) * moving * 0.0040 + dir_sign * cleave_env * 0.016
		position.y = absf(sin(elapsed * 8.2)) * moving * 0.0032 - cleave_env * 0.008
		position.z = -cleave_env * 0.015
		rotation = Vector3(-cleave_env * 0.032, dir_sign * cleave_env * 0.048, -dir_sign * cleave_env * 0.036)

		if is_instance_valid(slash_arc):
			if slash_left > 0.0 and raw_t >= 0.14 and raw_t <= 0.64:
				var arc_u := clampf((raw_t - 0.14) / 0.38, 0.0, 1.04)
				var arc_alpha := sin(clampf((raw_t - 0.14) / 0.50, 0.0, 1.0) * PI)
				slash_arc.scale.x = 1.0 if slash_combo == 0 else -1.0
				slash_arc.rotation.z = 0.0
				slash_arc_mat.set_shader_parameter("sweep_head", arc_u)
				slash_arc_mat.set_shader_parameter("opacity", arc_alpha * 0.92)
				slash_arc.show()
			else:
				slash_arc.hide()

	if slam_left > 0.0:
		# Compact downward seismic punch impulse keeping shoulder joints strictly behind camera lens!
		var st := clampf(1.0 - (slam_left / SLAM_DURATION), 0.0, 1.0)
		var slam_y := 0.0
		var slam_z := 0.0
		var slam_rx := 0.0
		var slam_rz := 0.0
		if st < 0.22:
			var u1 := smoothstep(0.0, 0.22, st)
			slam_y = 0.028 * u1
			slam_z = 0.018 * u1
			slam_rx = 0.11 * u1
			slam_rz = 0.08 * u1
		elif st < 0.54:
			var u2 := clampf((st - 0.22) / 0.32, 0.0, 1.0)
			var punch := 1.0 - pow(1.0 - u2, 2.5)
			slam_y = lerpf(0.028, -0.072, punch)
			slam_z = lerpf(0.018, 0.032, punch)
			slam_rx = lerpf(0.11, -0.22, punch)
			slam_rz = lerpf(0.08, -0.09, punch)
		else:
			var u3 := smoothstep(0.54, 1.0, st)
			slam_y = lerpf(-0.072, 0.0, u3)
			slam_z = lerpf(0.032, 0.0, u3)
			slam_rx = lerpf(-0.22, 0.0, u3)
			slam_rz = lerpf(-0.09, 0.0, u3)
		position += Vector3(0.0, slam_y, slam_z)
		rotation += Vector3(slam_rx, 0.0, slam_rz)
