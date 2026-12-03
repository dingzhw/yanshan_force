extends RefCounted
class_name WeaponCatalog
## Master data-driven Arsenal & Modular Gunsmith Catalog (v0.10.0_dev4).
## Single source of truth for 5 firearms, 37 modular attachments/finishes across 8 slots,
## real physical ballistics / recoil / optics / stealth stat resolution, and v3 legacy compatibility.

const SLOT_ORDER: Array[String] = [
	"optic", "muzzle", "barrel", "grip", "magazine", "stock", "tactical", "finish"
]

const SLOT_LABELS := {
	"optic": "瞄具",
	"muzzle": "枪口",
	"barrel": "枪管护木",
	"grip": "下挂握把",
	"magazine": "弹匣供弹",
	"stock": "枪托",
	"tactical": "战术侧挂",
	"finish": "战术涂装",
}

const WEAPON_ORDER: Array[String] = [
	"ys04_carbine",
	"qx9_smg",
	"ls12_dmr",
	"th87_shotgun",
	"qsz92_pistol",
]

const PRIMARY_WEAPONS: Array[String] = [
	"ys04_carbine",
	"qx9_smg",
	"ls12_dmr",
	"th87_shotgun",
]

const SIDEARM_WEAPONS: Array[String] = [
	"qsz92_pistol",
]

