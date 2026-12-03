extends Node3D
## Yanshan Force v0.10.1 — Living Jiangnan Village Resident AI for "诚庄村河港"
## Spawns 8 grounded, stylized strolling & chatting villagers along South Old Street,
## South Central Stone Bridge, Riverside Teahouse, Central Granary Market, Water Opera Stage,
## West Mill Lane & East Boatbuilding Workshop — with solid collision, friendly greetings,
## gunshot shelter jog reactions & >52m animation sleep for 90+ FPS performance!

const ChengzhuangLayout = preload("res://scripts/chengzhuang_layout.gd")
const LAYER_BULLET_PASS := 2048

const VILLAGER_GLBS := [
	"res://assets/slice/npc_cz_villager_a.glb",
	"res://assets/slice/npc_cz_villager_b.glb",
	"res://assets/slice/npc_cz_villager_c.glb",
	"res://assets/slice/npc_cz_villager_d.glb",
]

const GREETINGS := [
	"早安游侠！今天河风真凉爽！",
	"柳阿婆茶棚的茉莉花茶最香啦！",
	"爬上望江古亭二楼，全村水网尽收眼底！",
	"西岸古水车把河水车进高渡槽，可壮观了！",
	"水上古戏台傍晚点灯后特别好看呢！",
	"雾隐水匪只在村外围捣乱，村里大家都平安！",
	"听说北边盘龙古渡水下睡着护村真龙！",
	"东岸船坞木作坊刚修好两艘乌篷船呢！",
]

const ROUTES := [
	# 0: South Old Street Fishmonger Uncle
	{
		"glb": 0, "name": "南街渔伯", "speed": 1.45,
		"shelter": Vector3(-16.0, 1.1, 56.0),
		"pts": [Vector3(-12.0, 1.1, 47.0), Vector3(4.5, 1.1, 51.5), Vector3(15.5, 1.1, 47.5), Vector3(2.0, 1.1, 43.0)],
	},
	# 1: South Old Street Tea Auntie
	{
		"glb": 1, "name": "老街茶嫂", "speed": 1.38,
		"shelter": Vector3(14.0, 1.1, 56.0),
		"pts": [Vector3(-17.5, 1.1, 52.0), Vector3(-6.0, 1.1, 43.5), Vector3(11.5, 1.1, 53.0), Vector3(-3.0, 1.1, 56.5)],
	},
	# 2: South Arch Bridge Strolling Merchant (walks smoothly across the arched stone bridge!)
	{
		"glb": 2, "name": "过桥货郎", "speed": 1.50,
		"shelter": Vector3(6.0, 1.1, 14.0),
		"pts": [Vector3(0.5, 1.1, 42.0), Vector3(0.5, 1.1, 28.0), Vector3(0.5, 1.1, 13.5), Vector3(-4.5, 1.1, 11.0), Vector3(0.5, 1.1, 13.5), Vector3(0.5, 1.1, 28.0)],
	},
	# 3: Central Riverside Teahouse Patron
	{
		"glb": 3, "name": "茶棚姑嫂", "speed": 1.32,
		"shelter": Vector3(-16.5, 1.1, 8.5),
		"pts": [Vector3(-11.0, 1.1, 11.5), Vector3(-21.5, 1.1, 12.5), Vector3(-22.5, 1.1, 3.0), Vector3(-10.5, 1.1, 3.5)],
	},
	# 4: Central Granary & Watchtower Plaza Resident
	{
		"glb": 2, "name": "粮仓米商", "speed": 1.48,
		"shelter": Vector3(15.0, 1.1, 8.5),
		"pts": [Vector3(6.5, 1.1, 11.5), Vector3(12.5, 1.1, 3.0), Vector3(12.0, 1.1, -12.0), Vector3(2.0, 1.1, -3.5)],
	},
	# 5: Water Opera Stage & West Quay Stroller
	{
		"glb": 1, "name": "水榭听曲人", "speed": 1.36,
		"shelter": Vector3(-15.5, 1.1, -33.0),
		"pts": [Vector3(-12.0, 1.1, -14.0), Vector3(-14.5, 1.1, -29.5), Vector3(-23.5, 1.1, -26.0), Vector3(-22.0, 1.1, -10.0)],
	},
	# 6: West Mill Lane Farmer
	{
		"glb": 0, "name": "西岸稻农", "speed": 1.46,
		"shelter": Vector3(-62.0, 1.1, 4.0),
		"pts": [Vector3(-56.0, 1.1, 8.0), Vector3(-56.5, 1.1, -12.5), Vector3(-62.0, 1.1, -11.5), Vector3(-60.0, 1.1, 5.5)],
	},
	# 7: East Boatbuilding Workshop Apprentice
	{
		"glb": 3, "name": "东坞小匠", "speed": 1.42,
		"shelter": Vector3(58.0, 1.1, -14.0),
		"pts": [Vector3(54.5, 1.1, -14.0), Vector3(55.5, 1.1, 1.5), Vector3(52.0, 1.1, -6.0), Vector3(55.0, 1.1, -22.5)],
	},
]

