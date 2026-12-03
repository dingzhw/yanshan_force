extends RefCounted
## Shared GPU Interactive Soft-Flora Bending Engine (v0.10.1)
## Makes flowers, grass, ferns, azaleas, reeds & rice stalks bend, part & flatten outward
## when the player walks through them, then elastically spring back — zero extra draw calls,
## 100% MultiMeshInstance3D & Forward+ / GL Compatibility portable!

static var _shared_shader: Shader = null


static func get_shader() -> Shader:
	if _shared_shader != null:
		return _shared_shader
	_shared_shader = Shader.new()
	_shared_shader.code = """shader_type spatial;
render_mode cull_disabled;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform float has_tex = 0.0;
uniform float use_vcol = 0.0;
uniform float alpha_cut = 0.0;
uniform vec3 base_tint : source_color = vec3(1.0, 1.0, 1.0);
uniform float roughness_val = 0.86;
uniform float plant_height = 1.0;
uniform float sway_amp = 0.036;
uniform float bend_strength = 0.82;
uniform vec4 u_pusher_pos = vec4(9999.0, 9999.0, 9999.0, 1.38);
uniform vec4 u_pusher_trail = vec4(9999.0, 9999.0, 9999.0, 1.25);
uniform vec3 u_pusher_vel = vec3(0.0, 0.0, 0.0);

varying float v_var;
varying vec3 v_col;

void vertex() {
	vec3 origin_w = MODEL_MATRIX[3].xyz;
	vec3 wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_var = fract(sin(dot(origin_w.xz, vec2(12.9898, 78.233))) * 43758.5453);
	v_col = COLOR.rgb;

	float h_norm = clamp(VERTEX.y / max(0.25, plant_height), 0.0, 1.0);
	float flex = h_norm * h_norm;

	// Gentle ambient Jiangnan breeze
	float phase = TIME * 1.65 + origin_w.x * 0.41 + origin_w.z * 0.33 + VERTEX.y * 0.55;
	vec3 w_off = vec3(sin(phase) * sway_amp * flex, 0.0, cos(phase * 0.85) * sway_amp * 0.72 * flex);

	// 1. Live player body radial parting + downward flattening!
	if (abs(wpos.y - u_pusher_pos.y) < 1.95) {
		vec2 dv = wpos.xz - u_pusher_pos.xz;
		float d = length(dv);
		if (d < u_pusher_pos.w) {
			float push = smoothstep(u_pusher_pos.w, 0.14, d) * flex;
			vec2 pdir = (d > 0.05) ? (dv / d) : normalize(u_pusher_vel.xz + vec2(0.03, 0.07));
			float vel_bias = clamp(length(u_pusher_vel.xz) * 0.06, 0.0, 0.35);
			vec2 final_dir = normalize(pdir + normalize(u_pusher_vel.xz + vec2(0.001, 0.0)) * vel_bias);
			w_off.x += final_dir.x * push * bend_strength;
			w_off.z += final_dir.y * push * bend_strength;
			w_off.y -= push * (0.46 * bend_strength) * h_norm;
		}
	}

	// 2. Lagged trail wake so flora gently springs back upright after the player steps past!
	if (abs(wpos.y - u_pusher_trail.y) < 1.95) {
		vec2 tv = wpos.xz - u_pusher_trail.xz;
		float td = length(tv);
		if (td < u_pusher_trail.w) {
			float tpush = smoothstep(u_pusher_trail.w, 0.16, td) * flex * 0.52;
			vec2 tdir = (td > 0.05) ? (tv / td) : vec2(0.6, 0.8);
			w_off.x += tdir.x * tpush * bend_strength;
			w_off.z += tdir.y * tpush * bend_strength;
			w_off.y -= tpush * (0.28 * bend_strength) * h_norm;
		}
	}

	// Clamp max lateral displacement proportionally to plant height so flower petals stay naturally proportioned!
	float max_lat = max(0.28, plant_height * 0.56);
	float lat_len = length(w_off.xz);
	if (lat_len > max_lat) {
		w_off.xz *= (max_lat / lat_len);
	}
	w_off.y = max(w_off.y, -plant_height * 0.34);

	// Orthogonal/scaled local-space projection (100% GL Compatibility 3.3 & Forward+ safe!)
	vec3 mx = MODEL_MATRIX[0].xyz;
	vec3 my = MODEL_MATRIX[1].xyz;
	vec3 mz = MODEL_MATRIX[2].xyz;
	VERTEX += vec3(
		dot(w_off, mx) / max(0.0001, dot(mx, mx)),
		dot(w_off, my) / max(0.0001, dot(my, my)),
		dot(w_off, mz) / max(0.0001, dot(mz, mz))
	);
}

void fragment() {
	vec3 col = base_tint * mix(vec3(1.0), v_col, use_vcol);
	float a = 1.0;
	if (has_tex > 0.5) {
		vec4 t = texture(albedo_tex, UV);
		col *= t.rgb;
		a = t.a;
	}
	if (alpha_cut > 0.01) {
		ALPHA = a;
		ALPHA_SCISSOR_THRESHOLD = alpha_cut;
	}
	vec3 var_tint = mix(vec3(0.92, 0.96, 0.92), vec3(1.06, 1.02, 0.90), v_var);
	ALBEDO = col * var_tint;
	ROUGHNESS = roughness_val;
	METALLIC = 0.0;
	SPECULAR = 0.08;
}
"""
	return _shared_shader