const WEAPONS := {
	"ys04_carbine": {
		"id": "ys04_carbine",
		"name": "YS-04 燕山卡宾枪",
		"class_name": "突击步枪",
		"caliber": "5.56×45mm",
		"slot_type": "primary",
		"cost": 0,
		"starter": true,
		"blueprint": "",
		"desc": "均衡全能的 5.56mm 战术卡宾枪，支持全 8 槽位深度改装，半自动点射与全自动连发随心切换。",
		"model_path": "res://assets/weapons/ys04_carbine.glb",
		"sfx_group": "carbine",
		"shell_type": "brass_rifle",
		"fire_modes": ["auto", "semi"],
		"default_mode": "auto",
		"shell_by_shell": false,
		"rpm": 600.0,
		"damage_mult": 1.00,
		"boss_shield_mult": 1.05,
		"muzzle_velocity": 340.0,
		"gravity_scale": 1.00,
		"pellet_count": 1,
		"pellet_spread_deg": 0.0,
		"mag_size": 10,
		"reload_time": 1.45,
		"ads_time": 0.22,
		"move_mult": 1.00,
		"hip_spread_deg": 2.5,
		"ads_spread_deg": 0.18,
		"recoil_v": 0.021,
		"recoil_h": 0.008,
		"recoil_recover": 11.2,
		"sway_amp": 0.0022,
		"noise_radius": 58.0,
		"compatible_slots": ["optic", "muzzle", "barrel", "grip", "magazine", "stock", "tactical", "finish"],
		"default_loadout": {
			"optic": "optic_iron",
			"muzzle": "muzzle_std",
			"barrel": "barrel_std",
			"grip": "grip_none",
			"magazine": "mag_std",
			"stock": "stock_std",
			"tactical": "tac_none",
			"finish": "finish_gunmetal",
		},
		"sockets": {
			"optic": Vector3(0.0, 0.212, 0.020),
			"muzzle": Vector3(0.0, 0.158, -0.375),
			"barrel": Vector3(0.0, 0.158, -0.235),
			"grip": Vector3(0.0, 0.126, -0.155),
			"magazine": Vector3(0.0, 0.090, -0.042),
			"stock": Vector3(0.0, 0.152, 0.195),
			"tactical": Vector3(0.024, 0.158, -0.235),
			"charm": Vector3(-0.022, 0.194, 0.088),
			"eject": Vector3(0.022, 0.165, -0.020),
		},
	},
	"qx9_smg": {
		"id": "qx9_smg",
		"name": "QX-9 苍鹭冲锋枪",
		"class_name": "冲锋枪",
		"caliber": "9×19mm",
		"slot_type": "primary",
		"cost": 640,
		"starter": false,
		"blueprint": "bp_saeed",
		"desc": "820 RPM 高射速近战冲锋枪，开镜迅捷、腰射极稳，专为鲸塘巷战、矿洞通道与河港近距遭遇设计。",
		"model_path": "res://assets/weapons/qx9_smg.glb",
		"sfx_group": "smg",
		"shell_type": "brass_smg",
		"fire_modes": ["auto", "burst", "semi"],
		"default_mode": "auto",
		"shell_by_shell": false,
		"rpm": 820.0,
		"damage_mult": 0.90,
		"boss_shield_mult": 0.98,
		"muzzle_velocity": 235.0,
		"gravity_scale": 1.35,
		"pellet_count": 1,
		"pellet_spread_deg": 0.0,
		"mag_size": 28,
		"reload_time": 1.42,
		"ads_time": 0.15,
		"move_mult": 1.07,
		"hip_spread_deg": 1.55,
		"ads_spread_deg": 0.25,
		"recoil_v": 0.015,
		"recoil_h": 0.011,
		"recoil_recover": 13.8,
		"sway_amp": 0.0015,
		"noise_radius": 44.0,
		"compatible_slots": ["optic", "muzzle", "barrel", "grip", "magazine", "stock", "tactical", "finish"],
		"default_loadout": {
			"optic": "optic_iron",
			"muzzle": "muzzle_std",
			"barrel": "barrel_std",
			"grip": "grip_none",
			"magazine": "mag_std",
			"stock": "stock_std",
			"tactical": "tac_none",
			"finish": "finish_gunmetal",
		},
		"sockets": {
			"optic": Vector3(0.0, 0.212, 0.030),
			"muzzle": Vector3(0.0, 0.158, -0.305),
			"barrel": Vector3(0.0, 0.158, -0.195),
			"grip": Vector3(0.0, 0.128, -0.125),
			"magazine": Vector3(0.0, 0.086, -0.048),
			"stock": Vector3(0.0, 0.152, 0.185),
			"tactical": Vector3(0.022, 0.158, -0.195),
			"charm": Vector3(-0.021, 0.194, 0.088),
			"eject": Vector3(0.020, 0.165, -0.015),
		},
	},
	"ls12_dmr": {
		"id": "ls12_dmr",
		"name": "LS-12 镇岳射手步枪",
		"class_name": "精确射手步枪",
		"caliber": "7.62×51mm",
		"slot_type": "primary",
		"cost": 880,
		"starter": false,
		"blueprint": "bp_overlord",
		"desc": "高初速 7.62mm 半自动精准射手步枪，弹道平直，对 Boss 护盾与碧渊龙珠造成 1.55× 强力破盾伤害。",
		"model_path": "res://assets/weapons/ls12_dmr.glb",
		"sfx_group": "dmr",
		"shell_type": "brass_rifle",
		"fire_modes": ["semi"],
		"default_mode": "semi",
		"shell_by_shell": false,
		"rpm": 245.0,
		"damage_mult": 1.42,
		"boss_shield_mult": 1.55,
		"muzzle_velocity": 425.0,
		"gravity_scale": 0.78,
		"pellet_count": 1,
		"pellet_spread_deg": 0.0,
		"mag_size": 10,
		"reload_time": 2.10,
		"ads_time": 0.29,
		"move_mult": 0.94,
		"hip_spread_deg": 3.8,
		"ads_spread_deg": 0.06,
		"recoil_v": 0.042,
		"recoil_h": 0.008,
		"recoil_recover": 8.6,
		"sway_amp": 0.0034,
		"noise_radius": 76.0,
		"compatible_slots": ["optic", "muzzle", "barrel", "grip", "magazine", "stock", "tactical", "finish"],
		"default_loadout": {
			"optic": "optic_iron",
			"muzzle": "muzzle_std",
			"barrel": "barrel_std",
			"grip": "grip_none",
			"magazine": "mag_std",
			"stock": "stock_std",
			"tactical": "tac_none",
			"finish": "finish_gunmetal",
		},
		"sockets": {
			"optic": Vector3(0.0, 0.212, 0.015),
			"muzzle": Vector3(0.0, 0.158, -0.455),
			"barrel": Vector3(0.0, 0.158, -0.285),
			"grip": Vector3(0.0, 0.126, -0.175),
			"magazine": Vector3(0.0, 0.090, -0.042),
			"stock": Vector3(0.0, 0.150, 0.210),
			"tactical": Vector3(0.024, 0.158, -0.260),
			"charm": Vector3(-0.022, 0.194, 0.092),
			"eject": Vector3(0.023, 0.166, -0.020),
		},
	},
	"th87_shotgun": {
		"id": "th87_shotgun",
		"name": "TH-87 破浪战术霰弹枪",
		"class_name": "战术霰弹枪",
		"caliber": "12 Gauge",
		"slot_type": "primary",
		"cost": 760,
		"starter": false,
		"blueprint": "bp_reis",
		"desc": "12G 泵动战术霰弹枪，单发喷射 8 颗实体弹丸近距摧毁护盾；支持逐发装填与随时打断，改装独头弹管可化身为中距重炮。",
		"model_path": "res://assets/weapons/th87_shotgun.glb",
		"sfx_group": "shotgun",
		"shell_type": "hull_12g",
		"fire_modes": ["pump"],
		"default_mode": "pump",
		"shell_by_shell": true,
		"rpm": 84.0,
		"damage_mult": 1.60,
		"boss_shield_mult": 1.48,
		"muzzle_velocity": 215.0,
		"gravity_scale": 1.45,
		"pellet_count": 8,
		"pellet_spread_deg": 3.3,
		"mag_size": 6,
		"reload_time": 0.48,
		"ads_time": 0.24,
		"move_mult": 0.98,
		"hip_spread_deg": 3.1,
		"ads_spread_deg": 1.45,
		"recoil_v": 0.060,
		"recoil_h": 0.013,
		"recoil_recover": 7.8,
		"sway_amp": 0.0024,
		"noise_radius": 72.0,
		"compatible_slots": ["optic", "muzzle", "barrel", "grip", "magazine", "stock", "tactical", "finish"],
		"default_loadout": {
			"optic": "optic_iron",
			"muzzle": "muzzle_std",
			"barrel": "barrel_std",
			"grip": "grip_none",
			"magazine": "mag_std",
			"stock": "stock_std",
			"tactical": "tac_none",
			"finish": "finish_gunmetal",
		},
		"sockets": {
			"optic": Vector3(0.0, 0.212, 0.025),
			"muzzle": Vector3(0.0, 0.158, -0.430),
			"barrel": Vector3(0.0, 0.158, -0.265),
			"grip": Vector3(0.0, 0.124, -0.155),
			"magazine": Vector3(0.0, 0.130, -0.180),
			"stock": Vector3(0.0, 0.148, 0.205),
			"tactical": Vector3(0.024, 0.152, -0.265),
			"charm": Vector3(-0.022, 0.190, 0.090),
			"eject": Vector3(0.023, 0.165, -0.015),
		},
	},
	"qsz92_pistol": {
		"id": "qsz92_pistol",
		"name": "QSZ-92 燕雀战术手枪",
		"class_name": "战术手枪",
		"caliber": "9×19mm",
		"slot_type": "sidearm",
		"cost": 0,
		"starter": true,
		"blueprint": "",
		"desc": "轻巧可靠的 2 号位备用战术手枪，主武器打空时 0.24 秒极速掏枪补刀，可装红点、消音与战术激光。",
		"model_path": "res://assets/weapons/qsz92_pistol.glb",
		"sfx_group": "pistol",
		"shell_type": "brass_smg",
		"fire_modes": ["semi"],
		"default_mode": "semi",
		"shell_by_shell": false,
		"rpm": 390.0,
		"damage_mult": 0.85,
		"boss_shield_mult": 0.88,
		"muzzle_velocity": 248.0,
		"gravity_scale": 1.30,
		"pellet_count": 1,
		"pellet_spread_deg": 0.0,
		"mag_size": 12,
		"reload_time": 1.25,
		"ads_time": 0.13,
		"move_mult": 1.09,
		"hip_spread_deg": 1.85,
		"ads_spread_deg": 0.22,
		"recoil_v": 0.018,
		"recoil_h": 0.006,
		"recoil_recover": 15.0,
		"sway_amp": 0.0014,
		"noise_radius": 42.0,
		"compatible_slots": ["optic", "muzzle", "magazine", "tactical", "finish"],
		"default_loadout": {
			"optic": "optic_iron",
			"muzzle": "muzzle_std",
			"barrel": "barrel_std",
			"grip": "grip_none",
			"magazine": "mag_std",
			"stock": "stock_std",
			"tactical": "tac_none",
			"finish": "finish_gunmetal",
		},
		"sockets": {
			"optic": Vector3(0.0, 0.212, 0.055),
			"muzzle": Vector3(0.0, 0.168, -0.145),
			"barrel": Vector3(0.0, 0.168, -0.095),
			"grip": Vector3(0.0, 0.138, -0.075),
			"magazine": Vector3(0.0, 0.078, 0.115),
			"stock": Vector3(0.0, 0.150, 0.160),
			"tactical": Vector3(0.0, 0.136, -0.095),
			"charm": Vector3(-0.018, 0.188, 0.095),
			"eject": Vector3(0.016, 0.175, 0.030),
		},
	},
}

