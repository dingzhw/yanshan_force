extends Node3D
## Extensible Ranger ('游侠') Roster, Active [V] Skill System, Camp Liaison Bounties ('烟山名望') & Character Codex (v0.8.3).
## - Default Ranger: '少羽' (Shaoyu) — Active [V] Skill '天生神力' (Innate Might):
##   Heavy ground-slam punch knocking nearby word soldiers flat for 1.5s (30.0s cooldown),
##   staggering Bosses & Yanxia Cave Acoustic Warden cleanly.
## - Designed as an extensible multi-ranger foundation for v0.9.0 reputation-based recruitment.

const SHAOYU_SKILL_RADIUS := 7.8
const SHAOYU_KNOCKDOWN_SECONDS := 1.5
const SHAOYU_COOLDOWN_SECONDS := 30.0

const RANGERS := {
	"shaoyu": {
		"id": "shaoyu",
		"name": "少羽",
		"title": "破阵游侠",
		"en": "Shaoyu · Vanguard Ranger",
		"skill_name": "天生神力",
		"skill_key": "V",
		"skill_cooldown": SHAOYU_COOLDOWN_SECONDS,
		"skill_radius": SHAOYU_SKILL_RADIUS,
		"skill_duration": SHAOYU_KNOCKDOWN_SECONDS,
		"skill_desc": "按 [V] 朝地面挥出重拳，以震地冲击波将周围 7.8m 内的词兵短暂震倒在地 1.5 秒（对首领与古洞石卫触发硬直打断），冷却 30 秒。",
		"passive_desc": "山野韧骨：烟山首位常驻游侠，兼具稳健枪法与近身解围能力。",
		"reputation_req": 0,
		"available": true,
		"accent": Color("ffd15c"),
	},
	"tingfeng": {
		"id": "tingfeng",
		"name": "林听风",
		"title": "听风斥候",
		"en": "Lin Tingfeng · Recon Ranger",
		"skill_name": "听风鹰眼",
		"skill_key": "V",
		"skill_cooldown": 28.0,
		"skill_radius": 45.0,
		"skill_duration": 6.0,
		"skill_desc": "【后续版本开放】短时高亮远处营地与弱点词盾，显著提升远距狙词稳瞄能力。",
		"passive_desc": "山风耳目：擅长远距开镜侦察与听音索敌。",
		"reputation_req": 300,
		"available": false,
		"accent": Color("5ce8ff"),
	},
	"qinghe": {
		"id": "qinghe",
		"name": "苏青禾",
		"title": "悬壶游侠",
		"en": "Su Qinghe · Field Medic",
		"skill_name": "青囊脉冲",
		"skill_key": "V",
		"skill_cooldown": 35.0,
		"skill_radius": 6.5,
		"skill_duration": 6.0,
		"skill_desc": "按 [V] 瞬发纳米急救青囊脉冲：回复 +40 生命与 +35 护盾、立刻装满当前弹匣，并获得 6 秒快速换弹增益（1.75×），冷却 35 秒。",
		"passive_desc": "本草通识：采摘山野奇植与使用应急医疗包享有 +35% 额外生命与护盾回复。",
		"reputation_req": 600,
		"available": true,
		"accent": Color("6be39b"),
	},
	"zhuying": {
		"id": "zhuying",
		"name": "竹影",
		"title": "踏雾潜行",
		"en": "Zhuying · Stealth Ranger",
		"skill_name": "竹影轻身",
		"skill_key": "V",
		"skill_cooldown": 32.0,
		"skill_radius": 0.0,
		"skill_duration": 5.5,
		"skill_desc": "按 [V] 踏入幽青轻身潜行 5.5 秒：移速提升 +28%、步履完全无声，并将烟霞古洞循音石卫近身感知圈压制至 2.2m，冷却 32 秒。",
		"passive_desc": "林下潜踪：常态脚步与开镜声纹噪声降低 55%，古洞循音石卫近身感应距离缩至 4.6m。",
		"reputation_req": 900,
		"available": true,
		"accent": Color("38e8df"),
	},
}

const RANGER_ORDER := ["shaoyu", "tingfeng", "qinghe", "zhuying"]

