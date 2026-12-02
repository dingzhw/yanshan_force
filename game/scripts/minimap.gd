extends Control
## Tactical radar minimap for v0.8.5 Great Yanshan (180m x 240m):
## Shows route, winding creek + 5 bridges, 6 spaced camps, 38m Cloud-Top Arena, Yanxia Cave,
## enemy archetypes, crates, extraction beacon & crisp Chinese landmark short labels!

var game
var redraw_accum := 0.0

func _process(delta):
	if is_instance_valid(game) and game.paused:
		return
	redraw_accum += delta
	if redraw_accum >= 0.05:
		redraw_accum = 0.0
		queue_redraw()

func point(v: Vector3) -> Vector2:
	if is_instance_valid(game) and game.is_chengzhuang_map():
		# Maps Chengzhuang X in [-115..115], Z in [-180..80] (center (0, -50)) cleanly into radius-76 radar!
		return Vector2(83.0, 83.0) + Vector2(v.x, v.z + 50.0) * 0.52
	if is_instance_valid(game) and game.is_jingtang_map():
		# Maps campus X in [-70..60], Z in [-58..62] (center (-5, 2)) cleanly into radius-76 radar!
		return Vector2(83.0, 83.0) + Vector2(v.x + 5.0, v.z - 2.0) * 1.05
	if is_instance_valid(game) and game.is_ahsarah_map():
		# Maps X in [-80..80], Z in [-170..30] (center (0, -70)) cleanly into radius-76 circular radar!
		return Vector2(83.0, 83.0) + Vector2(v.x, v.z + 70.0) * 0.66
	# Maps X in [-90..90], Z in [-200..40] (center (0, -80)) cleanly into radius-76 circular radar!
	return Vector2(83.0, 83.0) + Vector2(v.x, v.z + 80.0) * 0.56

func _is_discovered(node: Node3D) -> bool:
	if not node.has_meta("secret_key"):
		return true
	var sk := str(node.get_meta("secret_key"))
	if sk == "":
		return true
	if is_instance_valid(game.exploration) and game.exploration.is_secret_revealed(sk):
		return true
	return game.player.position.distance_to(node.position) < 16.0

