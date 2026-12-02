extends Control
## Yanshan Force v0.10.0_dev2 — Jingtang Primary School Interactive Classroom Chalkboard UI
## 3-Round Grade-5 English Chalkboard Challenge hosted by Class Monitor Xiaolin:
##   Round 1: Cloze Fill-in-the-Blank on real PEP Grade 5A sentences
##   Round 2: Fast 3-pair Chinese <-> English Chalkboard Word Matching
##   Round 3: Listen & Spell (offline English TTS + chalk letter tiles & keyboard typing)
## Records SRS learning progress and awards the '博学星徽' (Scholar Star Badge)!

signal board_completed(perfect: bool, score_gained: int)
signal board_closed

const BOARD_GREEN := Color("1c4230")
const WOOD_FRAME := Color("7d4e2a")
const CHALK_WHITE := Color("f7f5e8")
const CHALK_GOLD := Color("ffe28a")
const CHALK_CYAN := Color("94e8ff")
const CHALK_PINK := Color("ffada6")

var game
var active: bool = false
var round_idx: int = 0          # 0=Cloze, 1=Match, 2=Spell
var mistakes: int = 0
var rng := RandomNumberGenerator.new()

# Round 1 (Cloze) state
var r1_sentence: Dictionary = {}
var r1_choices: Array = []
var r1_correct_idx: int = 0

# Round 2 (Match) state
var r2_pairs: Array = []        # [{word: Dictionary, matched: bool}]
var r2_en_order: Array = []     # shuffled indices into r2_pairs
var r2_sel_cn: int = -1
var r2_matched_count: int = 0

# Round 3 (Listen & Spell) state
var r3_word: Dictionary = {}
var r3_target: String = ""
var r3_typed: String = ""
var r3_tiles: Array = []        # [{ch: String, used: bool}]

# UI widgets
var header_lbl: Label
var step_lbl: Label
var prompt_lbl: Label
var sub_lbl: Label
var feedback_lbl: Label
var stage_box: VBoxContainer
var listen_btn: Button
var close_btn: Button

func setup(main_game):
	game = main_game
	rng.randomize()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()

func _style_box(bg: Color, border: Color, bw: int = 3, radius: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = bw
	sb.border_width_right = bw
	sb.border_width_top = bw
	sb.border_width_bottom = bw
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	return sb

func _style_btn(btn: Button, bg: Color, border: Color, txt: Color = CHALK_WHITE):
	btn.add_theme_font_override("font", game.font)
	btn.add_theme_font_size_override("font_size", 20)
	btn.add_theme_color_override("font_color", txt)
	btn.add_theme_color_override("font_hover_color", Color("ffffff"))
	btn.add_theme_stylebox_override("normal", _style_box(bg, border, 2, 8))
	btn.add_theme_stylebox_override("hover", _style_box(bg.lightened(0.14), border.lightened(0.18), 2, 8))
	btn.add_theme_stylebox_override("pressed", _style_box(bg.darkened(0.12), border, 2, 8))
	btn.add_theme_stylebox_override("disabled", _style_box(bg.darkened(0.35), border.darkened(0.4), 1, 8))

func _build_ui():
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.06, 0.05, 0.78)
	add_child(dim)

	var frame := PanelContainer.new()
	frame.anchor_left = 0.14
	frame.anchor_right = 0.86
	frame.anchor_top = 0.10
	frame.anchor_bottom = 0.90
	frame.add_theme_stylebox_override("panel", _style_box(BOARD_GREEN, WOOD_FRAME, 10, 14))
	add_child(frame)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 22)
	frame.add_child(margin)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 14)
	margin.add_child(root_v)

	# Top Chalkboard Banner
	var top_h := HBoxContainer.new()
	root_v.add_child(top_h)

	header_lbl = Label.new()
	header_lbl.text = "✏ 五年级（1）班 · 英语黑板互动课堂"
	header_lbl.add_theme_font_override("font", game.font)
	header_lbl.add_theme_font_size_override("font_size", 26)
	header_lbl.add_theme_color_override("font_color", CHALK_GOLD)
	header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_h.add_child(header_lbl)

	step_lbl = Label.new()
	step_lbl.text = "第 1 / 3 关"
	step_lbl.add_theme_font_override("font", game.font)
	step_lbl.add_theme_font_size_override("font_size", 20)
	step_lbl.add_theme_color_override("font_color", CHALK_CYAN)
	top_h.add_child(step_lbl)

	listen_btn = Button.new()
	listen_btn.text = "🔊 听读英语 [R]"
	listen_btn.custom_minimum_size = Vector2(158, 38)
	_style_btn(listen_btn, Color("224f3c"), Color("64c898"), CHALK_GOLD)
	listen_btn.pressed.connect(_replay_audio)
	top_h.add_child(listen_btn)

	close_btn = Button.new()
	close_btn.text = "✕ 退出 [Esc]"
	close_btn.custom_minimum_size = Vector2(126, 38)
	_style_btn(close_btn, Color("4a2824"), Color("c8766a"), Color("ffe2dc"))
	close_btn.pressed.connect(close_board)
	top_h.add_child(close_btn)

	# Dashed chalk divider
	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 2)
	sep.color = Color(0.95, 0.94, 0.86, 0.35)
	root_v.add_child(sep)

	prompt_lbl = Label.new()
	prompt_lbl.text = ""
	prompt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_lbl.add_theme_font_override("font", game.font)
	prompt_lbl.add_theme_font_size_override("font_size", 28)
	prompt_lbl.add_theme_color_override("font_color", CHALK_WHITE)
	root_v.add_child(prompt_lbl)

	sub_lbl = Label.new()
	sub_lbl.text = ""
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.add_theme_font_override("font", game.font)
	sub_lbl.add_theme_font_size_override("font_size", 18)
	sub_lbl.add_theme_color_override("font_color", CHALK_CYAN)
	root_v.add_child(sub_lbl)

	stage_box = VBoxContainer.new()
	stage_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage_box.alignment = BoxContainer.ALIGNMENT_CENTER
	stage_box.add_theme_constant_override("separation", 12)
	root_v.add_child(stage_box)

	feedback_lbl = Label.new()
	feedback_lbl.text = "班长小林：「欢迎来到黑板互动课堂！答完三关就能领取【博学星徽】哦！」"
	feedback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	feedback_lbl.add_theme_font_override("font", game.font)
	feedback_lbl.add_theme_font_size_override("font_size", 18)
	feedback_lbl.add_theme_color_override("font_color", CHALK_GOLD)
	root_v.add_child(feedback_lbl)