const CHARACTER_CARDS := [
	{
		"id": "shaoyu",
		"name": "游侠 · 少羽",
		"role": "默认出战主角 · 破阵游侠",
		"faction": "烟山游侠小队",
		"icon": "⚡",
		"color": Color("ffd15c"),
		"bio": "生长于诚庄山麓的少年游侠，力大沉稳，熟稔烟山竹径与溪谷。面对雾隐帮步步紧逼，少羽背起 YS-04 卡宾枪踏入山林，一边破译英文密电、搜集散落遗珍，一边护守家乡安宁。",
		"tactical": "专属 [V] 技能「天生神力」：重拳砸地将周围 7.8m 词兵震倒 1.5 秒（30s CD），被近身包抄或连错狂暴时是绝佳解围反击利器。",
		"unlock_hint": "初始默认解锁",
	},
	{
		"id": "chen_guide",
		"name": "陈向导 · 营地联络员",
		"role": "烟山巡护联络官 · 委托发布者",
		"faction": "烟山游侠小队",
		"icon": "🧭",
		"color": Color("8de8c0"),
		"bio": "常年驻守烟山山脚营地的老巡护员，对东岭望稻亭、石拱古桥与先民石窟了如指掌。负责统筹每日烟山巡护委托、签发「烟山名望」，并在序章引导新游侠熟悉实战。",
		"tactical": "每局出击前可在营地帐篷旁按 [F] 找陈向导查看或更换今日随机委托，完成后即时获得烟山名望与行动币。",
		"unlock_hint": "与营地联络员「陈向导」对话或完成序章解锁",
	},
	{
		"id": "mistbound_syndicate",
		"name": "雾隐帮 · 词盾巡逻编队",
		"role": "盘踞烟山 6 处营地的敌对帮派",
		"faction": "雾隐帮",
		"icon": "⚔",
		"color": Color("ff9d7d"),
		"bio": "借江南山雾潜入烟山的神秘帮派，下辖突击兵、高速侦察蜂与红激光狙击卫三类词兵，身佩以英语密令驱动的全息护盾，妄图窃取诚庄先民遗珍。",
		"tactical": "按顶部中文或自动英文读音命中对应词兵：瞄头 1 枪秒、词盾 2 枪破；少羽近身按 [V] 可震倒整队创造稳瞄爆头窗口。",
		"unlock_hint": "在正式战斗中肃清任意 1 座雾隐帮营地解锁",
	},
	{
		"id": "vanguard_boss",
		"name": "铁面词卫 · 雾隐先锋",
		"role": "普通行动 B 区竹林总坛统领",
		"faction": "雾隐帮",
		"icon": "🛡",
		"color": Color("ff8066"),
		"bio": "雾隐帮镇守 B 区竹林总坛的重甲先锋，铁面覆额、持重型火力压制山脊，掌握着 B 点撤离信标的加密密钥。",
		"tactical": "拥有 720 HP 与周期性 5.5 秒重炮红圈轰炸（半血双圈）。击碎词盾暴露胸口红核暴击输出，可用 [G] 烟雾 EMP 或 [V] 天生神力打断其瞄准。",
		"unlock_hint": "在普通行动中击败「雾隐先锋·铁面词卫」解锁",
	},
	{
		"id": "skyfall_overlord",
		"name": "玄铁词尊 · 雾隐机关王",
		"role": "机密行动天降巨型五盾首领",
		"faction": "雾隐帮",
		"icon": "👑",
		"color": Color("ff5c66"),
		"bio": "雾隐帮秘造的 4 米高玄铁鎏金重型机关统领，仅在机密行动惊动 B 区总坛时伴随震地轰鸣从天而降，全身覆盖五面连锁词盾阵列。",
		"tactical": "匕首无法劈开其玄铁重甲！必须严格按顶部 1→5 顺序以步枪逐一击破 5 块词盾，打错顺序会立刻怒吼回满 500 HP 并重洗词序。",
		"unlock_hint": "在机密行动中击败「雾隐机关王·玄铁词尊」解锁",
	},
	{
		"id": "cave_warden",
		"name": "古洞循音石卫",
		"role": "烟霞古洞千年喀斯特听声守卫",
		"faction": "烟山秘境",
		"icon": "🔊",
		"color": Color("56e8ff"),
		"bio": "沉眠于烟霞古洞一线天石窟的古老机关石卫，双目已盲却能凭借幽蓝声纹肋骨捕捉洞内每一丝脚步与枪响，世代守护先民耕读岩画与寒潭茶灶。",
		"tactical": "仅在烟霞古洞范围内巡逻追击（撤出洞口即脱战）。击中其 0.30m 胸前蓝核不会使其晕厥，反而会触发立刻双臂护核并释放声波反击！此时迅速按 [C]/[Z] 进入潜行静默 1.5 秒，石卫便会放弃搜索并再度放开双臂；可用 [G] 烟雾助消声脱搜，或用少羽 [V] 天生神力短暂震开双臂 1.0 秒抢打核心。",
		"unlock_hint": "在正式战斗中击败「古洞循音石卫」解锁",
	},
	{
		"id": "tingfeng",
		"name": "林听风 · 听风斥候",
		"role": "后续可招募游侠（后续版本开放）",
		"faction": "烟山游侠小队",
		"icon": "🦅",
		"color": Color("5ce8ff"),
		"bio": "常年在东岭望稻亭观风测候的青年斥候，双耳极灵，能凭百米外林间风声分辨敌营方位。烟山名望达到 300 即可解锁人物小传，出战模型将在后续版本开放。",
		"tactical": "预告 [V] 技能「听风鹰眼」：短时高亮远处营地与词兵弱点，强化远距开镜狙词手感（暂未开放出战）。",
		"unlock_hint": "累计「烟山名望」达 300 解锁档案（后续版本开放出战）",
	},
	{
		"id": "qinghe",
		"name": "苏青禾 · 悬壶游侠",
		"role": "可切换出战游侠 · 战地急救与疾装支援",
		"faction": "烟山游侠小队",
		"icon": "🌿",
		"color": Color("6be39b"),
		"bio": "出身江南草药世家的青年女游侠，盘高发髻、系翠青发带、着米白战术短褂，熟识烟山八大奇植与山泉茶理，随身携带自制纳米青囊急救装置。累计烟山名望达 600（或开启试玩快捷开关）即可切换出战。",
		"tactical": "专属 [V] 技能「青囊脉冲」：瞬回 +40 生命与 +35 护盾、立刻装满当前弹匣，并享 6 秒 1.75× 快速换弹（35s CD）；被动「本草通识」令医疗包与山野奇植回复 +35%。",
		"unlock_hint": "累计「烟山名望」达 600 解锁出战与档案",
	},
	{
		"id": "zhuying",
		"name": "竹影 · 踏雾潜行",
		"role": "可切换出战游侠 · 无声疾行与古洞克星",
		"faction": "烟山游侠小队",
		"icon": "🗡",
		"color": Color("38e8df"),
		"bio": "长驻烟霞古洞外竹海的轻装潜行游侠，银青高马尾配曜黑机能护肩与翠青纹饰战术服，步履轻盈如风过篁梢。累计烟山名望达 900（或开启试玩快捷开关）即可切换出战。",
		"tactical": "专属 [V] 技能「竹影轻身」：5.5 秒完全无声 + 移速 +28% 并把古洞循音石卫近身感应圈压至 2.2m（32s CD）；被动「林下潜踪」常态降噪 55%、石卫近身感应缩至 4.6m。",
		"unlock_hint": "累计「烟山名望」达 900 解锁出战与档案",
	},
	{
		"id": "saeed_fiery_owl",
		"name": "赤枭 · 赛伊德（Captain Saeed）",
		"role": "阿萨拉堡垒 · 普通行动行政堡垒首领",
		"faction": "阿萨拉卫队",
		"icon": "🦅",
		"color": Color("e05246"),
		"bio": "原为阿萨拉荒漠山谷猎人之子，因哈夫克集团强修「零号大坝」摧毁家乡并害死父亲，愤而加入阿萨拉卫队并凭冷酷孤狼伏击术晋升行政堡垒指挥官，代号「赤枭」。口头禅：「父亲教导我，好的猎人懂得尊重猎物……但你，不配！」",
		"tactical": "擅长敏捷侧向翻滚位移、燃烧弹红圈封路与三阶段多词盾拉锯。看到「我看到你了，小耗子！」或燃烧预警圈立刻疾跑避让，破盾后抓住单发红核脉冲稳准反击！",
		"unlock_hint": "解锁「阿萨拉堡垒」并在普通行动击败赤枭·赛伊德解锁",
	},
	{
		"id": "reis_warlord",
		"name": "军阀 · 雷斯（Warlord Reis）",
		"role": "阿萨拉堡垒 · 机密行动行政堡垒统领",
		"faction": "阿萨拉卫队",
		"icon": "🎷",
		"color": Color("f6c34e"),
		"bio": "出身阿萨拉旧贵族世家的前王室军官，局势动荡后率重甲卫队自立山头。行事霸道讲究排场，最爱在战火中架起古董留声机播放古典交响乐指挥战斗。口头禅：「把留声机开大声点！没有交响乐的战场，简直粗俗不堪！」",
		"tactical": "机密行动专属重装首领！两轮制高危对决：第一轮需按顺序精准破除 5 面重词盾（打错重置），第二轮携 3 面公转金盾与重型霰弹逼近冲锋，击破即掉落阿萨拉高阶珍宝。",
		"unlock_hint": "在阿萨拉堡垒【机密行动】击败军阀·雷斯解锁",
	},
	{
		"id": "ahsarah_guard",
		"name": "阿萨拉卫队 · 荒漠游击编队",
		"role": "盘踞水泥厂、巴克什集市与大坝哨所的本土武装",
		"faction": "阿萨拉卫队",
		"icon": "🏜",
		"color": Color("d8a66a"),
		"bio": "由本土部族与失地居民组成的沙漠游击武装，身着卡其战术服、佩赤红阿拉伯头巾，誓要从哈夫克集团手中夺回零号大坝水源。交火时最爱大喊：「来！咱俩练练！」",
		"tactical": "依托巴克什砂岩拱门与沙袋掩体包抄，配合英语词盾阵型稳步推进。善用高台掩体与 [Q]/[E] 探头逐一破盾爆头。",
		"unlock_hint": "进入「阿萨拉堡垒」战区自动解锁",
	},
	{
		"id": "haavk_corp",
		"name": "哈夫克集团 · 科技护卫编队",
		"role": "驻守东区变电站的高科技财团私军",
		"faction": "哈夫克集团（HAAVK）",
		"icon": "🔷",
		"color": Color("3ae8ff"),
		"bio": "2035 年以能源水利开发为名进驻阿萨拉的跨国科技巨头，修建零号大坝与巴别通讯塔，并在暗中秘密研发极具价值的「曼德尔加密砖」。其私军身着纯白复合装甲与发光青蓝护目镜。",
		"tactical": "驻守东区变电站重地，火力精准且守护高阶加密箱。善用 [G] 烟雾 EMP 干扰其青蓝光学面罩视野。",
		"unlock_hint": "在阿萨拉堡垒清剿东区变电站或进入战区解锁",
	},
]

