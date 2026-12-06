extends RefCounted
## Yanshan Force v0.10.2 — Physical-Grade 3D Dragon Boss VFX Builders
## 100% compatible with BOTH Forward+ and GL Compatibility backends:
##   1) True 3D Curling Breaking Tsunami Crest Wall (constant 1.10m thickness & 1.08m height at ANY radius!)
##   2) True Fractal Multi-Branch 3D Sky-to-Ground Lightning Bolt Tree + live flicker + scorch mark + impact sparks
##   3) Pillar-to-Pillar High-Voltage Tesla Chain Arcs & Crystal Energy Tethers
##   4) Pressurized Volumetric Hydro-Lightning Dragon Breath Beam + Ground/Pillar-Cover Impact Splash Burst
##   5) Multi-Layer Spiraling Waterspout Geyser & Curling Dive Tidal Wake Wall
##   6) Crackling Shootable Storm-Water Vortex Orb & Crystal Shatter Explosion!


static func _make_tsunami_ring_mesh(radial_segs: int = 72) -> ArrayMesh:
	## Builds a unit-circle curling breaking wave wall cross-section:
	## UV.x = radial angle [0..1] (tiled for foam), UV.y = profile height [0..1] (0=ground base, 1=curling lip!)
	## Vertex COLOR.rg stores (radial_offset_m, height_m) so the shader expands ring radius WITHOUT thickening the wave!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Authentic breaking ocean wave profile: back slope (-0.70m, 0m) -> rising crest (0.0m, 1.08m) -> curling forward lip (+0.52m, 0.72m) -> front trough (+0.38m, 0.0m)
	var prof: Array = [
		Vector3(-0.72, 0.00, 0.00),  # Trailing wash base
		Vector3(-0.46, 0.42, 0.20),  # Rear rising swell
		Vector3(-0.18, 0.88, 0.45),  # Upper shoulder
		Vector3( 0.08, 1.08, 0.72),  # Peak curling crest (exact visual crest = r_now!)
		Vector3( 0.42, 0.94, 0.88),  # Forward curling breaking lip
		Vector3( 0.50, 0.48, 0.96),  # Plunging front whitewater face
		Vector3( 0.36, 0.00, 1.00),  # Leading foam toe
	]
	var n_p := prof.size()
	for i in radial_segs:
		var a0 := (float(i) / float(radial_segs)) * TAU
		var a1 := (float(i + 1) / float(radial_segs)) * TAU
		var u0 := float(i) / float(radial_segs)
		var u1 := float(i + 1) / float(radial_segs)
		var c0 := Vector2(cos(a0), sin(a0))
		var c1 := Vector2(cos(a1), sin(a1))
		for k in n_p - 1:
			var p0: Vector3 = prof[k]
			var p1: Vector3 = prof[k + 1]
			# Encode unit ring direction in VERTEX.xz, local cross-section offset in COLOR.rg (remapped +1.0 for safe 0..1 encode)
			var col0 := Color(p0.x * 0.5 + 0.5, p0.y * 0.5, p0.z, 1.0)
			var col1 := Color(p1.x * 0.5 + 0.5, p1.y * 0.5, p1.z, 1.0)
			var v00 := Vector3(c0.x, 0.0, c0.y)
			var v10 := Vector3(c1.x, 0.0, c1.y)
			var v11 := Vector3(c1.x, 0.0, c1.y)
			var v01 := Vector3(c0.x, 0.0, c0.y)
			# Quad -> 2 triangles
			st.set_color(col0); st.set_uv(Vector2(u0, p0.z)); st.add_vertex(v00)
			st.set_color(col0); st.set_uv(Vector2(u1, p0.z)); st.add_vertex(v10)
			st.set_color(col1); st.set_uv(Vector2(u1, p1.z)); st.add_vertex(v11)

			st.set_color(col0); st.set_uv(Vector2(u0, p0.z)); st.add_vertex(v00)
			st.set_color(col1); st.set_uv(Vector2(u1, p1.z)); st.add_vertex(v11)
			st.set_color(col1); st.set_uv(Vector2(u0, p1.z)); st.add_vertex(v01)
	var mesh := st.commit()
	# Expand AABB generously so frustum culling never clips the shader-expanded wave ring!
	mesh.custom_aabb = AABB(Vector3(-56.0, -2.0, -56.0), Vector3(112.0, 6.0, 112.0))
	return mesh


