extends RefCounted
## Yanshan Force v0.10.0_dev3 — "诚庄村河港" (Chengzhuang Village River Port) 240m x 280m Water-Town Layout
## Massive interconnected 5-zone Jiangnan water-town river port (67,200 m²):
##   1) South Old Water-Town Street & Sampan Spawn Ferry (Z = +36..+78, Boatman Zhou + South Extraction Dock)
##   2) Central River Port & Walkable 2-Story Granary Hall (Z = -88..+20, X = -34..+34, 3 Camps + Docks)
##   3) West Mirror-Water Rice Paddies & Spinning Wooden Waterwheel Mill (X = -98..-46, Irrigation Puzzle)
##   4) East Boatyard, Teahouse & Unlockable Ancient Canal Lock-Gate (X = +46..+98, Shortcut Extraction!)
##   5) North "盘龙古渡 · 龙潭深水港" Dragon Boss Harbor (Z = -174..-106, 44m x 44m Promenade + 4 Lantern Pavilions)
## Connected by 6 walkable arched bridges & lock-gate passages (zero jump required, zero inescapable water pits!).

const MAP_ID = "chengzhuang"
const MAP_TITLE = "诚庄村河港"
const CONFIDENTIAL_ONLY = false
const SUPPORTS_EXTREME = true

const MIN_X = -120.0
const MAX_X = 120.0
const MIN_Z = -224.0
const MAX_Z = 90.0
const GRID_WIDTH := 241
const GRID_DEPTH := 315

const FENCE_MIN_X = -101.6
const FENCE_MAX_X = 101.6
const FENCE_MIN_Z = -204.0
const FENCE_MAX_Z = 74.6

const WATER_Y = 0.0
const LAND_Y = 1.10
const CANAL_BED_Y = -0.65
const CAVE_FLOOR_Y = 0.0

# Canal corridor spans (for minimap, hydrology & water-wildlife placement)
const STREAM_Z_MIN = -170.0
const STREAM_Z_MAX = 40.0
const STREAM_BRIDGES = [28.0, -14.0, -98.0]
const STREAM_POINTS = []

# 7 Walkable Bridges (100% bank-to-bank aligned, ZERO overlap with intersecting branch canals!)
# type: "ns" spans along Z; "ew" spans along X; style: "stone" (masoned stone arch) or "wood" (timber arch)
const BRIDGES := [
	{"id": "bridge_south_center", "title": "诚庄大拱桥",   "type": "ns", "style": "stone", "cx":   0.0, "cz":  28.0, "half_w": 3.8, "half_l": 11.2, "arch": 0.95},
	{"id": "bridge_south_west",   "title": "西岸稻田木桥", "type": "ns", "style": "wood",  "cx": -58.0, "cz":  28.0, "half_w": 2.8, "half_l": 11.2, "arch": 0.78},
	{"id": "bridge_south_east",   "title": "东岸茶肆木桥", "type": "ns", "style": "wood",  "cx":  58.0, "cz":  28.0, "half_w": 2.8, "half_l": 11.2, "arch": 0.78},
	{"id": "bridge_west_mill",    "title": "水车石拱桥",   "type": "ew", "style": "stone", "cx": -40.0, "cz": -14.0, "half_w": 3.0, "half_l":  9.8, "arch": 0.78},
	{"id": "bridge_east_dock",    "title": "东坞木廊桥",   "type": "ew", "style": "wood",  "cx":  40.0, "cz": -14.0, "half_w": 3.0, "half_l":  9.8, "arch": 0.78},
	{"id": "bridge_north_dragon", "title": "盘龙九曲古桥", "type": "ns", "style": "stone", "cx":   0.0, "cz": -98.0, "half_w": 4.2, "half_l": 11.5, "arch": 1.05},
	{"id": "bridge_nw_causeway",  "title": "西塘荷花堤",   "type": "ns", "style": "wood",  "cx": -58.0, "cz": -98.0, "half_w": 3.0, "half_l": 11.5, "arch": 0.65},
]

