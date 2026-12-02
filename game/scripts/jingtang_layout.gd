extends RefCounted
## Yanshan Force v0.10.0_dev2 — "鲸塘中心小学" (Jingtang Primary School) Campus + Township Street Layout
## Authentic modern non-Jiangnan Chinese county-town primary school:
##   - South Walkable Township Street ('校前街', Z=+57..+71) facing 8 side-by-side Chinese township shops (Z=+76.5)!
##   - School Gate (Z=+56, Gatehouse Guard Uncle Zhang) -> Flagpole Plaza (Z=+31, Miss Han)
##   - Central Tall 4-Story Orange-Tile Main Building (Z=+6) with realistic 1F Lobby + Left/Right Stairwell Portals!
##   - Separately Loaded Standalone 2F Grade-5(1) Classroom Interior Space at Y=+90.0 (zero Z-fighting!)
##   - Distributed Lower 1-2 Story Rear Orange-Tile Annexes (Z=-28..-38)
##   - Spread-out Confidential Mistbound Ambush Squads: East Basketball Court + Rear Science Lab + Rear Sports Annex
##   - West 200m Running Track, Soccer Pitch, English Shooting Race & '天穹圣殿' Giant Female Mecha Boss Arena!

const MAP_ID = "jingtang"
const MAP_TITLE = "鲸塘中心小学"
const CONFIDENTIAL_ONLY = true

const MIN_X = -75.0
const MAX_X = 65.0
const MIN_Z = -65.0
const MAX_Z = 88.0
const GRID_WIDTH := 141
const GRID_DEPTH := 154

# Walkable bounds extend smoothly out through the open School Gate onto the Front Township Street (Z=+70.5)!
const FENCE_MIN_X = -66.0
const FENCE_MAX_X = 52.0
const FENCE_MIN_Z = -54.0
const FENCE_MAX_Z = 70.5

# Compatibility stubs for stream APIs (campus has no mountain creek)
const STREAM_Z_MIN = 9999.0
const STREAM_Z_MAX = -9999.0
const STREAM_BRIDGES = []
const STREAM_POINTS = []

# South Township Street & School Gate Landmarks
const STREET_CENTER_Z = 63.8
const SHOPS_ROW_POS = Vector3(0.0, 0.0, 76.2)
const SCHOOL_GATE = Vector3(0.0, 0.0, 56.0)
const SPAWN = Vector3(0.0, 0.0, 48.0)
const EXIT = Vector3(0.0, 0.0, 41.0)
const FLAGPOLE_POS = Vector3(0.0, 0.0, 31.0)
const NOTICEBOARD_POS = Vector3(12.5, 0.0, 36.5)

# Central Tall 4-Story Main Teaching Building (32m x 12m x 18.2m, 1F Lobby + Left/Right Stairwells!)
const MAIN_BUILDING = Vector3(0.0, 0.0, 6.0)
const LOBBY_RETURN_POS = Vector3(0.0, 0.16, 8.6)
const STAIRWELL_WEST_POS = Vector3(-5.2, 0.16, 7.6)
const STAIRWELL_EAST_POS = Vector3(5.2, 0.16, 7.6)

# Separately Loaded Standalone 2F Classroom Interior Space (isolated high-elevation room at Y=+90.0!)
const CLASSROOM_INTERIOR_ORIGIN = Vector3(0.0, 90.0, 0.0)
const CLASSROOM_ENTRY_LOCAL = Vector3(4.2, 0.02, -3.5)
const CLASSROOM_EXIT_DOOR_LOCAL = Vector3(5.1, 0.0, -4.9)
const CLASSROOM_CHALKBOARD_LOCAL = Vector3(5.8, 0.0, 0.0)
const CLASSROOM_XIAOLIN_LOCAL = Vector3(4.8, 0.0, 2.3)
const CLASSROOM_XIAOMEI_LOCAL = Vector3(-4.2, 0.0, -2.2)