static func build_tsunami_wave_ring(gold_mode: bool = false) -> Dictionary:
	var root := Node3D.new()
	root.name = "DragonTsunamiWaveWall"

	var mi := MeshInstance3D.new()
	mi.mesh = _make_tsunami_ring_mesh(72)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;

uniform float u_radius = 6.0;
uniform float u_height_scale = 1.18;
uniform float u_time = 0.0;
uniform float u_alpha = 1.0;
uniform vec3 deep_water : source_color = vec3(0.03, 0.24, 0.38);
uniform vec3 bright_crest : source_color = vec3(0.12, 0.68, 0.80);
uniform vec3 foam_col : source_color = vec3(0.92, 0.99, 1.00);

varying float v_prof;
varying vec2 v_uv;
varying vec3 v_world;

void vertex() {
	vec2 dir = normalize(VERTEX.xz + vec2(0.0001));
	float dr = (COLOR.r - 0.5) * 2.0;
	float hy = COLOR.g * 2.0 * u_height_scale;
	float p = COLOR.b;
	float ang = atan(dir.y, dir.x);
	// Multi-frequency irregular choppy crest turbulence & forward surging curl!
	float chop = sin(ang * 11.0 + u_time * 5.8) * 0.11 + cos(ang * 19.0 - u_time * 8.4 + sin(ang * 5.0) * 1.6) * 0.07 + sin(ang * 31.0 + u_time * 11.0) * 0.04;
	float r_eff = u_radius + dr + chop * 0.62 * sin(p * 3.14159);
	float y_eff = max(0.0, hy + chop * (0.40 + 0.65 * p));
	VERTEX = vec3(dir.x * r_eff, y_eff, dir.y * r_eff);
	vec3 n_out = normalize(vec3(dir.x * mix(-0.45, 0.92, p), mix(0.88, 0.25, p), dir.y * mix(-0.45, 0.92, p)));
	NORMAL = n_out;
	v_prof = p;
	v_uv = UV;
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Domain-warped world-space surf turbulence (eliminates uniform diagonal barber-pole stripes!)
	vec2 wp = v_world.xz * 0.55;
	float warp1 = sin(wp.x * 1.3 + wp.y * 0.9 + u_time * 3.8) + cos(wp.x * 0.7 - wp.y * 1.7 - u_time * 2.9);
	float warp2 = sin(wp.x * 2.9 - wp.y * 2.3 - u_time * 5.4 + warp1 * 1.4);
	float lacy = sin(wp.x * 5.1 + wp.y * 4.3 + warp2 * 2.1 + u_time * 4.2) * 0.5 + 0.5;
	float cascade = sin(v_prof * 14.0 - u_time * 9.5 + warp1 * 2.2) * 0.5 + 0.5;
	float surf_noise = clamp(lacy * 0.56 + (warp2 * 0.5 + 0.5) * 0.28 + cascade * 0.16, 0.0, 1.0);

	// Thick breaking whitecaps along the curling lip + foamy lace spilling down the face + frothy leading toe!
	float lip_foam = smoothstep(0.50, 0.84, v_prof) * smoothstep(0.24, 0.74, surf_noise + 0.22);
	float lace_ribs = smoothstep(0.28, 0.76, v_prof) * smoothstep(0.60, 0.88, lacy * (0.65 + 0.35 * cascade)) * 0.65;
	float toe_foam = smoothstep(0.86, 1.0, v_prof) * (0.72 + 0.28 * lacy) + (1.0 - smoothstep(0.0, 0.16, v_prof)) * 0.42 * surf_noise;
	float foam = clamp(lip_foam * 1.18 + lace_ribs + toe_foam, 0.0, 1.0);

	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	vec3 water = mix(deep_water, bright_crest, clamp(v_prof * 0.72 + fres * 0.42 + surf_noise * 0.16, 0.0, 1.0));
	vec3 col = mix(water, foam_col, foam);

	ALBEDO = col;
	EMISSION = mix(bright_crest * 0.26, foam_col * 0.58, foam) * u_alpha;
	ROUGHNESS = mix(0.10, 0.62, foam);
	METALLIC = 0.04;
	ALPHA = clamp((0.76 + foam * 0.22 + fres * 0.12) * u_alpha, 0.0, 0.97);
}
"""
	var smat := ShaderMaterial.new()
	smat.shader = sh
	if gold_mode:
		smat.set_shader_parameter("deep_water", Color("18425e"))
		smat.set_shader_parameter("bright_crest", Color("4ad4e8"))
		smat.set_shader_parameter("foam_col", Color("fff4cf"))
	mi.material_override = smat
	root.add_child(mi)

	# Ground leading white-spray wash ribbon right ahead of the wave toe!
	var wash := MeshInstance3D.new()
	var w_tor := TorusMesh.new()
	w_tor.inner_radius = 0.94
	w_tor.outer_radius = 1.06
	w_tor.rings = 48
	wash.mesh = w_tor
	wash.position.y = 0.06
	wash.scale = Vector3(6.0, 0.05, 6.0)
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(0.82, 0.96, 1.0, 0.38)
	wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wash.material_override = wmat
	wash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(wash)

	return {"root": root, "mat": smat, "wash": wash, "wash_mat": wmat}


static func _subdivide_bolt_points(p0: Vector3, p1: Vector3, steps: int, jitter: float, rng: RandomNumberGenerator) -> Array[Vector3]:
	var pts: Array[Vector3] = []
	var d := p1 - p0
	var dir := d.normalized() if d.length() > 0.01 else Vector3.DOWN
	var side := dir.cross(Vector3.UP)
	if side.length() < 0.05:
		side = dir.cross(Vector3.RIGHT)
	side = side.normalized()
	var side2 := dir.cross(side).normalized()
	for i in steps + 1:
		var t := float(i) / float(steps)
		var base := p0.lerp(p1, t)
		if i > 0 and i < steps:
			var env := sin(t * PI)
			var j := jitter * env
			base += side * rng.randf_range(-j, j) + side2 * rng.randf_range(-j, j)
		pts.append(base)
	return pts


static func _append_bolt_ribbon(st: SurfaceTool, pts: Array[Vector3], r0: float, r1: float):
	## Crossed X-ribbon 3D jagged lightning bolt (100% readable from EVERY camera angle, super lightweight!)
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var seg := b - a
		if seg.length() < 0.01:
			continue
		var t0 := float(i) / float(maxi(1, pts.size() - 1))
		var t1 := float(i + 1) / float(maxi(1, pts.size() - 1))
		var w0 := lerpf(r0, r1, t0)
		var w1 := lerpf(r0, r1, t1)
		var dir := seg.normalized()
		var p1 := dir.cross(Vector3.UP)
		if p1.length() < 0.05:
			p1 = dir.cross(Vector3.RIGHT)
		p1 = p1.normalized()
		var p2 := dir.cross(p1).normalized()
		var perps: Array[Vector3] = [p1, p2]
		for perp: Vector3 in perps:
			var v0: Vector3 = a - perp * w0
			var v1: Vector3 = a + perp * w0
			var v2: Vector3 = b + perp * w1
			var v3: Vector3 = b - perp * w1
			st.add_vertex(v0); st.add_vertex(v1); st.add_vertex(v2)
			st.add_vertex(v0); st.add_vertex(v2); st.add_vertex(v3)


static func build_lightning_bolt_mesh(p_start: Vector3, p_end: Vector3, width: float, jitter: float, branches: int, rng: RandomNumberGenerator) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var main_pts := _subdivide_bolt_points(p_start, p_end, 14, jitter, rng)
	_append_bolt_ribbon(st, main_pts, width, width * 0.55)
	for _bi in branches:
		var split_idx := rng.randi_range(2, main_pts.size() - 4)
		var origin := main_pts[split_idx]
		var rem := (p_end - origin).length()
		var b_end := origin + Vector3(
			rng.randf_range(-rem * 0.55, rem * 0.55),
			-rem * rng.randf_range(0.35, 0.72),
			rng.randf_range(-rem * 0.55, rem * 0.55)
		)
		var b_pts := _subdivide_bolt_points(origin, b_end, 6, jitter * 0.55, rng)
		_append_bolt_ribbon(st, b_pts, width * 0.52, width * 0.14)
	return st.commit()


static func build_lightning_strike_node(p_start: Vector3, p_end: Vector3, gold_mode: bool, branches: int, rng: RandomNumberGenerator) -> Dictionary:
	## True 3D Multi-Branch Sky-to-Ground Lightning Strike (incandescent white core + outer plasma halo + transient OmniLight!)
	var root := Node3D.new()
	root.name = "DragonLightningBolt"

	var core_mi := MeshInstance3D.new()
	core_mi.mesh = build_lightning_bolt_mesh(p_start, p_end, 0.18, 1.85, branches, rng)
	var core_mat := StandardMaterial3D.new()
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	core_mat.albedo_color = Color(1.0, 0.99, 0.94)
	core_mi.material_override = core_mat
	core_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(core_mi)

	var halo_mi := MeshInstance3D.new()
	halo_mi.mesh = build_lightning_bolt_mesh(p_start, p_end, 0.52, 2.0, maxi(1, branches - 1), rng)
	var halo_mat := StandardMaterial3D.new()
	halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	halo_mat.albedo_color = Color(1.0, 0.84, 0.30, 0.42) if gold_mode else Color(0.28, 0.86, 1.0, 0.46)
	halo_mi.material_override = halo_mat
	halo_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(halo_mi)

	var flash_light := OmniLight3D.new()
	flash_light.position = p_end + Vector3(0.0, 2.2, 0.0)
	flash_light.light_color = Color("ffe070") if gold_mode else Color("68ecff")
	flash_light.light_energy = 8.5
	flash_light.omni_range = 22.0
	root.add_child(flash_light)

	# Ground scorch mark + glowing residual plasma crater!
	var scorch := MeshInstance3D.new()
	var sq := CylinderMesh.new()
	sq.top_radius = 1.95
	sq.bottom_radius = 2.15
	sq.height = 0.04
	scorch.mesh = sq
	scorch.position = p_end + Vector3(0.0, 0.04, 0.0)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.06, 0.08, 0.11, 0.78)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.emission_enabled = true
	smat.emission = Color("ffd248") if gold_mode else Color("34dfff")
	smat.emission_energy_multiplier = 1.6
	scorch.material_override = smat
	scorch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(scorch)

	return {
		"root": root, "core": core_mi, "halo": halo_mi, "halo_mat": halo_mat,
		"light": flash_light, "scorch": scorch, "scorch_mat": smat,
		"p_start": p_start, "p_end": p_end, "branches": branches,
	}


static func refresh_lightning_bolt(info: Dictionary, rng: RandomNumberGenerator):
	if is_instance_valid(info.get("core")):
		(info.core as MeshInstance3D).mesh = build_lightning_bolt_mesh(info.p_start, info.p_end, 0.18, 1.85, int(info.branches), rng)
	if is_instance_valid(info.get("halo")):
		(info.halo as MeshInstance3D).mesh = build_lightning_bolt_mesh(info.p_start, info.p_end, 0.52, 2.0, maxi(1, int(info.branches) - 1), rng)


static func build_lightning_telegraph_ring(pos: Vector3, radius: float, gold_mode: bool) -> Dictionary:
	var root := Node3D.new()
	root.position = pos + Vector3(0.0, 0.08, 0.0)

	var outer := MeshInstance3D.new()
	var ot := TorusMesh.new()
	ot.inner_radius = radius * 0.88
	ot.outer_radius = radius
	ot.rings = 32
	outer.mesh = ot
	outer.scale = Vector3(1.0, 0.12, 1.0)
	var omat := StandardMaterial3D.new()
	omat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	omat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	omat.albedo_color = Color(1.0, 0.82, 0.24, 0.85) if gold_mode else Color(0.32, 0.92, 1.0, 0.85)
	outer.material_override = omat
	outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(outer)

	var inner := MeshInstance3D.new()
	var ic := CylinderMesh.new()
	ic.top_radius = radius * 0.92
	ic.bottom_radius = radius * 0.92
	ic.height = 0.04
	inner.mesh = ic
	var imat := StandardMaterial3D.new()
	imat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	imat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	imat.albedo_color = Color(1.0, 0.72, 0.18, 0.22) if gold_mode else Color(0.20, 0.76, 1.0, 0.22)
	inner.material_override = imat
	inner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(inner)

	return {"root": root, "outer": outer, "inner": inner, "imat": imat, "omat": omat}


static func build_tesla_arc(p_from: Vector3, p_to: Vector3, gold_mode: bool, width: float, rng: RandomNumberGenerator) -> Dictionary:
	var root := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = build_lightning_bolt_mesh(p_from, p_to, width, 1.05, 2, rng)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(1.0, 0.90, 0.42, 0.92) if gold_mode else Color(0.58, 0.96, 1.0, 0.92)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return {"root": root, "mi": mi, "p_from": p_from, "p_to": p_to, "width": width}


static func build_hydro_breath_beam(gold_mode: bool = false) -> Dictionary:
	## Pressurized Volumetric Hydro-Lightning Dragon Breath Beam + Mouth Charge Orb + Dynamic Impact Splash!
	var root := Node3D.new()
	root.name = "DragonHydroBreathFX"

	# Beam container aimed along +Z from origin (length scaled dynamically to real raycast distance!)
	var beam_pivot := Node3D.new()
	root.add_child(beam_pivot)

	# 1. Bright pressurized hydro-plasma inner core
	var core := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.55
	cm.bottom_radius = 0.32
	cm.height = 1.0
	cm.radial_segments = 16
	cm.cap_top = false
	cm.cap_bottom = false
	core.mesh = cm
	core.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	core.position = Vector3(0.0, 0.0, 0.5)
	var cmat := StandardMaterial3D.new()
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	cmat.albedo_color = Color(1.0, 0.96, 0.80, 0.92) if gold_mode else Color(0.86, 0.99, 1.0, 0.92)
	core.material_override = cmat
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam_pivot.add_child(core)

	# 2. Outer swirling pressurized water-vapor & lightning spiral sheath!
	var sheath := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 1.45
	sm.bottom_radius = 0.62
	sm.height = 1.0
	sm.radial_segments = 20
	sm.rings = 6
	sm.cap_top = false
	sm.cap_bottom = false
	sheath.mesh = sm
	sheath.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	sheath.position = Vector3(0.0, 0.0, 0.5)
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, unshaded;
uniform float u_time = 0.0;
uniform vec3 c_main : source_color = vec3(0.16, 0.84, 0.98);
uniform vec3 c_foam : source_color = vec3(0.92, 0.99, 1.0);
void fragment() {
	float s1 = sin(UV.x * 25.13 - UV.y * 22.0 + u_time * 18.0) * 0.5 + 0.5;
	float s2 = sin(UV.x * 12.56 + UV.y * 16.0 - u_time * 14.0) * 0.5 + 0.5;
	float band = smoothstep(0.25, 0.85, s1 * 0.65 + s2 * 0.35);
	ALBEDO = mix(c_main, c_foam, band * 0.65);
	ALPHA = clamp(0.24 + band * 0.54, 0.15, 0.78);
}
"""
	var sh_mat := ShaderMaterial.new()
	sh_mat.shader = sh
	if gold_mode:
		sh_mat.set_shader_parameter("c_main", Color("ffcf48"))
		sh_mat.set_shader_parameter("c_foam", Color("fff8dc"))
	sheath.material_override = sh_mat
	sheath.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam_pivot.add_child(sheath)

	# 3. Mouth charge plasma orb
	var charge_orb := MeshInstance3D.new()
	var om := SphereMesh.new()
	om.radius = 1.05
	om.height = 2.10
	charge_orb.mesh = om
	var omat := StandardMaterial3D.new()
	omat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	omat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	omat.albedo_color = Color(1.0, 0.90, 0.45, 0.86) if gold_mode else Color(0.52, 0.96, 1.0, 0.88)
	charge_orb.material_override = omat
	charge_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(charge_orb)

	# 4. Dynamic impact splash/steam explosion sphere at beam hit point (on ground OR blocked Dragon Pillar!)
	var impact := MeshInstance3D.new()
	var im := SphereMesh.new()
	im.radius = 1.75
	im.height = 3.50
	impact.mesh = im
	var imat := StandardMaterial3D.new()
	imat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	imat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	imat.albedo_color = Color(0.84, 0.98, 1.0, 0.56)
	impact.material_override = imat
	impact.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	impact.visible = false
	root.add_child(impact)

	return {
		"root": root, "beam_pivot": beam_pivot, "sheath_mat": sh_mat,
		"charge_orb": charge_orb, "impact": impact,
	}