func is_open() -> bool:
	return active and visible

func open_board():
	if active:
		return
	active = true
	visible = true
	round_idx = 0
	mistakes = 0
	game.paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	game.play_sfx("weapon_change", -12)
	_start_round(0)

func close_board():
	if not active:
		return
	active = false
	visible = false
	game.paused = false
	if game.rules.phase in ["active", "extracting"] and not game.menu.visible:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	board_closed.emit()

func _clear_stage():
	for ch in stage_box.get_children():
		ch.queue_free()

func _pick_clean_words(count: int, max_len: int = 12) -> Array:
	var cands: Array = []
	for w in game.words:
		var en: String = str(w.get("english", "")).strip_edges()
		if en.length() >= 3 and en.length() <= max_len and en.find(" ") == -1 and en.find("-") == -1 and en.find("'") == -1:
			cands.append(w)
	if cands.size() < count:
		cands = game.words.duplicate()
	cands.shuffle()
	return cands.slice(0, mini(count, cands.size()))

func _start_round(idx: int):
	round_idx = idx
	_clear_stage()
	if idx == 0:
		_build_round_cloze()
	elif idx == 1:
		_build_round_match()
	elif idx == 2:
		_build_round_spell()
	else:
		_finish_all_rounds()

func _build_round_cloze():
	step_lbl.text = "第 1 / 3 关 · 黑板句型填空"
	var valid_s: Array = []
	for s in game.sentences:
		var cts: Array = s.get("cloze_targets", [])
		if not cts.is_empty():
			valid_s.append(s)
	if valid_s.is_empty():
		var ws := _pick_clean_words(4)
		var target_w: Dictionary = ws[0]
		r1_sentence = {
			"id": str(target_w.get("id", "jt_r1")),
			"english": "I like %s very much." % str(target_w.english),
			"chinese": "我非常喜欢「%s」。" % str(target_w.chinese),
			"cloze_answer": str(target_w.english),
		}
		r1_choices = []
		for w in ws:
			r1_choices.append(str(w.english))
	else:
		var chosen: Dictionary = valid_s[rng.randi() % valid_s.size()]
		var cts: Array = chosen.get("cloze_targets", [])
		var ct: Dictionary = cts[rng.randi() % cts.size()]
		var ans_str: String = str(ct.get("span", "")).strip_edges()
		r1_sentence = {
			"id": str(chosen.get("id", "jt_r1")),
			"english": str(chosen.get("english", "")),
			"chinese": str(chosen.get("chinese", "")),
			"cloze_answer": ans_str,
		}
		r1_choices = [ans_str]
		for w in _pick_clean_words(8):
			var en: String = str(w.english)
			if en.to_lower() != ans_str.to_lower() and not (en in r1_choices):
				r1_choices.append(en)
			if r1_choices.size() >= 4:
				break
	r1_choices.shuffle()
	var ans_lower: String = str(r1_sentence.get("cloze_answer", "")).to_lower()
	r1_correct_idx = 0
	for i in r1_choices.size():
		if str(r1_choices[i]).to_lower() == ans_lower:
			r1_correct_idx = i
			break

	var masked: String = str(r1_sentence.get("english", "")).replacen(str(r1_sentence.get("cloze_answer", "")), " ______ ")
	prompt_lbl.text = masked
	sub_lbl.text = "中文意思：%s" % str(r1_sentence.get("chinese", ""))
	feedback_lbl.text = "请点击黑板下方正确的粉笔单词卡片，补全五年级英语句子！"

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 14)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stage_box.add_child(grid)

	var tags := ["A", "B", "C", "D"]
	for i in r1_choices.size():
		var b := Button.new()
		b.text = "%s.  %s" % [tags[i], str(r1_choices[i])]
		b.custom_minimum_size = Vector2(280, 56)
		_style_btn(b, Color("204d38"), Color("86d6a6"))
		var ci := i
		b.pressed.connect(func(): _on_cloze_pick(ci))
		grid.add_child(b)
	_replay_audio()

