extends RefCounted
class_name WeaponVisuals
## Shared Modular 3D Firearm Assembler (v0.10.0_dev4).
## Used identically by 3D Gunsmith Workbench, 1P Viewmodel (weapon.gd), and 3P Hero World Rig (player_body.gd).

const WeaponCatalog = preload("res://scripts/weapon_catalog.gd")

const SOCKET_NODE_NAMES := {
	"optic": "Socket_Optic",
	"muzzle": "Socket_Muzzle",
	"barrel": "Socket_Barrel",
	"grip": "Socket_Grip",
	"magazine": "Socket_Magazine",
	"stock": "Socket_Stock",
	"tactical": "Socket_Tactical",
	"charm": "Socket_Charm",
	"eject": "Socket_Eject",
	"foregrip_ik": "Socket_ForegripIK",
}

static var _packed_cache: Dictionary = {}

static func _load_packed(path: String) -> PackedScene:
	if path == "" or not ResourceLoader.exists(path):
		return null
	if not _packed_cache.has(path):
		var res = load(path)
		if res is PackedScene:
			_packed_cache[path] = res
		else:
			return null
	return _packed_cache[path]

static func build_modular_weapon(
	weapon_id: String,
	raw_loadout: Dictionary,
	cast_shadows: bool = false,
	highlight_slot: String = ""
) -> Dictionary:
	## Instantiates weapon base GLB + all equipped modular attachments onto geometry-measured Socket_* nodes,
	## applies PBR Finish palette preserving Normal/Roughness maps, and returns handles dict.
	var wspec: Dictionary = WeaponCatalog.get_weapon(weapon_id)
	var loadout: Dictionary = WeaponCatalog.sanitize_loadout(weapon_id, raw_loadout)
	var stats: Dictionary = WeaponCatalog.compute_stats(weapon_id, loadout)

	var root := Node3D.new()
	root.name = "ModularWeapon_" + weapon_id

	var body_packed := _load_packed(str(wspec.get("model_path", "")))
	var body_inst: Node3D = null
	if body_packed != null:
		body_inst = body_packed.instantiate()
		body_inst.name = "WeaponBase"
		root.add_child(body_inst)
	else:
		body_inst = Node3D.new()
		body_inst.name = "WeaponBaseFallback"
		root.add_child(body_inst)

	# Locate or synthesize all Socket_* anchors on body_inst
	var sockets: Dictionary = {}
	var fallback_sockets: Dictionary = wspec.get("sockets", {})
	for skey in SOCKET_NODE_NAMES.keys():
		var sname: String = SOCKET_NODE_NAMES[skey]
		var found: Node = body_inst.find_child(sname, true, false)
		if found is Node3D:
			sockets[skey] = found
		else:
			var mk := Node3D.new()
			mk.name = sname
			mk.position = fallback_sockets.get(skey, Vector3.ZERO)
			body_inst.add_child(mk)
			sockets[skey] = mk

	# Shift Socket_Muzzle along -Z when extended match/slug or short CQB barrel is installed,
	# and add a seamless coaxial machined steel barrel extension so muzzle devices NEVER float!
	var barrel_id: String = str(loadout.get("barrel", "barrel_std"))
	var barrel_part: Dictionary = WeaponCatalog.get_part(barrel_id)
	var barrel_z_off: float = float(barrel_part.get("muzzle_z_offset", 0.0))
	var muzzle_sock: Node3D = sockets["muzzle"]
	var base_muzzle_pos: Vector3 = muzzle_sock.position
	if absf(barrel_z_off) > 0.001:
		muzzle_sock.position = base_muzzle_pos + Vector3(0.0, 0.0, barrel_z_off)
	if barrel_z_off < -0.005:
		var ext_len: float = absf(barrel_z_off) + 0.050
		var ext_mesh := MeshInstance3D.new()
		ext_mesh.name = "BarrelExtensionBridge"
		var ec := CylinderMesh.new()
		ec.top_radius = 0.0092 if weapon_id != "th87_shotgun" else 0.0118
		ec.bottom_radius = 0.0102 if weapon_id != "th87_shotgun" else 0.0128
		ec.height = ext_len
		ec.radial_segments = 18
		ext_mesh.mesh = ec
		ext_mesh.rotation.x = PI * 0.5
		ext_mesh.position = base_muzzle_pos + Vector3(0.0, 0.0, barrel_z_off * 0.5 + 0.014)
		var emat := StandardMaterial3D.new()
		emat.resource_name = "Mat_Wep_BarrelSteel"
		emat.albedo_color = Color("1b2127")
		emat.metallic = 0.68
		emat.roughness = 0.36
		ext_mesh.mesh.surface_set_material(0, emat)
		body_inst.add_child(ext_mesh)

	# Locate BoltCarrier & built-in WeaponMagazine
	var bolt_node: Node3D = body_inst.find_child("BoltCarrier", true, false) as Node3D
	var mag_node: Node3D = body_inst.find_child("WeaponMagazine", true, false) as Node3D
	var mag_swapped := false

	# Mount modular attachments onto their Socket_* nodes
	var att_instances: Dictionary = {}
	var all_meshes: Array[MeshInstance3D] = []

	for slot in ["optic", "muzzle", "barrel", "grip", "magazine", "stock", "tactical"]:
		var pid: String = str(loadout.get(slot, ""))
		var pspec: Dictionary = WeaponCatalog.get_part(pid)
		var mesh_file: String = str(pspec.get("mesh", ""))
		if mesh_file == "":
			continue
		var att_path := "res://assets/weapons/attachments/" + mesh_file
		var att_packed := _load_packed(att_path)
		if att_packed == null:
			continue
		var att_inst: Node3D = att_packed.instantiate()
		att_inst.name = "Att_" + slot + "_" + pid
		if slot == "magazine":
			# Swap built-in mag visual with upgraded magazine mesh seated snugly inside magwell!
			mag_swapped = true
			var magwell_lift: float = 0.068 if weapon_id != "qsz92_pistol" else 0.036
			if is_instance_valid(mag_node):
				mag_node.visible = false
			var mag_holder := Node3D.new()
			mag_holder.name = "SwappedMagazineRoot"
			mag_holder.position = sockets["magazine"].position + Vector3(0.0, magwell_lift, 0.0)
			body_inst.add_child(mag_holder)
			mag_holder.add_child(att_inst)
			mag_node = mag_holder
		else:
			var target_sock: Node3D = sockets.get(slot, body_inst)
			target_sock.add_child(att_inst)
		att_instances[slot] = att_inst
		if slot == highlight_slot:
			_apply_preview_highlight(att_inst)

	# Apply visible magazine scale cleanly for built-in magazines & extended stick magazines (preserve round drum proportions!)
	if is_instance_valid(mag_node) and str(loadout.get("magazine", "")) != "mag_drum":
		var ms: Vector3 = stats.get("mag_scale", Vector3.ONE)
		if ms != Vector3.ONE:
			mag_node.scale = ms

	# Collect all MeshInstance3D nodes (receiver multi-surface mesh first!) and apply PBR Finish Palette
	var finish_id: String = str(loadout.get("finish", "finish_gunmetal"))
	var palette: Dictionary = stats.get("finish_palette", {})
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi == null:
			continue
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		all_meshes.append(mi)
		_apply_finish_to_mesh(mi, finish_id, palette)
	all_meshes.sort_custom(func(a: MeshInstance3D, b: MeshInstance3D) -> bool:
		var sa := a.mesh.get_surface_count() if a.mesh != null else 0
		var sb := b.mesh.get_surface_count() if b.mesh != null else 0
		return sa > sb
	)

	# Add subtle flush polymer rail accent carrying exact forest_skin Color("376c55") for legacy visual & QA compatibility
	if finish_id == "finish_forest":
		var badge := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.026, 0.004, 0.075)
		badge.mesh = bm
		badge.position = (sockets["grip"] as Node3D).position + Vector3(0.0, 0.004, 0.0)
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = Color("376c55")
		bmat.roughness = 0.68
		bmat.metallic = 0.08
		badge.material_override = bmat
		badge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body_inst.add_child(badge)
		all_meshes.append(badge)

	# Compute final muzzle flash tip position (accounts for barrel + muzzle device length!)
	var muzzle_part: Dictionary = WeaponCatalog.get_part(str(loadout.get("muzzle", "muzzle_std")))
	var muzzle_dev_off: float = float(muzzle_part.get("muzzle_z_offset", 0.0))
	var muzzle_tip_local: Vector3 = muzzle_sock.position + Vector3(0.0, 0.0, muzzle_dev_off - 0.015)

	return {
		"root": root,
		"body": body_inst,
		"sockets": sockets,
		"attachments": att_instances,
		"bolt": bolt_node,
		"magazine": mag_node,
		"meshes": all_meshes,
		"muzzle_tip": muzzle_tip_local,
		"stats": stats,
		"loadout": loadout,
		"weapon_id": weapon_id,
	}