const BOUNTY_POOL := [
	{"id": "slam_2_enemies", "title": "天生神力破阵", "desc": "本局按 [V] 发动「天生神力」累计震倒至少 2 名词兵", "event": "slam_enemies", "target": 2, "rep": 30, "coins": 40},
	{"id": "clear_camp_1", "title": "清剿雾隐前哨", "desc": "本局彻底肃清任意 1 座雾隐帮战斗营地（3 波）", "event": "camp_cleared", "target": 1, "rep": 35, "coins": 45},
	{"id": "crack_2_boxes", "title": "战地密电破译", "desc": "本局通过英文拼写成功开启 2 个物资箱或密码箱", "event": "box_cracked", "target": 2, "rep": 30, "coins": 40},
	{"id": "streak_5", "title": "连珠妙语五连击", "desc": "本局实战中达成连续答对 5 题", "event": "best_streak", "target": 5, "rep": 35, "coins": 50},
	{"id": "defeat_boss", "title": "斩首竹林统领", "desc": "本局击败 B 区竹林总坛首领（铁面词卫或玄铁词尊）", "event": "boss_defeated", "target": 1, "rep": 50, "coins": 70},
	{"id": "defeat_warden", "title": "静步破音石卫", "desc": "本局击败烟霞古洞「古洞循音石卫」", "event": "warden_defeated", "target": 1, "rep": 55, "coins": 80},
]

var game
var rng := RandomNumberGenerator.new()
var skill_cooldown_left: float = 0.0
var qinghe_reload_boost_left: float = 0.0
var zhuying_stealth_left: float = 0.0
var slam_uses_run: int = 0
var qinghe_uses_run: int = 0
var zhuying_uses_run: int = 0
var knocked_down_run: int = 0
var shockwaves: Array = []

# Camp Liaison NPC ('陈向导') for Formal Combat & Practice Camp (hidden during Prologue)
var camp_npc_node: Node3D
var active_bounty: Dictionary = {}
var bounty_progress: int = 0
var bounty_done: bool = false
var bounty_rerolled: bool = false

# Modal UI for Ranger & Camp Liaison Bounty Board
var busy: bool = false
var modal_overlay: Control
var modal_title: Label
var modal_ranger_body: Label
var modal_ranger_buttons: Dictionary = {}
var modal_bounty_body: Label
var modal_reroll_btn: Button
var modal_status: Label

func setup(g):
	game = g
	rng.randomize()
	_build_camp_npc()
	_build_modal_ui()
	reset_for_run(false, false)

const CHEN_GUIDE_GLB := "res://assets/slice/npc_chen_guide.glb"