# Compatibility aliases for older test scripts
const CLASSROOM_DOOR = Vector3(0.0, 0.0, 12.2)
const CLASSROOM_CENTER = Vector3(0.0, 0.16, 6.0)
const CHALKBOARD_POS = CLASSROOM_INTERIOR_ORIGIN + CLASSROOM_CHALKBOARD_LOCAL

# Distributed Lower Rear Annexes behind the Main Building (1-2 story orange small ceramic tiles!)
const ANNEX_LAB_2F = Vector3(-16.0, 0.0, -34.0)
const ANNEX_HALL_1F = Vector3(7.5, 0.0, -38.0)
const ANNEX_SPORTS_1F = Vector3(28.5, 0.0, -28.0)

# West Playground, Shooting Race & Giant Mecha Boss Arena ('天穹圣殿')
const PLAYGROUND_CENTER = Vector3(-42.0, 0.0, -2.0)
const SHOOTING_LINE_POS = Vector3(-34.5, 0.0, 19.0)
const SHOOTING_TARGETS_Z = 5.5
const SHOOTING_TARGETS_X = [-40.5, -36.5, -32.5, -28.5]

const BOSS_ARENA_CENTER = Vector3(-42.0, 0.0, -4.0)
const BOSS_SPAWN_POS = Vector3(-42.0, 0.0, -15.5)
const BOSS_PLAYER_ENTRY = Vector3(-42.0, 0.0, 9.0)
const BOSS_SAFE_PILLARS = [
	Vector3(-52.5, 0.0, -13.5),
	Vector3(-31.5, 0.0, -13.5),
	Vector3(-52.5, 0.0, 5.5),
	Vector3(-31.5, 0.0, 5.5),
]

const CLOUD_ARENA_CENTER = BOSS_ARENA_CENTER
const CLOUD_ARENA_RADIUS = 20.0
const CLOUD_ARENA_Y = 0.0

# Grounded Outdoor Campus NPC Standing Positions (all verified Z=0.000m!)
const NPC_GUARD_ZHANG_POS = Vector3(6.6, 0.0, 52.8)
const NPC_MISS_HAN_POS = Vector3(4.6, 0.0, 30.8)
const NPC_AMING_POS = Vector3(-28.8, 0.0, 19.0)
# Inside Standalone 2F Classroom Interior
const NPC_XIAOLIN_POS = CLASSROOM_INTERIOR_ORIGIN + CLASSROOM_XIAOLIN_LOCAL
const NPC_XIAOMEI_POS = CLASSROOM_INTERIOR_ORIGIN + CLASSROOM_XIAOMEI_LOCAL

# 3 Lost School Items for Quest 1 (Gatehouse Uncle Zhang's Lost & Found: Crosswalk / Shops / Plaza!)
const LOST_ITEM_SPOTS = [
	{"id": "lost_pencilcase", "en": "pencil box", "zh": "文具盒", "place": "校前街文博书店斑马线旁", "pos": Vector3(-5.8, 0.0, 68.2)},
	{"id": "lost_storybook",  "en": "storybook",  "zh": "故事书", "place": "菜鸟驿站快递门前长椅边", "pos": Vector3(8.5, 0.0, 68.4)},
	{"id": "lost_schoolbag",  "en": "schoolbag",  "zh": "书包",   "place": "升旗广场西侧香樟花坛旁", "pos": Vector3(-12.5, 0.0, 38.5)},
]

# 3 Spread-Out Confidential Mistbound Sneak-Thief Ambush Encounters (NOT all behind Main Building!)
# Zone 0: East Basketball Court (visible right from Flagpole Plaza!)
# Zone 1: Rear-West 2F Science Lab Courtyard
# Zone 2: Rear-East 1F Sports Equipment Courtyard
const AMBUSH_COURT = Vector3(31.0, 0.0, 14.5)
const AMBUSH_LAB = Vector3(-16.0, 0.0, -20.5)
const AMBUSH_SPORTS = Vector3(26.5, 0.0, -16.5)

const STATIONS = [
	{"id": "campus_plaza", "title": "A · 升旗广场热身靶", "at": Vector3(-11.5, 0.0, 35.0)},
	{"id": "campus_rear", "title": "后院香樟林复习靶", "at": Vector3(-2.0, 0.0, -14.0)},
	{"id": "campus_track", "title": "B · 操场单词派对靶", "at": Vector3(-25.0, 0.0, -2.0)},
]