var game
var map_enabled: bool = false
var residents: Array = []
var rng := RandomNumberGenerator.new()


func setup(main_game):
	game = main_game
	rng.seed = 2035109
	_spawn_all()
	set_map_enabled(false)


func set_map_enabled(on: bool):
	map_enabled = on
	visible = on
	for r in residents:
		var body: StaticBody3D = r.get("body")
		if is_instance_valid(body):
			body.collision_layer = LAYER_BULLET_PASS if on else 0


func reset_for_run():
	for i in residents.size():
		var r: Dictionary = residents[i]
		var pts: Array = r.pts
		var p0: Vector3 = pts[0]
		p0.y = ChengzhuangLayout.height(p0.x, p0.z)
		r.node.position = p0
		r.wp_idx = 1 % pts.size()
		r.pause_t = rng.randf_range(0.4, 2.2)
		r.panic_t = 0.0
		_play_anim(r, "Idle")


func on_gunshot_near(shot_pos: Vector3):
	if not map_enabled:
		return
	for r in residents:
		var pos: Vector3 = r.node.position
		if pos.distance_to(shot_pos) <= 32.0:
			r.panic_t = 6.5
			r.pause_t = 0.0
			_play_anim(r, "Jog")


func _spawn_all():
	var templates: Array = []
	for gp in VILLAGER_GLBS:
		templates.append(load(gp) if ResourceLoader.exists(gp) else null)

	residents.clear()
	for i in ROUTES.size():
		var spec: Dictionary = ROUTES[i]
		var root := Node3D.new()
		root.name = "LivingVillager_%d" % i
		var p0: Vector3 = spec.pts[0]
		p0.y = ChengzhuangLayout.height(p0.x, p0.z)
		root.position = p0
		add_child(root)

		var ap: AnimationPlayer = null
		var tpl = templates[int(spec.glb) % templates.size()]
		if tpl != null:
			var inst: Node = tpl.instantiate()
			root.add_child(inst)
			ap = inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
			if ap != null:
				for an in ap.get_animation_list():
					var a := ap.get_animation(an)
					if a != null:
						a.loop_mode = Animation.LOOP_LINEAR

		# Solid capsule on LAYER_BULLET_PASS (2048): player never clips villagers, and bullets pass cleanly with ZERO floating decals!
		var body := StaticBody3D.new()
		body.name = "FriendlyVillagerBody_%d" % i
		body.collision_layer = LAYER_BULLET_PASS
		body.add_to_group("solid_props")
		body.add_to_group("friendly_npcs")
		var cshape := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.34
		cap.height = 1.62
		cshape.shape = cap
		cshape.position = Vector3(0.0, 0.82, 0.0)
		body.add_child(cshape)
		root.add_child(body)

		var lbl := Label3D.new()
		lbl.text = str(spec.name)
		lbl.font = game.font
		lbl.font_size = 30
		lbl.pixel_size = 0.0046
		lbl.modulate = Color("eef9f2")
		lbl.outline_size = 5
		lbl.outline_modulate = Color("0c1c1e")
		lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		lbl.position = Vector3(0.0, 1.98, 0.0)
		lbl.visibility_range_end = 22.0
		root.add_child(lbl)

		var rec := {
			"node": root,
			"body": body,
			"anim": ap,
			"cur_anim": "",
			"lbl": lbl,
			"base_name": str(spec.name),
			"greeting": GREETINGS[i % GREETINGS.size()],
			"pts": spec.pts,
			"shelter": spec.shelter,
			"speed": float(spec.speed),
			"wp_idx": 1 % spec.pts.size(),
			"pause_t": rng.randf_range(0.5, 3.0),
			"panic_t": 0.0,
		}
		residents.append(rec)
		_play_anim(rec, "Idle")