func _build_camp_npc():
	camp_npc_node = Node3D.new()
	camp_npc_node.name = "CampBountyGuideNPC"
	var at: Vector3 = game.active_layout.on_ground(game.active_layout.SPAWN + Vector3(3.6, 0.0, -2.3))
	camp_npc_node.position = at
	camp_npc_node.rotation.y = -0.78
	camp_npc_node.set_meta("camp_bounty_npc", true)
	add_child(camp_npc_node)

	# v0.9.7 Sculpted & skeletally animated Chen Guide (Blender Studio CC0 face + eyes + scout hat + binoculars + Idle_Camp!)
	var rig_loaded := false
	if ResourceLoader.exists(CHEN_GUIDE_GLB):
		if not game.scene_cache.has(CHEN_GUIDE_GLB):
			game.scene_cache[CHEN_GUIDE_GLB] = load(CHEN_GUIDE_GLB)
		var packed = game.scene_cache.get(CHEN_GUIDE_GLB)
		if packed is PackedScene:
			var chen_rig: Node3D = packed.instantiate()
			chen_rig.name = "ChenGuideRig"
			chen_rig.position = Vector3(0.0, 0.05, 0.0)
			camp_npc_node.add_child(chen_rig)
			var ap := chen_rig.find_child("AnimationPlayer", true, false) as AnimationPlayer
			if is_instance_valid(ap):
				for aname in ap.get_animation_list():
					var anim := ap.get_animation(aname)
					if anim != null:
						anim.loop_mode = Animation.LOOP_LINEAR
				if ap.has_animation("Idle_Camp"):
					ap.play("Idle_Camp")
				elif not ap.get_animation_list().is_empty():
					ap.play(ap.get_animation_list()[0])
			rig_loaded = true
	if not rig_loaded:
		var coat_mat := StandardMaterial3D.new()
		coat_mat.albedo_color = Color("2b5a4d")
		coat_mat.roughness = 0.72
		var scarf_mat := StandardMaterial3D.new()
		scarf_mat.albedo_color = Color("d8a948")
		scarf_mat.roughness = 0.55
		var skin_mat := StandardMaterial3D.new()
		skin_mat.albedo_color = Color("e8c4a2")
		skin_mat.roughness = 0.62
		var boot_mat := StandardMaterial3D.new()
		boot_mat.albedo_color = Color("2b2623")
		boot_mat.roughness = 0.85
		for lx in [-0.14, 0.14]:
			var leg: MeshInstance3D = game._mesh_box(camp_npc_node, Vector3(lx, 0.42, 0), Vector3(0.18, 0.84, 0.20), Color("2b2623"), false)
			leg.material_override = boot_mat
		var torso: MeshInstance3D = game._mesh_box(camp_npc_node, Vector3(0, 1.14, 0), Vector3(0.50, 0.64, 0.28), Color("2b5a4d"), false)
		torso.material_override = coat_mat
		var scarf: MeshInstance3D = game._mesh_box(camp_npc_node, Vector3(0, 1.44, 0.02), Vector3(0.54, 0.12, 0.32), Color("d8a948"), false)
		scarf.material_override = scarf_mat
		var head: MeshInstance3D = game._mesh_box(camp_npc_node, Vector3(0, 1.66, 0), Vector3(0.30, 0.30, 0.30), Color("e8c4a2"), false)
		head.material_override = skin_mat
		var brim: MeshInstance3D = game._mesh_box(camp_npc_node, Vector3(0, 1.82, 0.03), Vector3(0.52, 0.05, 0.48), Color("28473c"), false)
		brim.material_override = coat_mat

	# Solid NPC body cylinder collider so players walk cleanly around Chen Guide instead of clipping through him
	var npc_body := StaticBody3D.new()
	npc_body.name = "ChenGuideCollider"
	npc_body.add_to_group("solid_props")
	camp_npc_node.add_child(npc_body)
	var npc_col := CollisionShape3D.new()
	var npc_cyl := CylinderShape3D.new()
	npc_cyl.radius = 0.36
	npc_cyl.height = 1.82
	npc_col.shape = npc_cyl
	npc_col.position = Vector3(0.0, 0.91, 0.0)
	npc_body.add_child(npc_col)

	var beacon := MeshInstance3D.new()
	var b_cyl := CylinderMesh.new()
	b_cyl.top_radius = 0.46
	b_cyl.bottom_radius = 0.48
	b_cyl.height = 0.05
	beacon.mesh = b_cyl
	beacon.position.y = 0.03
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color("ffd15c")
	bmat.emission_enabled = true
	bmat.emission = Color("ffd15c")
	bmat.emission_energy_multiplier = 0.65
	beacon.material_override = bmat
	camp_npc_node.add_child(beacon)

	var lbl: Label3D = game._label3d(camp_npc_node, "陈向导 · 烟山委托与游侠档案\n[F] 查看名望委托", Vector3(0, 2.26, 0), 26, Color("ffd87a"))
	lbl.pixel_size = 0.0052
	lbl.visibility_range_end = 18.0

func reposition_camp_npc():
	if is_instance_valid(camp_npc_node):
		var hide_custom: bool = is_instance_valid(game) and ((game.has_method("is_jingtang_map") and game.is_jingtang_map()) or (game.has_method("is_chengzhuang_map") and game.is_chengzhuang_map()))
		var show_chen: bool = not hide_custom
		camp_npc_node.visible = show_chen
		if show_chen:
			camp_npc_node.position = game.active_layout.on_ground(game.active_layout.SPAWN + Vector3(3.6, 0.0, -2.3))

func _build_modal_ui():
	modal_overlay = Control.new()
	modal_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	game.ui.add_child(modal_overlay)

	var veil := ColorRect.new()
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.color = Color(0.02, 0.045, 0.055, 0.90)
	modal_overlay.add_child(veil)

	game._panel(modal_overlay, Rect2(190, 82, 900, 556), Color(0.04, 0.09, 0.112, 0.98), Color("ffd15c"))
	modal_title = game._text(modal_overlay, "🧭 陈向导 · 游侠小队与烟山名望委托", Vector2(224, 102), Vector2(680, 38), 25, Color("ffd15c"))
	game._button(modal_overlay, "返回行动 [Esc]", Rect2(918, 102, 140, 38), close_npc_modal)

	game._panel(modal_overlay, Rect2(224, 152, 832, 206), Color(0.06, 0.12, 0.14, 0.95), Color("8de8c0"))
	modal_ranger_body = game._text(modal_overlay, "", Vector2(242, 162), Vector2(796, 134), 14, game.CREAM)
	modal_ranger_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	modal_ranger_buttons.clear()
	var switch_order := ["shaoyu", "qinghe", "zhuying", "tingfeng"]
	for bi in switch_order.size():
		var rid: String = switch_order[bi]
		var btn: Button = game._button(modal_overlay, "", Rect2(242 + bi * 201, 304, 192, 42), func():
			if select_ranger(rid, true):
				_refresh_modal_text()
		)
		btn.add_theme_font_size_override("font_size", 12)
		modal_ranger_buttons[rid] = btn

	game._panel(modal_overlay, Rect2(224, 368, 832, 174), Color(0.09, 0.085, 0.045, 0.95), Color("ffd15c"))
	modal_bounty_body = game._text(modal_overlay, "", Vector2(242, 378), Vector2(796, 110), 15, Color("fff0c8"))
	modal_bounty_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	modal_reroll_btn = game._button(modal_overlay, "更换本局委托（限 1 次）", Rect2(242, 494, 236, 36), _reroll_bounty)
	modal_status = game._text(modal_overlay, "", Vector2(224, 550), Vector2(832, 68), 14, Color("9ec8b9"))
	modal_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	modal_overlay.hide()