# Aggressive Confidential-tier Mistbound ambush zones (aggro=24m, pursuit=76m, squad=4!)
const COMBAT_ZONES = [
	{"id": "ambush_court",  "title": "雾隐突袭队 · 东侧篮球场", "at": AMBUSH_COURT,  "waves": 2, "squad": 4, "aggro": 24.0, "pursuit": 76.0, "boss": false, "faction": "mistbound"},
	{"id": "ambush_lab",    "title": "雾隐窃贼 · 后院实验楼",   "at": AMBUSH_LAB,    "waves": 2, "squad": 4, "aggro": 24.0, "pursuit": 76.0, "boss": false, "faction": "mistbound"},
	{"id": "ambush_sports", "title": "雾隐精锐 · 东角器材室",   "at": AMBUSH_SPORTS, "waves": 2, "squad": 4, "aggro": 24.0, "pursuit": 76.0, "boss": false, "faction": "mistbound"},
]

# Open tactical cover positions clear of all campus buildings & basketball hoops!
const COMBAT_COVER_POSITIONS = [
	# Zone 0: East Basketball Court (X in [23..39], Z in [8..23])
	[
		Vector3(24.5, 0.0, 17.5),
		Vector3(28.5, 0.0, 13.0),
		Vector3(33.5, 0.0, 13.5),
		Vector3(37.5, 0.0, 17.5),
		Vector3(27.5, 0.0, 21.0),
		Vector3(34.5, 0.0, 20.5),
	],
	# Zone 1: South courtyard of 2F Lab Annex (X in [-24..-8], Z in [-25..-16])
	[
		Vector3(-22.5, 0.0, -21.5),
		Vector3(-19.0, 0.0, -23.8),
		Vector3(-15.5, 0.0, -21.8),
		Vector3(-12.0, 0.0, -23.6),
		Vector3(-9.0, 0.0, -20.8),
		Vector3(-15.8, 0.0, -17.0),
	],
	# Zone 2: South courtyard of 1F Sports Room (X in [18..35], Z in [-21..-11])
	[
		Vector3(19.5, 0.0, -17.2),
		Vector3(23.5, 0.0, -19.5),
		Vector3(27.5, 0.0, -17.5),
		Vector3(31.5, 0.0, -19.2),
		Vector3(34.5, 0.0, -15.5),
		Vector3(26.5, 0.0, -12.8),
	],
]

# 4 Campus & Street Bilingual Lore Clues (Quest 6!)
const INTEL_GATE = Vector3(11.5, 0.0, 59.5)         # Outside gate on front street facing the 8 township shops!
const INTEL_CLASSROOM = Vector3(0.0, 0.16, 2.2)     # Inside Main Building 1F Lobby beneath Honor Wall!
const INTEL_REAR_GARDEN = Vector3(6.5, 0.0, -24.5)  # Rear Camphor Courtyard
const INTEL_BLEACHERS = Vector3(-25.5, 0.0, 26.0)   # West Playground Bleachers

const POEM = INTEL_GATE
const MATH = INTEL_CLASSROOM
const MATH_GATE_CENTER = Vector3(999.0, 0.0, 999.0)
const CLUE = INTEL_REAR_GARDEN
const CLUE_LOOT = INTEL_BLEACHERS
const WANGDAO_PAVILION = EXIT

# Minimap campus + front street walkways
const ROUTE = [
	Vector3(0.0, 0.0, 64.0),
	Vector3(0.0, 0.0, 56.0),
	Vector3(0.0, 0.0, 31.0),
	Vector3(0.0, 0.0, 14.0),
	Vector3(-21.0, 0.0, 14.0),
	Vector3(-21.0, 0.0, -16.0),
	Vector3(26.0, 0.0, -16.0),
]