func _play_anim(rec: Dictionary, pref: String):
	if rec.cur_anim == pref:
		return
	var ap: AnimationPlayer = rec.anim
	if not is_instance_valid(ap):
		return
	for an in ap.get_animation_list():
		if an.to_lower().contains(pref.to_lower()):
			ap.play(an, 0.18)
			rec.cur_anim = pref
			return


func _process(delta: float):
	if not map_enabled or not is_instance_valid(game) or game.paused:
		return
	var ppos: Vector3 = game.player.position if is_instance_valid(game.player) else Vector3(0.0, 1.1, 60.0)

	for r in residents:
		var node: Node3D = r.node
		var ap: AnimationPlayer = r.anim
		var dist_p := node.position.distance_to(ppos)
		if dist_p > 52.0:
			if is_instance_valid(ap) and ap.is_playing():
				ap.pause()
			continue
		elif is_instance_valid(ap) and not ap.is_playing() and r.cur_anim != "":
			ap.play()

		# Friendly proximity greeting bubble when player walks right past a villager!
		var lbl: Label3D = r.lbl
		if is_instance_valid(lbl):
			if r.panic_t > 0.0:
				lbl.text = "%s\n「哎呀有枪声，快避一避！」" % str(r.base_name)
				lbl.modulate = Color("ffd088")
			elif dist_p < 5.2:
				lbl.text = "%s\n「%s」" % [str(r.base_name), str(r.greeting)]
				lbl.modulate = Color("fff2b2")
			else:
				lbl.text = str(r.base_name)
				lbl.modulate = Color("e2f5ee")

		# Pause gently if chatting or right beside player
		if r.panic_t > 0.0:
			r.panic_t = maxf(0.0, float(r.panic_t) - delta)
			var sh: Vector3 = r.shelter
			var dvec := Vector3(sh.x - node.position.x, 0.0, sh.z - node.position.z)
			if dvec.length() > 1.2:
				var dir := dvec.normalized()
				var step_p := node.position + dir * (3.1 * delta)
				step_p.y = ChengzhuangLayout.height(step_p.x, step_p.z)
				node.position = step_p
				node.rotation.y = lerp_angle(node.rotation.y, atan2(dir.x, dir.z), clampf(delta * 8.0, 0.0, 1.0))
				_play_anim(r, "Jog")
			else:
				_play_anim(r, "Idle")
			continue

		if dist_p < 3.4:
			# Turn warmly toward the player and wave/chat!
			var to_p := Vector3(ppos.x - node.position.x, 0.0, ppos.z - node.position.z)
			if to_p.length() > 0.15:
				node.rotation.y = lerp_angle(node.rotation.y, atan2(to_p.x, to_p.z), clampf(delta * 5.0, 0.0, 1.0))
			_play_anim(r, "Wave")
			continue

		if float(r.pause_t) > 0.0:
			r.pause_t = float(r.pause_t) - delta
			_play_anim(r, "Wave" if fmod(float(r.pause_t), 3.0) > 1.6 else "Idle")
			continue

		var target: Vector3 = r.pts[int(r.wp_idx)]
		var delta_xz := Vector3(target.x - node.position.x, 0.0, target.z - node.position.z)
		var dist := delta_xz.length()
		if dist < 0.65:
			r.wp_idx = (int(r.wp_idx) + 1) % r.pts.size()
			r.pause_t = rng.randf_range(2.2, 4.4)
			_play_anim(r, "Idle")
		else:
			var dir := delta_xz / dist
			var nxt := node.position + dir * (float(r.speed) * delta)
			nxt.y = ChengzhuangLayout.height(nxt.x, nxt.z)
			node.position = nxt
			node.rotation.y = lerp_angle(node.rotation.y, atan2(dir.x, dir.z), clampf(delta * 5.5, 0.0, 1.0))
			_play_anim(r, "Walk")