func _draw_tag(pos: Vector2, text: String, col: Color):
	if is_instance_valid(game) and game.font != null:
		draw_string(game.font, pos + Vector2(-5.0, 4.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.03, 0.08, 0.08, 0.90))
		draw_string(game.font, pos + Vector2(-6.0, 3.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, col)

func _draw():
	var is_ah: bool = is_instance_valid(game) and game.is_ahsarah_map()
	var is_jt: bool = is_instance_valid(game) and game.is_jingtang_map()
	var is_cz: bool = is_instance_valid(game) and game.is_chengzhuang_map()
	var al = game.active_layout if is_instance_valid(game) else null
	draw_circle(Vector2(83, 83), 78, Color(0.04, 0.14, 0.18, 0.95) if is_cz else (Color(0.16, 0.11, 0.08, 0.94) if is_jt else (Color(0.14, 0.11, 0.07, 0.94) if is_ah else Color(0.05, 0.14, 0.13, 0.94))))
	var ring_base := Color(0.28, 0.86, 0.88, 0.24) if is_cz else (Color(0.95, 0.62, 0.36, 0.25) if is_jt else (Color(0.86, 0.68, 0.42, 0.24) if is_ah else Color(0.38, 0.72, 0.60, 0.22)))
	for r in [26, 52, 78]:
		draw_arc(Vector2(83, 83), r, 0, TAU, 48, ring_base, 1.0, true)
	draw_line(Vector2(5, 83), Vector2(161, 83), ring_base * Color(1, 1, 1, 0.6))
	draw_line(Vector2(83, 5), Vector2(83, 161), ring_base * Color(1, 1, 1, 0.6))
	if not is_instance_valid(game.player) or al == null:
		return

	if is_cz:
		# Chengzhuang River Port cross-canals + Deep Dragon Pool + 7 Bridges + Granary + Shortcut Dock!
		var canal_col := Color("208fa8", 0.78)
		draw_line(point(Vector3(-104, 0, 28)), point(Vector3(104, 0, 28)), canal_col, 7.5, true)
		draw_line(point(Vector3(-104, 0, -98)), point(Vector3(58, 0, -98)), canal_col, 7.5, true)
		draw_line(point(Vector3(-40, 0, -98)), point(Vector3(-40, 0, 28)), canal_col, 6.0, true)
		draw_line(point(Vector3(40, 0, -98)), point(Vector3(40, 0, 28)), canal_col, 6.0, true)
		draw_line(point(Vector3(40, 0, -72)), point(Vector3(104, 0, -72)), canal_col, 4.5, true)
		# Deep Dragon Pool + North Dragon Harbor Combat Promenade
		draw_circle(point(al.BOSS_ARENA_CENTER), 16.5 * 0.52, Color("147a9e", 0.88))
		draw_arc(point(al.BOSS_ARENA_CENTER), 30.0 * 0.52, 0, TAU, 28, Color("3cf2ff", 0.88), 1.8, true)
		# Walkable Bridges
		for br in al.BRIDGES:
			var bp := point(Vector3(br.cx, 0, br.cz))
			draw_circle(bp, 3.0, Color("d8b272"))
		# Central Walkable Granary footprint
		draw_rect(Rect2(point(Vector3(-8.0, 0, -20.0)), Vector2(16.0, 12.0) * 0.52), Color("f0d8a8", 0.90), true)
		# Boatman Zhou + Waterwheel + Canal Lock-Gate markers
		draw_circle(point(al.NPC_BOATMAN_ZHOU_POS), 3.0, Color("ffe082"))
		draw_circle(point(al.WATERWHEEL_MILL_POS), 3.0, Color("5ef2cc"))
		draw_circle(point(al.LOCK_GATE_POS), 3.2, Color("ffd166"))
		# East Shortcut Extraction Dock
		var sc_open: bool = is_instance_valid(game.chengzhuang_events) and game.chengzhuang_events.quest_lock_gate
		draw_circle(point(al.SHORTCUT_EXIT), 4.2, Color("76e5bc") if sc_open else Color("ffae42"), false, 1.6)
	elif is_jt:
		# West Playground Running Track + Green Pitch + Sky Sanctuary Boss Arena ring
		var pg_tl := point(Vector3(-60.0, 0, -32.0))
		draw_rect(Rect2(pg_tl, Vector2(38.0, 62.0) * 1.05), Color("a84e36", 0.52), true)
		var tf_tl := point(Vector3(-54.0, 0, -24.0))
		draw_rect(Rect2(tf_tl, Vector2(25.0, 44.0) * 1.05), Color("3c8c44", 0.65), true)
		draw_arc(point(al.BOSS_ARENA_CENTER), float(al.CLOUD_ARENA_RADIUS) * 1.05, 0, TAU, 28, Color("48d4ff", 0.85), 1.8, true)
		# Central Tall 4-Story Orange-Tile Main Building + 3 Distributed Rear Low Annexes
		draw_rect(Rect2(point(Vector3(-16.0, 0, 0.0)), Vector2(32.0, 12.0) * 1.05), Color("e07b42", 0.92), true)
		draw_rect(Rect2(point(Vector3(-25.0, 0, -38.8)), Vector2(18.0, 9.5) * 1.05), Color("cc6b38", 0.82), true)
		draw_rect(Rect2(point(Vector3(-0.5, 0, -42.5)), Vector2(16.0, 9.0) * 1.05), Color("cc6b38", 0.82), true)
		draw_rect(Rect2(point(Vector3(22.5, 0, -31.8)), Vector2(12.0, 7.5) * 1.05), Color("cc6b38", 0.82), true)
		# Campus walkways
		for i in al.ROUTE.size() - 1:
			draw_line(point(al.ROUTE[i]), point(al.ROUTE[i + 1]), Color("d8cab6", 0.72), 2.0, true)
		# 3 Campus NPCs (Gold star for Miss Han, Mint for Xiaolin, Cyan for Aming)
		draw_circle(point(al.NPC_MISS_HAN_POS), 3.2, Color("ffd86b"))
		draw_circle(point(al.NPC_XIAOLIN_POS), 2.6, Color("8ef5c8"))
		draw_circle(point(al.NPC_AMING_POS), 2.6, Color("6ce6ff"))
	elif is_ah:
		# South Oasis spring pool
		draw_circle(point(al.OASIS_POOL), 5.2, Color("38a8a0"))
		# North monumental Zero Dam concrete wall bar
		draw_line(point(Vector3(-56.0, 0, -158.0)), point(Vector3(56.0, 0, -158.0)), Color("b8bec4"), 4.2, true)
		# v0.9.1 Zero Dam Underground Floodway / Spillway Shortcut Tunnel dashed corridor
		var tw_p := point(al.SPILLWAY_WEST_PORTAL)
		var te_p := point(al.SPILLWAY_EAST_PORTAL)
		draw_dashed_line(tw_p, te_p, Color("5ef2ff", 0.85), 2.4, 4.0)
		draw_circle(tw_p, 2.2, Color("ffd166"))
		draw_circle(te_p, 2.2, Color("8ef5c8"))
		# Desert road network
		for i in al.ROUTE.size() - 1:
			draw_line(point(al.ROUTE[i]), point(al.ROUTE[i + 1]), Color("c8a46e"), 2.2, true)
		for branch in al.BRANCHES:
			for i in branch.size() - 1:
				draw_line(point(branch[i]), point(branch[i + 1]), Color("9e8054"), 1.2, true)
		# Administrative Fortress Boss Courtyard ring
		var fort_p := point(al.ADMIN_FORTRESS)
		draw_arc(fort_p, float(al.CLOUD_ARENA_RADIUS) * 0.66, 0, TAU, 28, Color("ff9e44", 0.72), 1.8, true)
	else:
		# Winding mountain creek & 5 crossings across the 240m north-south span
		for i in range(-194, 42, 8):
			var z0 := float(i)
			var z1 := minf(42.0, z0 + 8.0)
			draw_line(
				point(Vector3(game.Layout.stream_center_x(z0), 0, z0)),
				point(Vector3(game.Layout.stream_center_x(z1), 0, z1)),
				Color("4da8e2"), 1.8, true
			)
		for bz in game.Layout.STREAM_BRIDGES:
			var cx: float = game.Layout.stream_center_x(float(bz))
			draw_line(
				point(Vector3(cx - 3.6, 0, float(bz))),
				point(Vector3(cx + 3.6, 0, float(bz))),
				Color("cba26c"), 2.8, true
			)

		for i in game.Layout.ROUTE.size() - 1:
			draw_line(point(game.Layout.ROUTE[i]), point(game.Layout.ROUTE[i + 1]), Color("8e9869"), 2.2, true)
		for branch in game.Layout.BRANCHES:
			for i in branch.size() - 1:
				draw_line(point(branch[i]), point(branch[i + 1]), Color("6c8061"), 1.0, true)

		for at in [game.Layout.POEM, game.Layout.MATH, game.Layout.CLUE]:
			draw_circle(point(at), 2.5, Color("e0c991"), false, 1.2)

		# North Summit 38m Cloud-Top Bluestone Martial Arena ring
		var arena_p := point(game.Layout.CLOUD_ARENA_CENTER)
		draw_arc(arena_p, float(game.Layout.CLOUD_ARENA_RADIUS) * 0.56, 0, TAU, 28, Color("ffd86b", 0.62), 1.6, true)

		# Bamboo-Stone Labyrinth footprint & Yanxia Ancient Cavern vault marker in West Ravine
		var cdx := float(game.Layout.CAVE_DX)
		var cdz := float(game.Layout.CAVE_DZ)
		var maze_tl := point(Vector3(-48.1 + cdx, 0, -57.5 + cdz))
		draw_rect(Rect2(maze_tl, Vector2(13.0, 21.0) * 0.56), Color(0.56, 0.82, 0.68, 0.38), false, 1.0)
		var cave_p := point(game.Layout.YANXIA_CAVE_CENTER)
		draw_arc(cave_p, 4.2, PI, TAU, 14, Color(0.68, 0.92, 0.84, 0.72), 1.5, true)

	if is_instance_valid(game.combat) and game.combat.in_field():
		for z_idx in al.COMBAT_ZONES.size():
			var z_pos = point(al.COMBAT_ZONES[z_idx].at)
			var cleared: bool = game.combat.zone_cleared.get(z_idx, false)
			var engaged: bool = game.combat.is_zone_engaged(z_idx)
			var ring_col := Color("6ae3a8") if cleared else (Color("ff6347") if engaged else Color(0.95, 0.72, 0.36, 0.55))
			draw_arc(z_pos, 7.6, 0, TAU, 22, ring_col, 1.6 if engaged else 1.1, true)
			if game.combat.troops.has(z_idx):
				for soldier in game.combat.troops[z_idx]:
					if is_instance_valid(soldier) and not soldier.defeated:
						var dot_col = Color("f59b56")
						var r = 1.9
						if soldier.archetype == 1:
							dot_col = Color("ffd166")
						elif soldier.archetype == 2:
							dot_col = Color("ff4d6d")
						elif soldier.archetype == 3:
							dot_col = Color("ffda44")
							r = 3.6
						draw_circle(point(soldier.position), r, dot_col)
						if soldier.archetype == 3:
							draw_arc(point(soldier.position), 5.2, 0, TAU, 16, Color("ff5c5c"), 1.2)
		# v0.9.1 MandelBrick ambush interceptor dots (zone 99)
		if game.combat.troops.has(99):
			for m_sol in game.combat.troops[99]:
				if is_instance_valid(m_sol) and not m_sol.defeated:
					var mp := point(m_sol.position)
					draw_circle(mp, 2.4, Color("ff5c77"))
					draw_arc(mp, 4.0, 0, TAU, 12, Color("46e8ff", 0.78), 1.0)
	else:
		for station in al.STATIONS:
			draw_circle(point(station.at), 3.4, Color("86c5eb"))

	if is_instance_valid(game.exploration):
		for enode in game.exploration.nodes:
			var eid := str(enode.get_meta("explore_id", ""))
			var done := bool(game.exploration.states.get(eid, false))
			var ep := point(enode.position)
			if eid == "recon_radio":
				draw_circle(ep, 2.8, Color("5f7d73") if done else Color("56e8ff"))
			elif eid == "airdrop_beacon":
				draw_circle(ep, 3.0, Color("5f7d73") if done else Color("ffd15c"))
			elif eid.begins_with("intel_"):
				draw_rect(Rect2(ep - Vector2(1.8, 1.8), Vector2(3.6, 3.6)), Color("5f7d73") if done else Color("8ef0c8"))
			elif eid in ["cliff_inscription", "cave_mural", "cave_hearth", "dimensional_rift"] or eid.begins_with("ahsarah_"):
				var hc := Color("5f7d73") if done else (Color("5ef5e8") if eid == "dimensional_rift" else Color("f0c878"))
				draw_colored_polygon(PackedVector2Array([ep + Vector2(0, -2.6), ep + Vector2(2.6, 0), ep + Vector2(0, 2.6), ep + Vector2(-2.6, 0)]), hc)

	for sup in game.pickup_nodes:
		if sup.visible and _is_discovered(sup):
			if sup.has_meta("tactical_item"):
				var tk = str(sup.get_meta("tactical_item"))
				var tc = Color("f5c542") if tk == "ammo_crate" else (Color("56e8ff") if tk == "smoke_emp" else Color("6ae3a8"))
				draw_circle(point(sup.position), 1.6, tc)
			else:
				if sup.has_meta("overcharged"):
					draw_circle(point(sup.position), 2.2, Color("ffd15c"))
					draw_arc(point(sup.position), 3.2, 0, TAU, 12, Color("ff8c42"), 1.0)
				else:
					draw_circle(point(sup.position), 1.8, Color("66d9ef"))

	if is_instance_valid(game.world_loot):
		for raw_d in game.world_loot.drop_nodes:
			var dnode: Node3D = raw_d
			if is_instance_valid(dnode) and dnode.visible:
				var dp: Vector2 = point(dnode.position)
				draw_colored_polygon(PackedVector2Array([
					dp + Vector2(0, -2.8), dp + Vector2(2.8, 0),
					dp + Vector2(0, 2.8), dp + Vector2(-2.8, 0)
				]), Color("ffd15c"))

	for chest in game.crate_nodes:
		var opened = chest.get_meta("title") in game.rules.crates
		if not opened and not _is_discovered(chest):
			continue
		var tier = int(chest.get_meta("tier"))
		var c = Color("5f7d73") if opened else (Color("ffd15c") if tier == 3 else (Color("cf8aff") if tier == 2 else Color("74e3a3")))
		var cp = point(chest.position)
		draw_rect(Rect2(cp - Vector2(2.6, 2.6), Vector2(5.2, 5.2)), c)
		if not opened and chest.has_meta("secret_key"):
			draw_rect(Rect2(cp - Vector2(4.0, 4.0), Vector2(8.0, 8.0)), c, false, 1.0)

	var exit_point = point(game.exit_position)
	var ready = game.rules.can_extract()
	draw_circle(exit_point, 4.6, Color("76e5bc") if ready else Color("d8b26e"), false, 1.8)

	if is_cz:
		_draw_tag(point(al.NPC_BOATMAN_ZHOU_POS) + Vector2(3.0, 2.0), "周", Color("ffe082"))
		_draw_tag(point(al.GRANARY_POS) + Vector2(-4.0, 3.0), "仓", Color("fff0c8"))
		_draw_tag(point(al.WATERWHEEL_MILL_POS) + Vector2(-4.0, -3.0), "车", Color("66f5d4"))
		_draw_tag(point(al.LOCK_GATE_POS) + Vector2(-3.0, 3.0), "闸", Color("ffd166"))
		_draw_tag(point(al.BOSS_ARENA_CENTER) + Vector2(-4.0, 2.0), "龙", Color("5ef5ff"))
		_draw_tag(exit_point + Vector2(5.0, 2.0), "撤", Color("76e5bc") if ready else Color("f0cf86"))
	elif is_jt:
		_draw_tag(point(al.SCHOOL_GATE) + Vector2(-4.0, -3.0), "门", Color("ffbe72"))
		_draw_tag(point(al.NPC_MISS_HAN_POS) + Vector2(4.0, 2.0), "韩", Color("ffd86b"))
		_draw_tag(point(al.MAIN_BUILDING) + Vector2(-4.0, 3.0), "教", Color("fff2c8"))
		_draw_tag(point(al.BOSS_ARENA_CENTER) + Vector2(-4.0, 2.0), "圣", Color("5ee6ff"))
		_draw_tag(point(al.NPC_AMING_POS) + Vector2(3.0, 4.0), "赛", Color("72dcff"))
		_draw_tag(exit_point + Vector2(6.0, 2.0), "撤", Color("76e5bc") if ready else Color("f0cf86"))
	elif is_ah:
		# v0.9.1 MandelBrick pulsing cyan diamond marker
		if is_instance_valid(game.mandel_event) and game.mandel_event.state in ["available", "carrying", "decoding"]:
			var mb_world: Vector3 = game.mandel_event.active_target_pos()
			if mb_world != Vector3.ZERO:
				var mb_p := point(mb_world)
				draw_colored_polygon(PackedVector2Array([
					mb_p + Vector2(0, -4.6), mb_p + Vector2(4.6, 0),
					mb_p + Vector2(0, 4.6), mb_p + Vector2(-4.6, 0)
				]), Color("46f0ff"))
				draw_arc(mb_p, 7.0, 0, TAU, 16, Color("ffd86b", 0.88), 1.4, true)
				_draw_tag(mb_p + Vector2(5.0, -5.0), "砖", Color("5ef2ff"))
		_draw_tag(point(al.SPAWN) + Vector2(0.0, 9.0), "洲", Color("92f0d4"))
		_draw_tag(point(al.CEMENT_PLANT) + Vector2(-4.0, 0.0), "厂", Color("f2d298"))
		_draw_tag(point(al.BAZAAR_ARCH) + Vector2(3.0, 0.0), "市", Color("ffd48a"))
		_draw_tag(point(al.SUBSTATION) + Vector2(3.0, 0.0), "电", Color("66e8ff"))
		_draw_tag(point(al.ADMIN_FORTRESS) + Vector2(0.0, -7.0), "堡", Color("ff9e58"))
		_draw_tag(point(Vector3(-19.0, 0.0, al.SPILLWAY_TUNNEL_CENTER.z)) + Vector2(-4.0, -2.0), "道", Color("5ef2ff"))
		_draw_tag(point(al.ZERO_DAM_CENTER) + Vector2(0.0, -4.0), "坝", Color("e4ecf2"))
		_draw_tag(exit_point + Vector2(6.0, 2.0), "撤", Color("76e5bc") if ready else Color("f0cf86"))
	else:
		# v0.8.5 Crisp Chinese landmark short labels on radar
		_draw_tag(point(game.Layout.SPAWN) + Vector2(0.0, 10.0), "营", Color("a8f0d0"))
		_draw_tag(point(game.Layout.WANGDAO_PAVILION) + Vector2(2.0, -4.0), "望", Color("f4d48c"))
		_draw_tag(point(game.Layout.EAST_OVERLOOK) + Vector2(4.0, 0.0), "亭", Color("c8e8d8"))
		_draw_tag(point(game.Layout.YANXIA_CAVE_CENTER) + Vector2(-4.0, -6.0), "洞", Color("7ceeff"))
		_draw_tag(point(game.Layout.CLOUD_ARENA_CENTER) + Vector2(0.0, -8.0), "坛", Color("ffd86b"))
		_draw_tag(exit_point + Vector2(7.0, 2.0), "撤", Color("76e5bc") if ready else Color("f0cf86"))

	var p = point(game.player.position)
	var f = Vector2(-sin(game.player.yaw), -cos(game.player.yaw))
	draw_colored_polygon(PackedVector2Array([p + f * 6.8, p + f.rotated(2.45) * 4.6, p + f.rotated(-2.45) * 4.6]), Color("f4fff8"))