func _on_cloze_pick(idx: int):
	if not active or round_idx != 0:
		return
	var ok := (idx == r1_correct_idx)
	var sid := str(r1_sentence.get("id", ""))
	if sid != "":
		game.rules.learning.record_recognition(sid, ok, r1_choices.size(), false, -1, "jingtang_chalkboard", "visual")
	if ok:
		game.play_sfx("hit_correct", -10)
		game.speak_english(str(r1_sentence.get("english", "")))
		feedback_lbl.text = "✦ 粉笔填空完全正确！「%s」 进入第 2 关：词义速配！" % str(r1_sentence.get("cloze_answer", ""))
		feedback_lbl.add_theme_color_override("font_color", Color("8ef5c8"))
		_start_round(1)
	else:
		mistakes += 1
		game.play_sfx("hit_wrong", -11)
		feedback_lbl.text = "✖ 再想想哦！提示：仔细核对中文句意，也可以点右上角听读原句。"
		feedback_lbl.add_theme_color_override("font_color", CHALK_PINK)

func _build_round_match():
	step_lbl.text = "第 2 / 3 关 · 黑板词义连线"
	var ws := _pick_clean_words(3)
	r2_pairs.clear()
	for w in ws:
		r2_pairs.append({"word": w, "matched": false})
	r2_en_order = [0, 1, 2]
	r2_en_order.shuffle()
	r2_sel_cn = -1
	r2_matched_count = 0
	prompt_lbl.text = "把左侧的中文释义与右侧对应的英文单词配对！"
	sub_lbl.text = "先点一个左侧中文，再点右侧对应英文即可粉笔连线（共 3 组）"
	_rebuild_match_widgets()

func _rebuild_match_widgets():
	_clear_stage()
	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 42)
	stage_box.add_child(hbox)

	var left_v := VBoxContainer.new()
	left_v.add_theme_constant_override("separation", 12)
	hbox.add_child(left_v)

	var right_v := VBoxContainer.new()
	right_v.add_theme_constant_override("separation", 12)
	hbox.add_child(right_v)

	for i in r2_pairs.size():
		var item: Dictionary = r2_pairs[i]
		var w: Dictionary = item.word
		var bc := Button.new()
		bc.custom_minimum_size = Vector2(250, 52)
		if item.matched:
			bc.text = "✓ " + str(w.chinese)
			bc.disabled = true
			_style_btn(bc, Color("25583a"), Color("6ae3a8"), Color("a4f5c8"))
		elif r2_sel_cn == i:
			bc.text = "▶ " + str(w.chinese)
			_style_btn(bc, Color("3c6848"), CHALK_GOLD, CHALK_GOLD)
		else:
			bc.text = str(w.chinese)
			_style_btn(bc, Color("1f4a36"), Color("7ac29e"))
		var idx_c := i
		bc.pressed.connect(func():
			r2_sel_cn = idx_c
			game.play_sfx("weapon_change", -15)
			_rebuild_match_widgets()
		)
		left_v.add_child(bc)

	for slot in r2_en_order.size():
		var target_i: int = int(r2_en_order[slot])
		var item: Dictionary = r2_pairs[target_i]
		var w: Dictionary = item.word
		var be := Button.new()
		be.custom_minimum_size = Vector2(250, 52)
		if item.matched:
			be.text = "✓ " + str(w.english)
			be.disabled = true
			_style_btn(be, Color("25583a"), Color("6ae3a8"), Color("a4f5c8"))
		else:
			be.text = str(w.english)
			_style_btn(be, Color("1f4252"), Color("78c8e8"))
		var ti := target_i
		be.pressed.connect(func(): _on_match_pick_en(ti))
		right_v.add_child(be)