const PARTS := {
	# ======================== 1. OPTICS ========================
	"optic_iron": {
		"id": "optic_iron", "slot": "optic", "name": "原厂机械准星", "cost": 0, "starter": true,
		"legacy_id": "", "mesh": "", "weapons": [],
		"desc": "轻便无遮挡的基础机械照门，开镜极快但无光学放大。",
		"zoom_levels": [1.14], "reticle": "iron", "scope_overlay": false,
		"mods": {},
	},
	"optic_red_dot": {
		"id": "optic_red_dot", "slot": "optic", "name": "燕影红点瞄具 1.25×", "cost": 160, "starter": false,
		"legacy_id": "red_dot", "mesh": "att_optic_red_dot.glb", "weapons": [],
		"desc": "敞开式高清翡翠绿点瞄具，开镜流畅，显著收紧开镜散布。",
		"zoom_levels": [1.28], "reticle": "red_dot", "scope_overlay": false,
		"mods": {"ads_spread_mult": 0.82, "ads_time_mult": 0.94},
	},
	"optic_holo": {
		"id": "optic_holo", "slot": "optic", "name": "苍穹全息镜 1.5×", "cost": 240, "starter": false,
		"legacy_id": "", "mesh": "att_optic_holo.glb", "weapons": [],
		"desc": "宽窗双环全息准星，跟枪锁定移动目标与巨龙环绕词珠极快。",
		"zoom_levels": [1.50], "reticle": "holo", "scope_overlay": false,
		"mods": {"ads_spread_mult": 0.76, "recoil_recover_mult": 1.08},
	},
	"optic_prism_2x": {
		"id": "optic_prism_2x", "slot": "optic", "name": "战术 2× 棱镜镜", "cost": 320, "starter": false,
		"legacy_id": "scope_2x", "mesh": "att_optic_prism_2x.glb", "weapons": ["ys04_carbine", "qx9_smg", "ls12_dmr", "th87_shotgun"],
		"desc": "清晰中距 2 倍光学放大与十字测距刻线，中远距点射核心选择。",
		"zoom_levels": [2.05], "reticle": "prism_2x", "scope_overlay": false,
		"mods": {"ads_spread_mult": 0.66, "ads_time_mult": 1.06, "sway_mult": 0.92},
	},
	"optic_lpvo_4x": {
		"id": "optic_lpvo_4x", "slot": "optic", "name": "LPVO 1–4× 变倍镜", "cost": 520, "starter": false,
		"legacy_id": "", "mesh": "att_optic_lpvo_4x.glb", "weapons": ["ys04_carbine", "ls12_dmr"],
		"desc": "开镜时按滚轮或 [Alt] 在 1.35× 与 4.0× 之间丝滑变倍，近远全能！",
		"zoom_levels": [1.35, 4.0], "reticle": "lpvo", "scope_overlay": true,
		"mods": {"ads_spread_mult": 0.55, "ads_time_mult": 1.14, "sway_mult": 0.88},
	},
	"optic_sniper_6x": {
		"id": "optic_sniper_6x", "slot": "optic", "name": "青渊 3–6× 狙击镜", "cost": 680, "starter": false,
		"legacy_id": "", "mesh": "att_optic_sniper_6x.glb", "weapons": ["ys04_carbine", "ls12_dmr"],
		"desc": "超远距密位狙击瞄准镜（3× / 6× 双倍率切换），百米之外看清每个单词与龙珠！",
		"zoom_levels": [3.0, 6.0], "reticle": "sniper_6x", "scope_overlay": true,
		"mods": {"ads_spread_mult": 0.42, "ads_time_mult": 1.22, "sway_mult": 0.82},
	},

	# ======================== 2. MUZZLES ========================
	"muzzle_std": {
		"id": "muzzle_std", "slot": "muzzle", "name": "原厂消焰器", "cost": 0, "starter": true,
		"legacy_id": "", "mesh": "", "weapons": [],
		"desc": "基础鸟笼消焰器，无额外重量与负面惩罚。",
		"muzzle_z_offset": 0.0, "flash_scale": 1.0, "side_jets": false, "suppressed": false,
		"mods": {},
	},
	"muzzle_brake": {
		"id": "muzzle_brake", "slot": "muzzle", "name": "双室战术制退器", "cost": 280, "starter": false,
		"legacy_id": "", "mesh": "att_muzzle_brake.glb", "weapons": ["ys04_carbine", "qx9_smg", "ls12_dmr"],
		"desc": "侧向导气孔大幅压制垂直枪口上跳（-32%），开火伴随酷炫两侧喷焰，枪声略响。",
		"muzzle_z_offset": -0.055, "flash_scale": 1.05, "side_jets": true, "suppressed": false,
		"mods": {"recoil_v_mult": 0.68, "recoil_h_mult": 0.94, "noise_mult": 1.18},
	},
	"muzzle_comp": {
		"id": "muzzle_comp", "slot": "muzzle", "name": "战术多槽补偿器", "cost": 300, "starter": false,
		"legacy_id": "compensator", "mesh": "att_muzzle_comp.glb", "weapons": [],
		"desc": "双向稳枪补偿器，强力压低水平晃动（-36%）与连发散布扩张。",
		"muzzle_z_offset": -0.050, "flash_scale": 0.82, "side_jets": true, "suppressed": false,
		"mods": {"recoil_v_mult": 0.78, "recoil_h_mult": 0.64, "noise_mult": 1.08},
	},
	"muzzle_suppressor": {
		"id": "muzzle_suppressor", "slot": "muzzle", "name": "钛合金战术消音器", "cost": 360, "starter": false,
		"legacy_id": "suppressor", "mesh": "att_muzzle_suppressor.glb", "weapons": [],
		"desc": "枪声警戒半径骤降 68%（矿洞盲兽与暗杀神装），隐藏火光并微幅提升弹速。",
		"muzzle_z_offset": -0.140, "flash_scale": 0.25, "side_jets": false, "suppressed": true,
		"mods": {"noise_mult": 0.32, "velocity_mult": 1.08, "recoil_v_mult": 0.90, "ads_time_mult": 1.08},
	},
	"muzzle_choke": {
		"id": "muzzle_choke", "slot": "muzzle", "name": "12G 精密收束器", "cost": 260, "starter": false,
		"legacy_id": "", "mesh": "att_muzzle_choke.glb", "weapons": ["th87_shotgun"],
		"desc": "霰弹枪专属收束喉管，缩窄 42% 弹丸扇形散布并显著延长有效杀伤距离。",
		"muzzle_z_offset": -0.048, "flash_scale": 0.92, "side_jets": false, "suppressed": false,
		"mods": {"pellet_spread_mult": 0.58, "velocity_mult": 1.18, "ads_spread_mult": 0.72},
	},

	# ======================== 3. BARRELS / HANDGUARDS ========================
	"barrel_std": {
		"id": "barrel_std", "slot": "barrel", "name": "军规标准枪管", "cost": 0, "starter": true,
		"legacy_id": "", "mesh": "", "weapons": [],
		"desc": "原厂平衡长度枪管，兼顾机动性与中距精度。",
		"muzzle_z_offset": 0.0, "pellet_override": 0,
		"mods": {},
	},
	"barrel_cqb": {
		"id": "barrel_cqb", "slot": "barrel", "name": "CQB 轻量化短护木", "cost": 290, "starter": false,
		"legacy_id": "", "mesh": "att_barrel_cqb.glb", "weapons": ["ys04_carbine", "qx9_smg", "ls12_dmr", "th87_shotgun"],
		"desc": "碳纤镂空短护木，开镜提速 20%、移动更轻盈，适合高频近战突击。",
		"muzzle_z_offset": 0.055, "pellet_override": 0,
		"mods": {"ads_time_mult": 0.80, "move_mult": 1.06, "velocity_mult": 0.86, "recoil_v_mult": 1.14},
	},
	"barrel_match": {
		"id": "barrel_match", "slot": "barrel", "name": "重型凹槽比赛枪管", "cost": 460, "starter": false,
		"legacy_id": "", "mesh": "att_barrel_match.glb", "weapons": ["ys04_carbine", "qx9_smg", "ls12_dmr"],
		"desc": "加长浮置精密比赛管，弹速 +30%、散布 -38%、远距下坠更平直，略增持枪重量。",
		"muzzle_z_offset": -0.095, "pellet_override": 0,
		"mods": {"velocity_mult": 1.30, "ads_spread_mult": 0.62, "gravity_mult": 0.82, "recoil_v_mult": 0.86, "ads_time_mult": 1.12, "move_mult": 0.96},
	},
	"barrel_slug": {
		"id": "barrel_slug", "slot": "barrel", "name": "12G 膛线独头弹管", "cost": 380, "starter": false,
		"legacy_id": "", "mesh": "att_barrel_slug.glb", "weapons": ["th87_shotgun"],
		"desc": "霰弹枪专属线膛重管，发射单枚高穿深重型独头弹（破盾伤害 +28%），中远距一发入魂！",
		"muzzle_z_offset": -0.075, "pellet_override": 1,
		"mods": {"velocity_mult": 1.55, "ads_spread_mult": 0.25, "gravity_mult": 0.78, "boss_shield_mult": 1.28, "ads_time_mult": 1.10},
	},

	# ======================== 4. UNDERBARREL GRIPS ========================
	"grip_none": {
		"id": "grip_none", "slot": "grip", "name": "裸露导轨护木", "cost": 0, "starter": true,
		"legacy_id": "", "mesh": "", "weapons": [],
		"desc": "不加装下挂件，保持原厂裸枪手感。",
		"bipod": false,
		"mods": {},
	},
	"grip_angled": {
		"id": "grip_angled", "slot": "grip", "name": "斜角快瞄握把", "cost": 240, "starter": false,
		"legacy_id": "angled_grip", "mesh": "att_grip_angled.glb", "weapons": ["ys04_carbine", "qx9_smg", "ls12_dmr", "th87_shotgun"],
		"desc": "符合人体工学的高握持姿势，开镜提速 22%，举枪横移更加丝滑。",
		"bipod": false,
		"mods": {"ads_time_mult": 0.78, "move_mult": 1.04, "recoil_h_mult": 0.88},
	},
	"grip_vertical": {
		"id": "grip_vertical", "slot": "grip", "name": "垂直稳枪战术握把", "cost": 280, "starter": false,
		"legacy_id": "", "mesh": "att_grip_vertical.glb", "weapons": ["ys04_carbine", "qx9_smg", "ls12_dmr", "th87_shotgun"],
		"desc": "强劲下拉控枪手感，垂直后坐 -26%、腰射散布 -18%，全自动泼水核心。",
		"bipod": false,
		"mods": {"recoil_v_mult": 0.74, "hip_spread_mult": 0.82, "ads_time_mult": 1.05},
	},
	"grip_bipod": {
		"id": "grip_bipod", "slot": "grip", "name": "折叠重型两脚架", "cost": 390, "starter": false,
		"legacy_id": "", "mesh": "att_grip_bipod.glb", "weapons": ["ys04_carbine", "ls12_dmr"],
		"desc": "蹲姿/卧姿架枪时提供惊人的 -70% 呼吸晃动与 -55% 后坐力，远距狙击神器！",
		"bipod": true,
		"mods": {"sway_mult": 0.84, "ads_time_mult": 1.10, "move_mult": 0.97},
	},

	# ======================== 5. MAGAZINES ========================
	"mag_std": {
		"id": "mag_std", "slot": "magazine", "name": "原厂标准弹匣", "cost": 0, "starter": true,
		"legacy_id": "", "mesh": "", "weapons": [],
		"desc": "标准容量供弹，重量与装填速度均衡。",
		"mag_scale": Vector3.ONE,
		"mods": {},
	},
	"mag_fast": {
		"id": "mag_fast", "slot": "magazine", "name": "快拔聚合物弹匣", "cost": 240, "starter": false,
		"legacy_id": "", "mesh": "att_mag_fast.glb", "weapons": [],
		"desc": "带战术拉环的轻量化快拔弹匣，换弹耗时锐减 28%，持续压制零真空。",
		"mag_scale": Vector3(1.0, 1.04, 1.04),
		"mods": {"reload_time_mult": 0.72, "ads_time_mult": 0.95},
	},
	"mag_ext": {
		"id": "mag_ext", "slot": "magazine", "name": "扩容双排弹匣", "cost": 260, "starter": false,
		"legacy_id": "magazine", "mesh": "att_mag_ext.glb", "weapons": [],
		"desc": "弹匣载弹量 +40%，从容应对多波次守卫与 Boss 多阶段护盾。",
		"mag_scale": Vector3(1.04, 1.28, 1.06),
		"mods": {"mag_mult": 1.40, "reload_time_mult": 1.08},
	},
	"mag_drum": {
		"id": "mag_drum", "slot": "magazine", "name": "战术高容大弹鼓", "cost": 440, "starter": false,
		"legacy_id": "magazine2", "mesh": "att_mag_drum.glb", "weapons": ["ys04_carbine", "qx9_smg", "ls12_dmr", "th87_shotgun"],
		"desc": "火力续航翻倍（载弹量 +100%），代价是换弹稍慢与轻微举枪重量。",
		"mag_scale": Vector3(1.38, 1.15, 1.18),
		"mods": {"mag_mult": 2.00, "reload_time_mult": 1.26, "ads_time_mult": 1.12, "move_mult": 0.95},
	},

	# ======================== 6. STOCKS ========================
	"stock_std": {
		"id": "stock_std", "slot": "stock", "name": "原厂伸缩枪托", "cost": 0, "starter": true,
		"legacy_id": "", "mesh": "", "weapons": [],
		"desc": "耐用军规伸缩枪托，各方面性能均衡。",
		"mods": {},
	},
	"stock_skeleton": {
		"id": "stock_skeleton", "slot": "stock", "name": "轻量化折叠骨架托", "cost": 250, "starter": false,
		"legacy_id": "", "mesh": "att_stock_skeleton.glb", "weapons": ["ys04_carbine", "qx9_smg", "ls12_dmr", "th87_shotgun"],
		"desc": "铝合金镂空骨架枪托，大幅提升开镜速度（+18%）与奔跑机动性。",
		"mods": {"ads_time_mult": 0.82, "move_mult": 1.06, "recoil_v_mult": 1.12},
	},
	"stock_ergo": {
		"id": "stock_ergo", "slot": "stock", "name": "人体工学贴腮托", "cost": 340, "starter": false,
		"legacy_id": "", "mesh": "att_stock_ergo.glb", "weapons": ["ys04_carbine", "qx9_smg", "ls12_dmr", "th87_shotgun"],
		"desc": "宽幅可调贴腮板，降低 35% 瞄准呼吸晃动并显著加快枪口回正。",
		"mods": {"sway_mult": 0.65, "recoil_recover_mult": 1.22, "recoil_v_mult": 0.88},
	},
	"stock_precision": {
		"id": "stock_precision", "slot": "stock", "name": "重型精密狙击托", "cost": 450, "starter": false,
		"legacy_id": "", "mesh": "att_stock_precision.glb", "weapons": ["ys04_carbine", "ls12_dmr"],
		"desc": "带微调抵肩垫的竞赛级重托，呼吸晃动 -48%、双向后坐力全面锁稳。",
		"mods": {"sway_mult": 0.52, "recoil_v_mult": 0.74, "recoil_h_mult": 0.76, "ads_time_mult": 1.12},
	},

	# ======================== 7. TACTICAL RAIL ([L] TOGGLE) ========================
	"tac_none": {
		"id": "tac_none", "slot": "tactical", "name": "空置侧导轨", "cost": 0, "starter": true,
		"legacy_id": "", "mesh": "", "weapons": [],
		"desc": "侧导轨未挂载战术模块。",
		"laser_color": Color(0, 0, 0, 0), "flashlight": false,
		"mods": {},
	},
	"tac_laser_red": {
		"id": "tac_laser_red", "slot": "tactical", "name": "红光 3D 战术激光", "cost": 260, "starter": false,
		"legacy_id": "", "mesh": "att_tac_laser_red.glb", "weapons": [],
		"desc": "投射真实 3D 红色激光束与墙面红点（按 [L] 开关），腰射散布锐减 42%！",
		"laser_color": Color("ff3b4a"), "flashlight": false,
		"mods": {"hip_spread_mult": 0.58, "ads_time_mult": 0.94},
	},
	"tac_laser_green": {
		"id": "tac_laser_green", "slot": "tactical", "name": "绿光精密指示器", "cost": 340, "starter": false,
		"legacy_id": "", "mesh": "att_tac_laser_green.glb", "weapons": [],
		"desc": "高对比翡翠绿战术激光束（按 [L] 开关），腰射散布 -50%、开镜精度再升一档。",
		"laser_color": Color("46ff9c"), "flashlight": false,
		"mods": {"hip_spread_mult": 0.50, "ads_spread_mult": 0.88, "ads_time_mult": 0.95},
	},
	"tac_flashlight": {
		"id": "tac_flashlight", "slot": "tactical", "name": "强光战术手电筒", "cost": 220, "starter": false,
		"legacy_id": "", "mesh": "att_tac_flashlight.glb", "weapons": [],
		"desc": "高流明聚光战术手电（按 [L] 开关），穿透烟霞矿洞黑暗深井与诚庄雷暴夜幕！",
		"laser_color": Color(0, 0, 0, 0), "flashlight": true,
		"mods": {"hip_spread_mult": 0.85},
	},

	# ======================== 8. FINISHES ========================
	"finish_gunmetal": {
		"id": "finish_gunmetal", "slot": "finish", "name": "军规枪铁黑", "cost": 0, "starter": true,
		"legacy_id": "", "mesh": "", "weapons": [],
		"desc": "哑光阳极氧化枪铁钢与炭黑战术聚合物原厂涂装。",
		"palette": {"receiver": Color("3c4752"), "polymer": Color("242b31"), "accent": Color("b8944c"), "metal": 0.56, "rough": 0.42},
		"mods": {},
	},
	"finish_forest": {
		"id": "finish_forest", "slot": "finish", "name": "烟山竹林迷彩", "cost": 280, "starter": false,
		"legacy_id": "forest_skin", "mesh": "", "weapons": [],
		"desc": "江南烟山游侠制式青绿战术涂装，融合山林隐蔽美感。",
		"palette": {"receiver": Color("2a3c36"), "polymer": Color("2e6550"), "accent": Color("b89648"), "metal": 0.48, "rough": 0.46},
		"mods": {},
	},
	"finish_desert": {
		"id": "finish_desert", "slot": "finish", "name": "阿萨拉沙色", "cost": 320, "starter": false,
		"legacy_id": "", "mesh": "", "weapons": [],
		"desc": "FDE 沙漠土黄战术涂装，干练硬朗的特战风格。",
		"palette": {"receiver": Color("826e52"), "polymer": Color("9b8564"), "accent": Color("26292d"), "metal": 0.40, "rough": 0.52},
		"mods": {},
	},
	"finish_carbon": {
		"id": "finish_carbon", "slot": "finish", "name": "暗夜碳纤黑金", "cost": 380, "starter": false,
		"legacy_id": "", "mesh": "", "weapons": [],
		"desc": "深曜石哑黑机身搭配香槟金机械细节，现代竞赛美学。",
		"palette": {"receiver": Color("181c22"), "polymer": Color("121519"), "accent": Color("cfa64e"), "metal": 0.62, "rough": 0.36},
		"mods": {},
	},
	"finish_porcelain": {
		"id": "finish_porcelain", "slot": "finish", "name": "诚庄青花瓷金", "cost": 480, "starter": false,
		"legacy_id": "", "mesh": "", "weapons": [],
		"desc": "江南水乡典藏青白釉色点缀龙纹鎏金，典雅非凡。",
		"palette": {"receiver": Color("cfdce4"), "polymer": Color("1e4675"), "accent": Color("cc9f42"), "metal": 0.24, "rough": 0.32},
		"mods": {},
	},
	"finish_gilded": {
		"id": "finish_gilded", "slot": "finish", "name": "鎏金宗师典藏", "cost": 560, "starter": false,
		"legacy_id": "gilded_skin", "mesh": "", "weapons": [],
		"desc": "镜面拉丝鎏金机匣搭配翡翠战术护木，宗师级荣耀象征。",
		"palette": {"receiver": Color("d8aa4c"), "polymer": Color("1d634f"), "accent": Color("ebd58c"), "metal": 0.78, "rough": 0.28},
		"mods": {},
	},
}