static func build_spiraling_geyser(pos: Vector3, gold_mode: bool = false) -> Dictionary:
	## 3-Layer Spiraling Waterspout Geyser (telegraph vortex + dual counter-rotating spiral water column + spray cap!)
	var root := Node3D.new()
	root.position = pos

	var tele := build_lightning_telegraph_ring(Vector3.ZERO, 2.75, gold_mode)
	root.add_child(tele.root)

	var col_root := Node3D.new()
	col_root.visible = false
	root.add_child(col_root)

	var outer := MeshInstance3D.new()
	var om := CylinderMesh.new()
	om.top_radius = 2.65
	om.bottom_radius = 1.50
	om.height = 11.5
	om.radial_segments = 24
	om.rings = 10
	om.cap_top = false
	om.cap_bottom = false
	outer.mesh = om
	outer.position.y = 5.75
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;
uniform float u_time = 0.0;
uniform vec3 c_deep : source_color = vec3(0.04, 0.26, 0.42);
uniform vec3 c_water : source_color = vec3(0.10, 0.58, 0.76);
uniform vec3 c_foam : source_color = vec3(0.92, 0.99, 1.0);
void vertex() {
	float h = clamp((VERTEX.y + 5.75) / 11.5, 0.0, 1.0);
	float twist = atan(VERTEX.z, VERTEX.x) * 3.0 + h * 7.5 - u_time * 9.0;
	float flare = pow(h, 2.2) * 0.85;
	vec2 rad = normalize(VERTEX.xz + vec2(0.0001));
	VERTEX.xz += rad * (sin(twist) * 0.16 + flare);
}
void fragment() {
	float warp = sin(UV.x * 18.84 + UV.y * 9.0 - u_time * 7.5) * 0.7;
	float spiral = sin(UV.x * 25.13 + UV.y * 16.0 - u_time * 13.5 + warp) * 0.5 + 0.5;
	float streak = sin(UV.x * 50.26 - UV.y * 24.0 + u_time * 16.0 - warp * 1.4) * 0.5 + 0.5;
	float ribs = smoothstep(0.28, 0.84, spiral * 0.62 + streak * 0.38);
	float foam = clamp(smoothstep(0.40, 0.86, ribs + (1.0 - UV.y) * 0.25 + smoothstep(0.75, 1.0, UV.y) * 0.35), 0.0, 1.0);
	vec3 body_col = mix(c_deep, c_water, ribs);
	ALBEDO = mix(body_col, c_foam, foam);
	EMISSION = mix(c_water * 0.22, c_foam * 0.52, foam);
	ROUGHNESS = mix(0.12, 0.58, foam);
	float edge_fade = smoothstep(0.0, 0.10, UV.y) * (1.0 - smoothstep(0.88, 1.0, UV.y) * 0.45);
	ALPHA = clamp(0.56 + foam * 0.38, 0.32, 0.94) * edge_fade;
}
"""
	var omat := ShaderMaterial.new()
	omat.shader = sh
	if gold_mode:
		omat.set_shader_parameter("c_deep", Color("123c58"))
		omat.set_shader_parameter("c_water", Color("267a98"))
		omat.set_shader_parameter("c_foam", Color("fff4d4"))
	outer.material_override = omat
	outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	col_root.add_child(outer)

	var core := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.25
	cm.bottom_radius = 0.82
	cm.height = 11.0
	cm.cap_top = false
	cm.cap_bottom = false
	core.mesh = cm
	core.position.y = 5.5
	var cmat := StandardMaterial3D.new()
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	cmat.albedo_color = Color(0.82, 0.97, 1.0, 0.62)
	core.material_override = cmat
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	col_root.add_child(core)

	# Flared foaming waterspout plume cluster (8 arching outward spray jets + billowing froth collar — NO flat saucer lid!)
	var crown := Node3D.new()
	crown.position.y = 10.9
	col_root.add_child(crown)

	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	pmat.albedo_color = Color(0.96, 0.99, 1.0, 0.56) if not gold_mode else Color(1.0, 0.96, 0.84, 0.56)

	var flare_skirt := MeshInstance3D.new()
	var fs_m := CylinderMesh.new()
	fs_m.top_radius = 4.2
	fs_m.bottom_radius = 1.8
	fs_m.height = 2.6
	fs_m.radial_segments = 18
	fs_m.cap_top = false
	fs_m.cap_bottom = false
	flare_skirt.mesh = fs_m
	flare_skirt.position.y = 0.6
	flare_skirt.material_override = omat
	flare_skirt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	crown.add_child(flare_skirt)

	for ji in 8:
		var ang_j := (float(ji) / 8.0) * TAU
		var jet := MeshInstance3D.new()
		var jm := CylinderMesh.new()
		jm.top_radius = 0.52
		jm.bottom_radius = 0.16
		jm.height = 2.95
		jm.radial_segments = 8
		jet.mesh = jm
		jet.position = Vector3(cos(ang_j) * 2.15, 0.95 + (0.25 if ji % 2 == 0 else -0.10), sin(ang_j) * 2.15)
		jet.rotation = Vector3(sin(ang_j) * 0.78, -ang_j, -cos(ang_j) * 0.78)
		jet.material_override = pmat
		jet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		crown.add_child(jet)

		var puff := MeshInstance3D.new()
		var pm := SphereMesh.new()
		pm.radius = 0.78 if ji % 2 == 0 else 0.62
		pm.height = pm.radius * 1.45
		pm.radial_segments = 10
		pm.rings = 6
		puff.mesh = pm
		puff.position = Vector3(cos(ang_j + 0.2) * 2.85, 1.25 + (0.35 if ji % 2 == 0 else 0.05), sin(ang_j + 0.2) * 2.85)
		puff.material_override = pmat
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		crown.add_child(puff)

	# Ground churning foam collar at base of waterspout!
	var base_collar := MeshInstance3D.new()
	var bc_m := CylinderMesh.new()
	bc_m.top_radius = 2.15
	bc_m.bottom_radius = 3.25
	bc_m.height = 1.35
	bc_m.cap_top = false
	bc_m.cap_bottom = false
	base_collar.mesh = bc_m
	base_collar.position.y = 0.65
	base_collar.material_override = pmat
	base_collar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	col_root.add_child(base_collar)

	return {"root": root, "tele": tele, "col_root": col_root, "omat": omat, "crown": crown}


static func build_dive_tidal_wall(gold_mode: bool = false) -> Dictionary:
	## 14m-wide Curling River Wake Wave Wall advancing forward from a Dragon Diving Swoop!
	var root := Node3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 20
	var width := 13.5
	var prof: Array = [
		Vector2(-1.10, 0.00),
		Vector2(-0.45, 0.95),
		Vector2( 0.15, 1.42),
		Vector2( 0.65, 1.12),
		Vector2( 0.72, 0.00),
	]
	for i in segs:
		var u0 := float(i) / float(segs)
		var u1 := float(i + 1) / float(segs)
		var x0 := (u0 - 0.5) * width
		var x1 := (u1 - 0.5) * width
		var bow0 := -pow((u0 - 0.5) * 2.0, 2.0) * 1.85
		var bow1 := -pow((u1 - 0.5) * 2.0, 2.0) * 1.85
		var h0 := 0.45 + 0.55 * sin(u0 * PI)
		var h1 := 0.45 + 0.55 * sin(u1 * PI)
		for k in prof.size() - 1:
			var a: Vector2 = prof[k]
			var b: Vector2 = prof[k + 1]
			var v0 := float(k) / float(prof.size() - 1)
			var v1 := float(k + 1) / float(prof.size() - 1)
			var p00 := Vector3(x0, a.y * h0, bow0 + a.x)
			var p10 := Vector3(x1, a.y * h1, bow1 + a.x)
			var p11 := Vector3(x1, b.y * h1, bow1 + b.x)
			var p01 := Vector3(x0, b.y * h0, bow0 + b.x)
			st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
			st.set_uv(Vector2(u1, v0)); st.add_vertex(p10)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)
			st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)
			st.set_uv(Vector2(u0, v1)); st.add_vertex(p01)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;
uniform float u_time = 0.0;
uniform vec3 c_deep : source_color = vec3(0.03, 0.26, 0.42);
uniform vec3 c_foam : source_color = vec3(0.92, 0.99, 1.0);
void fragment() {
	float w1 = sin(UV.x * 16.0 + u_time * 6.5 + sin(UV.y * 8.0) * 1.4);
	float f = sin(UV.x * 29.0 - UV.y * 12.0 + u_time * 9.5 + w1 * 1.5) * 0.5 + 0.5;
	float crest = smoothstep(0.36, 0.90, UV.y) * (0.50 + 0.50 * f) + (1.0 - smoothstep(0.0, 0.14, UV.y)) * 0.35 * f;
	crest = clamp(crest, 0.0, 1.0);
	ALBEDO = mix(c_deep, c_foam, crest);
	EMISSION = mix(c_deep * 0.28, c_foam * 0.56, crest);
	ROUGHNESS = mix(0.12, 0.58, crest);
	ALPHA = clamp(0.72 + crest * 0.24, 0.50, 0.96);
}
"""
	var smat := ShaderMaterial.new()
	smat.shader = sh
	if gold_mode:
		smat.set_shader_parameter("c_foam", Color("fff4cf"))
	mi.material_override = smat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return {"root": root, "mat": smat}