func active_ranger_id() -> String:
	game.rules.ensure_ranger_profile()
	var rid := str(game.rules.profile.get("active_ranger", "shaoyu"))
	return rid if RANGERS.has(rid) and bool(RANGERS[rid].get("available", false)) else "shaoyu"

func active_ranger() -> Dictionary:
	return RANGERS[active_ranger_id()]

func is_ranger_unlocked(rid: String) -> bool:
	if not RANGERS.has(rid) or not bool(RANGERS[rid].get("available", false)):
		return false
	return game.rules.is_ranger_playable(rid)

func select_ranger(rid: String, announce: bool = true) -> bool:
	if not RANGERS.has(rid):
		return false
	var r: Dictionary = RANGERS[rid]
	if not bool(r.get("available", false)):
		if announce and is_instance_valid(game):
			game._notice("🦅 %s 正在筹备中，将在后续版本开放出战！" % str(r.name), Color("9ec8d8"))
		return false
	if not is_ranger_unlocked(rid):
		if announce and is_instance_valid(game):
			game._notice("🔒 需烟山名望达到 %d 解锁【%s】（也可在 ⚙ 设置中开启游侠试玩快捷开关）" % [int(r.reputation_req), str(r.name)], Color("ffd27d"))
		return false
	game.rules.ensure_ranger_profile()
	var changed: bool = str(game.rules.profile.get("active_ranger", "shaoyu")) != rid
	game.rules.profile["active_ranger"] = rid
	qinghe_reload_boost_left = 0.0
	zhuying_stealth_left = 0.0
	skill_cooldown_left = 0.0
	if is_instance_valid(game):
		if game.has_method("apply_active_ranger_visuals"):
			game.apply_active_ranger_visuals()
		if changed:
			game._save()
		if announce:
			game.play_sfx("cipher_unlock", -12)
			game._notice("✦ 已切换出战游侠：【%s · %s】 — [V] %s" % [str(r.name), str(r.title), str(r.skill_name)], r.accent)
	return true

func heal_bonus_multiplier() -> float:
	return 1.35 if active_ranger_id() == "qinghe" else 1.0

func reload_speed_multiplier() -> float:
	return 1.75 if qinghe_reload_boost_left > 0.0 else 1.0

func move_speed_multiplier() -> float:
	return 1.28 if zhuying_stealth_left > 0.0 else 1.0

func is_stealth_silent() -> bool:
	return zhuying_stealth_left > 0.0

func noise_multiplier() -> float:
	if zhuying_stealth_left > 0.0:
		return 0.0
	return 0.45 if active_ranger_id() == "zhuying" else 1.0

func warden_proximity_override(default_radius: float) -> float:
	if zhuying_stealth_left > 0.0:
		return minf(default_radius, 2.2)
	if active_ranger_id() == "zhuying":
		return minf(default_radius, 4.6)
	return default_radius

func active_buff_hud_tag() -> String:
	if qinghe_reload_boost_left > 0.0:
		return "🌿 疾装 %.1fs" % qinghe_reload_boost_left
	if zhuying_stealth_left > 0.0:
		return "🗡 无声疾行 %.1fs" % zhuying_stealth_left
	return ""

func reputation() -> int:
	game.rules.ensure_ranger_profile()
	return int(game.rules.profile.get("reputation", 0))

func reputation_rank() -> String:
	var r := reputation()
	if r >= 900:
		return "烟山宗师"
	if r >= 600:
		return "烟山名宿"
	if r >= 300:
		return "青竹侠客"
	if r >= 100:
		return "巡岭游侠"
	return "初入烟山"

func is_card_unlocked(card_id: String) -> bool:
	game.rules.ensure_ranger_profile()
	if card_id == "shaoyu":
		return true
	if card_id == "tingfeng":
		return reputation() >= 300
	if card_id == "qinghe":
		return reputation() >= 600
	if card_id == "zhuying":
		return reputation() >= 900
	return card_id in game.rules.profile.character_cards

func unlocked_card_count() -> int:
	var n := 0
	for c in CHARACTER_CARDS:
		if is_card_unlocked(str(c.id)):
			n += 1
	return n

func unlock_card(card_id: String, announce: bool = true) -> bool:
	game.rules.ensure_ranger_profile()
	var valid := false
	var card_name := card_id
	for c in CHARACTER_CARDS:
		if str(c.id) == card_id:
			valid = true
			card_name = str(c.name)
			break
	if not valid:
		return false
	if card_id in game.rules.profile.character_cards:
		return false
	game.rules.profile.character_cards.append(card_id)
	if announce and is_instance_valid(game):
		game._notice("📖 解锁人物小记：【%s】！可在「图鉴 → 人物小记」查阅" % card_name, Color("ffd87a"))
	return true

func reset_for_run(is_combat: bool, is_prologue: bool):
	skill_cooldown_left = 0.0
	qinghe_reload_boost_left = 0.0
	zhuying_stealth_left = 0.0
	slam_uses_run = 0
	qinghe_uses_run = 0
	zhuying_uses_run = 0
	knocked_down_run = 0
	bounty_progress = 0
	bounty_done = false
	bounty_rerolled = false
	for sw in shockwaves:
		if is_instance_valid(sw.node):
			sw.node.queue_free()
	shockwaves.clear()
	if is_instance_valid(camp_npc_node):
		var hide_jt: bool = is_instance_valid(game) and ((game.has_method("is_jingtang_map") and game.is_jingtang_map()) or (game.has_method("is_chengzhuang_map") and game.is_chengzhuang_map()))
		camp_npc_node.visible = (not is_prologue) and (not hide_jt)
	if is_combat and not is_prologue:
		active_bounty = BOUNTY_POOL[rng.randi_range(0, BOUNTY_POOL.size() - 1)].duplicate(true)
	else:
		active_bounty = {}
	if busy:
		close_npc_modal()

func _reroll_bounty():
	if not busy or bounty_done or bounty_rerolled or active_bounty.is_empty():
		return
	bounty_rerolled = true
	var cur_id := str(active_bounty.get("id", ""))
	var candidates: Array = []
	for b in BOUNTY_POOL:
		if str(b.id) != cur_id:
			candidates.append(b)
	if not candidates.is_empty():
		active_bounty = candidates[rng.randi_range(0, candidates.size() - 1)].duplicate(true)
		bounty_progress = 0
	game.play_sfx("cipher_unlock", -13)
	_refresh_modal_text()