const BRANCHES = [
	[Vector3(-34.0, 0.0, 64.0), Vector3(34.0, 0.0, 64.0)],
	[Vector3(-21.0, 0.0, 14.0), Vector3(-34.5, 0.0, 19.0), Vector3(-42.0, 0.0, -4.0)],
	[Vector3(0.0, 0.0, 20.0), Vector3(31.0, 0.0, 14.5), Vector3(26.5, 0.0, -16.5)],
]

static func height(x: float, z: float) -> float:
	# Main Building 1F Lobby terrazzo floor sits cleanly at Y=0.16m
	if absf(x) <= 7.45 and z >= 0.25 and z <= 11.75:
		return 0.16
	return 0.0

static func height_at(x: float, z: float) -> float:
	return height(x, z)

static func fast_height(x: float, z: float) -> float:
	return height(x, z)

static func on_ground(point: Vector3, offset = 0.0) -> Vector3:
	# Preserve elevated standalone classroom interior Y cleanly!
	if point.y > 40.0:
		return Vector3(point.x, CLASSROOM_INTERIOR_ORIGIN.y + offset, point.z)
	return Vector3(point.x, height(point.x, point.z) + offset, point.z)

static func min_ground_height(x: float, z: float, radius: float) -> float:
	var low := height(x, z)
	for d in [Vector2(radius, 0), Vector2(-radius, 0), Vector2(0, radius), Vector2(0, -radius)]:
		low = minf(low, height(x + d.x, z + d.y))
	return low

static func max_ground_height(x: float, z: float, radius: float) -> float:
	var high := height(x, z)
	for d in [Vector2(radius, 0), Vector2(-radius, 0), Vector2(0, radius), Vector2(0, -radius)]:
		high = maxf(high, height(x + d.x, z + d.y))
	return high

static func stream_center_x(_z: float) -> float:
	return 9999.0

static func stream_distance(_x: float, _z: float) -> float:
	return INF

static func stream_water_y(_z: float) -> float:
	return -99.0

static func is_in_stream(_x: float, _z: float) -> bool:
	return false

static func road_distance(x: float, z: float, limit := INF) -> float:
	return minf(limit, distance_to_road(x, z))

static func is_in_bamboo_cave_zone(_x: float, _z: float, _padding: float = 0.0) -> bool:
	return false

static func is_in_yanxia_cave_interior(_x: float, _z: float, _padding: float = 0.0) -> bool:
	return false

static func is_in_cloud_arena(x: float, z: float, padding: float = 0.0) -> bool:
	return Vector2(x - BOSS_ARENA_CENTER.x, z - BOSS_ARENA_CENTER.z).length() < (CLOUD_ARENA_RADIUS + 2.5 + padding)

static func clear_for_route(x: float, z: float, padding = 0.0) -> bool:
	return is_in_cloud_arena(x, z, float(padding)) or distance_to_road(x, z) < 5.0 + float(padding)

static func distance_to_road(x: float, z: float) -> float:
	var best := 999.0
	for i in ROUTE.size() - 1:
		var a: Vector3 = ROUTE[i]
		var b: Vector3 = ROUTE[i + 1]
		var ab := Vector2(b.x - a.x, b.z - a.z)
		var ap := Vector2(x - a.x, z - a.z)
		var denom := maxf(0.001, ab.length_squared())
		var t := clampf(ap.dot(ab) / denom, 0.0, 1.0)
		var d := (Vector2(a.x, a.z) + ab * t).distance_to(Vector2(x, z))
		best = minf(best, d)
	return best

static func terrain_color(x: float, z: float) -> Color:
	if z >= 58.0 and z <= 70.0:
		return Color("525860")
	if x <= -24.0 and x >= -60.0 and z >= -32.0 and z <= 28.0:
		return Color("c05a3e")
	return Color("c6beb2")

static func build_height_map() -> Dictionary:
	var heights := PackedFloat32Array()
	heights.resize(GRID_WIDTH * GRID_DEPTH)
	heights.fill(0.0)
	return {
		"heights": heights,
		"min_x": MIN_X,
		"min_z": MIN_Z,
		"width": GRID_WIDTH,
		"depth": GRID_DEPTH,
		"step": 1.0,
	}