const LEGACY_TO_PART := {
	"red_dot": "optic_red_dot",
	"scope_2x": "optic_prism_2x",
	"suppressor": "muzzle_suppressor",
	"compensator": "muzzle_comp",
	"angled_grip": "grip_angled",
	"magazine": "mag_ext",
	"magazine2": "mag_drum",
	"forest_skin": "finish_forest",
	"gilded_skin": "finish_gilded",
}

static func get_weapon(weapon_id: String) -> Dictionary:
	return WEAPONS.get(weapon_id, WEAPONS["ys04_carbine"])

static func get_part(part_id: String) -> Dictionary:
	return PARTS.get(part_id, {})

static func default_loadout(weapon_id: String) -> Dictionary:
	var w: Dictionary = get_weapon(weapon_id)
	return (w.get("default_loadout", {}) as Dictionary).duplicate(true)

static func parts_for_slot(weapon_id: String, slot: String) -> Array[String]:
	var w: Dictionary = get_weapon(weapon_id)
	var compat: Array = w.get("compatible_slots", [])
	if slot not in compat:
		return []
	var out: Array[String] = []
	for pid in PARTS.keys():
		var p: Dictionary = PARTS[pid]
		if str(p.get("slot", "")) != slot:
			continue
		var allowed: Array = p.get("weapons", [])
		if allowed.is_empty() or (weapon_id in allowed):
			out.append(str(pid))
	return out