func open_npc_modal():
	if busy or not is_instance_valid(modal_overlay):
		return
	unlock_card("chen_guide", false)
	busy = true
	game.paused = true
	game.player.active = false
	game.player.clear_movement_input()
	game.hud.hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh_modal_text()
	modal_overlay.show()

func close_npc_modal():
	if not busy:
		return
	busy = false
	modal_overlay.hide()
	game.paused = false
	game.player.active = true
	game.player.clear_movement_input()
	game.hud.show()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _refresh_modal_text():
	var r: Dictionary = active_ranger()
	var cur_id: String = active_ranger_id()
	var rep_now := reputation()
	modal_ranger_body.text = (
		"当前出战游侠：【%s · %s】  |  烟山名望：%d（%s）  |  已完成委托：%d\n" +
		"主动技能 [%s] %s（冷却 %.0f 秒）：%s\n" +
		"被动特质：%s\n" +
		"点击下方按钮即时切换出战游侠（亦可在主菜单部署台切换）："
	) % [
		str(r.name), str(r.title), rep_now, reputation_rank(), int(game.rules.profile.get("bounties_completed", 0)),
		str(r.skill_key), str(r.skill_name), float(r.skill_cooldown), str(r.skill_desc),
		str(r.passive_desc)
	]
	var icons := {"shaoyu": "⚡", "qinghe": "🌿", "zhuying": "🗡", "tingfeng": "🦅"}
	for rid in modal_ranger_buttons.keys():
		var btn: Button = modal_ranger_buttons[rid]
		var rd: Dictionary = RANGERS[rid]
		var avail: bool = bool(rd.get("available", false))
		var unl: bool = is_ranger_unlocked(rid)
		if rid == cur_id:
			btn.text = "%s %s [出战中]" % [icons.get(rid, "✦"), str(rd.name)]
			btn.disabled = false
		elif not avail:
			btn.text = "%s %s [后续开放]" % [icons.get(rid, "✦"), str(rd.name)]
			btn.disabled = true
		elif unl:
			btn.text = "%s 切换：%s" % [icons.get(rid, "✦"), str(rd.name)]
			btn.disabled = false
		else:
			btn.text = "🔒 %s (名望%d)" % [str(rd.name), int(rd.reputation_req)]
			btn.disabled = false
	if active_bounty.is_empty():
		modal_bounty_body.text = "当前为自由靶场练习模式：可随时切换游侠并按 [V] 演练【%s】专属技能！\n进入「普通行动」或「机密行动」后，陈向导将为你派发每日烟山名望委托。" % str(r.skill_name)
		modal_reroll_btn.hide()
	else:
		var tgt := int(active_bounty.get("target", 1))
		var st_str := "✓ 已完成并入账！" if bounty_done else ("进行中（%d / %d）" % [mini(bounty_progress, tgt), tgt])
		modal_bounty_body.text = (
			"本局烟山随机委托：【%s】 — %s\n" +
			"任务目标：%s\n" +
			"完成奖励：+%d 烟山名望  ·  +%d 行动币"
		) % [
			str(active_bounty.title), st_str, str(active_bounty.desc),
			int(active_bounty.rep), int(active_bounty.coins)
		]
		modal_reroll_btn.visible = not bounty_done
		modal_reroll_btn.disabled = bounty_rerolled
		modal_reroll_btn.text = "本局已更换过委托" if bounty_rerolled else "更换本局委托（限 1 次）"
	modal_status.text = "提示：苏青禾（名望 600）与竹影（名望 900）已开放实机出战！家长/体验试玩亦可在 ⚙ 设置中开启游侠试玩快捷开关。"

func record_bounty_progress(event_key: String, amount: int = 1, set_max: bool = false):
	if not game.rules.combat_mode or game.rules.prologue_mode:
		return
	if active_bounty.is_empty() or bounty_done:
		return
	if str(active_bounty.get("event", "")) != event_key:
		return
	if set_max:
		bounty_progress = maxi(bounty_progress, amount)
	else:
		bounty_progress += amount
	var tgt := int(active_bounty.get("target", 1))
	if bounty_progress >= tgt:
		bounty_done = true
		var rep_gain := int(active_bounty.get("rep", 30))
		var coin_gain := int(active_bounty.get("coins", 40))
		game.rules.ensure_ranger_profile()
		game.rules.profile["reputation"] = int(game.rules.profile.get("reputation", 0)) + rep_gain
		game.rules.profile["bounties_completed"] = int(game.rules.profile.get("bounties_completed", 0)) + 1
		game.rules.profile.coins += coin_gain
		game.play_sfx("achievement_unlock", -8)
		game._notice("★ 完成陈向导委托【%s】！+%d 烟山名望 · +%d 行动币（当前名望 %d）" % [
			str(active_bounty.title), rep_gain, coin_gain, reputation()
		], Color("ffd86b"))

func bounty_hud_line() -> String:
	if active_bounty.is_empty():
		return ""
	var tgt := int(active_bounty.get("target", 1))
	if bounty_done:
		return "委托✓ %s" % str(active_bounty.title)
	return "委托：%s (%d/%d)" % [str(active_bounty.title), mini(bounty_progress, tgt), tgt]

func can_use_skill() -> bool:
	if not is_instance_valid(game) or not is_instance_valid(game.player):
		return false
	if game.paused or game.rules.phase not in ["active", "extracting"]:
		return false
	return skill_cooldown_left <= 0.001

func effective_skill_cooldown() -> float:
	var base_cd := float(active_ranger().skill_cooldown)
	if is_instance_valid(game) and game.rules != null and ("ranger_mastery" in game.rules.profile.owned):
		return maxf(16.0, base_cd - 8.0)
	return base_cd

