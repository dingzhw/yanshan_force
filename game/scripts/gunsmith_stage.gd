extends SubViewportContainer
## Interactive 3D Gunsmith Workbench Turntable Stage (v0.10.0_dev4).
## Renders an isolated studio 3D weapon display with smooth 360-deg mouse orbit, scroll zoom,
## smart per-slot camera focus glides, live 3D modular part swapping, laser beam preview & turntable lighting.

const WeaponCatalog = preload("res://scripts/weapon_catalog.gd")
const WeaponVisuals = preload("res://scripts/weapon_visuals.gd")

var viewport: SubViewport
var world_root: Node3D
var turntable: Node3D
var weapon_holder: Node3D
var cam_pivot: Node3D
var camera: Camera3D
var laser_preview: MeshInstance3D
var flash_spot: SpotLight3D
var focus_ring: MeshInstance3D

var current_weapon_id := "ys04_carbine"
var current_loadout: Dictionary = {}
var current_handles: Dictionary = {}
var focus_slot := "overview"

# Smooth orbital camera state
var yaw_target := -0.42
var pitch_target := -0.14
var dist_target := 0.96
var target_offset := Vector3(0.0, 0.165, -0.02)

var yaw_cur := -0.42
var pitch_cur := -0.14
var dist_cur := 0.96
var offset_cur := Vector3(0.0, 0.165, -0.02)

var dragging := false
var auto_idle_time := 0.0
var equip_pulse := 0.0

func _init():
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_STOP

func _ready():
	viewport = SubViewport.new()
	viewport.name = "GunsmithViewport"
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.msaa_3d = Viewport.MSAA_2X
	viewport.transparent_bg = false
	add_child(viewport)

	world_root = Node3D.new()
	world_root.name = "GunsmithStudio"
	viewport.add_child(world_root)

	_build_studio_environment()
	_build_workbench_plinth()

	turntable = Node3D.new()
	turntable.name = "Turntable"
	world_root.add_child(turntable)

	weapon_holder = Node3D.new()
	weapon_holder.name = "WeaponHolder"
	turntable.add_child(weapon_holder)

	cam_pivot = Node3D.new()
	cam_pivot.name = "CameraPivot"
	world_root.add_child(cam_pivot)

	camera = Camera3D.new()
	camera.name = "GunsmithCam"
	camera.fov = 38.0
	camera.near = 0.04
	camera.far = 25.0
	cam_pivot.add_child(camera)
	camera.current = true

	# Glowing cyan socket indicator ring
	focus_ring = MeshInstance3D.new()
	var rt := TorusMesh.new()
	rt.inner_radius = 0.030
	rt.outer_radius = 0.036
	rt.rings = 24
	rt.ring_segments = 10
	focus_ring.mesh = rt
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color("5cf5c8")
	rmat.emission_enabled = true
	rmat.emission = Color("4ef2c2")
	rmat.emission_energy_multiplier = 2.6
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	focus_ring.material_override = rmat
	focus_ring.visible = false
	turntable.add_child(focus_ring)

	_update_camera_transform(1.0)

func _build_studio_environment():
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("0a1016")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("5c7a90")
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.04
	env.glow_enabled = true
	env.glow_intensity = 0.22
	env.glow_bloom = 0.05
	var we := WorldEnvironment.new()
	we.environment = env
	world_root.add_child(we)

	# Balanced 3-Point Armory Studio Lighting illuminating the camera-facing profile cleanly!
	var key := DirectionalLight3D.new()
	key.light_color = Color("f2f7fc")
	key.light_energy = 1.48
	key.rotation_degrees = Vector3(-34.0, -54.0, 0.0)
	world_root.add_child(key)

	var rim := DirectionalLight3D.new()
	rim.light_color = Color("ffdca8")
	rim.light_energy = 0.72
	rim.rotation_degrees = Vector3(-22.0, 128.0, 0.0)
	world_root.add_child(rim)

	var fill := DirectionalLight3D.new()
	fill.light_color = Color("6cd4ca")
	fill.light_energy = 0.58
	fill.rotation_degrees = Vector3(12.0, -135.0, 0.0)
	world_root.add_child(fill)

func _build_workbench_plinth():
	# Dark matte anodized gunsmith bench surface + crisp holographic turret reticle rings
	var floor_m := MeshInstance3D.new()
	var fc := CylinderMesh.new()
	fc.top_radius = 1.70
	fc.bottom_radius = 1.76
	fc.height = 0.04
	fc.radial_segments = 48
	floor_m.mesh = fc
	floor_m.position = Vector3(0.0, -0.04, 0.0)
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color("0d151c")
	fmat.metallic = 0.16
	fmat.roughness = 0.80
	floor_m.material_override = fmat
	world_root.add_child(floor_m)

	# Precision tactical turntable rings
	for rad in [0.28, 0.50, 0.74]:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = rad - 0.0028
		tm.outer_radius = rad
		tm.rings = 56
		tm.ring_segments = 8
		ring.mesh = tm
		ring.position = Vector3(0.0, -0.018, 0.0)
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = Color("248e82")
		rmat.emission_enabled = true
		rmat.emission = Color("3ad8be")
		rmat.emission_energy_multiplier = 0.95 if rad == 0.50 else 0.42
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ring.material_override = rmat
		world_root.add_child(ring)

