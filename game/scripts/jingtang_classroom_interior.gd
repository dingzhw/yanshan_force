extends Node3D
## Yanshan Force v0.10.0_dev2 — Separately Loaded Standalone 2F Grade-5(1) Classroom Interior
## Dynamically instantiated on demand when the student chooses "二楼 · 五年级（1）班教室"
## at the Main Building 1F Stairwell, and cleanly unloaded when exiting back down to 1F Lobby!
## Guarantees:
##   - Realistic 4-story Main Building architecture (1F Lobby -> Stairwell -> Independent 2F Classroom)
##   - ZERO Z-fighting single terrazzo floor slab at exact origin Y=+90.0m
##   - Grounded 5th-grade NPCs: Class Monitor Xiaolin (1.34m) & English Rep Xiaomei (1.32m)
##   - Dedicated East-wall 3D Green Chalkboard & Classroom Front Exit Door

const JingtangLayout = preload("res://scripts/jingtang_layout.gd")
const CLASSROOM_GLB := "res://assets/slice/v010_jingtang_classroom.glb"
const NPC_XIAOLIN_GLB := "res://assets/slice/npc_student_xiaolin.glb"
const NPC_XIAOMEI_GLB := "res://assets/slice/npc_student_xiaomei.glb"

var game
var events
var loaded: bool = false
var room_root: Node3D = null
var interact_anchors: Array = []
var npc_nodes: Dictionary = {}

func setup(main_game, jt_events):
	game = main_game
	events = jt_events

func is_loaded() -> bool:
	return loaded and is_instance_valid(room_root)

func load_interior() -> bool:
	if is_loaded():
		return true
	room_root = Node3D.new()
	room_root.name = "StandaloneClassroom2F"
	room_root.position = JingtangLayout.CLASSROOM_INTERIOR_ORIGIN
	add_child(room_root)

	# 1) Instantiate dedicated Blender classroom GLB (single terrazzo floor, 16 desks, podium, boards, fans!)
	var packed = load(CLASSROOM_GLB)
	if packed != null:
		var inst: Node = packed.instantiate()
		room_root.add_child(inst)

	# 2) Clean solid physics walls, floor & ceiling (ZERO overlap, exact room envelope!)
	_add_box_col(room_root, Vector3(0.0, -0.25, 0.0), Vector3(16.0, 0.50, 12.0))   # Floor top at Y=0.000
	_add_box_col(room_root, Vector3(0.0, 4.05, 0.0), Vector3(16.0, 0.40, 12.0))    # Ceiling
	_add_box_col(room_root, Vector3(+7.65, 1.92, 0.0), Vector3(0.40, 4.0, 11.4))   # East chalkboard wall
	_add_box_col(room_root, Vector3(-7.65, 1.92, 0.0), Vector3(0.40, 4.0, 11.4))   # West rear wall
	_add_box_col(room_root, Vector3(0.0, 1.92, +5.55), Vector3(15.6, 4.0, 0.40))   # South windowed wall
	_add_box_col(room_root, Vector3(0.0, 1.92, -5.55), Vector3(15.6, 4.0, 0.40))   # North door wall

	# 3) Bright, even classroom fluorescent + window daylight (crisp & sunny, ZERO floor Z-fighting or glare!)
	var is_gl: bool = (RenderingServer.get_current_rendering_method() == "gl_compatibility")
	for lx in [-3.4, 2.2]:
		var lt := OmniLight3D.new()
		lt.position = Vector3(lx, 3.25, 0.0)
		lt.light_color = Color("fff8eb")
		lt.light_energy = 1.65 if is_gl else 2.05
		lt.omni_range = 16.5
		lt.omni_attenuation = 1.0
		room_root.add_child(lt)
	var win_lt := OmniLight3D.new()
	win_lt.position = Vector3(0.0, 2.4, 3.8)
	win_lt.light_color = Color("e2f2ff")
	win_lt.light_energy = 0.85 if is_gl else 1.05
	win_lt.omni_range = 15.0
	room_root.add_child(win_lt)

	# 4) Grounded 5th-Grade Students inside 2F Classroom (1.34m Xiaolin & 1.32m Xiaomei!)
	interact_anchors.clear()
	npc_nodes.clear()
	_spawn_classroom_npc(
		"xiaolin", NPC_XIAOLIN_GLB, JingtangLayout.CLASSROOM_XIAOLIN_LOCAL,
		"班长 · 小林（五年级）", "按 [F] 参与【教室黑板三关互动】★", Color("8ef5c8"), "Wave"
	)
	_spawn_classroom_npc(
		"xiaomei", NPC_XIAOMEI_GLB, JingtangLayout.CLASSROOM_XIAOMEI_LOCAL,
		"英语课代表 · 小美（五年级）", "按 [F] 挑战【听音辨词闪电战】★", Color("7ce8ff"), "Idle"
	)

	# 5) East-Wall 3D Green Chalkboard Direct Interactable
	var cb := _make_anchor("chalkboard", "教室东墙黑板 · 三关互动单词", JingtangLayout.CLASSROOM_CHALKBOARD_LOCAL)
	var cb_lbl := _make_label("✏ 五年级（1）班 · 英语互动黑板\n按 [F] 上台闯三关赢【博学星徽 ★】", Color("fff2a8"), Color("122a1e"))
	cb_lbl.position = Vector3(0.9, 3.05, 0.0)
	cb.add_child(cb_lbl)

	# 6) Front Classroom Door Exit Interactable (back down to Main Building 1F Lobby!)
	var ex := _make_anchor("classroom_exit", "走出五年级（1）班教室（下楼回 1F 大厅）", JingtangLayout.CLASSROOM_EXIT_DOOR_LOCAL)
	var ex_lbl := _make_label("🚪 教室前门 · 返回校园大厅\n按 [F] 下楼梯回到教学楼一楼", Color("ffd86b"), Color("221810"))
	ex_lbl.position = Vector3(0.0, 2.35, 0.25)
	ex.add_child(ex_lbl)
	# Subtle floor ring at exit door
	var ring := MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 0.62
	rm.outer_radius = 0.72
	ring.mesh = rm
	ring.position = Vector3(0.0, 0.04, 0.45)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color("ffd86b")
	rmat.emission_enabled = true
	rmat.emission = Color("ffd86b")
	rmat.emission_energy_multiplier = 1.2
	ring.material_override = rmat
	ex.add_child(ring)

	loaded = true
	return true