func _on_match_pick_en(en_pair_idx: int):
	if not active or round_idx != 1:
		return
	if r2_sel_cn < 0:
		feedback_lbl.text = "先点击左侧一个中文词条，再点右侧对应的英文单词哦！"
		feedback_lbl.add_theme_color_override("font_color", CHALK_GOLD)
		return
	var ok := (r2_sel_cn == en_pair_idx)
	var w: Dictionary = r2_pairs[r2_sel_cn].word
	game.rules.learning.record_recognition(str(w.get("id", "")), ok, 3, false, -1, "jingtang_chalkboard", "visual")
	if ok:
		r2_pairs[r2_sel_cn].matched = true
		r2_matched_count += 1
		r2_sel_cn = -1
		game.play_sfx("hit_correct", -10)
		game.speak_english(str(w.english))
		feedback_lbl.text = "✦ 配对成功：%s = %s（%d/3）" % [str(w.english), str(w.chinese), r2_matched_count]
		feedback_lbl.add_theme_color_override("font_color", Color("8ef5c8"))
		if r2_matched_count >= r2_pairs.size():
			_start_round(2)
		else:
			_rebuild_match_widgets()
	else:
		mistakes += 1
		r2_sel_cn = -1
		game.play_sfx("hit_wrong", -11)
		feedback_lbl.text = "✖ 这两个不是一对哦，再仔细看看词义！"
		feedback_lbl.add_theme_color_override("font_color", CHALK_PINK)
		_rebuild_match_widgets()

func _build_round_spell():
	step_lbl.text = "第 3 / 3 关 · 听音黑板拼写"
	var ws := _pick_clean_words(1, 8)
	r3_word = ws[0] if not ws.is_empty() else {"id": "spell_fallback", "english": "school", "chinese": "学校"}
	r3_target = str(r3_word.english).to_lower()
	r3_typed = ""
	r3_tiles.clear()
	for i in r3_target.length():
		r3_tiles.append({"ch": r3_target.substr(i, 1), "used": false})
	r3_tiles.shuffle()
	sub_lbl.text = "中文提示：%s（可直接键盘拼写，或点击下方粉笔字母块，退格键删除）" % str(r3_word.chinese)
	feedback_lbl.text = "最后一关！听发音把单词完整拼在黑板上！"
	feedback_lbl.add_theme_color_override("font_color", CHALK_GOLD)
	_rebuild_spell_widgets()
	_replay_audio()

func _rebuild_spell_widgets():
	_clear_stage()
	var slots_txt := ""
	for i in r3_target.length():
		if i < r3_typed.length():
			slots_txt += r3_typed.substr(i, 1).to_upper() + " "
		else:
			slots_txt += "_ "
	prompt_lbl.text = slots_txt.strip_edges()

	var tile_row := HBoxContainer.new()
	tile_row.alignment = BoxContainer.ALIGNMENT_CENTER
	tile_row.add_theme_constant_override("separation", 10)
	stage_box.add_child(tile_row)

	for i in r3_tiles.size():
		var t: Dictionary = r3_tiles[i]
		var b := Button.new()
		b.text = str(t.ch).to_upper()
		b.custom_minimum_size = Vector2(54, 54)
		b.disabled = bool(t.used)
		_style_btn(b, Color("245440"), CHALK_GOLD if not bool(t.used) else Color("4a6456"))
		var ti := i
		b.pressed.connect(func(): _append_spell_tile(ti))
		tile_row.add_child(b)

	var ctrl_row := HBoxContainer.new()
	ctrl_row.alignment = BoxContainer.ALIGNMENT_CENTER
	ctrl_row.add_theme_constant_override("separation", 14)
	stage_box.add_child(ctrl_row)

	var bk_btn := Button.new()
	bk_btn.text = "⌫ 擦除一字"
	bk_btn.custom_minimum_size = Vector2(150, 42)
	_style_btn(bk_btn, Color("443824"), Color("d4a862"))
	bk_btn.pressed.connect(_backspace_spell)
	ctrl_row.add_child(bk_btn)

	var sub_btn := Button.new()
	sub_btn.text = "✓ 提交拼写"
	sub_btn.custom_minimum_size = Vector2(160, 42)
	_style_btn(sub_btn, Color("1f5d3e"), Color("6ae3a8"), Color("f6fff8"))
	sub_btn.pressed.connect(_submit_spell)
	ctrl_row.add_child(sub_btn)