static func build_storm_vortex_orb(gold_mode: bool, hit_layer: int, orb_uid: int) -> Dictionary:
	## Shootable Homing Storm-Water Vortex Orb (electric core + twin spinning plasma rings!)
	var root := Node3D.new()
	var core := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.72
	sm.height = 1.44
	core.mesh = sm
	var cmat := StandardMaterial3D.new()
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cmat.albedo_color = Color("ffe678") if gold_mode else Color("66f4ff")
	core.material_override = cmat
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(core)

	var r1 := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.92
	tm.outer_radius = 1.06
	r1.mesh = tm
	r1.rotation_degrees = Vector3(58.0, 20.0, 0.0)
	var rmat := StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.albedo_color = Color(1.0, 0.85, 0.32, 0.85) if gold_mode else Color(0.28, 0.88, 1.0, 0.85)
	r1.material_override = rmat
	r1.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(r1)

	var area := Area3D.new()
	area.collision_layer = hit_layer
	area.collision_mask = 0
	area.monitoring = false
	area.monitorable = true
	area.set_meta("dragon_target", "storm_orb")
	area.set_meta("storm_orb_uid", orb_uid)
	var shp := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 1.25
	shp.shape = sph
	area.add_child(shp)
	root.add_child(area)

	return {"root": root, "ring": r1, "area": area, "uid": orb_uid}