# 4 Solid Walkable Wooden Ferry Piers (exact deck bounds matching cz_wooden_pier_mod!)
# Each pier deck sits flush at LAND_Y = 1.10m extending 6.6m out from bank edge over canal water.
const WOODEN_PIERS := [
	{"id": "pier_south_west", "bank_pos": Vector3(-26.0, LAND_Y,  36.2), "yaw": 180.0, "min_x": -28.2, "max_x": -23.8, "min_z":  29.5, "max_z":  36.8},
	{"id": "pier_south_east", "bank_pos": Vector3( 16.0, LAND_Y,  36.2), "yaw": 180.0, "min_x":  13.8, "max_x":  18.2, "min_z":  29.5, "max_z":  36.8},
	{"id": "pier_port_west",  "bank_pos": Vector3(-34.0, LAND_Y, -34.0), "yaw": -90.0, "min_x": -40.7, "max_x": -33.4, "min_z": -36.2, "max_z": -31.8},
	{"id": "pier_port_east",  "bank_pos": Vector3( 34.0, LAND_Y, -34.0), "yaw":  90.0, "min_x":  33.4, "max_x":  40.7, "min_z": -36.2, "max_z": -31.8},
]

# 6 Outer-Ring Mirror-Water Rice-Paddy Plots surrounding the village perimeter (fed by Waterwheel Flume & outer canals!)
const RICE_PADDIES := [
	{"cx": -86.0, "cz":   4.0, "hx": 6.8, "hz": 5.2},
	{"cx": -86.0, "cz": -16.0, "hx": 6.6, "hz": 5.0},
	{"cx": -86.0, "cz": -56.0, "hx": 6.8, "hz": 5.2},
	{"cx": -70.0, "cz":  54.0, "hx": 6.8, "hz": 5.2},
	{"cx": -88.0, "cz":  54.0, "hx": 6.6, "hz": 5.2},
	{"cx":  84.0, "cz":  56.0, "hx": 6.8, "hz": 5.0},
]

# Key Water-Town Landmarks & Living Village NPCs (v0.10.1 Living Village Core!)
const SPAWN = Vector3(0.0, LAND_Y, 62.0)
const EXIT = Vector3(-26.0, LAND_Y, 58.0)                   # Primary Extraction Dock (South Sampan Ferry)
const SHORTCUT_EXIT = Vector3(80.0, LAND_Y, -90.0)          # Shortcut Extraction Dock (Unlocked via East Canal Lock-Gate!)

# 5 Named Stylized Jiangnan Village NPCs (Complete Accept -> Do -> Turn-In Quest Loop!)
const NPC_BOATMAN_ZHOU_POS = Vector3(5.6, LAND_Y, 56.5)       # South Ferry — Old Boatman Zhou (Q1 Manifests)
const NPC_GRANNY_LIU_POS = Vector3(-12.2, LAND_Y, 8.8)        # Central Teahouse Open Bay — Granny Liu (Q3 Jiangnan Tea Menu)
const NPC_CARPENTER_CHEN_POS = Vector3(-72.0, LAND_Y, -11.4)  # West Waterwheel Mill Dry Plaza — Master Chen (Q2 Waterwheel)
const NPC_SCHOLAR_SHEN_POS = Vector3(61.5, LAND_Y, -62.5)     # East Canal Lock-Gate — Scholar Shen (Q4 Lock-Gate)
const NPC_KID_ABAO_POS = Vector3(11.6, LAND_Y, 12.2)          # Watchtower Plaza — Village Kid Abao (Scenic Guide)

const GRANARY_POS = Vector3(0.0, LAND_Y, -14.0)             # Central Walkable 诚庄大粮仓 (16m x 12m)
const GRANARY_VAULT_POS = Vector3(0.0, LAND_Y + 0.28, -14.0)
const TEAHOUSE_POS = Vector3(-16.5, LAND_Y, 8.5)            # Open Walk-In 临河古茶棚
const WATCHTOWER_POS = Vector3(16.5, LAND_Y, 8.5)           # Climbable 2-Story 望江揽胜双层古亭 (2F at +3.50m!)
const OPERA_STAGE_POS = Vector3(-15.5, LAND_Y, -38.5)       # Open Walk-In 水上古戏台水榭
const BOATSHOP_POS = Vector3(62.0, LAND_Y, -14.0)           # Open Walk-In 东岸船坞木作坊
const WATERWHEEL_MILL_POS = Vector3(-72.0, LAND_Y, -16.0)   # West Rice-Paddy Spinning Waterwheel Mill
const WATERWHEEL_INTERACT_POS = Vector3(-70.8, LAND_Y, -9.2) # Dry stone plaza right outside Mill door
const LOCK_GATE_POS = Vector3(68.0, LAND_Y, -72.0)          # East Ancient Stone & Timber Canal Lock-Gate
const LOCK_GATE_INTERACT_POS = Vector3(62.5, LAND_Y, -65.5)