func _append_spell_tile(tile_idx: int):
	if not active or round_idx != 2 or tile_idx < 0 or tile_idx >= r3_tiles.size():
		return
	if r3_tiles[tile_idx].used:
		return
	r3_tiles[tile_idx].used = true
	r3_typed += str(r3_tiles[tile_idx].ch)
	game.play_sfx("weapon_change", -16)
	_rebuild_spell_widgets()
	if r3_typed.length() == r3_target.length():
		_submit_spell()

func _append_spell_char(ch: String):
	var low := ch.to_lower()
	for i in r3_tiles.size():
		if not r3_tiles[i].used and str(r3_tiles[i].ch) == low:
			_append_spell_tile(i)
			return

func _backspace_spell():
	if r3_typed.is_empty():
		return
	var last_ch := r3_typed.right(1)
	r3_typed = r3_typed.left(r3_typed.length() - 1)
	for i in range(r3_tiles.size() - 1, -1, -1):
		if r3_tiles[i].used and str(r3_tiles[i].ch) == last_ch:
			r3_tiles[i].used = false
			break
	_rebuild_spell_widgets()

func _submit_spell():
	if not active or round_idx != 2:
		return
	var ok := (r3_typed.to_lower() == r3_target)
	var wid := str(r3_word.get("id", ""))
	if wid != "":
		game.rules.learning.record_spelling(wid, "independent" if ok else "wrong", false, -1, true, "jingtang_chalkboard_spell")
	if ok:
		game.play_sfx("loot_epic", -10)
		game.speak_english(str(r3_word.english))
		_finish_all_rounds()
	else:
		mistakes += 1
		game.play_sfx("hit_wrong", -11)
		feedback_lbl.text = "✖ 拼写有点小差错（你拼了 %s），已清空请再试一次！提示首字母：%s" % [r3_typed.to_upper(), r3_target.left(1).to_upper()]
		feedback_lbl.add_theme_color_override("font_color", CHALK_PINK)
		r3_typed = ""
		for t in r3_tiles:
			t.used = false
		_rebuild_spell_widgets()

func _finish_all_rounds():
	var perfect := (mistakes == 0)
	var bonus := 140 if perfect else 110
	active = false
	visible = false
	game.paused = false
	if game.rules.phase in ["active", "extracting"] and not game.menu.visible:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	board_completed.emit(perfect, bonus)

func _replay_audio():
	if round_idx == 0 and r1_sentence.has("english"):
		game.speak_english(str(r1_sentence.english))
	elif round_idx == 2 and r3_word.has("english"):
		game.speak_english(str(r3_word.english))
	elif round_idx == 1 and not r2_pairs.is_empty():
		var idx := maxi(0, r2_sel_cn)
		if idx < r2_pairs.size():
			game.speak_english(str(r2_pairs[idx].word.english))

func _input(event):
	if not is_open():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var code = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		if code == KEY_ESCAPE:
			close_board()
			get_viewport().set_input_as_handled()
		elif code == KEY_R and round_idx != 2:
			_replay_audio()
			get_viewport().set_input_as_handled()
		elif round_idx == 2:
			if code == KEY_BACKSPACE:
				_backspace_spell()
				get_viewport().set_input_as_handled()
			elif code == KEY_ENTER or code == KEY_KP_ENTER:
				_submit_spell()
				get_viewport().set_input_as_handled()
			elif event.unicode >= 65 and event.unicode <= 122:
				var c := char(event.unicode)
				if (c >= "a" and c <= "z") or (c >= "A" and c <= "Z"):
					_append_spell_char(c)
					get_viewport().set_input_as_handled()

# Deterministic QA helpers for game/tests/jingtang.gd
func solve_current_round_for_test() -> bool:
	if not is_open():
		return false
	if round_idx == 0:
		_on_cloze_pick(r1_correct_idx)
		return true
	elif round_idx == 1:
		for i in r2_pairs.size():
			if not r2_pairs[i].matched:
				r2_sel_cn = i
				_on_match_pick_en(i)
		return true
	elif round_idx == 2:
		r3_typed = r3_target
		_submit_spell()
		return true
	return false
