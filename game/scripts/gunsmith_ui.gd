extends Control
## Full-Screen Interactive 3D Gunsmith Workbench UI (v0.10.0_dev4).
## Features 5 firearms, 8 modular slots, live 3D turntable & per-slot camera zoom,
## hover-preview green/red stat deltas, 3 custom presets per firearm, free-trial workbench mode,
## and 1-click launch into the live Shooting Range (实弹试枪靶场)!

const WeaponCatalog = preload("res://scripts/weapon_catalog.gd")
const GunsmithStage = preload("res://scripts/gunsmith_stage.gd")

const BG_DARK := Color(0.032, 0.056, 0.072, 0.98)
const PANEL_BG := Color(0.048, 0.088, 0.112, 0.96)
const CARD_BG := Color(0.068, 0.116, 0.146, 0.96)
const CARD_SEL := Color(0.095, 0.205, 0.195, 0.98)
const BORDER_SUB := Color(0.32, 0.56, 0.54, 0.45)
const MINT := Color("66efc5")
const GOLD := Color("f6ce72")
const CORAL := Color("ff786e")
const INK := Color("eef7f6")
const MUTED := Color("8eb0b8")

var game
var stage: GunsmithStage
var selected_weapon := "ys04_carbine"
var selected_slot := "optic"
var hovered_part := ""
var working_loadout: Dictionary = {}  # Supports free-trial try-on without breaking owned inventory!

var coins_lbl: Label
var weapon_btns: Dictionary = {}
var slot_btns: Dictionary = {}
var preset_btns: Array[Button] = []
var trial_btn: Button
var deploy_btn: Button
var w_title_lbl: Label
var w_meta_lbl: Label
var w_desc_lbl: Label
var notice_lbl: Label
var phys_lbl: Label
var slot_header_lbl: Label
var parts_list: VBoxContainer
var stat_rows: Dictionary = {}

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	hide()

func _style(bg: Color, border: Color = BORDER_SUB, rad: int = 8, bw: int = 1) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(rad)
	return sb

func _mk_panel(parent: Control, rect: Rect2, bg: Color = PANEL_BG, border: Color = BORDER_SUB) -> Panel:
	var p := Panel.new()
	p.position = rect.position
	p.size = rect.size
	p.add_theme_stylebox_override("panel", _style(bg, border, 10, 1))
	parent.add_child(p)
	return p