# 2 Bilingual Jiangnan Tea-Leaf Clues for Granny Liu's NEW Accept-to-Turn-In Tea Quest!
const TEA_CLUE_SPOTS = [
	{"id": "tea_jasmine", "en": "jasmine", "zh": "茉莉花茶", "place": "南岸早市鱼货摊旁", "pos": Vector3(-11.5, LAND_Y, 48.0)},
	{"id": "tea_lotus",   "en": "lotus",   "zh": "荷香碧螺", "place": "中心水上古戏台东侧", "pos": Vector3(-12.6, LAND_Y + 0.58, -36.0)},
]

# 4 Scenic Overlook Memory Viewpoints ([F] 登高观景打卡 + 双语明信片!)
const SCENIC_VIEWPOINTS = [
	{
		"id": "vp_watchtower", "title": "望江古亭二楼 · 全村水网全景",
		"pos": Vector3(14.5, LAND_Y + 3.55, 8.5),
		"cam_pos": Vector3(15.5, LAND_Y + 6.4, 10.5), "cam_look": Vector3(-8.0, LAND_Y + 1.5, -26.0),
		"en": "Green rivers wind past white walls and red bridges.", "zh": "碧水穿村过，白墙映朱桥。", "tts": "bridge",
	},
	{
		"id": "vp_waterwheel", "title": "古水车飞瀑渡槽 · 车水灌田奇观",
		"pos": Vector3(-62.5, LAND_Y, -16.0),
		"cam_pos": Vector3(-59.0, LAND_Y + 5.2, -7.5), "cam_look": Vector3(-74.0, LAND_Y + 2.4, -16.0),
		"en": "The wooden wheel lifts clear river water into green rice fields.", "zh": "古木水车扬清浪，高槽引水灌良田。", "tts": "river",
	},
	{
		"id": "vp_opera_stage", "title": "水上古戏台 · 临波听风水榭",
		"pos": Vector3(-17.8, LAND_Y + 0.62, -36.5),
		"cam_pos": Vector3(-15.5, LAND_Y + 3.4, -36.0), "cam_look": Vector3(6.0, LAND_Y + 1.2, -16.0),
		"en": "Warm lanterns shimmer gently across the quiet evening canal.", "zh": "水榭华灯照清波，江南雅韵入画来。", "tts": "lantern",
	},
	{
		"id": "vp_dragon_bridge", "title": "盘龙古桥 · 九柱龙潭远眺",
		"pos": Vector3(0.0, LAND_Y + 1.05, -98.0),
		"cam_pos": Vector3(0.0, LAND_Y + 5.8, -96.5), "cam_look": Vector3(0.0, LAND_Y + 5.5, -156.0),
		"en": "Nine carved dragon pillars guard the deep jade pool beneath distant hills.", "zh": "九柱盘龙镇古渡，烟波袅袅水接天。", "tts": "dragon",
	},
]

# North Dragon Boss Harbor ("盘龙古渡 · 九柱龙潭深水港", 88m x 88m Grand Sanctuary + 9 Dragon Pillars!)
const BOSS_ARENA_CENTER = Vector3(0.0, LAND_Y + 0.05, -156.0)
const BOSS_SPAWN_POS = Vector3(0.0, WATER_Y, -156.0)
const BOSS_PLAYER_ENTRY = Vector3(0.0, LAND_Y + 0.05, -124.0)
const BOSS_PROXIMITY_RADIUS = 36.0
const DRAGON_POOL_RADIUS = 14.5
const DRAGON_PILLAR_RING_RADIUS = 31.5
const CLOUD_ARENA_CENTER = BOSS_ARENA_CENTER
const CLOUD_ARENA_RADIUS = 44.0
const CLOUD_ARENA_Y = LAND_Y + 0.05

# 9 Monumental Dragon Pillars (九根盘龙神柱, Ender-Dragon inspired, R=31.5m at 40° intervals, South Gate symmetric!)
# Heights step majestically from 11.5m (Gate Pillars) up to 17.5m (North Sovereign Pillar P0)!
const DRAGON_PILLARS := [
	{"id": 0, "name": "玄武天柱", "angle_deg": -90.0, "height": 17.5, "pos": Vector3(  0.00, LAND_Y + 0.05, -187.50)},
	{"id": 1, "name": "沧溟雷柱", "angle_deg": -50.0, "height": 14.0, "pos": Vector3( 20.25, LAND_Y + 0.05, -180.13)},
	{"id": 2, "name": "青冥云柱", "angle_deg": -10.0, "height": 16.0, "pos": Vector3( 31.02, LAND_Y + 0.05, -161.47)},
	{"id": 3, "name": "东海潮柱", "angle_deg":  30.0, "height": 12.5, "pos": Vector3( 27.28, LAND_Y + 0.05, -140.25)},
	{"id": 4, "name": "南门东柱", "angle_deg":  70.0, "height": 11.5, "pos": Vector3( 10.77, LAND_Y + 0.05, -126.40)},
	{"id": 5, "name": "南门西柱", "angle_deg": 110.0, "height": 11.5, "pos": Vector3(-10.77, LAND_Y + 0.05, -126.40)},
	{"id": 6, "name": "西江涛柱", "angle_deg": 150.0, "height": 12.5, "pos": Vector3(-27.28, LAND_Y + 0.05, -140.25)},
	{"id": 7, "name": "苍玉渊柱", "angle_deg": 190.0, "height": 16.0, "pos": Vector3(-31.02, LAND_Y + 0.05, -161.47)},
	{"id": 8, "name": "震泽龙柱", "angle_deg": 230.0, "height": 14.0, "pos": Vector3(-20.25, LAND_Y + 0.05, -180.13)},
]