func activate_skill() -> bool:
	if not is_instance_valid(game) or not is_instance_valid(game.player):
		return false
	if game.paused or game.rules.phase not in ["active", "extracting"]:
		return false
	var r: Dictionary = active_ranger()
	if skill_cooldown_left > 0.001:
		game.play_sfx("dry_fire", -14)
		game._notice("⏳ %s【%s】冷却中（剩余 %.1f 秒）" % [str(r.name), str(r.skill_name), skill_cooldown_left], Color("ffd27d"))
		return false

	var cd_now: float = effective_skill_cooldown()
	skill_cooldown_left = cd_now
	var rid: String = active_ranger_id()
	if rid == "qinghe":
		return _activate_qinghe_pulse(r, cd_now)
	if rid == "zhuying":
		return _activate_zhuying_stealth(r, cd_now)

	slam_uses_run += 1
	game.rules.inc_lore_stat("shaoyu_skill_uses", 1)
	if is_instance_valid(game.player.weapon_view) and game.player.weapon_view.has_method("trigger_ground_slam"):
		game.player.weapon_view.trigger_ground_slam()
	if is_instance_valid(game.player.player_body) and game.player.player_body.has_method("trigger_ground_slam"):
		game.player.player_body.trigger_ground_slam()
	game.play_sfx("skill_slam", -7)
	game.player.add_screen_shake(0.42)
	var origin: Vector3 = game.active_layout.on_ground(game.player.position)
	var fwd_flat: Vector3 = -game.player.camera.global_basis.z
	fwd_flat.y = 0.0
	var vfx_origin: Vector3 = game.active_layout.on_ground(origin + (fwd_flat.normalized() * 1.45 if fwd_flat.length_squared() > 0.01 else Vector3.ZERO))
	_spawn_ground_slam_vfx(vfx_origin, float(r.skill_radius))

	var knocked := 0
	var staggered_bosses := 0
	var rad := float(r.skill_radius)
	var dur := float(r.skill_duration)

	# 1) Knock down nearby Mistbound word soldiers (1.5s knockdown) & stagger Bosses (1.2s)
	if is_instance_valid(game.combat) and game.combat.in_field():
		for z_key in game.combat.troops.keys():
			if game.combat.zone_cleared.get(z_key, false):
				continue
			for s in game.combat.troops[z_key]:
				if not is_instance_valid(s) or s.defeated:
					continue
				var flat_d := Vector2(s.position.x - origin.x, s.position.z - origin.z).length()
				if flat_d > rad:
					continue
				var away := Vector3(s.position.x - origin.x, 0.0, s.position.z - origin.z)
				if away.length_squared() < 0.04:
					away = -game.player.camera.global_basis.z
					away.y = 0.0
				away = away.normalized()
				if s.archetype == s.Archetype.BOSS_WARDEN:
					s.stun(1.2)
					staggered_bosses += 1
				elif s.has_method("apply_knockdown"):
					s.apply_knockdown(dur, away * 3.8)
					knocked += 1
				else:
					s.stun(dur)
					knocked += 1

	# 2) v0.8.5: Briefly jolt Yanxia Cave Acoustic Warden's arm-shields open for 1.0s (NO stun!) if within shockwave range!
	if is_instance_valid(game.cave_warden) and game.cave_warden.is_alive():
		var cw_pos: Vector3 = game.cave_warden.root_node.position
		var cw_d := Vector2(cw_pos.x - origin.x, cw_pos.z - origin.z).length()
		if cw_d <= rad + 0.8:
			game.cave_warden.force_open_arms(1.0)
			staggered_bosses += 1
		elif cw_d <= 15.0:
			game.cave_warden.register_noise(origin, 42.0, true)

	knocked_down_run += knocked
	if knocked > 0:
		record_bounty_progress("slam_enemies", knocked)
	if is_instance_valid(game.achievements):
		game.achievements.record_stat("skill_slams_used", 1)
		if knocked > 0:
			game.achievements.record_stat("enemies_knocked_down", knocked)

	game.screen_flash.color = Color(1.0, 0.82, 0.36, 0.14)
	if knocked > 0 or staggered_bosses > 0:
		var parts: Array[String] = []
		if knocked > 0:
			parts.append("震倒 %d 名词兵（%.1f秒）" % [knocked, dur])
		if staggered_bosses > 0:
			parts.append("震慑强敌 %d 名" % staggered_bosses)
		game._notice("⚡ 少羽发动【%s】！%s · 冷却 %.0f 秒" % [str(r.skill_name), "、".join(parts), cd_now], Color("ffd86b"))
	else:
		game._notice("⚡ 少羽发动【%s】重拳震地！（周围 %.0fm 暂无敌人 · 冷却 %.0f 秒）" % [str(r.skill_name), rad, cd_now], Color("ffd86b"))
	return true

func _activate_qinghe_pulse(r: Dictionary, cd_now: float) -> bool:
	qinghe_uses_run += 1
	var dur: float = float(r.skill_duration)
	qinghe_reload_boost_left = dur
	game.rules.inc_lore_stat("qinghe_skill_uses", 1)
	if is_instance_valid(game.achievements):
		game.achievements.record_stat("skill_slams_used", 1)
	var refilled: int = game.player.instant_refill_magazine() if game.player.has_method("instant_refill_magazine") else 0
	var healed_msg := "靶场急救脉冲演练"
	if is_instance_valid(game.combat) and game.combat.in_field():
		game.combat.heal(40, 35)
		healed_msg = "生命+40 护盾+35"
	var origin: Vector3 = game.active_layout.on_ground(game.player.position)
	_spawn_ranger_aura_vfx(origin, float(r.skill_radius), Color(0.32, 0.96, 0.68, 0.92), Color(0.24, 0.88, 0.72), 0.78)
	game.play_sfx("heal_shield", -8)
	game.screen_flash.color = Color(0.32, 0.96, 0.68, 0.16)
	var mag_note := "、瞬满弹匣(+%d发)" % refilled if refilled > 0 else "、弹匣全满"
	game._notice("🌿 苏青禾发动【%s】！%s%s · %.0fs 快速换弹（冷却 %.0fs）" % [str(r.skill_name), healed_msg, mag_note, dur, cd_now], Color("7effb6"))
	return true

func _activate_zhuying_stealth(r: Dictionary, cd_now: float) -> bool:
	zhuying_uses_run += 1
	var dur: float = float(r.skill_duration)
	zhuying_stealth_left = dur
	game.rules.inc_lore_stat("zhuying_skill_uses", 1)
	if is_instance_valid(game.achievements):
		game.achievements.record_stat("skill_slams_used", 1)
	# Immediately calm Cave Warden acoustic buildup & break non-proximity search!
	if is_instance_valid(game.cave_warden) and game.cave_warden.is_alive():
		game.cave_warden.noise_meter = minf(game.cave_warden.noise_meter, 12.0)
		game.cave_warden.shot_origin_active = false
	var origin: Vector3 = game.active_layout.on_ground(game.player.position)
	_spawn_ranger_aura_vfx(origin, 4.6, Color(0.22, 0.94, 0.90, 0.88), Color(0.18, 0.78, 0.86), 0.66)
	game.play_sfx("weapon_change", -12)
	game.screen_flash.color = Color(0.20, 0.90, 0.88, 0.13)
	game._notice("🗡 竹影发动【%s】！%.1fs 步履无声 + 移速+28%%（石卫感知圈压至 2.2m · 冷却 %.0fs）" % [str(r.skill_name), dur, cd_now], Color("60f6ee"))
	return true