static func make_bendable_mesh(
	src: Mesh,
	plant_height: float,
	sway_amp: float,
	bend_strength: float,
	mat_registry: Array
) -> Mesh:
	if src == null:
		return null
	var mesh: Mesh = src.duplicate()
	var sh := get_shader()
	for s in mesh.get_surface_count():
		var orig := mesh.surface_get_material(s)
		var sm := ShaderMaterial.new()
		sm.shader = sh
		sm.set_shader_parameter("plant_height", plant_height)
		sm.set_shader_parameter("sway_amp", sway_amp)
		sm.set_shader_parameter("bend_strength", bend_strength)
		if orig is StandardMaterial3D:
			var std := orig as StandardMaterial3D
			sm.set_shader_parameter("base_tint", std.albedo_color)
			sm.set_shader_parameter("roughness_val", clampf(std.roughness, 0.55, 1.0))
			var has_vcol := (mesh is ArrayMesh) and (((mesh as ArrayMesh).surface_get_format(s) & Mesh.ARRAY_FORMAT_COLOR) != 0)
			if std.vertex_color_use_as_albedo or (has_vcol and std.albedo_texture == null):
				sm.set_shader_parameter("use_vcol", 1.0)
			if std.albedo_texture != null:
				sm.set_shader_parameter("albedo_tex", std.albedo_texture)
				sm.set_shader_parameter("has_tex", 1.0)
				if std.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
					sm.set_shader_parameter("alpha_cut", 0.38)
		elif orig is ShaderMaterial:
			var osm := orig as ShaderMaterial
			var lt = osm.get_shader_parameter("leaf_tex")
			if lt is Texture2D:
				sm.set_shader_parameter("albedo_tex", lt)
				sm.set_shader_parameter("has_tex", 1.0)
				sm.set_shader_parameter("alpha_cut", 0.38)
				sm.set_shader_parameter("base_tint", Color(0.92, 0.98, 0.90))
			else:
				# Textureless vertex-colored undergrowth ShaderMaterial (e.g. Yanshan grass tufts & ferns!)
				sm.set_shader_parameter("use_vcol", 1.0)
				sm.set_shader_parameter("base_tint", Color(0.66, 0.84, 0.48))
				sm.set_shader_parameter("roughness_val", 0.94)
		mesh.surface_set_material(s, sm)
		mat_registry.append(sm)
	return mesh


static func update_pusher(
	mat_registry: Array,
	player_pos: Vector3,
	player_vel: Vector3,
	trail_pos: Vector3,
	radius: float = 1.42
):
	var p4 := Vector4(player_pos.x, player_pos.y, player_pos.z, radius)
	var t4 := Vector4(trail_pos.x, trail_pos.y, trail_pos.z, radius * 0.92)
	for m in mat_registry:
		if m is ShaderMaterial:
			(m as ShaderMaterial).set_shader_parameter("u_pusher_pos", p4)
			(m as ShaderMaterial).set_shader_parameter("u_pusher_trail", t4)
			(m as ShaderMaterial).set_shader_parameter("u_pusher_vel", player_vel)