func show_weapon(weapon_id: String, loadout: Dictionary, highlight_slot: String = "", play_pop: bool = false):
	current_weapon_id = weapon_id
	current_loadout = WeaponCatalog.sanitize_loadout(weapon_id, loadout)
	for c in weapon_holder.get_children():
		c.queue_free()
	laser_preview = null
	flash_spot = null

	current_handles = WeaponVisuals.build_modular_weapon(weapon_id, current_loadout, false, highlight_slot)
	var wroot: Node3D = current_handles["root"]
	weapon_holder.add_child(wroot)

	# Slight upward lift above plinth so pistol/drum mag never clips bench deck
	weapon_holder.position = Vector3(0.0, 0.045, 0.0)

	# Add live tactical laser preview beam or flashlight glow right on the 3D workbench!
	var stats: Dictionary = current_handles["stats"]
	var tac_sock: Node3D = current_handles["sockets"].get("tactical", null)
	if is_instance_valid(tac_sock):
		if bool(stats.get("has_laser", false)):
			laser_preview = MeshInstance3D.new()
			var lc := CylinderMesh.new()
			lc.top_radius = 0.0018
			lc.bottom_radius = 0.0018
			lc.height = 0.72
			laser_preview.mesh = lc
			laser_preview.rotation.x = PI * 0.5
			laser_preview.position = Vector3(0.014, 0.002, -0.39)
			var lcol: Color = stats.get("laser_color", Color("46ff9c"))
			var lmat := StandardMaterial3D.new()
			lmat.albedo_color = Color(lcol.r, lcol.g, lcol.b, 0.72)
			lmat.emission_enabled = true
			lmat.emission = lcol
			lmat.emission_energy_multiplier = 3.5
			lmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			lmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			laser_preview.material_override = lmat
			tac_sock.add_child(laser_preview)
		elif bool(stats.get("has_flashlight", false)):
			flash_spot = SpotLight3D.new()
			flash_spot.position = Vector3(0.014, 0.0, -0.055)
			flash_spot.light_color = Color("fff3d4")
			flash_spot.light_energy = 3.5
			flash_spot.spot_range = 3.0
			flash_spot.spot_angle = 26.0
			tac_sock.add_child(flash_spot)

	if play_pop:
		equip_pulse = 1.0
	focus_on_slot(focus_slot)

func focus_on_slot(slot: String):
	focus_slot = slot
	var is_pistol := current_weapon_id == "qsz92_pistol"
	if slot == "overview" or slot == "finish" or slot == "":
		target_offset = Vector3(0.0, 0.195, -0.065 if not is_pistol else 0.015)
		dist_target = 0.56 if is_pistol else (1.24 if current_weapon_id in ["ls12_dmr", "th87_shotgun"] else (1.00 if current_weapon_id == "qx9_smg" else 1.18))
		if not dragging:
			yaw_target = -1.28  # Classic crisp 3/4 side profile showing full rifle length + suppressor!
			pitch_target = -0.13
		if is_instance_valid(focus_ring):
			focus_ring.visible = false
		return

	var sockets: Dictionary = current_handles.get("sockets", {})
	var sock_node: Node3D = sockets.get(slot, null)
	if is_instance_valid(sock_node):
		var local_p := weapon_holder.position + sock_node.position
		target_offset = local_p
		dist_target = 0.36 if is_pistol else 0.44
		if slot == "optic":
			yaw_target = -1.18
			pitch_target = -0.18
		elif slot == "muzzle" or slot == "barrel":
			yaw_target = -1.05
			pitch_target = -0.10
		elif slot == "tactical":
			yaw_target = 0.85  # Swing smoothly to right flank to showcase PEQ laser / flashlight!
			pitch_target = -0.12
		elif slot == "stock":
			yaw_target = -1.85
			pitch_target = -0.14
		else:
			yaw_target = -1.35
			pitch_target = -0.12
		if is_instance_valid(focus_ring):
			focus_ring.position = local_p
			focus_ring.visible = true

func _gui_input(event: InputEvent):
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			dragging = event.pressed
			if dragging:
				auto_idle_time = 0.0
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			dist_target = clampf(dist_target - 0.08, 0.28, 1.55)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			dist_target = clampf(dist_target + 0.08, 0.28, 1.55)
	elif event is InputEventMouseMotion and dragging:
		yaw_target -= event.relative.x * 0.0085
		pitch_target = clampf(pitch_target - event.relative.y * 0.0065, -0.78, 0.52)
		auto_idle_time = 0.0

func _process(delta: float):
	if not visible:
		return
	auto_idle_time += delta
	if not dragging and focus_slot in ["overview", "finish", ""] and auto_idle_time > 2.2:
		yaw_target += delta * 0.16

	if equip_pulse > 0.0:
		equip_pulse = maxf(0.0, equip_pulse - delta * 4.5)
		var sc := 1.0 + sin(equip_pulse * PI) * 0.032
		weapon_holder.scale = Vector3.ONE * sc
	else:
		weapon_holder.scale = Vector3.ONE

	if is_instance_valid(focus_ring) and focus_ring.visible:
		focus_ring.rotation.y += delta * 1.9
		focus_ring.rotation.x = sin(auto_idle_time * 2.4) * 0.28

	_update_camera_transform(minf(delta * 8.5, 1.0))

func _update_camera_transform(t: float):
	yaw_cur = lerpf(yaw_cur, yaw_target, t)
	pitch_cur = lerpf(pitch_cur, pitch_target, t)
	dist_cur = lerpf(dist_cur, dist_target, t)
	offset_cur = offset_cur.lerp(target_offset, t)

	if not is_instance_valid(camera):
		return
	var dir := Vector3(
		sin(yaw_cur) * cos(pitch_cur),
		-sin(pitch_cur),
		cos(yaw_cur) * cos(pitch_cur)
	).normalized()
	camera.position = offset_cur + dir * dist_cur
	camera.look_at(offset_cur, Vector3.UP)