# 4 Octagonal Dragon Lantern Pavilions on Outer Promenade Ring (R=41m, 100% clear of all 9 Dragon Pillars!)
const BOSS_SAFE_PILLARS = [
	Vector3(-29.0, LAND_Y + 0.05, -127.0),
	Vector3( 29.0, LAND_Y + 0.05, -127.0),
	Vector3(-29.0, LAND_Y + 0.05, -185.0),
	Vector3( 29.0, LAND_Y + 0.05, -185.0),
]

# 3 Stolen Port Cargo Manifests for Boatman Zhou's Quest (Spread across South / West / East Docks!)
const CARGO_MANIFEST_SPOTS = [
	{"id": "manifest_south", "en": "ferry",  "zh": "渡船", "place": "南岸老街东侧乌篷泊位", "pos": Vector3(24.0, LAND_Y, 48.0)},
	{"id": "manifest_west",  "en": "grain",  "zh": "谷物", "place": "西岸水车稻田北头晒谷坪", "pos": Vector3(-68.0, LAND_Y, -2.0)},
	{"id": "manifest_east",  "en": "harbor", "zh": "港口", "place": "东岸造船坞木吊架下方", "pos": Vector3(74.0, LAND_Y, -6.0)},
]

# 3 Practice Word Target Stations along port lanes
const STATIONS = [
	{"id": "cz_south_ferry",  "title": "南岸古渡热身靶", "at": Vector3(-14.0, LAND_Y, 46.0)},
	{"id": "cz_west_paddy",   "title": "西岸稻田复习靶", "at": Vector3(-56.0, LAND_Y, -28.0)},
	{"id": "cz_east_teahouse","title": "东岸茶肆挑战靶", "at": Vector3(58.0, LAND_Y, -46.0)},
]

# 5 Spaced Mistbound Perimeter Camps (v0.10.1: Relocated strictly to village outskirts so central streets stay lively & peaceful!)
const CAMP_PIER = Vector3(62.0, LAND_Y, 48.0)          # Zone 0: Southeast outer reedbank outpost
const CAMP_GRANARY = Vector3(-62.0, LAND_Y, -54.0)     # Zone 1: West-north outer farmland ambush camp
const CAMP_PADDY = Vector3(-62.0, LAND_Y, -118.0)      # Zone 2: Northwest lotus causeway perimeter outpost
const CAMP_BOATYARD = Vector3(78.0, LAND_Y, -34.0)     # Zone 3: East outer scrap boatyard camp
const CAMP_VANGUARD = Vector3(0.0, LAND_Y, -74.0)      # Zone 4: North Dragon-Bridge outer vanguard

const COMBAT_ZONES = [
	{"id": "cz_camp_pier",     "title": "东南芦苇渡暗哨",   "at": CAMP_PIER,     "waves": 2, "squad": 3, "aggro": 21.0, "pursuit": 54.0, "boss": false, "faction": "mistbound"},
	{"id": "cz_camp_granary",  "title": "西外环稻田伏击队", "at": CAMP_GRANARY,  "waves": 2, "squad": 4, "aggro": 22.0, "pursuit": 58.0, "boss": false, "faction": "mistbound"},
	{"id": "cz_camp_paddy",    "title": "西北荷堤外哨",     "at": CAMP_PADDY,    "waves": 2, "squad": 4, "aggro": 22.0, "pursuit": 58.0, "boss": false, "faction": "mistbound"},
	{"id": "cz_camp_boatyard", "title": "东岸废坞水匪营",   "at": CAMP_BOATYARD, "waves": 2, "squad": 4, "aggro": 23.0, "pursuit": 62.0, "boss": false, "faction": "mistbound"},
	{"id": "cz_camp_vanguard", "title": "盘龙渡口精锐前哨", "at": CAMP_VANGUARD, "waves": 2, "squad": 4, "aggro": 23.0, "pursuit": 64.0, "boss": false, "faction": "mistbound"},
]