func _spawn_ranger_aura_vfx(center: Vector3, max_radius: float, ring_col: Color, glow_col: Color, duration: float):
	var root := Node3D.new()
	root.position = center + Vector3(0.0, 0.24, 0.0)
	add_child(root)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.82
	tm.outer_radius = 1.00
	tm.rings = 24
	tm.ring_segments = 12
	ring.mesh = tm
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = ring_col
	rmat.emission_enabled = true
	rmat.emission = glow_col
	rmat.emission_energy_multiplier = 2.2
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = rmat
	ring.scale = Vector3(0.55, 0.85, 0.55)
	root.add_child(ring)

	var disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.0
	cm.height = 0.05
	disc.mesh = cm
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(ring_col.r, ring_col.g, ring_col.b, 0.28)
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	disc.material_override = dmat
	disc.scale = Vector3(0.5, 1.0, 0.5)
	root.add_child(disc)

	var dust_mat := StandardMaterial3D.new()
	dust_mat.albedo_color = Color(ring_col.r, ring_col.g, ring_col.b, 0.72)
	dust_mat.emission_enabled = true
	dust_mat.emission = glow_col
	dust_mat.emission_energy_multiplier = 1.5
	dust_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dust_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var motes: Array = []
	for i in 8:
		var ang := TAU * float(i) / 8.0
		var p := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.14, 0.14, 0.14)
		p.mesh = bm
		p.material_override = dust_mat
		p.position = Vector3(cos(ang) * 0.65, 0.12, sin(ang) * 0.65)
		root.add_child(p)
		motes.append({"node": p, "dir": Vector3(cos(ang), 0.0, sin(ang))})

	shockwaves.append({
		"node": root,
		"ring": ring,
		"rmat": rmat,
		"disc": disc,
		"dmat": dmat,
		"dust_mat": dust_mat,
		"pebbles": motes,
		"max_r": max_radius,
		"elapsed": 0.0,
		"duration": duration,
	})

func _spawn_ground_slam_vfx(center: Vector3, max_radius: float):
	var root := Node3D.new()
	root.position = center + Vector3(0.0, 0.22, 0.0)
	add_child(root)

	# Outer expanding golden-earth shockwave torus ring
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.78
	tm.outer_radius = 1.00
	tm.rings = 20
	tm.ring_segments = 12
	ring.mesh = tm
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(1.0, 0.86, 0.28, 0.94)
	rmat.emission_enabled = true
	rmat.emission = Color(1.0, 0.78, 0.20)
	rmat.emission_energy_multiplier = 2.0
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = rmat
	ring.scale = Vector3(0.75, 0.95, 0.75)
	root.add_child(ring)

	# Inner cracked-earth impact disc
	var disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.0
	cm.height = 0.06
	disc.mesh = cm
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.95, 0.70, 0.26, 0.42)
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	disc.material_override = dmat
	disc.scale = Vector3(0.6, 1.0, 0.6)
	root.add_child(disc)

	# 8 radial stone-dust impact bursts rising around the fist crater
	var dust_mat := StandardMaterial3D.new()
	dust_mat.albedo_color = Color(0.84, 0.76, 0.58, 0.68)
	dust_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dust_mat.roughness = 0.95
	var pebbles: Array = []
	for i in 8:
		var ang := TAU * float(i) / 8.0
		var p := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.24, 0.24, 0.24)
		p.mesh = bm
		p.material_override = dust_mat
		p.position = Vector3(cos(ang) * 0.75, 0.14, sin(ang) * 0.75)
		p.rotation = Vector3(ang, ang * 0.7, 0.4)
		root.add_child(p)
		pebbles.append({"node": p, "dir": Vector3(cos(ang), 0.0, sin(ang))})

	shockwaves.append({
		"node": root,
		"ring": ring,
		"rmat": rmat,
		"disc": disc,
		"dmat": dmat,
		"dust_mat": dust_mat,
		"pebbles": pebbles,
		"max_r": max_radius,
		"elapsed": 0.0,
		"duration": 0.62,
	})

func update(delta: float):
	if not game.paused:
		if skill_cooldown_left > 0.0:
			skill_cooldown_left = maxf(0.0, skill_cooldown_left - delta)
		if qinghe_reload_boost_left > 0.0:
			qinghe_reload_boost_left = maxf(0.0, qinghe_reload_boost_left - delta)
		if zhuying_stealth_left > 0.0:
			zhuying_stealth_left = maxf(0.0, zhuying_stealth_left - delta)

	for i in range(shockwaves.size() - 1, -1, -1):
		var sw: Dictionary = shockwaves[i]
		sw.elapsed = float(sw.elapsed) + delta
		var t := clampf(float(sw.elapsed) / float(sw.duration), 0.0, 1.0)
		if t >= 1.0:
			if is_instance_valid(sw.node):
				sw.node.queue_free()
			shockwaves.remove_at(i)
			continue
		var ease_out := 1.0 - pow(1.0 - t, 2.8)
		var r_now := lerpf(0.65, float(sw.max_r), ease_out)
		if is_instance_valid(sw.ring):
			sw.ring.scale = Vector3(r_now, maxf(0.18, 0.72 * (1.0 - t)), r_now)
		(sw.rmat as StandardMaterial3D).albedo_color.a = (1.0 - t) * 0.90
		if is_instance_valid(sw.disc):
			sw.disc.scale = Vector3(r_now * 0.96, 1.0, r_now * 0.96)
		(sw.dmat as StandardMaterial3D).albedo_color.a = (1.0 - t) * 0.42
		(sw.dust_mat as StandardMaterial3D).albedo_color.a = (1.0 - t) * 0.68
		for pb in sw.pebbles:
			var nd: MeshInstance3D = pb.node
			var dv: Vector3 = pb.dir
			if is_instance_valid(nd):
				var hop_y := sin(t * PI) * 1.45 + 0.12
				nd.position = dv * lerpf(0.75, float(sw.max_r) * 0.62, ease_out) + Vector3(0.0, hop_y, 0.0)
				nd.rotation += Vector3(4.2, 3.1, 2.6) * delta
				nd.scale = Vector3.ONE * lerpf(1.0, 0.35, t)