func _mk_label(parent: Control, txt: String, pos: Vector2, sz: Vector2, fsize: int = 14, col: Color = INK, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = txt
	l.position = pos
	l.size = sz
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", col)
	parent.add_child(l)
	return l

func _mk_btn(parent: Control, txt: String, rect: Rect2, cb: Callable, accent: bool = false, fsize: int = 13) -> Button:
	var b := Button.new()
	b.text = txt
	b.position = rect.position
	b.size = rect.size
	b.add_theme_font_size_override("font_size", fsize)
	b.add_theme_color_override("font_color", Color("0b1518") if accent else INK)
	var bg := MINT if accent else CARD_BG
	var hov := MINT.lightened(0.12) if accent else Color(0.10, 0.18, 0.21, 0.98)
	b.add_theme_stylebox_override("normal", _style(bg, MINT if accent else BORDER_SUB, 7, 1))
	b.add_theme_stylebox_override("hover", _style(hov, MINT, 7, 1))
	b.add_theme_stylebox_override("pressed", _style(bg.darkened(0.12), GOLD, 7, 1))
	if cb.is_valid():
		b.pressed.connect(cb)
	parent.add_child(b)
	return b

func _build_ui():
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = BG_DARK
	add_child(backdrop)

	# --- TOP BAR ---
	_mk_panel(self, Rect2(14, 10, 1252, 56), PANEL_BG, Color(0.36, 0.72, 0.64, 0.45))
	_mk_label(self, "⚙ 烟山军械改枪台", Vector2(28, 17), Vector2(210, 24), 19, MINT)
	_mk_label(self, "3D GUNSMITH WORKBENCH", Vector2(28, 41), Vector2(210, 16), 10, MUTED)

	var wx := 228.0
	for wid in WeaponCatalog.WEAPON_ORDER:
		var w: Dictionary = WeaponCatalog.get_weapon(wid)
		var short_n := str(w.get("name", wid)).split(" ")[0] + " " + str(w.get("class_name", "")).left(2)
		var wb := _mk_btn(self, short_n, Rect2(wx, 18, 108, 40), _select_weapon.bind(wid), false, 12)
		weapon_btns[wid] = wb
		wx += 113.0

	coins_lbl = _mk_label(self, "🪙 0 币", Vector2(802, 24), Vector2(118, 28), 16, GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	trial_btn = _mk_btn(self, "试装: 开", Rect2(928, 18, 86, 40), _toggle_trial_mode, false, 12)
	_mk_btn(self, "🎯 靶场试枪", Rect2(1020, 18, 134, 40), _launch_shooting_range, true, 14)
	_mk_btn(self, "返回 [Esc]", Rect2(1160, 18, 96, 40), close, false, 13)

	# --- LEFT 3D TURNTABLE VIEWPORT ---
	_mk_panel(self, Rect2(14, 74, 788, 542), Color(0.025, 0.045, 0.060, 1.0), Color(0.32, 0.68, 0.60, 0.48))
	stage = GunsmithStage.new()
	stage.position = Vector2(18, 78)
	stage.size = Vector2(780, 534)
	add_child(stage)

	# Overlay: Top-Left Weapon Identity & Unlock/Deploy Card
	var id_card := _mk_panel(self, Rect2(28, 88, 372, 118), Color(0.032, 0.062, 0.080, 0.86), BORDER_SUB)
	w_title_lbl = _mk_label(id_card, "YS-04 燕山卡宾枪", Vector2(14, 8), Vector2(246, 26), 19, INK)
	w_meta_lbl = _mk_label(id_card, "突击步枪 · 5.56×45mm · 自动/半自动", Vector2(14, 34), Vector2(344, 18), 12, GOLD)
	w_desc_lbl = _mk_label(id_card, "", Vector2(14, 54), Vector2(344, 56), 11, MUTED)
	w_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	deploy_btn = _mk_btn(id_card, "★ 出战中", Rect2(262, 8, 98, 28), _on_deploy_or_buy_weapon, true, 12)

	# Overlay: Bottom Preset & Orbit Hint Strip inside viewport
	var hint_bar := _mk_panel(self, Rect2(28, 566, 760, 38), Color(0.030, 0.056, 0.074, 0.88), BORDER_SUB)
	_mk_label(hint_bar, "左键拖动360°旋转 · 滚轮缩放 · 点击槽位自动特写", Vector2(12, 10), Vector2(315, 20), 11, MUTED)
	for pi in 3:
		var bx := 336.0 + pi * 140.0
		var load_b := _mk_btn(hint_bar, "预设%d" % (pi + 1), Rect2(bx, 5, 76, 28), _on_load_preset.bind(pi), false, 11)
		_mk_btn(hint_bar, "保存", Rect2(bx + 80, 5, 50, 28), _on_save_preset.bind(pi), false, 11)
		preset_btns.append(load_b)

	# --- BOTTOM 8-SLOT RAIL ---
	_mk_panel(self, Rect2(14, 624, 788, 84), PANEL_BG, BORDER_SUB)
	var sx := 22.0
	var ov_btn := _mk_btn(self, "全景\n概览", Rect2(sx, 634, 68, 64), _select_slot.bind("overview"), false, 12)
	slot_btns["overview"] = ov_btn
	sx += 73.0
	for slot in WeaponCatalog.SLOT_ORDER:
		var sb := _mk_btn(self, WeaponCatalog.SLOT_LABELS[slot], Rect2(sx, 634, 83, 64), _select_slot.bind(slot), false, 11)
		slot_btns[slot] = sb
		sx += 87.5

	# --- RIGHT INSPECTOR PANEL (STATS + ATTACHMENT DRAWER) ---
	var right_p := _mk_panel(self, Rect2(812, 74, 454, 634), PANEL_BG, BORDER_SUB)
	_mk_label(right_p, "实时弹道与操控评估", Vector2(16, 12), Vector2(220, 22), 15, MINT)
	notice_lbl = _mk_label(right_p, "", Vector2(210, 14), Vector2(230, 18), 11, GOLD, HORIZONTAL_ALIGNMENT_RIGHT)

	var stat_defs := [
		["precision", "精准度"],
		["recoil", "后坐控制"],
		["handling", "开镜操控"],
		["range", "弹道射程"],
		["stealth", "隐蔽控噪"],
		["firepower", "火力续航"],
	]
	for idx in stat_defs.size():
		var skey: String = stat_defs[idx][0]
		var sname: String = stat_defs[idx][1]
		var ry := 40.0 + idx * 26.0
		_mk_label(right_p, sname, Vector2(16, ry), Vector2(72, 20), 12, INK)
		var bar_bg := ColorRect.new()
		bar_bg.position = Vector2(92, ry + 5)
		bar_bg.size = Vector2(262, 11)
		bar_bg.color = Color(0.08, 0.14, 0.18, 1.0)
		right_p.add_child(bar_bg)

		var bar_base := ColorRect.new()
		bar_base.position = Vector2(92, ry + 5)
		bar_base.size = Vector2(120, 11)
		bar_base.color = Color("36b89e")
		right_p.add_child(bar_base)

		var bar_delta := ColorRect.new()
		bar_delta.position = Vector2(212, ry + 5)
		bar_delta.size = Vector2(0, 11)
		bar_delta.color = MINT
		right_p.add_child(bar_delta)

		var val_l := _mk_label(right_p, "60", Vector2(362, ry), Vector2(78, 20), 12, INK, HORIZONTAL_ALIGNMENT_RIGHT)
		stat_rows[skey] = {"base": bar_base, "delta": bar_delta, "label": val_l}

	phys_lbl = _mk_label(right_p, "", Vector2(16, 202), Vector2(424, 38), 11, Color("b4d4dc"))
	phys_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var sep := ColorRect.new()
	sep.position = Vector2(14, 246)
	sep.size = Vector2(426, 2)
	sep.color = Color(0.28, 0.56, 0.54, 0.35)
	right_p.add_child(sep)

	slot_header_lbl = _mk_label(right_p, "瞄具配件列表", Vector2(16, 254), Vector2(420, 24), 15, GOLD)

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(14, 284)
	scroll.size = Vector2(426, 338)
	right_p.add_child(scroll)

	parts_list = VBoxContainer.new()
	parts_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parts_list.add_theme_constant_override("separation", 8)
	scroll.add_child(parts_list)

func open_workbench(weapon_id: String = ""):
	if not is_instance_valid(game):
		return
	game.rules.ensure_gunsmith()
	selected_weapon = weapon_id if (weapon_id != "" and WeaponCatalog.WEAPONS.has(weapon_id)) else game.rules.active_weapon_id(0)
	selected_slot = "optic"
	hovered_part = ""
	working_loadout = game.rules.get_weapon_loadout(selected_weapon).duplicate(true)
	notice_lbl.text = ""
	show()
	_refresh_all(false)

func close():
	if not visible:
		return
	hovered_part = ""
	hide()
	if is_instance_valid(game):
		game._save()
		if game.has_method("_refresh_menu"):
			game._refresh_menu()
		if is_instance_valid(game.player) and is_instance_valid(game.player.weapon_view):
			game.player.weapon_view.refresh_loadout()

func _toggle_trial_mode():
	var cur := bool(game.rules.setting("gunsmith_free_trial", true))
	game.rules.set_setting("gunsmith_free_trial", not cur)
	game._save()
	notice_lbl.text = "已开启靶场全配件免费试装！" if not cur else "已切换为仅限已拥有配件"
	if cur:
		working_loadout = game.rules.get_weapon_loadout(selected_weapon).duplicate(true)
	_refresh_all(false)

func _select_weapon(wid: String):
	selected_weapon = wid
	hovered_part = ""
	working_loadout = game.rules.get_weapon_loadout(wid).duplicate(true)
	if selected_slot != "overview" and not (selected_slot in WeaponCatalog.get_weapon(wid).get("compatible_slots", [])):
		selected_slot = "optic"
	notice_lbl.text = ""
	_play_gunsmith_sfx("attach_hover")
	_refresh_all(true)

func _select_slot(slot: String):
	selected_slot = slot
	hovered_part = ""
	_play_gunsmith_sfx("attach_hover")
	stage.focus_on_slot(slot)
	_refresh_slots_bar()
	_rebuild_parts_list()
	_refresh_stats()

func _on_deploy_or_buy_weapon():
	var w: Dictionary = WeaponCatalog.get_weapon(selected_weapon)
	var is_side := str(w.get("slot_type", "primary")) == "sidearm"
	if game.rules.is_weapon_owned(selected_weapon):
		if is_side:
			notice_lbl.text = "副武器已自动装配于 [3] 号手枪槽"
		elif game.rules.set_active_primary(selected_weapon):
			_play_gunsmith_sfx("attach_equip")
			notice_lbl.text = "已设为行动主武器！"
			game._save()
	else:
		if game.rules.buy_weapon(selected_weapon):
			_play_gunsmith_sfx("attach_equip")
			notice_lbl.text = "成功购入并装配 %s！" % str(w.get("name", ""))
			game._save()
		else:
			notice_lbl.text = "金币不足（可开试装先去靶场体验）"
	_refresh_all(true)

func _on_part_click(pid: String):
	var p: Dictionary = WeaponCatalog.get_part(pid)
	var slot: String = str(p.get("slot", ""))
	if slot == "":
		return
	var owned: bool = game.rules.is_part_owned(pid)
	var trial: bool = game.rules.is_gunsmith_free_trial()
	var cost: int = int(p.get("cost", 0))

	if owned:
		working_loadout[slot] = pid
		if game.rules.is_weapon_owned(selected_weapon):
			game.rules.set_weapon_part(selected_weapon, slot, pid)
			game._save()
		_play_gunsmith_sfx("attach_equip")
		notice_lbl.text = "已装配：" + str(p.get("name", ""))
	elif game.rules.profile.coins >= cost:
		if game.rules.buy_part(pid):
			working_loadout[slot] = pid
			if game.rules.is_weapon_owned(selected_weapon):
				game.rules.set_weapon_part(selected_weapon, slot, pid)
			game._save()
			_play_gunsmith_sfx("attach_equip")
			notice_lbl.text = "已购买并装配：" + str(p.get("name", ""))
	elif trial:
		working_loadout[slot] = pid
		_play_gunsmith_sfx("attach_equip")
		notice_lbl.text = "靶场试装预览中（带入行动需购买）"
	else:
		notice_lbl.text = "金币不足：需要 %d 币" % cost
		return
	hovered_part = ""
	_refresh_all(true)

func _on_part_hover(pid: String):
	if hovered_part == pid:
		return
	hovered_part = pid
	_play_gunsmith_sfx("attach_hover")
	var preview_ld := working_loadout.duplicate(true)
	if pid != "":
		var p := WeaponCatalog.get_part(pid)
		var slot := str(p.get("slot", ""))
		if slot != "":
			preview_ld[slot] = pid
			stage.show_weapon(selected_weapon, preview_ld, slot, false)
	else:
		stage.show_weapon(selected_weapon, working_loadout, "", false)
	_refresh_stats()

func _on_save_preset(idx: int):
	if not game.rules.is_weapon_owned(selected_weapon):
		notice_lbl.text = "购买该武器后可保存永久预设"
		return
	game.rules.save_weapon_preset(selected_weapon, idx, "方案%d" % (idx + 1))
	game._save()
	_play_gunsmith_sfx("attach_equip")
	notice_lbl.text = "已保存至预设 %d" % (idx + 1)
	_refresh_presets()

func _on_load_preset(idx: int):
	if game.rules.load_weapon_preset(selected_weapon, idx):
		working_loadout = game.rules.get_weapon_loadout(selected_weapon).duplicate(true)
		game._save()
		_play_gunsmith_sfx("attach_equip")
		notice_lbl.text = "已一键套用预设 %d" % (idx + 1)
		_refresh_all(true)
	else:
		notice_lbl.text = "预设 %d 尚未保存配置" % (idx + 1)

func _launch_shooting_range():
	if not is_instance_valid(game):
		return
	var trial_active: bool = (not bool(game.rules.is_weapon_owned(selected_weapon))) or _has_unowned_in_working()
	if trial_active and not game.rules.is_gunsmith_free_trial():
		notice_lbl.text = "请先购买未拥有部件，或开启上方「试装」开关！"
		return
	game.rules.range_trial_mode = true
	game.rules.range_trial_weapon = selected_weapon
	game.rules.range_trial_loadout = working_loadout.duplicate(true)
	hide()
	if game.has_method("start_shooting_range"):
		game.start_shooting_range(selected_weapon, working_loadout.duplicate(true))

func _has_unowned_in_working() -> bool:
	for slot in WeaponCatalog.SLOT_ORDER:
		var pid := str(working_loadout.get(slot, ""))
		if pid != "" and not game.rules.is_part_owned(pid):
			return true
	return false

func _refresh_all(play_pop: bool):
	if not is_instance_valid(game):
		return
	coins_lbl.text = "🪙 %d 币" % int(game.rules.profile.get("coins", 0))
	var trial_on: bool = bool(game.rules.is_gunsmith_free_trial())
	trial_btn.text = "试装: 开" if trial_on else "试装: 关"
	trial_btn.add_theme_stylebox_override("normal", _style(Color(0.08, 0.22, 0.18, 0.96) if trial_on else CARD_BG, MINT if trial_on else BORDER_SUB, 7, 1))

	var active_p: String = str(game.rules.active_weapon_id(0))
	for wid in weapon_btns.keys():
		var b: Button = weapon_btns[wid]
		var w: Dictionary = WeaponCatalog.get_weapon(wid)
		var owned: bool = bool(game.rules.is_weapon_owned(wid))
		var is_sel: bool = (str(wid) == selected_weapon)
		var tag := "★" if (wid == active_p or wid == "qsz92_pistol") else ("✓" if owned else "🔒")
		b.text = "%s %s" % [tag, str(w.get("name", wid)).split(" ")[0]]
		b.add_theme_stylebox_override("normal", _style(CARD_SEL if is_sel else CARD_BG, MINT if is_sel else (GOLD if wid == active_p else BORDER_SUB), 7, 2 if is_sel else 1))

	var wspec := WeaponCatalog.get_weapon(selected_weapon)
	w_title_lbl.text = str(wspec.get("name", ""))
	var modes_cn := []
	for m in wspec.get("fire_modes", ["semi"]):
		modes_cn.append("全自动" if m == "auto" else ("三连发" if m == "burst" else ("泵动" if m == "pump" else "半自动")))
	w_meta_lbl.text = "%s · %s · %s" % [str(wspec.get("class_name", "")), str(wspec.get("caliber", "")), "/".join(modes_cn)]
	w_desc_lbl.text = str(wspec.get("desc", ""))

	var is_side := str(wspec.get("slot_type", "primary")) == "sidearm"
	if game.rules.is_weapon_owned(selected_weapon):
		if is_side:
			deploy_btn.text = "★ [3]号副武"
		elif selected_weapon == active_p:
			deploy_btn.text = "★ 出战主武"
		else:
			deploy_btn.text = "设为出战"
	else:
		deploy_btn.text = "购买 %d 币" % int(wspec.get("cost", 0))

	stage.show_weapon(selected_weapon, working_loadout, "", play_pop)
	_refresh_slots_bar()
	_refresh_presets()
	_refresh_stats()
	_rebuild_parts_list()

func _refresh_slots_bar():
	var compat: Array = WeaponCatalog.get_weapon(selected_weapon).get("compatible_slots", [])
	for skey in slot_btns.keys():
		var b: Button = slot_btns[skey]
		if skey == "overview":
			var sel := selected_slot == "overview"
			b.add_theme_stylebox_override("normal", _style(CARD_SEL if sel else CARD_BG, MINT if sel else BORDER_SUB, 7, 2 if sel else 1))
			continue
		var ok: bool = skey in compat
		b.disabled = not ok
		var eq_id := str(working_loadout.get(skey, ""))
		var eq_name := str(WeaponCatalog.get_part(eq_id).get("name", "—"))
		if eq_name.length() > 5:
			eq_name = eq_name.left(5)
		b.text = "%s\n%s" % [WeaponCatalog.SLOT_LABELS[skey], eq_name if ok else "不支持"]
		var sel: bool = (str(skey) == selected_slot)
		b.add_theme_stylebox_override("normal", _style(CARD_SEL if sel else CARD_BG, MINT if sel else BORDER_SUB, 7, 2 if sel else 1))

func _refresh_presets():
	var presets: Dictionary = game.rules.profile.get("weapon_presets", {})
	var arr: Array = presets.get(selected_weapon, [])
	for i in preset_btns.size():
		var has_p: bool = i < arr.size() and (arr[i] is Dictionary) and not (arr[i] as Dictionary).is_empty()
		preset_btns[i].text = ("★预设%d" % (i + 1)) if has_p else ("预设%d(空)" % (i + 1))

func _refresh_stats():
	var cur_st := WeaponCatalog.compute_stats(selected_weapon, working_loadout)
	var prev_ld := working_loadout.duplicate(true)
	if hovered_part != "":
		var hp := WeaponCatalog.get_part(hovered_part)
		var hslot := str(hp.get("slot", ""))
		if hslot != "":
			prev_ld[hslot] = hovered_part
	var prev_st := WeaponCatalog.compute_stats(selected_weapon, prev_ld)

	var cur_sc: Dictionary = cur_st["scores"]
	var prv_sc: Dictionary = prev_st["scores"]
	for skey in stat_rows.keys():
		var row: Dictionary = stat_rows[skey]
		var v0 := int(cur_sc.get(skey, 50))
		var v1 := int(prv_sc.get(skey, v0))
		var diff := v1 - v0
		var max_w := 262.0
		var base_bar: ColorRect = row["base"]
		var delta_bar: ColorRect = row["delta"]
		var lbl: Label = row["label"]
		if diff > 0:
			base_bar.size.x = max_w * clampf(float(v0) / 100.0, 0.0, 1.0)
			delta_bar.position.x = 92.0 + base_bar.size.x
			delta_bar.size.x = max_w * clampf(float(diff) / 100.0, 0.0, 1.0)
			delta_bar.color = MINT
			lbl.text = "%d (+%d)" % [v1, diff]
			lbl.add_theme_color_override("font_color", MINT)
		elif diff < 0:
			base_bar.size.x = max_w * clampf(float(v1) / 100.0, 0.0, 1.0)
			delta_bar.position.x = 92.0 + base_bar.size.x
			delta_bar.size.x = max_w * clampf(float(-diff) / 100.0, 0.0, 1.0)
			delta_bar.color = CORAL
			lbl.text = "%d (%d)" % [v1, diff]
			lbl.add_theme_color_override("font_color", CORAL)
		else:
			base_bar.size.x = max_w * clampf(float(v0) / 100.0, 0.0, 1.0)
			delta_bar.size.x = 0.0
			lbl.text = str(v0)
			lbl.add_theme_color_override("font_color", INK)

	var st := prev_st
	var zoom_arr: Array = st.get("zoom_levels", [1.14])
	var zoom_str := ("%.1f–%.1f×" % [float(zoom_arr[0]), float(zoom_arr[-1])]) if zoom_arr.size() > 1 else ("%.2f×" % float(zoom_arr[0]))
	phys_lbl.text = "弹速 %d m/s · 射速 %d RPM · 弹容 %d发 · 换弹 %.2fs · 开镜 %.2fs · 倍率 %s · 噪距 %dm · 破盾 %.2f×" % [
		int(round(float(st["muzzle_velocity"]))),
		int(round(float(st["rpm"]))),
		int(st["mag_size"]),
		float(st["reload_time"]),
		float(st["ads_time"]),
		zoom_str,
		int(round(float(st["noise_radius"]))),
		float(st["boss_shield_mult"]),
	]

func _rebuild_parts_list():
	for c in parts_list.get_children():
		c.queue_free()
	if selected_slot == "overview":
		slot_header_lbl.text = "当前整枪改装总览（点击下方槽位进行改装）"
		for slot in WeaponCatalog.get_weapon(selected_weapon).get("compatible_slots", []):
			var pid := str(working_loadout.get(slot, ""))
			var p := WeaponCatalog.get_part(pid)
			var row := _mk_btn(parts_list, "  [%s]  %s" % [WeaponCatalog.SLOT_LABELS[slot], str(p.get("name", "—"))], Rect2(0, 0, 412, 36), _select_slot.bind(slot), false, 13)
			row.custom_minimum_size = Vector2(410, 36)
			row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		return

	slot_header_lbl.text = "%s 改装件（悬停实时预览3D外观与数值）" % WeaponCatalog.SLOT_LABELS.get(selected_slot, selected_slot)
	var pids := WeaponCatalog.parts_for_slot(selected_weapon, selected_slot)
	var eq_pid := str(working_loadout.get(selected_slot, ""))
	var trial_on: bool = bool(game.rules.is_gunsmith_free_trial())

	for pid in pids:
		var p: Dictionary = WeaponCatalog.get_part(pid)
		var is_eq: bool = (pid == eq_pid)
		var owned: bool = bool(game.rules.is_part_owned(pid))
		var cost := int(p.get("cost", 0))

		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(408, 74)
		card.add_theme_stylebox_override("panel", _style(CARD_SEL if is_eq else CARD_BG, MINT if is_eq else BORDER_SUB, 8, 2 if is_eq else 1))
		parts_list.add_child(card)

		var box := Control.new()
		box.custom_minimum_size = Vector2(404, 70)
		card.add_child(box)

		var tag_txt := "★ 已装配" if is_eq else ("✓ 已拥有" if owned else ("🪙 %d 币" % cost))
		var tag_col := MINT if is_eq else (Color("9be2c8") if owned else GOLD)
		_mk_label(box, str(p.get("name", pid)), Vector2(10, 6), Vector2(260, 22), 14, INK)
		_mk_label(box, tag_txt, Vector2(270, 6), Vector2(124, 20), 12, tag_col, HORIZONTAL_ALIGNMENT_RIGHT)
		var dl := _mk_label(box, str(p.get("desc", "")), Vector2(10, 28), Vector2(288, 38), 11, MUTED)
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

		var btn_txt := "已装配" if is_eq else ("装配" if owned else ("买并装" if game.rules.profile.coins >= cost else ("试装" if trial_on else "锁")))
		var act_b := _mk_btn(box, btn_txt, Rect2(308, 32, 86, 30), _on_part_click.bind(pid), is_eq or (not owned and game.rules.profile.coins >= cost), 12)
		act_b.disabled = is_eq
		act_b.mouse_entered.connect(_on_part_hover.bind(pid))
		act_b.mouse_exited.connect(_on_part_hover.bind(""))
		box.mouse_entered.connect(_on_part_hover.bind(pid))

func _play_gunsmith_sfx(key: String):
	if is_instance_valid(game) and game.has_method("play_weapon_sfx"):
		game.play_weapon_sfx(key, -6.0)
	elif is_instance_valid(game) and game.has_method("play_sfx"):
		game.play_sfx("cipher_key", -10.0)