const COMBAT_COVER_POSITIONS = [
	# Zone 0: Southeast Outer Reedbank Outpost
	[
		Vector3(54.0, LAND_Y, 45.0),
		Vector3(60.0, LAND_Y, 51.5),
		Vector3(66.5, LAND_Y, 45.5),
		Vector3(71.0, LAND_Y, 51.0),
		Vector3(57.5, LAND_Y, 54.0),
		Vector3(64.0, LAND_Y, 42.5),
	],
	# Zone 1: West-North Outer Farmland Ambush
	[
		Vector3(-70.0, LAND_Y, -50.0),
		Vector3(-64.0, LAND_Y, -58.5),
		Vector3(-56.5, LAND_Y, -52.5),
		Vector3(-52.5, LAND_Y, -60.0),
		Vector3(-66.5, LAND_Y, -45.5),
		Vector3(-55.5, LAND_Y, -46.5),
	],
	# Zone 2: Northwest Lotus Causeway Perimeter
	[
		Vector3(-70.0, LAND_Y, -114.0),
		Vector3(-64.0, LAND_Y, -122.0),
		Vector3(-56.0, LAND_Y, -116.0),
		Vector3(-51.0, LAND_Y, -123.0),
		Vector3(-68.0, LAND_Y, -126.0),
		Vector3(-58.0, LAND_Y, -110.5),
	],
	# Zone 3: East Outer Scrap Boatyard
	[
		Vector3(70.0, LAND_Y, -28.0),
		Vector3(75.5, LAND_Y, -37.5),
		Vector3(83.5, LAND_Y, -31.5),
		Vector3(87.0, LAND_Y, -39.0),
		Vector3(73.0, LAND_Y, -42.5),
		Vector3(82.0, LAND_Y, -25.5),
	],
	# Zone 4: North Bridge-Head Vanguard
	[
		Vector3(-12.0, LAND_Y, -70.5),
		Vector3( -5.0, LAND_Y, -77.0),
		Vector3(  3.5, LAND_Y, -73.5),
		Vector3( 11.0, LAND_Y, -77.5),
		Vector3( 15.0, LAND_Y, -69.0),
		Vector3( -1.0, LAND_Y, -66.5),
	],
]

# 6 Water-Town Cultural Lore & Exploration Spots
const LORE_SOUTH_FERRY = Vector3(-12.0, LAND_Y, 56.5)
const LORE_GRANARY = Vector3(-11.5, LAND_Y, -14.0)
const LORE_WATERWHEEL = Vector3(-76.0, LAND_Y, -26.0)
const LORE_TEAHOUSE = Vector3(58.0, LAND_Y, 4.0)
const LORE_LOCKGATE = Vector3(56.0, LAND_Y, -62.5)
const LORE_DRAGON_PIER = Vector3(-14.0, LAND_Y + 0.05, -114.0)

const POEM = LORE_SOUTH_FERRY
const MATH = LORE_GRANARY
const MATH_GATE_CENTER = Vector3(999.0, 0.0, 999.0)
const CLUE = LORE_WATERWHEEL
const CLUE_LOOT = LORE_DRAGON_PIER
const WANGDAO_PAVILION = EXIT

# Primary Road & Canal-Bridge Network for Minimap
const ROUTE = [
	Vector3(0.0, LAND_Y, 62.0),
	Vector3(0.0, LAND_Y, 44.0),
	Vector3(0.0, LAND_Y, 12.0),
	Vector3(0.0, LAND_Y, -14.0),
	Vector3(0.0, LAND_Y, -72.0),
	Vector3(0.0, LAND_Y, -118.0),
]

const BRANCHES = [
	[Vector3(-58.0, LAND_Y, 46.0), Vector3(58.0, LAND_Y, 46.0)],
	[Vector3(-58.0, LAND_Y, 46.0), Vector3(-58.0, LAND_Y, 12.0), Vector3(-58.0, LAND_Y, -14.0), Vector3(-58.0, LAND_Y, -54.0), Vector3(-58.0, LAND_Y, -120.0), Vector3(-28.0, LAND_Y, -124.0)],
	[Vector3(58.0, LAND_Y, 46.0), Vector3(58.0, LAND_Y, 12.0), Vector3(58.0, LAND_Y, -14.0), Vector3(68.0, LAND_Y, -72.0), Vector3(80.0, LAND_Y, -90.0)],
	[Vector3(-58.0, LAND_Y, -14.0), Vector3(0.0, LAND_Y, -14.0), Vector3(58.0, LAND_Y, -14.0)],
]