static func is_part_compatible(weapon_id: String, part_id: String) -> bool:
	if not PARTS.has(part_id):
		return false
	var p: Dictionary = PARTS[part_id]
	var slot: String = str(p.get("slot", ""))
	var w: Dictionary = get_weapon(weapon_id)
	if slot not in w.get("compatible_slots", []):
		return false
	var allowed: Array = p.get("weapons", [])
	return allowed.is_empty() or (weapon_id in allowed)

static func sanitize_loadout(weapon_id: String, raw_loadout: Dictionary) -> Dictionary:
	var res := default_loadout(weapon_id)
	for slot in SLOT_ORDER:
		var pid := str(raw_loadout.get(slot, res.get(slot, "")))
		if pid != "" and is_part_compatible(weapon_id, pid):
			res[slot] = pid
	return res

static func compute_stats(weapon_id: String, raw_loadout: Dictionary) -> Dictionary:
	var w: Dictionary = get_weapon(weapon_id)
	var ld: Dictionary = sanitize_loadout(weapon_id, raw_loadout)

	var rpm: float = float(w.get("rpm", 600.0))
	var dmg_mult: float = float(w.get("damage_mult", 1.0))
	var boss_mult: float = float(w.get("boss_shield_mult", 1.0))
	var vel: float = float(w.get("muzzle_velocity", 320.0))
	var grav: float = float(w.get("gravity_scale", 1.0))
	var pellets: int = int(w.get("pellet_count", 1))
	var pellet_spread: float = float(w.get("pellet_spread_deg", 0.0))
	var mag_size: float = float(w.get("mag_size", 20))
	var reload_t: float = float(w.get("reload_time", 1.75))
	var ads_t: float = float(w.get("ads_time", 0.22))
	var move_m: float = float(w.get("move_mult", 1.0))
	var hip_sp: float = float(w.get("hip_spread_deg", 2.5))
	var ads_sp: float = float(w.get("ads_spread_deg", 0.18))
	var rec_v: float = float(w.get("recoil_v", 0.021))
	var rec_h: float = float(w.get("recoil_h", 0.008))
	var rec_rec: float = float(w.get("recoil_recover", 11.0))
	var sway: float = float(w.get("sway_amp", 0.0022))
	var noise: float = float(w.get("noise_radius", 58.0))

	var zoom_levels: Array = [1.14]
	var reticle := "iron"
	var scope_overlay := false
	var suppressed := false
	var side_jets := false
	var flash_scale := 1.0
	var muzzle_z_off := 0.0
	var has_bipod := false
	var laser_color := Color(0, 0, 0, 0)
	var has_flashlight := false
	var mag_scale := Vector3.ONE
	var finish_palette: Dictionary = PARTS["finish_gunmetal"]["palette"]

	for slot in SLOT_ORDER:
		var pid: String = str(ld.get(slot, ""))
		if not PARTS.has(pid):
			continue
		var p: Dictionary = PARTS[pid]
		var mods: Dictionary = p.get("mods", {})
		vel *= float(mods.get("velocity_mult", 1.0))
		grav *= float(mods.get("gravity_mult", 1.0))
		boss_mult *= float(mods.get("boss_shield_mult", 1.0))
		mag_size *= float(mods.get("mag_mult", 1.0))
		reload_t *= float(mods.get("reload_time_mult", 1.0))
		ads_t *= float(mods.get("ads_time_mult", 1.0))
		move_m *= float(mods.get("move_mult", 1.0))
		hip_sp *= float(mods.get("hip_spread_mult", 1.0))
		ads_sp *= float(mods.get("ads_spread_mult", 1.0))
		pellet_spread *= float(mods.get("pellet_spread_mult", 1.0))
		rec_v *= float(mods.get("recoil_v_mult", 1.0))
		rec_h *= float(mods.get("recoil_h_mult", 1.0))
		rec_rec *= float(mods.get("recoil_recover_mult", 1.0))
		sway *= float(mods.get("sway_mult", 1.0))
		noise *= float(mods.get("noise_mult", 1.0))

		if slot == "optic":
			zoom_levels = p.get("zoom_levels", [1.14]).duplicate()
			reticle = str(p.get("reticle", "iron"))
			scope_overlay = bool(p.get("scope_overlay", false))
		elif slot == "muzzle":
			suppressed = bool(p.get("suppressed", false))
			side_jets = bool(p.get("side_jets", false))
			flash_scale = float(p.get("flash_scale", 1.0))
			muzzle_z_off += float(p.get("muzzle_z_offset", 0.0))
		elif slot == "barrel":
			muzzle_z_off += float(p.get("muzzle_z_offset", 0.0))
			var po := int(p.get("pellet_override", 0))
			if po > 0:
				pellets = po
				pellet_spread = 0.0
		elif slot == "grip":
			has_bipod = bool(p.get("bipod", false))
		elif slot == "magazine":
			mag_scale = p.get("mag_scale", Vector3.ONE)
		elif slot == "tactical":
			laser_color = p.get("laser_color", Color(0, 0, 0, 0))
			has_flashlight = bool(p.get("flashlight", false))
		elif slot == "finish":
			finish_palette = p.get("palette", finish_palette)

	var final_mag := maxi(4, int(round(mag_size)))
	var final_ads_t := clampf(ads_t, 0.10, 0.48)
	var final_reload := clampf(reload_t, 0.30 if bool(w.get("shell_by_shell", false)) else 0.75, 4.0)
	var final_move := clampf(move_m, 0.80, 1.18)

	# Normalized 0..100 Gunsmith UI ratings (transparent direct mapping from real physics params)
	var eff_spread := ads_sp + (pellet_spread * 0.22 if pellets > 1 else 0.0)
	var score_precision := clampf(100.0 - eff_spread * 52.0 - sway * 6000.0 + (float(zoom_levels.back()) - 1.0) * 3.5, 12.0, 99.0)
	var score_recoil := clampf(100.0 - (rec_v * 1150.0 + rec_h * 1650.0) + rec_rec * 1.4, 15.0, 99.0)
	var score_handling := clampf(100.0 - (final_ads_t - 0.10) * 210.0 + (final_move - 1.0) * 140.0, 15.0, 99.0)
	var score_range := clampf((vel - 140.0) * 0.25 + (1.2 - grav) * 22.0, 18.0, 99.0)
	var score_stealth := clampf(108.0 - noise * 1.15, 10.0, 99.0)
	var dps_factor := clampf((dmg_mult * boss_mult) * 42.0 + float(final_mag) * 1.15 - (final_reload * 6.5 if not bool(w.get("shell_by_shell", false)) else 8.0), 18.0, 99.0)

	return {
		"weapon_id": weapon_id,
		"loadout": ld,
		"rpm": rpm,
		"cooldown": 60.0 / maxf(rpm, 30.0),
		"damage_mult": dmg_mult,
		"boss_shield_mult": boss_mult,
		"muzzle_velocity": vel,
		"gravity_scale": grav,
		"pellet_count": pellets,
		"pellet_spread_deg": pellet_spread,
		"mag_size": final_mag,
		"reload_time": final_reload,
		"shell_by_shell": bool(w.get("shell_by_shell", false)),
		"ads_time": final_ads_t,
		"move_mult": final_move,
		"hip_spread_deg": hip_sp,
		"ads_spread_deg": ads_sp,
		"recoil_v": rec_v,
		"recoil_h": rec_h,
		"recoil_recover": rec_rec,
		"sway_amp": sway,
		"noise_radius": noise,
		"zoom_levels": zoom_levels,
		"reticle": reticle,
		"scope_overlay": scope_overlay,
		"suppressed": suppressed,
		"side_jets": side_jets,
		"flash_scale": flash_scale,
		"muzzle_z_offset": muzzle_z_off,
		"has_bipod": has_bipod,
		"laser_color": laser_color,
		"has_laser": laser_color.a > 0.1,
		"has_flashlight": has_flashlight,
		"mag_scale": mag_scale,
		"finish_palette": finish_palette,
		"fire_modes": w.get("fire_modes", ["semi"]),
		"default_mode": str(w.get("default_mode", "semi")),
		"sfx_group": str(w.get("sfx_group", "carbine")),
		"shell_type": str(w.get("shell_type", "brass_rifle")),
		"scores": {
			"precision": int(round(score_precision)),
			"recoil": int(round(score_recoil)),
			"handling": int(round(score_handling)),
			"range": int(round(score_range)),
			"stealth": int(round(score_stealth)),
			"firepower": int(round(dps_factor)),
		},
	}

static func starter_weapons() -> Array[String]:
	var out: Array[String] = []
	for wid in WEAPON_ORDER:
		if bool(WEAPONS[wid].get("starter", false)):
			out.append(wid)
	return out

static func starter_parts() -> Array[String]:
	var out: Array[String] = []
	for pid in PARTS.keys():
		if bool(PARTS[pid].get("starter", false)):
			out.append(str(pid))
	return out