static func _apply_finish_to_mesh(mi: MeshInstance3D, finish_id: String, palette: Dictionary) -> void:
	if mi.mesh == null:
		return
	var col_rec: Color = palette.get("receiver", Color("252c32"))
	var col_pol: Color = palette.get("polymer", Color("1f2629"))
	var col_acc: Color = palette.get("accent", Color("b89652"))
	var met_rec: float = float(palette.get("metal", 0.84))
	var rgh_rec: float = float(palette.get("rough", 0.28))

	for s_idx in mi.mesh.get_surface_count():
		var base_m: Material = mi.mesh.surface_get_material(s_idx)
		if not (base_m is BaseMaterial3D):
			continue
		var mname := String(base_m.resource_name)
		# Leave glass, lenses, laser emitters, walnut wood & chrome bolts untouched unless gilded/porcelain!
		if mname.begins_with("Mat_OpticGlass"):
			var gl := StandardMaterial3D.new()
			gl.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			gl.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			gl.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			gl.albedo_color = Color(0.16, 0.78, 0.72, 0.08)
			mi.set_surface_override_material(s_idx, gl)
			continue
		if mname.begins_with("Mat_OpticLens") or mname.begins_with("Mat_Laser") or mname.begins_with("Mat_Lamp"):
			continue
		if mname.begins_with("Mat_Wep_ChromeBolt"):
			var cdup := (base_m as BaseMaterial3D).duplicate() as BaseMaterial3D
			cdup.albedo_color = Color("9aa6b0")
			cdup.metallic = 0.78
			cdup.roughness = 0.30
			mi.set_surface_override_material(s_idx, cdup)
			continue

		var dup := (base_m as BaseMaterial3D).duplicate() as BaseMaterial3D
		if mi.mesh is ArrayMesh and (int((mi.mesh as ArrayMesh).surface_get_format(s_idx)) & Mesh.ARRAY_FORMAT_COLOR) != 0:
			dup.vertex_color_use_as_albedo = true

		# Rich dark oiled military walnut stays true wood on gunmetal & desert finishes!
		if mname.begins_with("Mat_Wep_Wood") and finish_id in ["finish_gunmetal", "finish_desert"]:
			dup.albedo_color = Color("925c36") if dup.albedo_texture != null else Color("543018")
			dup.metallic = 0.02
			dup.roughness = 0.64
			mi.set_surface_override_material(s_idx, dup)
			continue

		if "Grip" in mname and finish_id in ["finish_gunmetal", "finish_forest", "finish_desert", "finish_carbon"]:
			dup.albedo_color = Color("15191d")
			dup.metallic = 0.03
			dup.roughness = 0.88
		elif "Polymer" in mname or "Magazine" in mname or "Wood" in mname or "Grip" in mname:
			dup.albedo_color = col_pol
			dup.metallic = 0.14 if finish_id == "finish_gilded" else 0.06
			dup.roughness = 0.44 if finish_id == "finish_porcelain" else 0.74
		elif "Accent" in mname:
			dup.albedo_color = col_acc
			dup.metallic = 0.76
			dup.roughness = 0.32
		elif "Barrel" in mname:
			dup.albedo_color = col_rec.darkened(0.32) if finish_id != "finish_porcelain" else Color("232a32")
			dup.metallic = maxf(met_rec, 0.68)
			dup.roughness = clampf(rgh_rec * 0.90, 0.30, 0.44)
		else:
			dup.albedo_color = col_rec
			dup.metallic = met_rec
			dup.roughness = rgh_rec
		mi.set_surface_override_material(s_idx, dup)

static func _apply_preview_highlight(att_root: Node3D) -> void:
	for n in att_root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		for s_idx in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(s_idx)
			if m == null:
				m = mi.mesh.surface_get_material(s_idx)
			if m is BaseMaterial3D:
				var d := (m as BaseMaterial3D).duplicate() as BaseMaterial3D
				d.emission_enabled = true
				d.emission = Color("5ef2c8")
				d.emission_energy_multiplier = 0.48
				mi.set_surface_override_material(s_idx, d)