static func _smoothstep(edge0: float, edge1: float, x: float) -> float:
	var t := clampf((x - edge0) / maxf(0.0001, edge1 - edge0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func is_in_canal_water(x: float, z: float) -> bool:
	# South Main Canal (Z in [20..36])
	if z > 20.0 and z < 36.0:
		return true
	# North Main Canal (Z in [-106..-90])
	if z > -106.0 and z < -90.0 and x < 58.0:
		return true
	# West Branch Canal separating Central Port from West Rice Paddies (X in [-46..-34], Z in [-90..20])
	if x > -46.0 and x < -34.0 and z >= -90.0 and z <= 20.0:
		return true
	# East Branch Canal separating Central Port from East Boatyard (X in [34..46], Z in [-90..20])
	if x > 34.0 and x < 46.0 and z >= -90.0 and z <= 20.0:
		return true
	# East Lock-Gate Spillway Channel (Z in [-76..-68], X > 46)
	if z > -76.0 and z < -68.0 and x >= 46.0:
		return true
	# West Waterwheel Millrace Canal flowing directly under the spinning waterwheel at X=-67.45!
	if x > -69.5 and x < -65.4 and z >= -34.0 and z <= -8.0:
		return true
	# Feeder channel connecting West Lotus Lagoon (-86,-34) to the Millrace!
	if z > -35.8 and z < -31.8 and x >= -82.0 and x <= -67.0:
		return true
	# Central Deep Dragon Pool inside North Dragon Harbor (circle radius 14.5 around (0, -156))
	var dp := Vector2(x, z + 156.0).length()
	if dp < DRAGON_POOL_RADIUS:
		return true
	# West Rice-Paddy Mirror Lotus Lagoon (shallow decorative pond at (-86, -34))
	if Vector2(x + 86.0, z + 34.0).length() < 10.5:
		return true
	return false


static func is_in_rice_paddy(x: float, z: float) -> bool:
	for p in RICE_PADDIES:
		if absf(x - float(p.cx)) <= float(p.hx) and absf(z - float(p.cz)) <= float(p.hz):
			return true
	return false


static func is_on_pier_deck(x: float, z: float) -> bool:
	for pr in WOODEN_PIERS:
		if x >= float(pr.min_x) and x <= float(pr.max_x) and z >= float(pr.min_z) and z <= float(pr.max_z):
			return true
	return false


static func bridge_deck_height(x: float, z: float) -> float:
	var best := -999.0
	for b in BRIDGES:
		var cx: float = b.cx
		var cz: float = b.cz
		var hw: float = b.half_w
		var hl: float = b.half_l
		var arch: float = b.arch
		if b.type == "ns":
			if absf(x - cx) <= hw and absf(z - cz) <= hl:
				var u := (z - (cz - hl)) / (hl * 2.0)
				var h := LAND_Y + sin(clampf(u, 0.0, 1.0) * PI) * arch
				if h > best:
					best = h
		else:
			if absf(z - cz) <= hw and absf(x - cx) <= hl:
				var u := (x - (cx - hl)) / (hl * 2.0)
				var h := LAND_Y + sin(clampf(u, 0.0, 1.0) * PI) * arch
				if h > best:
					best = h
	# East Canal Lock-Gate Walkable Catwalk Passage (X in [63..73], Z in [-80..-64])
	if absf(x - 68.0) <= 5.2 and z >= -80.0 and z <= -64.0:
		best = maxf(best, LAND_Y + 0.12)
	# Walkable Wooden Ferry Pier Decks flush at LAND_Y!
	if is_on_pier_deck(x, z):
		best = maxf(best, LAND_Y)
	return best


static func water_depth_at(x: float, z: float, player_y: float = -999.0) -> float:
	## Exact water immersion depth (meters) for interactive wading physics, splashes & ripples!
	## Returns 0.0 whenever standing high & dry on bridges, piers, lock catwalk, or dry land.
	var bh := bridge_deck_height(x, z)
	if bh > WATER_Y + 0.25:
		if player_y < -100.0 or player_y >= bh - 0.55:
			return 0.0
	var th := terrain_height(x, z)
	if th < WATER_Y - 0.02:
		if player_y < -100.0 or player_y < WATER_Y + 0.18:
			return maxf(0.0, WATER_Y - (player_y if player_y > -100.0 else th))
	if is_in_rice_paddy(x, z):
		if player_y < -100.0 or player_y <= LAND_Y + 0.22:
			return 0.16  # Shallow ankle-deep mirror rice paddy water!
	return 0.0


static func water_surface_y_at(x: float, z: float) -> float:
	if is_in_rice_paddy(x, z):
		return LAND_Y + 0.08
	return WATER_Y


static func terrain_height(x: float, z: float) -> float:
	# Smooth land height minus carved canals & North Dragon Pool (keeps gentle natural riverside banks!)
	# v0.10.1: Eliminates abrupt flat-topped fortress rampart walls along world rim — transitions gently into
	# outer irrigation ditches, rolling green riverside fields & seamless 880x840m distant river vista!
	var base := LAND_Y
	var edge_d := maxf(absf(x) - 103.0, maxf(z - 76.0, -205.5 - z))
	if edge_d > 0.0:
		base += clampf(edge_d * 0.022, 0.0, 0.42) + sin(x * 0.055) * cos(z * 0.048) * 0.14

	# North Dragon Harbor Promenade sits cleanly flat at LAND_Y + 0.05m across the full 88m x 88m 9-Pillar Sanctuary!
	var d_pool := Vector2(x, z + 156.0).length()
	if z <= -108.0 and z >= -204.5 and absf(x) <= 50.0 and d_pool >= DRAGON_POOL_RADIUS:
		base = LAND_Y + 0.05

	# Compute smooth canal depth depression factor (0 = dry land, 1 = deep canal bed)
	var water_f := 0.0
	# South Main Canal (Z in [20..36], center Z=28, half=8)
	water_f = maxf(water_f, 1.0 - _smoothstep(6.2, 9.6, absf(z - 28.0)))
	# North Main Canal (Z in [-106..-90], center Z=-98, half=8, stops before East shortcut land at X=58)
	if x < 62.0:
		var north_mask := 1.0 - _smoothstep(54.0, 62.0, x)
		water_f = maxf(water_f, (1.0 - _smoothstep(6.2, 9.6, absf(z + 98.0))) * north_mask)
	# West Branch Canal (X in [-46..-34], Z in [-96..26])
	if z >= -100.0 and z <= 28.0:
		var zmask := _smoothstep(-100.0, -92.0, z) * (1.0 - _smoothstep(22.0, 28.0, z))
		water_f = maxf(water_f, (1.0 - _smoothstep(4.6, 7.6, absf(x + 40.0))) * zmask)
	# East Branch Canal (X in [34..46], Z in [-96..26])
	if z >= -100.0 and z <= 28.0:
		var zmask_e := _smoothstep(-100.0, -92.0, z) * (1.0 - _smoothstep(22.0, 28.0, z))
		water_f = maxf(water_f, (1.0 - _smoothstep(4.6, 7.6, absf(x - 40.0))) * zmask_e)
	# East Canal Lock-Gate Channel (Z in [-76..-68], X > 40)
	if x > 40.0:
		var xmask := _smoothstep(40.0, 48.0, x)
		water_f = maxf(water_f, (1.0 - _smoothstep(3.2, 6.2, absf(z + 72.0))) * xmask)
	# Central Deep Dragon Pool at (0, -156), radius 14.5m
	water_f = maxf(water_f, 1.0 - _smoothstep(11.8, 15.5, d_pool))
	# West Rice-Paddy Lotus Pond at (-86, -34)
	var d_lotus := Vector2(x + 86.0, z + 34.0).length()
	water_f = maxf(water_f, (1.0 - _smoothstep(7.5, 11.5, d_lotus)) * 0.78)
	# West Waterwheel Millrace Canal directly beneath the spinning waterwheel (X = -67.45, Z in [-34..-8])!
	# Tight bank slope keeps dry ground right outside stone curbs (X = -65.15 / -69.75) 100% flush at LAND_Y!
	if z >= -35.0 and z <= -7.5:
		var mz := _smoothstep(-35.0, -31.8, z) * (1.0 - _smoothstep(-9.8, -7.5, z))
		water_f = maxf(water_f, (1.0 - _smoothstep(1.35, 2.15, absf(x + 67.45))) * mz * 0.94)
	# Curved irrigation feeder linking Lotus Lagoon (-86, -34) into the Millrace (-67.45, -34)!
	if x >= -84.0 and x <= -66.0:
		var fx := _smoothstep(-84.0, -79.0, x) * (1.0 - _smoothstep(-69.0, -66.0, x))
		water_f = maxf(water_f, (1.0 - _smoothstep(1.5, 3.0, absf(z + 33.8))) * fx * 0.85)

	return lerpf(base, CANAL_BED_Y, clampf(water_f, 0.0, 1.0))


static func height(x: float, z: float) -> float:
	var h := terrain_height(x, z)
	# Walkable bridges & canal lock passage smoothly override canal depression!
	var bh := bridge_deck_height(x, z)
	if bh > h:
		h = bh
	# Walkable Central Granary Interior bluestone slab (+0.28m above LAND_Y)
	if absf(x - GRANARY_POS.x) <= 7.8 and absf(z - GRANARY_POS.z) <= 5.8:
		h = maxf(h, LAND_Y + 0.28)
	return h


static func height_at(x: float, z: float) -> float:
	return height(x, z)


static func fast_height(x: float, z: float) -> float:
	return height(x, z)


static func on_ground(point: Vector3, offset: float = 0.0) -> Vector3:
	return Vector3(point.x, height(point.x, point.z) + offset, point.z)


static func clamp_walkable(point: Vector3) -> Vector3:
	var x := clampf(point.x, FENCE_MIN_X, FENCE_MAX_X)
	var z := clampf(point.z, FENCE_MIN_Z, FENCE_MAX_Z)
	# Prevent player from wading into the very center of the Deep Dragon Pool (keep dry promenade rim!)
	var to_pool := Vector2(x, z + 156.0)
	if to_pool.length() < DRAGON_POOL_RADIUS + 0.6:
		var dir := to_pool.normalized() if to_pool.length() > 0.01 else Vector2(0.0, 1.0)
		var rim := dir * (DRAGON_POOL_RADIUS + 0.6)
		x = rim.x
		z = -156.0 + rim.y
	return Vector3(x, height(x, z), z)


static func is_in_stream(x: float, z: float) -> bool:
	return is_in_canal_water(x, z) and bridge_deck_height(x, z) < WATER_Y


static func stream_center_x(_z: float) -> float:
	return -40.0


static func stream_half_width(_z: float) -> float:
	return 6.0


static func road_distance(x: float, z: float, limit := INF) -> float:
	var best := limit
	for i in ROUTE.size() - 1:
		var a := Vector2(ROUTE[i].x, ROUTE[i].z)
		var b := Vector2(ROUTE[i + 1].x, ROUTE[i + 1].z)
		var p := Vector2(x, z)
		var ab := b - a
		var t := clampf((p - a).dot(ab) / maxf(0.001, ab.length_squared()), 0.0, 1.0)
		best = minf(best, p.distance_to(a + ab * t))
	for br in BRANCHES:
		for i in br.size() - 1:
			var a := Vector2(br[i].x, br[i].z)
			var b := Vector2(br[i + 1].x, br[i + 1].z)
			var p := Vector2(x, z)
			var ab := b - a
			var t := clampf((p - a).dot(ab) / maxf(0.001, ab.length_squared()), 0.0, 1.0)
			best = minf(best, p.distance_to(a + ab * t))
	return best


static func distance_to_road(x: float, z: float) -> float:
	return road_distance(x, z)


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


static func stream_distance(_x: float, _z: float) -> float:
	return INF


static func stream_water_y(_z: float) -> float:
	return WATER_Y


static func is_in_bamboo_cave_zone(_x: float, _z: float, _padding: float = 0.0) -> bool:
	return false


static func is_in_yanxia_cave_interior(_x: float, _z: float, _padding: float = 0.0) -> bool:
	return false


static func is_in_cloud_arena(x: float, z: float, padding: float = 0.0) -> bool:
	return Vector2(x - BOSS_ARENA_CENTER.x, z - BOSS_ARENA_CENTER.z).length() < (CLOUD_ARENA_RADIUS + 2.5 + padding)


static func clear_for_route(x: float, z: float, padding = 0.0) -> bool:
	return is_in_cloud_arena(x, z, float(padding)) or road_distance(x, z) < 5.0 + float(padding)


static func build_height_map() -> Dictionary:
	var heights := PackedFloat32Array()
	heights.resize(GRID_WIDTH * GRID_DEPTH)
	for gz in GRID_DEPTH:
		var z := MIN_Z + float(gz)
		for gx in GRID_WIDTH:
			var x := MIN_X + float(gx)
			heights[gz * GRID_WIDTH + gx] = height(x, z)
	return {
		"heights": heights,
		"min_x": MIN_X,
		"min_z": MIN_Z,
		"width": GRID_WIDTH,
		"depth": GRID_DEPTH,
		"step": 1.0,
	}