func unload_interior():
	loaded = false
	interact_anchors.clear()
	npc_nodes.clear()
	if is_instance_valid(room_root):
		room_root.queue_free()
		room_root = null

func _add_box_col(parent: Node3D, center: Vector3, dims: Vector3):
	var body := StaticBody3D.new()
	body.position = center
	body.add_to_group("solid_props")
	parent.add_child(body)
	var col := CollisionShape3D.new()
	var shp := BoxShape3D.new()
	shp.size = dims
	col.shape = shp
	body.add_child(col)

func _make_anchor(interact_id: String, title: String, local_pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = "ClassroomAnchor_" + interact_id
	n.position = local_pos
	n.set_meta("jingtang_interact", interact_id)
	n.set_meta("jingtang_title", title)
	room_root.add_child(n)
	interact_anchors.append(n)
	return n

func _make_label(txt: String, col: Color, out_col: Color) -> Label3D:
	var l := Label3D.new()
	l.text = txt
	l.font = game.font
	l.font_size = 28
	l.pixel_size = 0.0034
	l.modulate = col
	l.outline_size = 6
	l.outline_modulate = out_col
	l.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	l.visibility_range_end = 18.0
	return l

func _spawn_classroom_npc(npc_id: String, glb_path: String, local_pos: Vector3, title: String, sub: String, col: Color, anim_name: String):
	var root := _make_anchor(npc_id, title, local_pos)
	var packed = load(glb_path)
	var ap: AnimationPlayer = null
	var inst: Node3D = null
	if packed != null:
		inst = packed.instantiate() as Node3D
		if inst != null:
			root.add_child(inst)
			var aps := inst.find_children("*", "AnimationPlayer", true, false)
			if not aps.is_empty():
				ap = aps[0] as AnimationPlayer
				events._play_npc_anim(ap, anim_name)
			events._auto_ground_npc_instance(inst)

	var ring := MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 0.56
	rm.outer_radius = 0.65
	ring.mesh = rm
	ring.position = Vector3(0, 0.03, 0)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = col
	rmat.emission_enabled = true
	rmat.emission = col
	rmat.emission_energy_multiplier = 1.2
	ring.material_override = rmat
	root.add_child(ring)

	var lbl := _make_label("%s\n%s" % [title, sub], col, Color("101820"))
	lbl.position = Vector3(0, 1.72, 0)  # Lower label cleanly matched to 1.34m 5th-grader height!
	root.add_child(lbl)

	npc_nodes[npc_id] = {"root": root, "inst": inst, "anim": ap, "pos": root.global_position, "label": lbl}

func update_facing(player_global_pos: Vector3, delta: float):
	if not is_loaded():
		return
	for nid in npc_nodes:
		var info: Dictionary = npc_nodes[nid]
		var r: Node3D = info.root
		if not is_instance_valid(r):
			continue
		var d_v := Vector3(player_global_pos.x - r.global_position.x, 0.0, player_global_pos.z - r.global_position.z)
		if d_v.length_squared() > 0.25 and d_v.length() < 12.0:
			var want_yaw := atan2(d_v.x, d_v.z)
			r.rotation.y = lerp_angle(r.rotation.y, want_yaw, clampf(delta * 4.5, 0.0, 1.0))
