# Changelog · 烟山基地（英语单词搜撤游戏）

里程碑保留独立可运行目录与源码检查点。v0.7.0 首次运行无损读取 `profile-v067.json` 或 `profile-v01.json`，后续将该版本进度写入 `profile-v070.json`。

---

## [v0.10.2] - 2026-12-03

**「盘龙九柱 · 沧澜镇水应龙」旗舰首领全面重制版 × 99 骨 CC0 真实骨骼动画 × 非塑料 2K PBR 龙鳞材质 × 88m × 88m 九柱盘龙古渡大场地 × 物理级 3D 翻卷海啸/分叉天雷/柱掩龙息与 11 条实录级 3D 空间龙声**：
- **99 骨东方神兽「沧澜镇水应龙」非塑料高精 PBR 重制与 10 段真骨骼动作库（`tools/fetch_v0102_dragon_cc0.py`、`tools/generate_v0102_dragon_textures.py`、`tools/build_v0102_yinglong_dragon.py` → `v010_boss_river_dragon.glb`、`game/assets/portraits/river_dragon.png`、`game/assets/pbr_v0102_dragon/`）**：
  - 引入 **CC0 1.0 `Mesh2Motion` 开源巨龙骨架与 12 套专业动画师原制无损 `.blend` 动作库**，搭配 **CC0 `ambientCG` `Leather037` / `Metal048A` / `Rock058` 1K PBR 贴图**，全部归档溯源并登记于 `game/THIRD_PARTY.txt`；
  - 彻底根治旧版巨龙“塑料反光、动作僵硬”问题：在 Blender 5.3 内经 Catmull-Clark 细分与东方神兽精雕（实焊分支金鹿角、飘逸龙须、装甲眉骨深陷琥珀竖瞳、背鳍棘刺、龙尾羽簇与胸口发光沧澜龙珠），融合 **2048×2048 叠瓦菱形龙鳞 PBR（高糙度干涩玉鳞 + 湿润鳞缝微反光 + 金铜腹甲 + 透光脉络双翼）**，输出 `23,124` 三角面、9 组 PBR 材质、99 变形骨、`25.6m` 翼展、`10` 段完整骨骼动画（`Fly_Flap / Fly_Glide / Pillar_Land / Pillar_Idle / Pillar_TakeOff / Dragon_Roar / Hydro_Breath / Dive_Attack / Stagger_Hurt / Victory_Death`）与 1:1 Cycles 影棚立绘，Godot 导入零报错。
- **诚庄北港扩展为 `88m × 88m`「盘龙古渡 · 九柱龙潭」× 9 根盘龙神柱与可射爆「镇龙灵晶」（`tools/build_v0102_dragon_pillars.py` → `v0102_dragon_pillar.glb`、`chengzhuang_layout.gd`、`chengzhuang_world.gd`）**：
  - 仅向北扩建诚庄河港边界（`MIN_Z: -190 → -224`，总图 `240m × 314m`），南/中/东/西村落老街、拱桥、稻田、NPC 与营地 100% 无损保留；同步校准全图活水深度贴图 UV 与外围远景防侵入边界，维持内外河岸 `0.0000m` 无缝衔接；
  - 围绕直径 `29m` 深水龙潭（`BOSS_ARENA_CENTER = (0, 1.15, -156)`）按 `R = 31.5m` 环形矗立 **9 根 `11.5m–17.5m` 错层雕花青石盘龙神柱**（石底座 + 立体缠绕古铜盘龙柱身 + 莲台栖柱顶 + 悬空旋转青金双环「镇龙灵晶」），全部柱身挂接 `Layer 1` `"stone"` 实心碰撞，既可真实格挡应龙雷水吐息，又可开枪射爆柱顶灵晶触发末影龙式打断硬直！
- **末影龙式广域巡空—累极栖柱—双态异构招式 AI 与 3D 实体物理级特效（`dragon_boss.gd`、`dragon_vfx.gd`、`ballistics.gd`、`main.gd`）**：
  - 全新状态机驱动应龙在九柱上空 `R = 24..50m`、`Y = 15..26m` 真实展翼盘旋、倾斜压弯、贴水俯冲破浪，飞行体力耗尽后自动选柱精准贴合降落（实测 `0.000m` 落柱零穿模），连接柱顶「镇龙灵晶」并释放迥异于空战的 **栖柱专属招式**：
    - **沧澜雷水龙息横扫（真物理射线遮挡）**：自应龙实时 `mouth_upper` 骨骼口部喷涌双层高压螺旋水雷光束，命中 `Layer 1` 盘龙神柱瞬间被物理截断并炸开蒸汽水花，躲在神柱后方即可完美格挡；
    - **九柱高压链式引雷阵**：相邻神柱灵晶间拉起高频闪烁 3D 特斯拉电弧，随后劈落多道多分支立体分叉天雷；
    - **射爆镇龙灵晶反制**：射击应龙所栖神柱顶部悬空旋转灵晶即可当场轰碎并把应龙击落硬直、直接暴露胸口金色龙珠暴击窗口；
  - 彻底告别旧版“发光光圈/塑料柱”与不公平跳浪判定：实装 **恒定厚度 3D 翻卷破碎海啸浪墙**（`±0.58m` 精准浪尖核心判定 + 按 `[Space]` 起跳瞬间无敌保护 + `完美跃浪闪避` 音效与提示，彻底修正“明明跳起却被判中”问题）、**多分支立体分叉天雷 + 瞬时强光与焦黑电坑**、**双层扭转螺旋水柱喷泉与立体飞溅水冠**、**14m 俯冲破浪水墙** 及 **可在半空击爆的追踪风暴水雷球**。
- **11 条 CC0 实录母带龙战音效与真 3D 空间音频（`tools/build_v0102_dragon_sfx.py`、`main.gd`、`dragon_boss.gd`）**：
  - 采集 10 组 OpenGameArt CC0 真实录音（振翼、巨兽吼啸、雷暴、海浪、40 组实录水花、碎晶、崩石、烈息），混音母带处理为 **11 条 44.1kHz WAV**（全面升级 `dragon_roar` / `water_eruption` / `tidal_wave` / `thunder_strike`，新增 `dragon_wing_beat` / `dragon_perch_land` / `dragon_takeoff` / `dragon_breath_roar` / `pillar_crystal_shatter` / `lightning_chain_arc` / `wave_dodge_whoosh`）；
  - 为 `main.gd` 实装基于 `AudioStreamPlayer3D` 的真 3D 空间距离衰减与左右声道声像定位（`play_sfx_3d`），振翼、落柱震地、起飞、龙息、柱间电弧、灵晶爆碎与落雷均可听声辨位。
- **全量静态排查与实机热修（`chengzhuang_events.gd`、`main.gd`、`lore_codex_ui.gd`、`dragon_boss.gd`、`chengzhuang.gd`）**：
  - 根治诚庄 4 处观景打卡点按 `[F]` 后陷入静态视角无法切回的缺陷（修复 `_end_scenic_pan()` 误调不存在方法 `apply_camera_mode()` 的运行时中断，改为显式关闭 `scenic_cam.current` 并恢复 `player.camera.current = true`，支持按 `[Space]`/`[Esc]` 随时提前结束 2.8s 巡航，并移除无头跳过后门、补齐 4 处打卡点真镜头切回回归断言）；
  - 全仓静态跨脚本方法与音效 ID 排查顺手根治两处潜在隐患：修复 `lore_codex_ui.gd` 打开图鉴时误调 `rangers.close_modal()`（应为 `close_npc_modal()`），修复 `dragon_boss.gd` 击败应龙时误写音效 ID `loot_reveal_mythic_red`（应为 `loot_mythic_red`），并清理残留抓图文件。
- **全量回归、双后端真机两轮打磨审图与 Windows 独立包验收**：14 套源码自动化回归 **`939 / 939 PASS` 零失败**（`chengzhuang.gd` 扩充至 **`83 / 83`**，全面覆盖九柱灵晶、10 段骨骼动作、5 秒广域巡空 `43.6m`、公平跃浪闪避、`0.000m` 精准落柱、神柱物理遮挡龙息、九柱雷链、射爆灵晶打断硬直与 4 处打卡点镜头切回）；Forward+ 与 GL Compatibility 双后端 16 机位真机实拍两轮精修目检零报错；同步完成隐私红线 0 命中核查与 `v0.10.2` Windows 独立包四层验证。

---

## [v0.10.1] - 2026-12-03

**「诚庄村河港」活态江南村落大改造 × 零穿模实心物理 × 烟山/诚庄双图竹石子弹穿隙与花草互动压弯 × 全套接取→交付任务闭环与水车渡槽灌田奇观正式验收版**：
- **全图零穿模实心物理 + `Layer 2048` 子弹穿隙（同步实装烟山基地与诚庄村河港，`chengzhuang_world.gd`、`slice_world.gd`、`player.gd`、`word_soldier.gd`）**：
  - 彻底根治诚庄村河港全量道具/建筑/船只/护栏/田埂/树干穿模问题：为全部木桶/金属油桶、竹篓、陶酒缸、铁艺灯柱、粮袋、手推车、木吊架、集市摊位与四角立柱、晾渔网架、救生圈、岸边礁石（精确匹配 `4.15m×2.65m` 实廓）、7 座桥头墩与 8 处河埠头侧墙、4 座木栈码头底部的 32 根水下木桩、22 段三向平面投影石砌护岸、6 块稻田全部 24 段可踩踏实心田埂、西岸引水渠紧贴平地防踩空的青石护坎、水车磨坊及东侧支架柱、龙潭 24 段石围栏、4 座八角龙灯亭 32 根朱红立柱、4 座镇水龙柱加宽底座、所有摇曳乌篷船/漕运大船船体及船尾摇橹、全部 60+ 株按树种实测粗细的树干（烟山与诚庄同步升级香樟/垂柳/枫香树干半径），以及与竹木围栏中心线严丝合缝且零缝隙衔接的边界碰撞体（4 处河口滚水坝/水闸涵洞对齐 `X=±102.5` 堵死绕后缺口）均挂接精准实心碰撞，并重制 `cz_dock_lantern` 为锻铁玻璃灯笼；
  - 新增独立碰撞层 `Layer 2048`（玩家/词兵阻挡、实体弹道 `BALLISTIC_MASK` 豁免）：同步覆盖 **烟山基地（`195` 处毛竹丛/石林墙/山岩外廓 + 实心石核）**、**诚庄村河港（桥栏/竹丛/晾渔网/竹篱围栏 + 5 位具名 NPC + 8 位漫步村民）** 与 **鲸塘中心小学（3 位校园友好 NPC）**——友好人物对玩家保持实体防穿模，子弹射向人物时直接干净穿过，绝不在人物面前空气墙留下悬空弹坑！
- **6 材质写实贴面弹痕、柔边烟尘微粒与差异化命中音效系统（`ballistics.gd`、`main.gd`、`tools/build_v0101_impact_sfx.py`、`tactical_props.gd`、`props.gd`、`chengzhuang_world.gd`、`slice_world.gd`）**：
  - 彻底移除旧版突兀假圆柱体弹坑（`CylinderMesh`），重做为 **表面紧贴型 `QuadMesh` + 5 套程序化 96×96 RGBA 写实贴面弹痕纹理**，并同步将击中烟尘由硬球升级为柔边高斯公告板烟雾、修复实弹模式下 `combat.hit_bullet` 误吞场景命中反馈的缺陷，按材质精确区分：
    - **金属油桶/钢板（`metal_drum` / `metal`）**：黑色穿孔 + 亮银卷边金属反光环 + 灼烧晕 + 橙金跳弹火星；分别播放空腔回响金属桶敲击声 `impact_metal_drum.wav` 与实心钢板清脆跳弹声 `impact_metal.wav`（诚庄同步新增 8 只可击打金属油桶并修正红桶为金属桶标签）；
    - **树木/木构（`wood`）**：顺木纹撕裂的浅褐木刺裂口 + 飞溅木屑碎块 + 柔边木屑烟尘 + 干脆木质闷裂声 `impact_wood.wav`；
    - **砖灰墙体（`wall`）**：剥落白灰露出内层红砖灰浆碎芯 + 细微放射裂纹 + 灰白粉尘云 + 墙体碎屑剥落声 `impact_wall.wav`；
    - **石块/石桥/青石街面（`stone`）**：深色凹坑 + 浅灰崩石白边 + 7 向放射微裂纹 + 碎石屑与微弱火花 + 脆硬石裂声 `impact_stone.wav`（地形碰撞支持自动区分青石古街→石面、草坡泥土→土面）；
    - **泥土/草坡/稻田田埂（`dirt`）**：有机深褐土坑 + 飞溅土块 + 沉闷泥土吸收声 `impact_dirt.wav`；
    - **河湖水面（`water`）**：无弹坑，实时激起活水着色器波纹 + 飞溅水花 + `impact_water.wav`。
- **小花小草 GPU `SoftFlora` 实时互动压弯 + 独立涉水/落水/花草沙沙音效（`soft_flora.gd`、`tools/build_v0101_water_sfx.py`、`player.gd`、`slice_world.gd`、`chengzhuang_world.gd`）**：
  - 全新编写 Forward+ / GL Compatibility 双后端通用 `SoftFlora` 着色器（含 `: source_color` 精准 sRGB 色彩还原，确保诚庄水田稻苗呈现翠绿金穗、烟山草丛翠绿自然）：覆盖诚庄芦苇、杜鹃、稻苗、36 处河岸野花丛（`cz_wildflower_patch`）及烟山全山野草、杜鹃、蕨类与野花，角色踏过时茎叶实时向外拨开、倒伏并随滞后尾迹弹性回弹，并伴随轻柔 `foliage_rustle.wav` 沙沙声；
  - 彻底根除人下水误播子弹入水声（`impact_water`）的违和问题：全新合成 5 条专属环境音效（`wade_step_shallow.wav`、`wade_step_deep.wav`、`water_enter_body.wav`、`waterwheel_cascade.wav`、`foliage_rustle.wav`），按入水/深水/浅水精确路由，绝不复用子弹击水声。
- **水车真实车水灌田奇观 + 无缝河岸自然过渡与 `880m × 840m` 江南远景延展（`tools/build_v010_chengzhuang_port.py`、`chengzhuang_world.gd`、`chengzhuang_layout.gd`）**：
  - 彻底升级 `cz_waterwheel` 加装 12 只斜置竹筒水斗（内含盈满碧水），搭配羽化流动水幕、18 粒细腻半透 3D 水雾微粒、**13.5m 高架木渡槽 `cz_water_flume`** 与落入西外环稻田的末端瀑布水柱及 3D 空间循环水流声（`AudioStreamPlayer3D`）；
  - 彻底消除地图边缘河道截断、河岸硬切缝与平淡浅绿外圈断层：在东西南北河道出口修建与竹木围栏平齐（`X=±102.5`）的阶梯青石溢流滚水坝（`cz_weir_dam`）与双孔青石水闸涵洞桥（`cz_culvert_gate`）；重构外围远景为 **4m 精细近岸过渡圈（`OuterJiangnanNearCollar`，边界高程误差 `<0.001m` + 内嵌防缝裙边）+ 16m 远山裙边（`OuterJiangnanFarSkirt`）**，接入与内图完全一致的世界空间草地/青苔河岸/湿润水线 PBR 着色器、同色系延展河水着色器，并在 4 处外河道两岸点缀外岸垂柳、芦苇与苔石，衔接 68 栋远景民居与 150 株远山林木，内外过渡浑然一体。
- **活态江南村落拓扑重构 × 9 位风格化卡通村民与 NPC × 完整接取→交付任务闭环与 4 处观景打卡（`tools/fetch_villager_assets.py`、`tools/build_v0101_villagers.py`、`chengzhuang_villagers.gd`、`chengzhuang_events.gd`）**：
  - 引入 CC0 1.0 `Quaternius Universal Base Characters` 与 `UAL1` 骨骼动画库，经 Blender 5.3 定制手绘闪亮卡通眼、江南织布质感、无缝褶皱长裙/青衫长袍、斗笠/儒冠/玉簪及船篙/木槌/书卷/书包，打造 **5 位具名剧情 NPC**（彻底替换旧版抽象圆筒老船工周伯，新增 **茶棚·柳阿婆、老木匠·陈师傅、水闸·沈先生、好奇娃·阿宝**）与 **4 款 8 位漫步闲聊活态村民**（实测全员脚底 `min_z = +0.002m` 零浮空，靠近触发问候互动、听见枪声自动慢跑避险、>52m 自动动画休眠保帧）；
  - 重构村庄拓扑与探索感：6 块水镜稻田全部外迁至村庄外环，全部 5 处雾隐帮营地迁至村外围边界（村内核心街道零匪患、烟火气十足）；核心区新增 4 处开放可步入地标——**临河古茶棚**、**可登楼二层「望江揽胜双层古亭」**、**水上古戏台水榭**、**东岸船坞木作坊**，以及集市货摊与晾渔网架；
  - 实装全套面向低龄玩家清晰友好的 **4 态「接取 `[!]` → 进行 `[?]` → 可交任务 `[?]` 脉冲金色光柱 → 交付完成 `[✓]` + NPC 欢呼奖励」** 任务闭环（周伯漕运运单、陈师傅水车渡槽、全新柳阿婆江南香茶谱、沈先生东岸古船闸），并新增 **4 处 `[F]` 登高观景打卡点**（2.8s 丝滑风景巡航运镜 + 双语水乡明信片 + 美音播报 + 阿宝集齐勋章）。
- **全量回归、双后端真机审图与 Windows 独立包验收**：14 套源码自动化回归 **929 / 929 零失败**（`chengzhuang.gd 73/73`、`ballistics.gd 19/19` 全面覆盖 6 材质弹痕/音效、NPC 穿透零空气弹坑、外河岸无缝高程与全图防穿模）；Forward+ 与 GL Compatibility 双后端多轮实拍目检通过；同步完成隐私红线 0 命中核查与 `v0.10.1` Windows 独立包四层验证。

---

## [v0.10.0_dev4] - 2026-12-02

**【枪械大修计划】全屏 3D 交互式「烟山军械改枪台」× 5 大 PBR 模块化枪系（三槽含副手手枪）× 战术轻拟真实体弹道物理 × 24 条实录级枪声与 120m 实弹试枪靶场全量验收版**：
- **开放获取 CC0/MIT 枪械、配件、PBR 材质与实录枪声整合管线（`tools/fetch_gunsmith_assets.py`、`tools/build_gunsmith_models.py`、`tools/import_real_gun_sfx.py`、`game/THIRD_PARTY.txt`）**：
  - 筛选并归档 80 项合规 CC0/MIT 开源资产（Quaternius 50+ 枪械与配件、Fatal Contact 可拆卸弹匣枪族、Poly Haven 1K 蓝钢/黑胡桃木/皮革 PBR 贴图、`The Free Firearm Sound Library` 实录枪声与 OpenGameArt 换弹/上膛音效），全部登记于 `game/THIRD_PARTY.txt`；
  - 经 Blender 5.3 批量统一尺度、定向与几何级精准挂点（`Socket_Optic / Muzzle / Barrel / Grip / Magazine / Stock / Tactical / Charm / Eject / ForegripIK`），生成 **5 大 PBR 模块化枪械**（`ys04_carbine` / `qx9_smg` / `ls12_dmr` / `th87_shotgun` / `qsz92_pistol`）与 **24 件模块化 3D 配件**（`game/assets/weapons/attachments/`），并混音母带处理 **24 条真实口径枪声、消音器、换弹、泵动拉栓、快慢机与金属/石面/水面/爆头音效**（`game/assets/sfx/weapons/`）。
- **5 大特色枪械三槽位体系 + 37 项真改装条目 + v4 存档无损升级（`weapon_catalog.gd`、`weapon_visuals.gd`、`rules.gd`、`player_body.gd`）**：
  - 确立三槽位操控架构：`[1]` 主武器（`YS-04` 5.56 全自动卡宾 / `QX-9` 820 RPM 冲锋枪 / `LS-12` 7.62 高破盾射手步枪 / `TH-87` 12G 8 弹丸逐发装填泵动霰弹枪）、`[2]` 战术军刀（100% 兼容历史按键并支持中键快捷近战）、`[3]` 副手手枪（`QSZ-92` 9mm 12 发独立弹匣，切出副手时第三人称主角自动将完整改装主武器斜背至 `Weapon_Back` 并手持改装手枪）；
  - 8 大改装槽位共 37 项配件与涂装（含 6 款瞄具含 LPVO 1–4× 与青渊 3–6× 狙击镜、4 款枪口含制退器/补偿器/钛合金消音器/12G 收束器、3 款枪管含比赛重管与 12G 独头弹管、3 款下挂含两脚架、3 款弹匣含快拔/扩容/双鼓、3 款枪托、3 款侧挂红绿激光/强光手电与 6 款 PBR 战术涂装）；`PROFILE_SCHEMA_VERSION` 升级至 `4`，100% 无损继承全部 v3 历史存档与旧配件。
- **全屏 3D 交互【改枪台】与一键直达【120m 实弹试枪靶场】（`gunsmith_stage.gd`、`gunsmith_ui.gd`、`shooting_range.gd`、`main.gd`）**：
  - 主菜单左侧直达「⚙ 3D改枪台」：独立影棚三点布光 3D 展台支持 360° 鼠标旋览、滚轮缩放、点击 8 槽位自动丝滑镜头特写与青光挂点定位环、悬停配件实时 3D 预装并在六维面板与具体物理参数栏呈现绿涨红跌真实差值；支持 3 组自定义改装预设保存/读取及默认「试装开关」免买试配；
  - 右上角一键直达独立高空「🎯 实弹试枪靶场」：配置 15m / 35m（归零）/ 65m / 100m 错层响应式摇摆钢靶（实时播报飞行弹速与下坠 cm）、左侧 20m 弹着点散布白墙（持久记录弹孔并实时计算散布圈直径 cm，`[F]` 一键换纸）及右侧 32m 移动词盾靶，`[Tab]`/`[Esc]` 秒回改枪台继续微调。
- **战术轻拟真实体弹道物理、光学变倍镜圈与 1P 机械声光（`ballistics.gd`、`weapon.gd`、`player.gd`、`cave_warden.gd`）**：
  - 告别瞬达射线：全武器切换为真实初速实体弹丸 + 35m 自动归零抛物线下坠 + 发光超音速曳光 + 水面飞溅水花/金属火星/石屑与 48 枚持久弹孔池（保留开镜狙击英语词盾零拖累精准保障）；
  - 实装真实垂直/水平后坐曲线、连发散布扩张、`[N]` 全自动/三连发/半自动/泵动模式切换、霰弹逐发装填且随时开火打断、开镜 `[滚轮/Alt]` 4×/6× 密位光学镜圈变倍、呼吸晃动 + 蹲/卧/两脚架稳枪 + `[Shift]` 3.5s 屏息稳枪、`[L]` 3D 实体射线激光/光斑与聚光战术手电、`[Y]` 2.4s 枪械把玩检视、立体十字/侧喷枪口火光、枪口余烟、分口径黄铜/9mm/12G 红壳抛壳与空仓挂机，以及消音器 -68% 噪距真实接入烟霞古洞石卫声纹警戒。
- **诚庄村河港实景大整治与玩家涉水互动系统（`tools/build_v010_chengzhuang_port.py`、`chengzhuang_layout.gd`、`chengzhuang_world.gd`、`player.gd`、`ballistics.gd`、`main.gd`、`chengzhuang.gd`）**：
  - **7 座桥岸零错位对齐与深水基桩**：修正西岸稻田木桥（`cx=-58`）与东岸茶铺木桥（`cx=+58`）落脚半入支河问题，新增青石拱桥模型 `cz_stone_arch_bridge`（主航道/西河/盘龙桥升级青石雕栏拱桥，支河配朱栏木桥），全桥桥墩与桥台深扎河床（`-2.15m`）、岸坡缓接零缝隙，并与河岸青苔石护岸无缝严丝合缝；
  - **乌篷船/漕运大船/木栈桥/古船闸/古水车全线重制**：彻底重塑 `cz_sampan_boat` 为闭合木船壳 + 紧贴船舷无丝毫悬空的油黑竹编三段乌篷（附船头灯杆与船尾摇橹），封闭 `cz_cargo_barge` 船首尾并改弧形竹篷，重制 `cz_wooden_pier_mod` 为 `4.2m × 7.2m` 实心可走木栈码头（深水桩+系缆柱+双灯柱，4 座码头均带实心踏板碰撞），加长 `cz_canal_lock_gate` 船闸双石墩扎入河底消除悬空，为西岸古水车开凿真实石砌引水渠与南口石涵洞（水车叶片实际探入流动渠水激起翻涌水花），同时增建 **8 处可顺滑涉水上下岸的江南青石河埠头台阶**；
  - **写实动态江南活水 + 全套玩家×水面物理互动**：重构 Forward+ / GL Compatibility 统一活水着色器（烘焙 `240×280` 精确水深图、3D 顶点波浪起伏、6 方向无网格非正交法线流动水波、比尔-朗伯深浅翡翠变色、岸边拍岸白沫与融入水面内部的龙潭翡翠漩涡）；新增完整玩家涉水物理与反馈——下水实测水深与过膝涉水阻力（`0.68×`）/浅水微阻（`0.88×`）、水中温和浮力、水下防趴卧自动起身保护、实时着色器脚步涟漪尾迹 + 6 槽扩散波纹 + 3D 飞溅水花微粒 + 涉水/落水音效、第三人称防潜入水底相机下限、子弹入水实时同步激起水面着色器涟漪，以及左下角 `🌊涉水` / `💧浅水` 实时状态徽章；
  - **江南水乡生态风貌举一反三全面精修**：地形升级三通道 PBR 混合着色器（青石古街 / 翠绿田坡草地 / 湿润青苔河岸与水线浸湿变暗），彻底消除草坡满涂青石板现象；西岸 4 块稻田升级暖褐高垄田埂与高密多叶曲线稻丛（64 丛/块）；民居全四面开格栅暖光窗并收敛过曝亮度；修复水乡树木加载路径并接入青绿写意树冠着色器，全面恢复沿河与外围山坡 **60+ 株垂柳、古香樟、枫香、翠竹、杜鹃丛与白鹭**，视觉品质在 Forward+ 与 GL Compatibility 双后端 18 机位实拍三轮精修目检零缺陷通过。
- **诚庄村大粮仓穿越卡死/崩溃闪退根治与 GPU/物理性能专项优化（`wildlife.gd`、`chengzhuang_world.gd`、`word_soldier.gd`、`main.gd`、`combat.gd`、`jingtang_world.gd`）**：
  - **根治跨地图松鼠脚本崩溃**：修复 `wildlife.gd` 中 `on_gunshot_near`、`shockwave_knockdown_near` 与 `hit_bullet` 未隔离 `chengzhuang` 地图导致玩家在中心大粮仓附近开火或释放 `[V]` 技能惊动隐藏烟山松鼠（距大粮仓 17.5m）并访问不存在的 `tree_trunk_radii` 抛错中断开火与战斗流程的问题（同步为 `chengzhuang_world.gd`、`jingtang_world.gd` 补全属性防御）；
  - **彻底消除 `ConcavePolygonShape3D` 物理卡死陷阱并补全大粮仓抬升石板地基**：将诚庄 `39,520` 面三角网格地形碰撞升级为 O(1) 1m 精度 `HeightMapShape3D`，将 7 座拱桥 `backface_collision=true` 凹三角网格与船闸栈道全部重做为 14 段实心凸 `BoxShape3D` 桥板（彻底消除桥底/桥头胶囊体永久卡死风险），并为「诚庄大粮仓」补齐 `LAND_Y+0.28m` 实心室内石板地基及南北双门缓坡斜道；
  - **大幅压降大粮仓视角 GPU 渲染压力，防范集成显卡 TDR 崩溃卡退**：将 118 个独立树木/竹丛/荷花/芦苇/礁石节点合批为 9 组 `MultiMeshInstance3D` 并配软阴影树荫圆盘，禁用地形与沉水护岸冗余自阴影，太阳阴影收束为 2 级分割（GL 58m / Forward+ 78m），活水着色器改单遍 4 波解析梯度提速约 3.5×，稻田与远距未交战词兵（>48m）自动暂停骨骼蒙皮与阴影投射；实测大粮仓视角 Draw Call 由 `3,285` 降至 `~1,477`，三角面由 `958k` 降至 `~333k`，GL Compatibility 帧率由 `18 FPS`（`1,941ms` 尖峰）跃升至 **`60–79 FPS`**，Forward+ 稳定 **`95–101 FPS`** 且 3,400+ 帧全程 0 游戏中卡顿；同步消除离线 OGG 播报时冗余 Windows COM SAPI `tts_stop()` 调用并为波次抽词循环加装防死循环保护。
- **全量回归、真机 GPU 审图精修与同步独立包验收**：14 套源码自动化回归 **909 / 909 零失败**（含 `gunsmith.gd 21/21`、`ballistics.gd 17/17`、`chengzhuang.gd 55/55`、`slice.gd 235/235`、`combat.gd 134/134`、`ahsarah.gd 110/110`、`learning.gd 68/68`、`economy.gd 64/64`、`jingtang.gd 58/58`、`movement.gd 57/57`、`smoke.gd 43/43`、`physics.gd 18/18`、`navigation.gd 15/15`、`challenges.gd 14/14`）；真机 GPU（Forward+ & GL Compatibility 双后端）枪械 8 景 + 诚庄整治及性能优化双端实拍目检零脚本/着色器报错；同步完成 Windows 独立包 PCK 四层核验与双后端实机验收。

---

## [v0.10.0_dev3] - 2026-12-02

**全新第四大战区「诚庄村河港 · Chengzhuang Village River Port」（`SEC-01C` · 全游首创三档难度：常规 20 分 / 机密 30 分 / 极限 45 分）与全游最强 26 米东方巨龙首领「沧澜镇水真龙」全量验收版**：
- **全游最大 `240m × 280m`（67,200 m²）江南水乡五大片区 + 7 座实心可通行拱桥 + 16 项 Poly Haven CC0 实景河港资产（`tools/build_v010_chengzhuang_port.py` → `v010_chengzhuang_port.glb` + `npc_boatman_zhou.glb`、`game/assets/pbr_v010_port/`、`chengzhuang_layout.gd`、`chengzhuang_world.gd`、`chengzhuang_events.gd`、`wildlife.gd`）**：
  - 集成 16 项在线开放获取 CC0 河港模型与 6 组 1K 无缝 PBR 贴图（全部溯源登记至 `game/THIRD_PARTY.txt`），搭配 13 件精雕白墙黛瓦马头墙水乡建筑群，构筑五大水乡功能区：**南岸水乡老街与乌篷古渡**（脚底零浮空 1.725m 骨骼 NPC「老船工·周伯」与 1 号常规撤离码头）、**中心河港与可步入式「诚庄大粮仓」**（含双侧宽门、粮袋手推车与「大粮仓贡米秘库宝箱」）、**西岸水镜稻田、荷塘与旋转「诚庄古水车磨坊」**、**东岸造船坞、水乡茶肆与可升降木闸「东岸古船闸」**，以及北端 `44m × 44m` **「龙潭深水港 · 盘龙古渡」**（四座八角镇水龙灯亭与环水龙坛）；
  - 全图雕塑地形、7 座石木拱桥与船闸通行桥面均挂接实心 `Trimesh` 碰撞（经 18 帧真实重力落地断言验证零穿地），配套 360° 江南烟雨远山全景、实时翡翠水波着色器、7 种 24 只骨骼水乡生灵（白鹭/锦鲤/河虾/河蟹/山龟/彩蝶/飞鸟）、6 处水乡见闻碑、5 处雾隐帮河匪营地与 `[J]`《诚庄水乡手账》（周伯 3 运单、西岸水车 3 轮校准解锁粮仓秘库、东岸船闸 3 轮破译升起木闸并激活 **2 号捷径撤离码头**）。
- **全游首创三档难度架构（`SEC-01C` 专属，常规 / 机密 / 极限全面落地，`war_map_3d.gd`、`rules.gd`、`main.gd`、`combat.gd`、`loot_ui.gd`）**：
  - 3D 战区沙盘 `SEC-01C · 诚庄村河港` 全面解锁，部署抽屉推出三档按钮：**常规行动**（`20 分钟 / 1200s`，3 营地，520 分，65% 命中，4 阶段真龙 `6,000 HP`）、**机密行动**（`30 分钟 / 1800s`，4 营地，680 分，80% 命中，4 阶段强化真龙 `8,400 HP`）、**极限行动**（`45 分钟 / 2700s`，全部 5 营地，900 分，88% 命中，`6.0s` 紧凑词钟，`1.85×` 爆率倍率，**5 阶段终极真龙 `12,000 HP`** + 必掉 T7 绝品红珍宝）；
  - 新增 6 件诚庄水乡专属 PBR 藏品与 Cycles 影棚图标（`tools/build_v010_chengzhuang_collectibles.py`，全游藏品扩至 **120 件**），同步扩充 6 条离线美式英语语音（总计 **347 条**，`4.35 MiB`）与 5 条程序化水龙音效（`dragon_roar / water_eruption / tidal_wave / thunder_strike / oar_splash`，总计 **48 条**）。
- **全游最强首领「沧澜镇水真龙 · Azure River Sovereign」：深潭伏击破水腾空 + 英语神字龙环 + 100% 户外结界隔离（`tools/build_v010_river_dragon.py` → `v010_boss_river_dragon.glb`、`game/assets/portraits/river_dragon.png`、`dragon_boss.gd`）**：
  - 36 骨精雕 26 米青金东方真龙（7,330 三角面、鹿角金须、琥珀竖瞳、五爪碧鳞、胸口沧澜龙珠、7 段 NLA 骨骼动画 + 1:1 Cycles 影棚立绘）；
  - 平时完全隐伏于北端龙潭水下，玩家跨过「盘龙九曲古桥」靠近 `≤ 26m` 瞬间自动激活 **100% 户外雾隐帮结界隔离**（彻底零干扰），并上演 **3.2 秒破水腾空实机运镜大招过场**；
  - 龙鳞自带绝对防御（普通弹着 0 伤害弹开），须听清美音（`[X]` 随时重播）精准击碎环绕龙身 3 层螺旋飞行的 **4–6 枚英语单词球**；连破 3 球触发硬直暴露胸口金色龙珠（5 发暴击上限）；实装冲天水柱喷泉、`[Space]` 跃浪海啸波环、三阶段/五阶段四座八角龙灯亭纯听音避劫、四阶段雷水激光网，以及 **极限模式专属第五阶段「沧澜天劫 · 真龙御字大阵」**（紫金雷暴天幕 + 6 枚高速英语神字环，击破必掉 T7 绝品红「沧澜龙珠·镇水御印」）。
- **全量回归、三轮双后端目检与同步五层独立包验收**：12 套源码自动化回归 **863 / 863 零失败**（含 `chengzhuang.gd 47/47` 真实重力碰撞与三档/极限五阶段真龙闭环）；Forward+ & GL Compatibility 双后端 24 机位实拍三轮精修目检零报错通过；Windows 独立包 `61/61` PCK 核验 + 独立 `.pck` 直跑 `chengzhuang.gd 47/47` & `jingtang.gd 58/58`（`YanshanBase.pck 272.52 MiB`、`ZIP 305.87 MiB`）、真实 `YanshanBase.exe` 双后端启动零闪退（Forward+ `6,907 ms` / GL Compat `5,594 ms`）、全景硬件巡检均帧 **`204.68 FPS`**（整体 P95 **`6.33 ms`**，`all_sections_verified=true`）与 ZIP CRC/SHA256 全通过。

---

## [v0.10.0_dev2] - 2026-11-30

**全新第三大副本「鲸塘中心小学 · Jingtang Primary School」（`SEC-01B` · 机密模式独占）与 4 阶段巨型女性机甲首领「天空圣斗士」实机整改全量验收版**：
- **鲸塘镇校前街八间县镇商铺 + 暖橘小瓷砖校园建筑群 + 独立按需加载二楼教室空间（`tools/generate_v010_jingtang_textures.py`、`tools/build_v010_jingtang_campus.py` → `v010_jingtang_campus.glb` + `v010_jingtang_classroom.glb`、`jingtang_layout.gd`、`jingtang_world.gd`、`jingtang_classroom_interior.gd`）**：
  - 彻底取代校门外空旷草坪，构建可步行 **鲸塘镇校前街**（沥青马路、斑马线、减速带、路灯、`前方学校 减速慢行` 路牌、电动车及对面一间挨一间的 8 间双层中国县镇商铺：**文博书店、鲸塘便民超市、老周五金水暖店、菜鸟驿站、阿香早餐包子铺、康泰大药房、新时尚理发店、诚心修车行**）及四周县城居民楼；
  - 现代非江南校门正对升旗台与 **四层暖橘色小块瓷砖主教学楼**——一楼改造为宽敞校训荣誉墙大厅与左右实心楼梯间（移除共面地板彻底根治白闪/Z-fighting），走进楼梯间按 `[F]` 打开楼层面板进入 **独立空间（`Y = 90m`）动态按需加载的二楼五年级（1）班教室**（入室自动暂停室外战斗，从前门按 `[F]` 下楼安全返回并卸载释放资源）；
  - 3D 战区沙盘开放 `SEC-01B // 鲸塘中心小学（机密独占）`，主菜单部署台与规则层严格锁定 **仅机密模式（20 分钟）**、隐藏并拦截普通模式与自由靶场。
- **5 位脚底零浮点地骨骼 NPC（真实大人 vs 五年级身高差）+ 「校园七星任务链」与 `[J]` 手账 + 机密高机动雾隐窃贼 AI（`tools/build_v010_jingtang_npcs.py`、`chalkboard_ui.gd`、`jingtang_events.gd`、`combat.gd`、`word_soldier.gd`）**：
  - 剥离 glTF 隐藏 `Icosphere` 骨骼辅助体并经 Blender 重导校验 + Godot 运行期贴地修正，全部 5 位校园骨骼 NPC 实测脚底离地仅 `0.032–0.052m`（零浮空），并拉开真实身高差：**韩老师（1.74m）**、**门卫张大叔（1.72m）** 显著高于佩戴红领巾的五年级同学 **班长小林（1.34m）**、**课代表小美（1.32m）** 与 **体委阿明（1.36m）**；
  - 拓展为完整 **「校园七星任务链」**（`★1` 张大叔校前街/大厅失物招领、`★2` 二楼教室小林黑板三关互动、`★3` 二楼教室小美 5 题纯听力闪电战、`★4` 西操场阿明 60 秒单词射击赛、`★5` 东篮球场/后院西实验楼/后院东器材室 3 处机密雾隐窃贼伏击战、`★6` 校前街与校园 4 处线索拼写探索、`★7` 韩老师「天空圣斗士」终极副本），随时按 `[J]` 查阅手账，每完成 1 星即叠加首领战护盾与备弹祝福；
  - 机密雾隐窃贼换装校园现代掩体并升级高机动战术 AI（`aggro = 24m`、`pursuit = 76m`、`+6.5m` 机密有效射程、`1.26×` 移速、短掩体停留 + 主动斜向包抄与移动压制火力），彻底根治站桩当靶子问题。
- **4 阶段锁血高挑战巨型女性机甲首领「天空圣斗士」+ 独立结界封锁防干扰 + 3 套全屏演示大招（`tools/build_v010_sky_saintess.py` → `v010_boss_sky_saintess.glb`、`game/assets/portraits/sky_saintess.png`、`sky_saintess_boss.gd`、`combat.gd`、`word_soldier.gd`）**：
  - 零成本方案 M1 初稿建模 4.8m（局内 6.0m）珍珠银金女性机甲「天空圣斗士」（双环金光轮 + 6 只独立骨骼发光能量翼 + 天空圣枪 + 7 段骨骼动画 + 1:1 Cycles 影棚立绘）；
  - **独立副本结界 100% 隔离室外雾隐帮**：进入天空圣斗士大副本（及阿明操场射击赛/二楼独立教室）时自动调用 `combat.set_event_isolation(true)` 隐藏并彻底冻结全部室外雾隐小队、清除外部预警弹幕与冲突提示条、隐藏操场射击赛靶架，并升起半透明全息封锁光幕，彻底根治操场外雾隐士兵干扰副本问题；同步修正 `[X]` 重听英文 / `[R]` 正常换弹按键一致路由；
  - 实装 **高挑战 4 阶段强制锁血递进机制（4,800 HP：4800→3600→2400→1200→0）**：词盾未破前射身体 0 伤害反弹（每连破 2 盾开启 4 发星核暴击窗口）、误击错盾 -20 反噬且加速旋转、每题倒计时压力、二阶段双轮安全穹顶（第 2 轮纯听音无中文）、三阶段真·纵横紫色激光矩阵 + 4 选 1 句型填空无人机、四阶段 6 连高速星坠词盾 + 5 大 3D 动作招式（双/三叉圣枪横扫、需 `[Space]` 跳起跃过的天穹裂地光环、点名圣羽流星、星环激光网与空中位移）与 **3 套全屏演示动画大招**，击败后绽放 28 束彩色烟花、掉落 7 阶大红「天空圣斗士·黄金圣翼徽章」（1,280 币）并解除结界开启校门撤离。
- **全量回归、双后端实拍目检与同步五层验收**：11 套源码自动化回归 **816 / 816 零失败**（含 `jingtang.gd 58/58`、`slice.gd 235/235`、`navigation.gd 15/15`）；Forward+ & GL Compatibility 双后端漫游及新版天穹圣殿实拍逐张目检通过；Windows 独立包 `59/59` PCK 核验 + 独立 PCK 实跑 `jingtang.gd 58/58`（`YanshanBase.pck 227.04 MiB`、`ZIP 260.67 MiB`）、双后端同步启动零闪退与 ZIP CRC/SHA256 全通过。
---

## [v0.10.0_dev1] - 2026-11-29

**`V0.10.0` 新内容大版本首版** —— 按「模型先行、以模定画、依形写史」零成本交付 **2 位全新可操作 68 骨 24 动捕游侠（苏青禾 / 竹影）** 与 **烟山江南风物与生态升级**（游侠林听风暂缓，下一步正式规划启动全新校园副本「鲸塘中心小学」）：
- **游侠 02「苏青禾 · 悬壶游侠」实装出战（`tools/build_v010_rangers_mocap.py` → `game/assets/slice/player_qinghe.glb`、`rangers.gd`、`player_body.gd`、`weapon.gd`、`player.gd`、`wildlife.gd`）**：
  - 完整 68 骨标准 Mixamo 骨架 + 24 段真实动捕、高盘发髻与翠青发带刚性锁头、1P/3P 双锁分体与防穿帮封口，1P 手臂实时换装米白翠青袖口；
  - 实装专属 `[V]` 技能 **「青囊脉冲」**（35s CD：瞬回 `+40` 生命与 `+35` 护盾、立刻装满当前弹匣、激活 `6s 1.75×` 快速换弹增益及翠青能量波特效）与被动 **「本草通识」**（应急医疗包与烟山奇植额外 `+35%` 回复）；累计 600 烟山名望自动解锁，同步支持设置试玩快捷开关。
- **游侠 03「竹影 · 踏雾潜行者」实装出战 + 1:1 影棚立绘与小传同步（`game/assets/slice/player_zhuying.glb`、`game/assets/portraits/zhuying.png`、`cave_warden.gd`、`lore_codex_ui.gd`）**：
  - 948k 高模减面至 `16,116` 三角面并合规改绘哑光炭黑罗纹机能压缩内搭遮蔽腰腹（100% 小学适龄），拟合 68 骨 Mixamo 骨架 + 24 段真实动捕并经拓扑连通清权彻底根治高马尾拉丝与臂拉撕裂；同步由实机 3D 模型 Cycles 直出 `512×640` 1:1 官方立绘并更新角色小传档案 I；
  - 实装专属 `[V]` 技能 **「竹影轻身」**（32s CD：`5.5s` 完全无声 + `+28%` 移速，立即平息古洞循音石卫声纹并将近身感知圈压制至 `2.2m`）与被动 **「林下潜踪」**（常态降噪 `55%`、石卫近身感应缩至 `4.6m`）；累计 900 名望自动解锁，支持设置试玩快捷开关。
- **主菜单出战编队栏 & 营地联络官双通道实时切角（`main.gd`、`rangers.gd`、`hud_widgets.gd`、`rules.gd`）**：
  - 主菜单部署台上方新增枪钢机械风 **「游侠出战编队栏」**（`⚡ 少羽` / `🌿 苏青禾` / `🗡 竹影`），`⚙ 设置` 新增 **「游侠试玩快捷开关」**（不影响角色小传与人物小记的严格名望门控），营地「陈向导」面板同步切角；局内 3D 模型、1P 手臂、右下 `[V]` 技能槽主色与左下实时增益倒计时无缝联动；林听风保持 `available: false` 暂缓排期。
- **烟山江南场景与生态风物升级（`tools/build_v010_yanshan_props.py` → `game/assets/slice/v010_yanshan_props.glb`、`slice_world.gd`、`wildlife.gd`）**：
  - 全图 18 座路标青石灯升级为苔石高清石灯（`lantern_stone_tall`），营地/古桥/望稻亭/东岭茶亭/竹阵洞口增设 **8 座樟木挑檐路灯**（`lantern_wood_post`）与 **6 座庭院低石灯**（`lantern_garden_low`），均配实心碰撞且避让主干道与台阶；
  - 可采摘幽兰奇植与溪谷花丛升级为史密森尼 CC0 高精度兰花标本（`flora_angraecum_orchid`）；山脚营地工作台新增 Poly Haven CC0 野战短刀陈设（`blade_fish_knife`）；经 `dedup_glb_textures.py` 复用共享 PBR 贴图与纯 Python 剥离 Blender 5.3 JPEG `APP2` ICC 标记，全工程 851 项资产导入零报错。
- **全量回归、双后端目检与同步五层验收**：7 套源码自动化回归 **710 / 710 零失败**（`movement 57/57`、`slice 235/235` 覆盖全部新游侠与新风物断言）；Forward+ & GL Compatibility 双后端 Pass 1→Pass 2 22 张实拍零缺陷通过；Windows 独立包 `56/56` PCK 核验（`YanshanBase.pck 212.40 MiB`、`ZIP 246.27 MiB`）、GL Compat 主菜单就绪 **`5,263 ms`**、全 4 段 7 场景巡检 `all_sections_verified=true`（P95 均 `< 12.4 ms`）、Forward+ 3× 同步启动 `3/3` 零闪退与 ZIP CRC/SHA256 全通过。

---

## [v0.9.9.7] - 2026-11-28

**V0.9 最终收官封板版** —— 补齐「幸运 13 词 · 单次解锁复习上限」并完成 V0.9 项目状态总结与新阶段交接基线：
- **「幸运 13 词」单次解锁复习上限（`game/scripts/rules.gd`、`main.gd`、`cipher_terminal.gd`）**：
  - 新增 `Rules.DAILY_REVIEW_UNLOCK_CAP = 13` 与 `review_unlock_remaining()` / `record_review_unlock_progress()` / `reset_review_unlock_cycle()`：当玩家间隔多日（如一周）回归面对 100+ SRS 到期积压词时，每次解锁行动**最多只需复习 13 个单词**（优先错词与最早到期词），通过即刻解锁全部行动模式；
  - 中途关闭复习弹窗保留已过题数（如完成 6/13 后退出，再开仅需补齐剩余 7 题）；未复习的其余积压词完好保留在 SRS 队列中，于实战抽词与后续解锁分批温和巩固，解锁后侧边栏仍支持自愿点击「可选续练」（每次至多 13 题）；完成一局真实行动（答过题/撤离/满 30 秒）后开启新一轮上限 13 词周期，避免误点即退误触发。
- **V0.9 最终交接与路线图收口**：新增 [docs/V0.9-当前项目状态总结.md](docs/V0.9-当前项目状态总结.md) 并更新 [docs/游戏发展路线图.md](docs/游戏发展路线图.md) 正式封板 V0.9、指向 `v0.10.0`。
- **全量回归与同步五层成品验收**：6 套核心源码回归 **649 / 649 零失败**（含 `learning.gd` 68/68 新增 4 项 110 词积压上限 13 词断言）；独立包 `54/54` PCK 核验（`YanshanBase.pck 218.20 MiB`、`ZIP 252.10 MiB`）、GL Compat 主菜单就绪 `5,987 ms` 与全 4 段 7 场景巡检 `all_sections_verified=true`、Forward+ 3× 启动零闪退与 ZIP CRC/SHA256 全通过。

---

## [v0.9.9.6] - 2026-11-28

**`v0.9` 质量收口正式封板** —— 集成全部 `v0.9.9.6_dev1–dev3` 内容，并彻底清零路线图阶段 C 最后 5 项工程/性能/存档治理任务（零遗留顺延至 `v0.10.0`）：
- **全量 GLB 重复贴图去重与 PCK/ZIP 巨幅瘦身（`tools/dedup_glb_textures.py` → `game/assets/shared_pbr/`）**：
  - 将跨 23 个 `.glb` 资产重复内嵌的 PBR 贴图抽离为标准 glTF 2.0 相对外部 URI（指向 `assets/shared_pbr/` 30 张共享图与既有 `assets/pbr_v097/`），并压实未引用二进制 `bufferView` 与清理冗余提取图；
  - 实测 `.godot/imported/` 由 `319.44 MiB` 降至 **`216.42 MiB`（`-103.02 MiB`）**，重复 `.ctex` 浪费由 `67.21 MiB`（53 组）降至 **`0.68 MiB`（消除 99.0%）**；独立包 `YanshanBase.pck` 由 `316.48 MiB` 瘦身至 **`218.20 MiB`（`-98.28 MiB / -31.1%`）**，Windows 压缩包由 `349.77 MiB` 降至 **`252.09 MiB`（`-97.68 MiB / -27.9%`）**；Forward+ 与 GL Compatibility 双后端实机目检 100% 画质零退化。
- **冷启动加速与首进战区卡顿尖峰根治（`game/scripts/main.gd`、`combat.gd`、`prologue.gd`、`wildlife.gd`）**：
  - 主菜单遮罩期间通过 `_sync_menu_world_rendering()` 自动暂停隐藏主世界 3D 渲染管线（右侧 3D 沙盘由独立 `SubViewport` 流畅绘制不受影响），并延后初始化序章 3D 道具（含 `v072_collectibles` 青瓷加载）与阿萨拉 28 只荒漠生灵直至实际进章/切图；冷启动主菜单就绪耗时（`startup_menu_frame_ms`）由 `12,457 ms` 锐减至 **`5,586 ms`（`-55.2%`，稳居 `≤ 8s` 红线内）**，首帧隐藏主世界停顿由 `+6,403 ms` 压至 **`+51 ms`**；
  - 新增 `combat.prewarm_combat_shaders()` 在各战区首次部署首 3 帧静默预热敌军/首领骨骼模型、词盾与战斗特效着色器，使烟山首营首进尖峰由 `736.89 ms` 骤降至 **`10.59 ms`（压低 70×）**、B 区首领首进尖峰由 `79.99 ms` 骤降至 **`7.17 ms`（压低 11×）**。
- **升级前安全备份防覆盖 & 3 独立本地存档槽位（`game/scripts/main.gd`、`rules.gd`）**：
  - 加固 `_backup_pre_upgrade_profile()` 写盘错误检查与逐字节回读校验并返回布尔值；若备份失败立即中止升级覆写、进入只读保护并在主菜单显著提示，确保历史旧档零覆盖风险；
  - 交付 **3 个完全独立的本地存档槽位**（槽位 1 直接兼容全部历史 `profile-v070.json` 旧档，槽位 2/3 独立保存于 `profile-slot2.json` / `profile-slot3.json`，当前激活槽位持久化于 `save-slots-meta.json`），在左栏遥测区新增快捷「存档槽 ▾」微标并在 ⚙ 设置面板底部提供直观的 3 槽位切换卡（行动进行中自动锁定防误切）。
- **阿萨拉高负载性能巡检、本地运行遥测、核显一键复测工具与透明资产边界（`performance_tour.gd`、`release_playtest.py`、`game/THIRD_PARTY.txt`）**：
  - `performance_tour.gd` 扩展第 4 段「阿萨拉三景高负载扫描」（零号大坝全景 `164.81 FPS` / 巴克什集市战斗 `132.23 FPS` / 行政堡垒首领战 `167.94 FPS`，P95 均 `< 10 ms`）；
  - 存档新增轻量本地运行遥测 `session_telemetry`（最近 30 局耗时、求助次数、正确率与结束原因，100% 离线）；
  - 发行包与根目录新增一键 **`核显目标机复测.cmd`** 及 [docs/v0.9.9.6-5700G核显实测留白模板.md](docs/v0.9.9.6-5700G核显实测留白模板.md)；更新 `game/THIRD_PARTY.txt` 顶部明确区分开源可分发核心（Tier A）与家庭非商用试玩资产及 CC0 回退替换清单（Tier B）。
- **全量回归与同步五层成品验收**：6 套核心源码回归 **645 / 645 零失败**；独立包 `54/54` PCK 核验（含 30 张 `shared_pbr` 与 97 处去重 GLB 材质槽）、GL Compat 冷/热启动 `7,231 / 6,081 ms`、GL Compat 全 4 段 7 场景巡检 `all_sections_verified=true`、Forward+ 3 次冷启动 `3/3` 零闪退与 ZIP CRC/SHA256 核验全通过。

---

## [v0.9.9.6_dev3] - 2026-11-28

交付 **「烟霞古洞地面落地/石壁阴刻先人壁画/洞口零穿模封边/外围山体与远景柔化 · 首领战零重复词池与护卫词牌降噪 · 敌军 4 阶段动态态度台词/40 条离线中文配音与第 4 阶段畏惧躲避 AI」**：
- **烟霞古洞四大实机场景问题根治 + 多机位视觉排雷（`tools/build_v0995_dev1_yanxia_cave.py` → `game/assets/slice/v0995_yanxia_grand_cave.glb`、`game/scripts/slice_world.gd`、`game/scripts/exploration.gd`、`game/scripts/cave_warden.gd`）**：
  - **古洞地面零浮空**：将洞口下方的室外地形下凹边界由 `z <= -93.1` 后移至 `z <= -95.2`，增筑平滑入土的青石门槛坡道与洞壁基础岩裙、启用洞内岩壁投射阴影，并将古洞循音石卫 6.0m 感知光环贴平地面；
  - **真正石壁阴刻先人遗迹**：彻底取消带白纸背景的矩形挂画石板，改以透明通道凿刻贴图 + 3D 浮雕法线 + 20×14 曲面逐点贴合，将《烟山耕读》（2:1）与《烟霞古洞志》（2:3）直接阴刻融入真实曲面石灰岩洞壁，空白处完全透出岩石本体，零画框、零白纸、零拼缝；
  - **洞口 100% 闭合密封**：重建与内喉严密焊接的四环闭合 3D 岩石拱门套、贴地喀斯特岩颊与贴紧崖面的「烟霞古洞」石匾（不再穿入洞顶），增设双侧岩颊与洞眉实心碰撞体（射线巡检 `flank_leaks=0, doorway_blocked=false`）；
  - **柔化外围突兀山体**：将 `22.8m` 陡峭烟霞山体柔化重塑为 `16.4m` 覆绿江南缓坡山岭（山坡竹木/蕨类重新 BVH 落地），同步缓和西/北围栏外原先突然隆起的 `+18~+25m` 秃丘为 `+6.8~+9.2m` 舒缓远景低丘；顺手柔化天窗乳白光柱并移开穿插寒潭的西北石柱。
- **首领战数学零重复词池 + 护卫词牌聚焦降噪（`game/scripts/combat.gd`、`game/scripts/word_soldier.gd`）**：
  - 全战区实装 `_build_unique_zone_words()` 统一分配所有普通兵、铁面词卫 2–3 盾、侦察蜂增援及玄铁词尊/军阀雷斯两轮 3–5 盾，数学杜绝首领与小兵单词重复；机密首领落场决战时自动隐藏周边护卫干扰词牌（击败首领后立即恢复），普通首领多盾聚焦时柔和淡出邻近护卫词牌。
- **敌军 4 阶段动态态度台词、40 条新离线中文语音与第 4 阶段畏惧退避 AI（`tools/build_cn_voice_pack.py`、`game/data/audio/cn_voice_manifest.json`、`game/scripts/combat.gd`、`word_soldier.gd`、`main.gd`）**：
  - 随本局击败数、命中率与连击表现动态经历 **1 趾高气昂 → 2 慎重 → 3 敬佩 → 4 畏惧退避** 4 个态度阶段并弹出 HUD 播报与语气字幕徽章；全 8 声线新增 40 条离线中文 `.ogg` 语音（总计 **106 条**，`2.54 MiB`）；
  - 第 4 阶段小兵在玩家靠近时主动后撤并优先抢占最远掩体、增加躲避时长（当前作答目标保留探头防卡关），**全部首领 100% 免疫畏惧**。
- **全量回归与独立包五层验收**：6 套核心源码回归 **635 / 635 全通过**（含 `combat 134/134` 新增零重复词池、4 阶段士气演进、小兵后撤与首领免疫断言）；Vulkan Forward+ & GL Compatibility 双后端 Pass 2 12 机位目检全通过；Windows 独立包 `53/53` PCK 核验、GL Compat 巡检均帧 **`191.63 FPS`**（古洞口 `149.93 FPS` / B 区 `164.18 FPS` / 望稻亭 `273.88 FPS`）、Forward+ 3 次冷启动 `3/3` 零闪退与 ZIP CRC/SHA256 核验全通过。

---

## [v0.9.9.6_dev2] - 2026-11-26

交付 **「烟霞古洞壁画/植被零浮空贴岩重构 · 古洞循音石卫近身 6.0m（约大厅 1/3 面积）感知圈 · 恢复开镜遇敌先发音且不误罚掌握率 · 全图物资与新版角色接地系统排雷」**：
- **烟霞古洞壁画、石匾、钟乳石、荧光藤与山外竹木全面贴岩落地（`tools/build_v0995_dev1_yanxia_cave.py` → `game/assets/slice/v0995_yanxia_grand_cave.glb`、`game/scripts/slice_world.gd`、`game/scripts/exploration.gd`）**：
  - 在 Blender 5.3 构建管线中为位移后的真实洞壁/山体建立精确 `BVHTree`，新增 `build_wall_embedded_panel()` 沿 5×3 表面采样精确对齐曲面法线并加建深嵌岩体 `2.1–2.4m` 的青石碑基，彻底消除西壁《烟山耕读》、东壁《烟霞古洞志》与洞口「烟霞古洞」石匾悬空问题；扩大角落荧光菌避让区并校准 `[F]` 交互点与照明点光；
  - 同步将洞内 36 根钟乳石、26 条垂挂荧光藤 BVH 嵌入洞顶岩面，并将山外 12 丛竹子与 16 簇蕨类精确落地（`-0.18~-0.22m`），内外零浮空。
- **古洞循音石卫新增 6.0m 近身震动感知圈（`game/scripts/cave_warden.gd`）**：
  - 新增半径 `6.0m` 的近身感知光环 `WardenProximityRing`（面积 `113.1 m²`，约占烟霞古洞内部大厅地面 `312.7–358.5 m²` 的 `1/3`），光环随状态由青蓝渐变至琥珀/赤红；
  - 即使全程 `[C]` 蹲伏或 `[Z]` 趴伏静步，踏入 `6.0m` 内即冻结静默脱搜并快速察觉（`≤2.8m` 瞬间惊动）进而展开搜捕与声波反击，彻底堵住“一路潜行零风险摸光古洞”的漏洞；退至 `6.0m` 外静步 `1.5s` 可安全脱战，投掷 `[G]` 烟雾弹可在 `3.5s` 内将近身感知圈压制收缩至 `2.4m`。
- **恢复开镜瞄准与遇敌自动先发音并分账保护词汇掌握率（`game/scripts/rules.gd`、`main.gd`、`combat.gd`、`prologue.gd`）**：
  - 将 `DEFAULT_SETTINGS["auto_speak_on_switch"]` 恢复默认为 `true`（同时对 `v0.9.9.4–v0.9.9.6_dev1` 存档执行一次性默认恢复迁移 `v0996_autospeak_restored`）；远距右键开镜预览、入营交战切题、交火中再次右键开镜（2.0s 防抖）与序章斥候切题均自动先播离线英文；
  - 新增 `audiovisual` 模态区分“默认音画同现自动播音”与“静音盲读模式下按 `[X]` 求助（`assisted_audio`）”，确保开启默认自动先发音时答对依然正常计入词汇掌握进度，不会被误判 `HINTED` 导致每日复测堆积；偏好无声盲测的玩家仍可在设置中关闭自动朗读。
- **举一反三全图系统排雷（`game/scripts/world_loot.gd`、`game/scripts/word_soldier.gd`）**：
  - 修复 3 处埋岩/错位物资点：古洞东厅 `loose_cave` 移出岩壁落回大厅东侧地面、碧泉暗箱 `nest_cave_shadow` 从洞喉移至大厅真实碧泉池畔、东坡茶岭 `nest_east_tea_terrace` 移出茶树丛（古洞内外贴地误差 `dy=+0.000`）；
  - 校准 `v0.9.9.6_dev1` 新增 3 套重装骨骼角色脚底接地偏移（哈夫克 `-0.11` / 铁面词卫 `-0.15` / 玄铁词尊 `-0.16`，全 8 类角色/首领实测脚底 `[-0.03, +0.03]`）及赛伊德（`head_y=2.08`）、玄铁词尊/雷斯（`head_y=2.95, hp_y=3.92`）受击框与血条高度。
- **全量回归与独立包五层验收**：`smoke` / `learning` / `economy` / `slice` / `ahsarah` / `combat (131/131)` + 全图无头接地巡检全部零失败；Pass 1→Pass 2 实机截屏目检通过；Windows 独立包 `52/52` PCK 核验、GL Compat 巡检均帧 **`187.33 FPS`**（古洞口 `146.83 FPS` / B 区 `162.16 FPS`）、Forward+ 3 次冷启动 `3/3` 零闪退与 ZIP CRC/SHA256 核验全通过。

---

## [v0.9.9.6_dev1] - 2026-11-26

交付 **「全阵营最后 6 位高精度 PBR 骨骼角色/首领全面换装 + 6 张 1:1 工作室匹配官方立绘」**（`v0.9.9.6` 收官封板第一阶段）：
- **烟山与阿萨拉全阵营 6 位旧低模角色/首领全面 PBR 骨骼化（`tools/build_v0996_dev1_armored_units.py`、`tools/build_v0996_dev1_ahsarah_humans.py`、`game/scripts/word_soldier.gd`）**：
  - **三位重装外骨骼单位（19 骨、`Idle_Aim / Walk_Patrol / Run_Advance`）**：哈夫克精锐特勤（`v0996_haavk_trooper.glb`，雪白陶瓷甲 + 炭黑内衬 + 青蓝面罩 + 脉冲步枪）、铁面词卫·雾隐先锋（`v0996_vanguard_boss.glb`，玄铁绯红狼首重甲 + 绯红面罩 + 六棱发光胸核 + 重机炮）、玄铁词尊·雾隐机关王（`v0996_skyfall_overlord.glb`，`3.68m` 黑曜鎏金巨像 + 豺狼角盔 + 旋转黄金齿轮法轮 `overlord_halo_ring` + 双臂黄金光刃）；
  - **三位阿萨拉沙漠真人单位（65 骨、`Idle_Aim / Walk_Patrol / Run_Advance`）**：阿萨拉卫队（`v0996_ahsarah_guard.glb`，沙色作战服 + 皮革弹药包 + 红白格纹阿拉伯头巾 + 俊朗五官与战术卡宾枪）、赤枭·赛伊德（`v0996_boss_saeed.glb`，深暗红织物连帽与可摆动披风 `saeed_cloak_pivot` + 炭黑防弹背心 + 古铜飞枭胸徽 + 黑色面罩 + 复合弩与 M249）、阿萨拉军阀·雷斯（`v0996_boss_reis.glb`，飞行员墨镜 + 藏青军官服/防弹背心 + 黑曜鎏金立体肩甲 + 左肩紧凑可旋转古董黄铜大喇叭留声机 `reis_gramophone` + S12K 重霰弹）；
  - 全部 6 份 GLB 强制输出经 `\x89PNG` 魔数强校验的无损 8-bit PNG 内嵌贴图与单一 `TEXCOORD_0`（`missing_uv0=0`、`IMAGE_ERRORS=0`），彻底杜绝 Godot 4.7.2 内嵌 JPEG 解码发白；实装 `_attach_skeletal_unit_rig()` 统一绑定真实面罩/胸核材质并隐藏阿萨拉常规士兵腹前多余胸核贴片，同时保留旧模型作为轻量化回退兼容。
- **角色小传 6 张官方立绘 1:1 工作室同步换新（`tools/compose_v0996_dev1_portraits.py` → `game/assets/portraits/*.png`）**：
  - 由 6 位新版 3D 实体直接影棚渲染半身像并叠加各自阵营专属景深背景合成 `512×640` 官方档案立绘（`haavk_trooper` / `vanguard_boss` / `skyfall_overlord` / `ahsarah_guard` / `saeed_fiery_owl` / `reis_warlord`），实现全阵营 1:1 图鉴与实机高度统一。
- **全量验证与四层成品验收**：`smoke` + `slice (230/0)` + `ahsarah (109/0)` + `combat (129/0)` 全部零失败；Forward+（Vulkan）与 GL Compatibility（OpenGL 3.3）双后端 16 张实机截屏零错误目检通过；Windows 独立包 `51/51` PCK 核验、GL Compat 巡检均帧 `160.72 FPS`（古洞口 `129.91 FPS` / B 区 `141.23 FPS`）及 Forward+ 3 次冷启动 `3/3` 零闪退全部通过。

---

## [v0.9.9.5_dev2] - 2026-11-26

交付 **「未改动高精度原数模营地联络官『陈向导』+ 1:1 匹配官方立绘与角色小传同步」**：
- **营地联络官「陈向导」换装未改动高精度原数模（`tools/build_v0995_dev2_chen_guide.py` → `game/assets/slice/npc_chen_guide.glb`）**：
  - 彻底弃用手工微雕头模与衣甲，完整保留原数模五官、眼神、偏分短发、深蓝战术执勤服、炭灰防弹背心、肩挂无线对讲机、露指手套、腰带、护膝与作战靴（`87,772` 面、`14` 网格、`1.84m` 严密贴地、单一 `TEXCOORD_0`、`missing_uv0=0`）；
  - 全部 10 张贴图转换为 1024px/512px 无损 PNG（Godot 导入 `IMAGE_ERRORS=0`），头发与眉睫强制输出 `alphaMode=MASK` 深度写入消除双后端透明穿帮；将眼球/眉睫/头发/牙齿 100% 刚性绑定至 `Head`（修复 Auto-Rig Pro 面部微骨权重落入 `Hips` 导致的动画偏移），重映射至精简 19 骨解剖骨架并烘焙自然松弛营地站姿循环动画 `Idle_Camp`；普通行动山脚营地与序章「烟山初行」同步统一生效。
- **角色小传官方立绘 1:1 重制与文案同步（`game/assets/portraits/chen_guide.png`、`game/scripts/lore_codex_ui.gd`）**：
  - 直接由新版 3D 陈向导实体在 Blender 5.3 EEVEE 三点晨光影棚渲染半身前景，与江南山野营地虚化景深背景合成为 `512×640` 官方立绘，实现实机 3D 模型与图鉴立绘 1:1 完全一致，并同步更新「档案 I · 烟山活地图」着装描述及 `game/THIRD_PARTY.txt` 非商用试玩来源说明。
- **彻底修复中文 Windows 环境下 Forward+ 启动界面偶发 `0xc0000374` 闪退热修（`game/project.godot`、`game/tests/smoke.gd`、`tools/verify_packaged.gd`）**：
  - 通过 Windows 崩溃转储定位根因：Godot `4.7.2` Windows 官方构建的 `glslang` 在中文区域设置（`CP936`）下由 `WorkerThreadPool` 多线程并发编译新着色器时，会并发调用非线程安全的 `msvcrt!setlocale` 引发堆破坏（`0xc0000374`）；
  - 在 `game/project.godot` 显式锁定 `[threading] worker_pool/max_threads=1` 串行化后台着色器编译，并加入 `smoke.gd` 与 `verify_packaged.gd` 防回归断言；修复后经 28 次 Forward+ 启动压测（15 次源码 Vulkan + 5 次源码 D3D12 + 5 次成品裸 Forward+ 冷启动 + 3 次模拟真实双击无参启动）**28/28 零闪退**，同时 GL Compatibility 巡检总均帧由 `171.02 FPS` 提升至 `192.02 FPS`、首入尖峰由 `685 ms` 降至 `130 ms`。

---

## [v0.9.9.5_dev1] - 2026-11-25

交付 **「65 骨《我的世界》还原风『循声守卫』v2 + 1:1 官方立绘 · 3.5 倍山腹巨窟重构『烟霞古洞』（藏于整座覆竹山峰内部 / 窄口渐阔大殿 / 洞顶天窗与一线天 / 洞壁荧光植物）」**：
- **65 骨《我的世界》还原风「古洞循音石卫」v2 实装 + 1:1 官方立绘统一（`tools/build_v0995_dev1_cave_warden.py` → `game/assets/slice/v098_cave_warden.glb`、`cave_warden.gd`、`game/assets/portraits/cave_warden.png`）**：
  - 清除源模型游离辅助球体，归一化骨架至 `2.86m` 威压身高、轻量化至 `22,358` 面并保留单一 `UVMap`（`missing_uv0=0`）与全部 65 根 `mixamorig:*` 骨骼权重，4 张 PBR 贴图（Color/Normal/Metallic-Roughness/Emissive）转为 1024px 无损 PNG（Godot 导入 `IMAGE_ERRORS=0`）；
  - 烘焙并接入 7 套骨骼动画（`Idle_Patrol` 巡哨待机、`Walk_Stalk` 沉重潜步、`Listen_Sniff` 停步倾听、`Guard_X` 双臂紧交叉护核、`Exposed_Stagger` 破防仰吼露核、`Rush_Charge` 盲冲蓄力与 `Sonic_Roar` 声波怒嚎），`Mat_Warden_PBR` 通过 `EMISSION_OP_MULTIPLY` 精准联动发光骨肋魂核、幽匿微光斑点与青光耳角触须，隐藏旧版悬浮球体并校准 `0.30m` 胸核与双臂护核判定区；
  - 同步重绘 `512×640` 角色小传官方立绘 `cave_warden.png`，实现模型与图鉴 1:1 一致。
- **3.5 倍山腹巨窟彻底重构「烟霞古洞」（`tools/build_v0995_dev1_yanxia_cave.py` → `game/assets/slice/v0995_yanxia_grand_cave.glb`、`layout.gd`、`slice_world.gd`、`exploration.gd`）**：
  - **真正藏于山体内部**：新建 `48m × 56m × 22.5m` 覆竹青苔草坡山峰（`Cave_Exterior_Mountain`，`-4.5m` 外缘深裙无缝衔接地形与竹石阵），将整条古洞 100% 包裹于山腹之中，外部仅留正对「迷踪竹石阵」前庭的自然山崖洞口与高悬「烟霞古洞」石匾；
  - **3.5 倍纵深与“先窄后阔”洞天格局（全长 `41.3m`）**：窄口曲喉（宽 `4.0–5.4m`、高 `4.1–5.0m`）→ 展宽天窗中廊（宽 `6.3–13.0m`、高 `8.5m`，含洞顶空窗天光、《烟山耕读》西壁岩画与《烟霞古洞志》东壁题志）→ 豁然开朗的宏阔地下大殿（宽 `23.6m × 深 18.5m × 高 12.9m`，矗立 4 根喀斯特石柱掩体、西北荧光寒潭与先民茶灶、东侧高台三级密码石匣，全面适配新循声守卫 6 点大殿巡逻与 13.5m 盲冲赛道）→ 最深处「一线天」狭缝天光与次元石壁；
  - **洞壁荧光植物生态与无缝 PBR 岩壁**：沿洞壁、天窗岩缘、石柱基部与寒潭周缘生长发光蓝青/翡翠菌群、垂坠金青浆果荧光藤与幽荧苔藓蕨类（`Cave_Glow_Flora`），配合 6 盏距离淡出无影点光与无缝 Poly Haven CC0 岩壁/苔岩/草石 PBR 贴图及双面实心 `ConcavePolygonShape3D` 碰撞，实现 100% 密闭幽深且层次丰富的地下洞天（洞口实测 `145.82 FPS`）。

---

## [v0.9.9.5] - 2026-11-25

交付 **「多目标词牌防遮挡与沙漠强对比 · 陈向导中年精雕/雾隐斗笠兵与官方立绘 1:1 统一/古洞循音石卫雕塑体量与分级发光 · 烟山营地至望稻亭光影与标签收束」**（`v0.9` 品质收官闭环第二阶段）：
- **多目标头顶词牌屏幕空间防遮挡与高对比沙漠读词（`game/scripts/combat.gd`、`word_soldier.gd`）**：
  - 新增 `resolve_overhead_tag_overlaps()`，按相机投影将当前提示目标锚定基位，屏幕空间相交的重叠邻近长词牌（如 `Mid-Autumn Festival` / `Spring Festival` / `Christmas Eve`）按精细阶梯平滑纵向抬升（上限 `3.8m`）并渲染阵营色半透明垂直归属引线，侧移错开后自动回落；
  - 加深头顶暗钢玻璃底板（`alpha=0.93`）与粗体文字外描边（`outline_size=6`），并压稳胸甲词核发光强度防止 GL Compatibility 泛白，确保在阿萨拉亮沙日光与烟山强光下均清晰锐利。
- **陈向导中年重塑与零缺 UV 精修（`tools/build_v0995_characters.py` → `game/assets/slice/npc_chen_guide.glb`）**：
  - 彻底告别复用少年头模的做法，重雕符合 `chen_guide.png` 气质的中年山地向导宽厚头肩比例、512px 手绘皱纹/下巴胡茬 UV 与深褐沉稳眼神；配备服帖背梳灰黑短发与银鬓（`Chen_VeteranHair`，无奇异帽、零悬空发片）、自然褶皱橄榄绿风衣（彻底清除外部底模全部徽章）、金黄围巾、双筒望远镜、肩挂对讲机与黄铜口哨，绑定 Mixamo `Idle_Camp`，全 14 组图元 `missing_uv=0`；序章与普通行动同步生效。
- **雾隐斗笠兵精雕升级 + 官方立绘 1:1 重绘统一（`tools/build_v0995_characters.py` → `v097_mistbound_assault.glb` / `sniper.glb` + `game/assets/portraits/mistbound_soldier.png`）**：
  - 保留极具江南辨识度的青绿编织斗笠（`Mistbound_BambooHat`），依托褶皱战术步兵底模与腰挂弹匣包（彻底抹除原底模徽章），重构贴头编织斗笠、内凹发光青/赤弯弧目镜、贴身胸甲与肩甲、统一哑光枪钢步枪（狙击型配消音器与高倍镜）及 3 套 Mixamo 战术持枪动捕（`Idle_Aim`/`Walk_Patrol`/`Run_Advance`），全部 15/16 组图元 `missing_uv=0`；
  - 严格对照精修 3D 造型重绘并换装角色小传官方立绘 `mistbound_soldier.png`（`512×640`），彻底结束“图鉴装甲盔 vs 实机绿斗笠”的身份割裂。
- **古洞循音石卫雕塑体量、统一 UV 与玩法驱动分级发光（`tools/build_v098_cave_warden.py`、`cave_warden.gd`）**：
  - 放大头部占比（`1.22×`）、加粗双腿（`+26%`），新增咬合式石雕锁骨桥、护腰束带与深色玄武岩肩/髋关节球，彻底消除巡哨、X 护核与盲冲转动时的关节断层；
  - 统一分件合并前的 `UVMap` 通道（解决部分新增胸甲/腿部石块出现双 UV 通道呈平涂褐色的问题，全 19 组图元仅含 `TEXCOORD_0`、`missing_uv=0`）；
  - 实装玩法驱动分级发光（`sync_emission_hierarchy()`）：常态巡哨与格挡时压低符文与晶核发光突出风化砂岩雕刻肌理，仅在破防露核、盲冲蓄力与声波束预警时刻爆发醒目强光（严格匹配 `Rune`/`DiamondCore` 材质不误照石甲）。
- **烟山营地 → 望稻亭光影和谐化与战斗地标去干扰（`game/scripts/slice_world.gd`、`combat.gd`）**：
  - 收束草地饱和度、树冠反差与 GL Compatibility 亮部伽马（`pow(..., 0.95)`），拉近 Forward+ 与 GL Compatibility 画面一致性，让 3P 越肩视角下的角色剪影与望稻亭远景层次更清晰；
  - 全部 44 处非急迫世界地标标签加入按距离平滑淡出（`VISIBILITY_RANGE_FADE_SELF`），并在进入敌营交火时自动隐匿非战斗地标标签（`set_combat_label_declutter`），脱战后自动恢复。

---

## [v0.9.9.4] - 2026-11-25

交付 **「序章第一印象与正式模型统一 · 新档首屏与通关动线闭环 · 学习计账纠偏（助听分账 + 剧情线索题解耦）· 双后端真机验收升级」**（`v0.9` 品质收官闭环第一阶段）：
- **彻底移除序章低模占位体，与正式行动 100% 统一外观（`game/scripts/prologue.gd`）**：
  - 删除序章手搓球头/锥帽/圆柱躯干/方灯陈向导与灰蓝箱体斥候、旧式大白词牌；序章陈向导改接正式骨骼 PBR `npc_chen_guide.glb`（含 `Idle_Camp` 与实体碰撞体），3 名东岭斥候改接正式 `v097_mistbound_assault.glb`、内嵌胸口词核与头顶紧凑半透明暗钢全息词牌（支持射击词牌或躯干命中），保留温和序章节奏与交互。
- **新档首屏一键直达序章 + 通关无缝转部署（`game/scripts/main.gd`、`prologue.gd`、`rules.gd`）**：
  - 干净新档（`prologue_completed == false && runs == 0`）打开主菜单自动聚焦「00 // 剧情模式」并高亮一键「▶ 启动序章：烟山初行」；老玩家自动记忆上次所选战区（`last_nav_tab`）；
  - 序章返营交付后自动切回「烟山基地」并直接在结算面板亮出「▶ 部署：普通行动」（若有到期复习则同步提示先点按完成今日复习），同时在剧情页签补充「直接部署烟山普通行动」快捷入口。
- **根治两处学习效果高估 Bug 并强化低音量英中混音优先压低（`rules.gd`、`learning_store.gd`、`main.gd`、`combat.gd`、`prologue.gd`）**：
  - **认词与助听严格分账**：正式战斗认词默认关闭未答前自动播报（改为答对后自动朗读强化发音，旧档升级一次性迁移至 `false`）；若玩家主动开启换词自动播音或按 `[X]` 听读音，且语音音量 `> 0`，则统一走 `trigger_question_audio()` 严格置位助听标记并归入 `mod_assisted_audio`（不计入独立掌握度与 SRS 晋级）；若英语音量为 `0%`（静音），不播音亦不误罚独立答对；
  - **序章望稻亭青瓷线索题解耦与选项随机化**：新增 `LearningStore.record_story_clue()` 将 `prologue-wangdao-clue` 独立记录为 `mod_story_clue`（不污染听力掌握率与 SRS 复测池，并清理旧档可能残留的该 ID），同时以 Fisher-Yates 随机洗牌选项彻底消除正确答案恒为 `A`；
  - 强化 `speak_english()` 与 `play_cn_voice()` 在低音量下的相对分贝压低（英文朗读始终比重叠中文敌军语音高至少 `12 dB`）。
- **验收规范升级与双后端真机核验（`game/tests/capture_v0994.gd`、`learning.gd`、`slice.gd`、`combat.gd`）**：
  - 新增 4 态播音/静音单测、洗牌校验、新档首屏/序章模型/通关转部署单测（全量 10 套源码回归 **713 PASS / 0 FAIL**），并实拍 Forward+ 与 GL Compatibility 双后端同机位少羽正脸与默认 3P 越肩背影及隔离新档首屏/序章/普通行动对照图。

---

## [v0.9.9.3] - 2026-11-25

交付 **「主角『游侠·少羽』1P/3P 彻底统一 · 24 套标准 Mixamo 真实动捕全面换绑（持枪/握刀/蹲伏/俯卧零扭曲）」**，彻底根治 `v0.9.9.2` 实机试玩反馈的全部动作与视角穿帮问题：
- **彻底根治第一人称（1P）低头露出手与半个身体，并实现 1P/3P 视觉统一（`tools/build_v0993_shaoyu_mocap.py` / `player_body.gd` / `weapon.gd`）**：
  - 修复 `v0.9.9.2` 按未缩放局部坐标切分网格导致胸挂/手臂/手掌误入 `Shaoyu_LowerLegs` 的严重 Bug；改用 **世界空间坐标 + 骨骼权重双锁切分**（严格仅允许 `UpperLeg/LowerLeg/Foot/Toe` 主导且低于腰线 `world_Z < 0.80m` 的面片进入下半身网格），并为 `Shaoyu_LowerLegs` 顶部切口构建**显式法线朝上三角扇实心封口**，1P 低头只见干爽实心工装裤、护膝与战靴（1P 卧倒自动隐去下半身防镜头穿切）；
  - 新增少羽专属深青黛防撕裂面料贴图 `game/assets/slice/arm_sleeve_shaoyu.jpg` 并校准 `fp_arms` 护腕与露指战术手套色调，令第一人称手臂与第三人称少羽外观 100% 视觉统一。
- **接入 24 套标准 65 骨 `mixamorig:*` 真实动作捕捉（Mocap）战术动作库（`tools/build_v0993_shaoyu_mocap.py` → `game/assets/slice/player_shaoyu.glb`）**：
  - 彻底告别旧版跨骨架手工近似动作导致的蹲伏扭脚、握刀飘肩与俯卧悬空：基于同源 65 骨标准 Mixamo 动捕资产（`Rifle_Idle_2`、`Rifle_Aiming_Idle`、`Firing_Rifle_4`、`Reloading_2`、`Walk_With_Rifle_3`、`Rifle_Run`、`Backwards_Rifle_Walk`、`Left/Right_Strafe_Walk`、`Idle_Crouching_Aiming`、`Crouch_Walking`、`Prone_Idle`、`Prone_Forward`、`Knife_Idle`、`Stabbing_2/3`、`Smash` 等），完整实施四肢/足部/脚趾全链 A-pose→T-pose 对齐、骨架 `1.76×` 缩放位移精确补偿、移动循环原地去漂移与全接地动作变形网格贴地校准（`min_vertex_z == 0.000m`）；
  - **第三人称精准双持步枪与真手握刀**：步枪采用“右掌握把 → 左掌护木”双掌向量 + `-9.1°` 握把-护木倾角补偿锁定，确保枪托稳抵右肩、右手紧握握把、左手稳托前护木；修复 `tactical_knife.glb` 刀身 `-X` 朝向偏移并将匕首刚性锁入右拳掌心、切刀自动斜背步枪；蹲姿呈现标准单膝战术跪瞄零扭脚，俯卧呈现胸腹/双肘/双腿 100% 贴地战术卧姿。

---

## [v0.9.9.2] - 2026-11-25

交付 **「主角『游侠·少羽』v2 精雕 PBR 角色全面换装 · 烟山写实林间雄鹿 20 骨骨骼动画替换」**：
- **主角「游侠·少羽」v2 全面换装（`tools/build_v0992_shaoyu_v2.py` → `game/assets/slice/player_shaoyu.glb`）**：
  - 彻底取代旧版拼装木偶式主角模型，导入精雕 PBR 少年游侠主模（`10,325` 三角面，`1024px` Color/Metallic-Roughness/Normal 贴图优化至 `3.58 MB`）：完整呈现精细五官、琥珀战术护目镜、单耳战术耳麦、层次短碎发、飘逸朱砂红围巾、青黛短袖夹克、MOLLE 胸挂、战术工装护膝长裤与越野战靴；
  - 将 65 根 Mixamo 标准骨架精准映射为 `player_body.gd` 命名体系并补全 `Root`、`Weapon_R`、`Weapon_Back` 与 4 节物理围巾骨 `Scarf_01..04`（共 `72` 骨）；按 `z = 0.845 / 0.27` 无缝拆分为 `Shaoyu_UpperBody`、`Shaoyu_LowerLegs`、`Shaoyu_LowerBoots` 三个蒙皮网格，兼顾 3P 完整英姿与 1P 第一人称低头纯净工装裤/战靴视野；
  - 基于世界空间 T-pose↔A-pose 对齐四元数重定向 + 骨架全局缩放补偿（`/ arm_scale`）+ 二遍世界偏移锁定，完整迁移全部 **24 套生产级骨骼动画**（含 8 向走跑冲刺、蹲伏、零拧巴贴地俯卧、起跳、换弹、双刀连斩、`[V]` 砸地重拳），实测右手紧握 YS-04 步枪握把、左手稳托前护木、俯卧贴地自然零沉陷。
- **烟山写实雄鹿全面取代旧版木偶小鹿（`tools/build_v0992_realistic_deer.py` → `game/assets/slice/wildlife/animal_deer.glb` / `wildlife.gd`）**：
  - 选用写实野生雄鹿 GLB 资产（原生内嵌 2048px 毛皮/鹿角 PBR 贴图），清理地面 80 面杂散无贴图碎片，精准旋转朝向 Godot `-Z`、四蹄 `Z = 0.000m` 贴地并校准至自然林间雄鹿 `1.54m` 鹿角尖高度，经贴图降采样压缩至 **`1.17 MB`**（较原包体缩减 ~89%）；
  - 按四肢/颈部/头角解剖切片手工拟合绑定 **20 骨** 四足骨骼（鹿角 100% 刚性锁头不变形、权重封顶 4 骨/顶点并清除无权重游离点），编排 `Idle`（林间警觉呼吸与轻缓环顾）、`Walk`（优雅四足对角漫步）、`Run`（受惊矫健跃奔）三套循环动画；
  - 更新 `wildlife.gd` 保留 `animal_deer` 原生写实 PBR 材质并校准缩放（`1.00`）与头顶英文标签高度（`1.72m`），覆盖烟山基地全部 8 只梅花鹿/林间雄鹿生态点位。

---

## [v0.9.9.1] - 2026-11-24

交付 **「烟山草地蹦跳野兔全量焕新 Judy Hopps 骨骼动画模型」**：
- **Blender 5.3 资产精修与 29 骨轻量化游戏骨骼重构（`tools/build_v0991_judy_rabbit.py` → `game/assets/slice/wildlife/animal_rabbit.glb`）**：
  - 将原 69.9 MB Blender 2.77 Cycles 高模（Blend Swap #83856，CC0 1.0 Fan Art 非商用）完整转换为 Godot 4.7 实时 PBR 资产（`2.74 MB`，`38,068` 三角面，耳尖总高 `0.96m`，朝向 Godot `-Z` 且脚底精准贴地 `z = 0.000m`）；
  - 全量替换 2.77 Cycles 节点为实时 `Principled BSDF`，解决 `Eye_COL` 透明眼白通道合成问题（呈现明亮眼白 + 闪亮紫眸 + 粉鼻 + 粉内耳 + 蓝警服 + 金属金蓝警徽 + 战术腰包）；
  - 通过 `DATA_TRANSFER` 无损将 `MeshDeform` 笼体权重转移至直接骨骼蒙皮、剔除非骨骼粒子组防止爪/护膝漂移，并将 306 根 Rigify 骨骼收敛为纯净 29 骨（含左右 4 节独立摆动兔耳与绒尾）；
  - 定制 3 套循环骨骼动画：`Idle`（警觉呼吸 + 兔耳灵动轻抖 + 环顾）、`Walk`（“蹦蹦跳跳”蓄力蹬地→腾空收膝→长耳后甩→缓冲落地循环）、`Run`（受惊疾奔大步飞跃）。
- **游戏生态适配（`game/scripts/wildlife.gd`）**：
  - 保留 `animal_rabbit.glb` 原生 PBR 金属/高光材质不被顶点色覆写；同步校准直立兔警官的交互碰撞体、头顶标签高度（`1.16m`）、坡面柔化俯仰（`×0.18`）与 `68m` 可见距离，覆盖烟山基地全部 11 只草地野兔。

---

## [v0.9.8] - 2026-11-24

交付 **「无遮挡紧凑全息词盾 + 嵌入式胸核 · 匕首逐刀真实扣血与飘字 · 立绘级精雕古洞循音石卫与全新盲猎 Boss 机制 · 去奇异帽精雕陈向导 · 8 大阵营/首领独立声线配音」**，全面落地试玩体验 5 项精细打磨反馈：

- **词盾视觉方案重构：头顶紧凑半透明全息词牌 + 胸甲发光嵌入词核（`game/scripts/word_soldier.gd`）**：
  - 彻底告别过去贴在胸前、面积巨大（`2.00m × 0.70m`）遮挡精雕兵团模型的纯白厚盾板；普通词兵与无人机全面升级为 **头顶悬停紧凑半透明暗钢全息词牌（`1.54m × 0.54m`，面积精简超 40%，带霓虹阵营发光细边框与高对比粗体白字粗描边，50m+ 远距及三词短语双行排布皆清晰锐利，360° 水平朝向玩家）+ 胸甲内嵌脉冲六棱晶核（`ChestWordCore`）**；
  - 人物全身、头盔弱点、五官目镜与手中步枪 100% 清晰可见；射击胸甲/躯干或头顶全息词牌均计为合法破盾命中（2 枪击毙），瞄准无遮挡头部依然一枪精准爆头秒杀；普通/机密首领多盾同步换装同款精炼半透明暗钢全息风。
- **近战匕首逐刀真实血条扣除与立体伤害反馈（`game/scripts/word_soldier.gd` / `game/scripts/combat.gd` / `game/scripts/cave_warden.gd`）**：
  - 根治普通词兵 `_refresh_hp_bar()` 仅按 `shield_layers` 渲染而忽略 `hp` 扣除的 Bug，现统一取 `min(hp/max_hp, shield_layers/max_shield_layers)` 实时缩短 3D 血条并按血量绿→琥珀→赤红渐变，同时在受伤后于血条下方显示实时 `HP XX/XX` 数值与上升红色立体飘字（`-18` / `-14` 等）及受击硬直；
  - 同步打通匕首对 **古洞循音石卫** 的近战劈砍判定（破盾露核期高额暴击扣血、护核期劈盾火星削甲并实时掉血）。
- **「古洞循音石卫」立绘级全身精雕重塑与盲猎 Boss 机制大革新（`tools/build_v098_cave_warden.py` / `game/scripts/cave_warden.gd` / `game/scripts/main.gd`）**：
  - **100% 贴合官方立绘重塑 3D 身形（`v098_cave_warden.glb`，`5,947` 面，6 关节可动）**：基于 Blender Studio CC0 英雄男性解剖底座缩放至 `2.58m` 宏伟雕像比例并经棱面凿刻 + Poly Haven CC0 实景砂岩/崖岩法线贴图烘焙，完整呈现立绘中的 **冷峻石雕人形五官 + 发光电青双眸与额间竖纹符印 + 宽厚砂岩胸腹肌理与电青能量脉络 + 胸口发光菱形蓝核 + 双前臂巨型棱面鸢形石雕塔盾 + 可迈步双腿**（告别旧版怪异鹿角石球块）；
  - **告别直来直去巡逻，新增 3 套高含金量盲猎博弈机制**（参考 *Minecraft Warden* 与 *RE4 Garrador*）：
    1. **6 点环洞折线巡哨 + 停步侧耳倾听窗**：不再呆板走直线，沿洞口/西侧石笋/内殿/东壁 6 点环巡，每至节点停步 `1.65s` 侧耳环扫并微开双盾暴露蓝核；
    2. **盲冲撞壁破防（`start_blind_rush`）**：中距离持续发声时蓄力亮起橙红冲锋通道并向声源高速盲冲，玩家横向闪避诱使其重撞洞壁，立刻震开双盾 **`2.6s` 黄金露核破防窗**；
    3. **岩壁弹响声源诱敌（`on_bullet_impact_sound`）+ 二阶段跳环冲击波**：朝远处洞壁/石柱开枪制造清脆回响波纹可引开盲眼石卫朝向、暴露侧翼与胸口蓝核；血量低于 `50%` 时触发二阶段可跳跃规避的「双盾裂地冲击波」（保留原有穿石声波束反蹲狙、落石红圈与机密主动声呐扫描）。
- **营地联络官「陈向导」立绘一致去帽精修（`tools/build_v097_characters_and_anims.py` → `npc_chen_guide.glb`）**：
  - 彻底移除旧版与头型不贴合的奇异宽檐帽与穿脸发球；严格对照官方立绘 `chen_guide.png` 重塑为 **无帽偏分背梳花白短发（炭灰底发 + 鬓角额前自然银丝层次贴合颅顶）+ 温暖日晒老练面庞与深邃双眸 + 橄榄绿风衣连帽领 + 规整折迭金褐围巾 + 胸前双筒望远镜 + 左肩对讲机 + 右肩黄铜口哨**。
- **8 大阵营 & 首领真正独立音色本地离线中文配音包（`tools/build_cn_voice_pack.py` → `66` 条 OGG）**：
  - 彻底告别旧版多角色声线雷同的问题，采用 **5 位不同中文神经配音底音 + 真实声道共振峰移调（`asetrate/atempo`）与专属空间声学滤波**，为全部 8 个角色组打造截然不同的专属声线（同步新增石卫 3 条盲冲/撞壁/诱敌新台词，共 `66` 条）：
    - **烟山雾隐词兵**：轻快利落青年山林斥候声线（`YunxiNeural` 高亮上移，`4601Hz` 频谱明亮）；
    - **阿萨拉卫队**：粗粝沙哑荒漠悍兵声线（`YunjianNeural` 压低粗砺中频增强）；
    - **哈夫克特勤**：冷峻未来企业女声头盔电台滤波声线（`XiaoxiaoNeural` 紧致带通压缩）；
    - **赤枭·赛伊德**：冷冽阴鸷瘦削猎手首领声线（`YunxiaNeural` 深降声道移调）；
    - **阿萨拉军阀·雷斯**：浑厚张扬老派军阀留声机大厅混响声线（`YunyangNeural` 重低音厅堂混响）；
    - **雾隐先锋·铁面词卫**：沉雄锻铁战面具腔体金属共振声线（`YunjianNeural` 金属面具双峰共鸣）；
    - **雾隐机关王·玄铁词尊**：空灵威严云顶宗师双重和声山谷回响（`YunxiNeural` 深度降调 + `chorus` + 山谷长混响）；
    - **古洞循音石卫**：极低沉地底巨石古兽溶洞回声（`YunyangNeural` `0.69x` 巨岩亚低音 + `flanger` + 喀斯特深洞双回声，`864Hz`）。

---

## [v0.9.7] - 2026-11-24

交付 **「阿萨拉沙漠 PBR 质感与穿模全面重塑 · 烟山全量实体碰撞与摄影测量自然景观升级 · 雕塑级骨骼动画陈向导/雾隐词兵 · 严苛游侠名望解锁门控」**，依托 17 套 Poly Haven CC0 1K 实景 PBR/摄影测量资产与 Blender 5.3 资产管线，彻底消除双地图画质断层与穿模痛点：

- **阿萨拉沙漠材质质感革命与穿模系统性清零（`tools/upgrade_v097_ahsarah_pbr.py` / `ahsarah_world.gd` / `ahsarah_layout.gd`）**：
  - **8 通道多层次沙漠 PBR 地表着色器**：彻底取代旧版单张平铺沙图，融合双尺度防平铺风纹海岸细沙（`coast_sand_01` 法线+粗糙度）、荒漠砂砾路（`gravelly_sand`）、堡垒古砂岩石板（`old_sandstone_02`）、绿洲湿沙草环，以及沿陡坡与峡谷崖壁自动过渡的世界空间三平面层状岩壁（`cliff_side`）；
  - **全量建筑 PBR 与摄影测量岩崖生态**：借助 Blender 5.3 为 `v090_ahsarah_architecture.glb` 与 `v091_ahsarah_fortress.glb` 重建世界盒 UV 并换装 Poly Haven CC0 实景砂岩/灰泥/混凝土法线材质；零号大坝两侧换装高精摄影测量巨型岩崖翼墙（`namaqualand_cliff_01` 朝南实心贴合，零背面空洞）；椰枣树消除发光黄蛋材质改为自然熟枣 + 翡翠绿叶，金合欢重塑为有机枝干伞冠，并新增 GPU 合批散落的摄影测量荒漠灌木（`wild_rooibos_bush`，96 株）与散石（`namaqualand_boulder_02`，135 处）；
  - **系统性清零沙漠穿模与悬空/半埋**：为东北停机坪混凝土圆台增配 22° 倒角 360° 可平滑走上的实心三角网格碰撞（`HelipadConcreteDeck`，彻底杜绝双脚陷地）；水泥厂 1 号集装箱移至 `(-30.5, -42.5)` 彻底远离钢梯与筒仓；为高台密码箱、停机坪应急箱、3 辆荒漠侦察吉普与斜坡弹药堆全部新增独立平坦地基垫台并按 `max_ground_height` 贴地，彻底告别箱子埋沙与车轮悬空。
- **烟山基地全量实体碰撞加固、植被/巨石摄影测量重构与场景精修（`tools/upgrade_v097_yanshan_nature.py` / `slice_world.gd` / `main.gd`）**：
  - **彻底告别“荧光绿草球”与“石板拼石头”**：在 Blender 5.3 将 `tea_terraced_hedge` 重塑为扎根木枝 + 多层龙井翠绿立体茶梢叶片丛，将 `mossy_boulder_cluster` 替换为 Poly Haven CC0 实景摄影测量苔藓花岗岩（`rock_07` + `rock_moss_set_02`），并新增 48 株摄影测量林间灌木（`shrub_01` / `shrub_02`）；
  - **240 处全量静态景物实体碰撞（`YanshanSceneryColliders`）**：在保持 1-DrawCall 高帧率合批渲染的同时，为烟山全部 30 处梯田茶垄、28 组太湖苔石群、18 座江南石灯、8 座青石凳、38 根坡面倒木（同步改为两端取最低地表高彻底杜绝悬空）、大型杜鹃丛及 48 株摄影测量灌木配齐精确物理碰撞，玩家与弹道再也不会直接穿模穿过；
  - **地形着色、溪岸与天际线精修**：烟山地表升级 Poly Haven CC0 `aerial_grass_rock` + 陡坡三平面 `mossy_rock` 岩肌；修复山溪岸边生硬灰带，改为自然苔草渐隐过渡；360° 远山全景改用无接缝镜像循环 UV 彻底消除正中央天际线垂直断层；营地奇珍 3D 展台升级红木纹理 + 墨绿绒背板 + 黄铜包边立柱。
- **雕塑级骨骼动画 NPC「陈向导」与雾隐帮战斗兵团（`tools/build_v097_characters_and_anims.py` / `rangers.gd` / `word_soldier.gd` / `player_body.gd`）**：
  - 营地联络官 **「陈向导」** 彻底告别 4 方块图腾，升级为 Blender Studio CC0 精雕五官双眸 + 江南宽檐探路帽 + 金织围巾 + 胸前望远镜/腰间电台 + 实心圆柱碰撞 + 自然呼吸巡视骨骼动画（`npc_chen_guide.glb`）；
  - 烟山 **雾隐突击兵 / 雾隐狙击卫** 全面告别旧版刚体八角桶，换装全骨骼蒙皮精雕兵团模型（`v097_mistbound_assault.glb` / `v097_mistbound_sniper.glb`：江南斗笠飞檐战术盔、发光青/红光学目镜、古铜镶边札甲肩铠、战术步枪/长管狙击枪与 `Idle_Aim / Walk_Patrol / Run_Advance` 平滑骨骼动画切换，同步外推词盾深度消除枪管穿盾）；主角 `player_body.gd` 同步微调上下半身过渡融合时长（`0.20s / 0.14s`）使切姿更丝滑。
- **严苛游侠人物解锁门控修复（`lore_codex_ui.gd` / `rangers.gd`）**：
  - 根治老存档（高撤离次数但名望为 0）中其余 4 位游侠因宽松旁路条件默认全部解锁的问题；现在初始仅解锁主角 **「游侠·少羽」**，其余游侠严格按设计门控在解锁前保持 **“？”加密剪影**——「陈向导」需通关序章或完成 ≥1 项营地委托，「林听风」严格要求烟山名望 `≥300`，「苏青禾」严格要求 `≥600`，「竹影」严格要求 `≥900`（角色小传档案馆与陈向导名望公告板双端同步严控）。

---

## [v0.9.6] - 2026-11-23

交付 **「未解锁人物“？”立绘加密机制 · 超高清 AI 立体地形沙盘 · 3D 立体旋转金属地标标志 · 现代枪械机械风战术登录界面」**，全面升级登录门面视觉质感、机械科技感与角色收集探索仪式感：

- **角色小传未解锁“？”神秘立绘加密与渐进揭晓机制（`game/scripts/lore_codex_ui.gd` / `game/assets/portraits/locked_mystery.png`）**：
  - 全新绘制战术暗钢风兜帽特工 **“？”神秘加密立绘**（`512×640`，配六边形精密网格与金属准星瞄准框）；
  - 全新存档初始仅默认解锁主角 **「游侠·少羽」** 形象，其余 13 名四大阵营人物（烟山游侠小队 4 位队友、雾隐帮 4 位、阿萨拉卫队 3 位、哈夫克集团 2 位）在达成各自「档案 I」条件前均以 **“？”剪影 + `LOCKED // ?` + `??? · 未解锁人物`** 显示，并清晰标出首段解锁条件与进度条；
  - 达成「档案 I」条件后即刻揭晓高清人物真容与全名（老存档已达里程碑自动解锁），四大阵营卡片全部校准为居中 4:5 博物馆级构图（零裁头）并同步升级为锐利枪钢机械边框。
- **超高清立体地形作战沙盘与 3D 立体旋转金属地标标志（`game/scripts/war_map_3d.gd` / `game/assets/warmap/map_*_hd.png`）**：
  - 新增 3 张 **1600×900 超高清风格化 3D 俯瞰立体地形图**（`map_yanshan_hd.png` 江南翠岭望稻亭/鲸塘小学/诚庄河港、`map_ahsarah_hd.png` 北非零号巨坝/雷达行政堡垒/巴克什绿洲/哈夫克发射台、`map_story_hd.png` 晨光梯田喀斯特古洞），贴合至带真实微地形起伏的 3D 战术沙盘桌面，辅以枪钢金属围边、全息网格、动态南北激光雷达扫描线、鼠标微视差与 3D 抛物线数据连线；
  - 8 处据点全面升级为 **专属 3D 立体雕塑金属/全息发光标志**（烟山基地·翡翠翼盾晶钻与双陀螺环、阿萨拉堡垒·琥珀六棱装甲要塞核心、剧情序章·金色星芒指南棱镜、鲸塘中心小学·立体学院柱廊徽章+3D 金属锁、诚庄村河港·立体水乡铁锚+3D 金属锁、巴克什古城·砂岩穹顶尖塔+3D 锁、哈夫克航天禁区·轨道火箭尾翼+3D 锁、古洞秘闻·秘境晶棱+3D 锁），悬停选中动态放大提速，上方悬浮锐利机械导引标牌零遮挡。
- **现代枪械机械风战术指挥界面全面焕新（`game/scripts/main.gd`）**：
  - 主界面与底部部署台全面升级为现代特战军械碳钢质感（`2–3px` 锐利倒角、拉丝枪钢边框、4–5px 荧光状态导轨、机匣铭牌标题 `YANSHAN FORCE // SYS v0.9.6`）；
  - 左侧 1/5 指挥导轨清晰分节 `01 // 作战战区`（`00 // 剧情模式`、`01 // 烟山行动`、`02 // 阿萨拉行动`）、`02 // 词库与复测`、`03 // 干员与军械`（`◆ 角色小传（人物 X/14 · 卷 Y/56）` 实时统计已解锁人数与档案段数）与底部 `SYS // 干员战备遥测` 嵌入式仪表框；
  - 右侧下方半透明枪钢部署控制台提供醒目机械触发按钮（`▶ 部署：普通行动 [15分·3营]`、`⚡ 机密行动 [20分·3营]`、`⌖ 自由靶场 [无敌训练]`）及右上角实时战区坐标与状态读数。

## [v0.9.5] - 2026-11-23

交付 **「主角少羽五官精雕与零拧巴俯卧 / 低头重修 · 独立多阵营角色小传档案馆（14 张高清立绘 + 56 段渐进小记）· 宏大 3D 交互作战沙盘登录界面」**，全面回应实机画质与界面体验反馈，将游戏门面、角色立体感与世界观沉浸度整体拉升至新台阶：

- **主角「游侠·少羽」精细建模、零拧巴俯卧与 1P 低头重修（`tools/build_v095_shaoyu_refined.py` / `game/assets/slice/player_shaoyu.glb` / `game/scripts/player_body.gd`）**：
  - **有鼻子有眼的精细风格化面容**：引入 Blender Studio CC0 Human Base Meshes v1.4.1（`GEO-body_male_stylized`）精细雕塑头部，精修东亚健朗少年鼻梁与下颌线条，内嵌真实 3D 立体眼眶眼球（象牙白巩膜 + 暖栗瞳孔 + 高光眼神光 + 睫毛眉弓），透出升级版流线型超清琥珀护目镜（`alpha=0.26`）炯炯有神；基于真实颅骨曲面挤出贴合发壳 + 16 束动感层次碎发（360° 零秃斑），同步对战术夹克、工装裤与越野战靴执行 Catmull-Clark 细分平滑与线性 sRGB 色彩重校（总计 `24,054` 顶点 / `24,667` 面 / `10` 分层网格 / `55` 骨 / `24` 动画）；
  - **彻底根治俯卧双腿拧巴**：以无万向节锁的世界空间四元数顺序合成（先 X 俯仰后世界 Z 自然微展）彻底替代旧版 `90°` 欧拉角俯卧骨骼，重做 `Prone_Idle` 与左右交替 `Prone_Crawl`，阿萨拉荒漠趴下时双腿与战靴舒展自然、零拧麻花；
  - **重修第一人称低头视角**：3P 补齐闭合深青腰缘、战术腰带与铜扣（`Shaoyu_LowerWaist`），1P 下隐藏腰缘圆帽并精调身位后移（`z = 0.27/0.30/0.34m`），低头直接看到完整连贯的平滑战术裤、护膝与战靴，彻底消除旧版怪异断层感，同时消除 `TwoBoneIK3D` 运行期警告。
- **独立多阵营「角色小传」全屏档案馆（`game/scripts/lore_codex_ui.gd` / `game/assets/portraits/*.png` / `rules.gd` / `combat.gd` / `rangers.gd` / `cave_warden.gd` / `mandel_event.gd` / `loot_ui.gd`）**：
  - 点击主菜单左侧「📖 角色小传」或奇珍图鉴角色标签，进入独立全屏档案馆双页界面：
    - **第 1 页 · 四大阵营总览页**：支持在 **🌿 烟山游侠小队（5人：少羽/陈向导/林听风/苏青禾/竹影）**、**⚔ 雾隐帮与古洞秘境（4人：词盾编队/铁面词卫/玄铁词尊/古洞循音石卫）**、**🏜 阿萨拉卫队（3人：阿萨拉士兵/赤枭·赛伊德/军阀·雷斯）**、**🛰 哈夫克集团（2人：哈夫克特勤/曼德尔加密砖·量子档案）** 间自由切换，展示全部 **14 张高清风格化 3D 人物立绘** 与四菱形档案解封进度；
    - **第 2 页 · 独立人物专页（左立绘 · 右多段人物小记）**：左侧装裱大幅高清立绘、中英文代号、经典语录与战地特征；右侧滚动展示 **每人 4 段渐进解锁人物小记（全馆共 56 段）**，未解封档案清晰呈现解锁条件与实时进度条；
  - **全阵营差异化渐进推进与老存档追溯**：游侠阵营通过反复派遣少羽出击、施展 `[V]` 天生神力、解锁成就、探访序章/烟山/古洞/阿萨拉多处场景、完成委托与积攒名望逐段解封；雾隐帮、阿萨拉与哈夫克阵营分别通过清剿对应营地、无错破译密码箱、击败各自首领、突袭东区变电站、破译曼德尔加密砖、收集战区奇珍与词汇掌握量逐层解封（并自动为老存档追溯已达成里程碑）。
- **宏大 3D 交互作战沙盘登录界面（`game/scripts/war_map_3d.gd` / `game/scripts/main.gd`）**：
  - 登录界面重构为现代特战指挥台 **左侧 1/5 导航栏（268px） + 右侧 4/5 实时 3D 立体沙盘（1012×720）**，进战自动挂起沙盘 `SubViewport` 渲染保持局内零帧率开销；
  - 左侧自上而下清晰呈现三大入口：**📖 剧情模式**、**🏔 烟山行动**、**🏜 阿萨拉行动**，下接词库范围、今日复测、角色小传、仓库/改装/图鉴与名望货币状态；
  - **烟山行动 3D 江南沙盘**：立体渲染青翠山峦、梯田水网、蜿蜒溪河与流动薄雾——中上高地耸立望稻红亭与岗楼标注 **`【烟山基地】`**（可点选出击 15 分普通 / 20 分机密 / 自由靶场），左下微缩校园与红色塑胶跑道标注 **`【鲸塘中心小学（暂未开放）】`**，右中白墙黛瓦水乡与木码头标注 **`【诚庄村河港（暂未开放）】`**；
  - **阿萨拉行动 3D 沙漠沙盘**：立体渲染赤金沙丘、红岩峡谷、碧蓝大坝蓄水库与绿洲——中北峡谷咽喉横亘零号巨坝、巴别双塔与行政堡垒标注 **`【阿萨拉堡垒】`**（未解锁时亦可预览 3D 沙漠全景并直达解锁说明/设置快捷开关），西南绿洲标注 **`【巴克什古城外围（暂未开放）】`**，东南高原标注 **`【哈夫克航天禁区（暂未开放）】`**；
  - **剧情模式 3D 暖阳山谷视角**：直达《烟山初行·单人序章》及第二章预告。

## [v0.9.4] - 2026-11-23

交付 **「游侠·少羽 · 精品全骨骼重塑、真实动作库、精准双手据枪与物理飘带围巾」**，彻底告别 `v0.9.3` 的刚体拼装木偶与三角函数摆动，建立可直接复用于后续多游侠的现代 3D 角色工业管线（100% CC0 开源精品底座 + Blender 4.5 精雕 + Godot 4.7.2 原生骨骼动画/IK/物理）：

- **「游侠·少羽」方案 B 外观精雕与平滑蒙皮拓扑（`tools/build_v094_shaoyu_rigged.py` / `game/assets/slice/player_shaoyu.glb`）**：
  - 引入经核验的 CC0 开源精品人体与战术拓扑底座（Quaternius Ultimate Modular Men `Swat` + `Casual` 少年头模），经顶点焊接、光滑法线与多套程序化 PBR 织物/皮革/鎏金云纹臂章贴图升级，在 Blender 4.5 精雕定版为 **55 骨平滑蒙皮英雄模型（`9,897` 面 / `1.75m` 健朗少年比例）**：
    - 层次感乌黑微扬短碎发 + **方案 B 戴眼半透明琥珀战术护目镜** + 单耳战术耳麦与弯曲拾音麦；
    - **朱砂红编织游侠围巾 + 4 节独立物理蒙皮飘带（`Scarf_01`→`Scarf_04`）**；
    - 青黛墨竹短款收腰战术夹克（卷袖露出前臂肌肤 + 炭灰运动护腕缠带 + 左肩鎏金云纹臂章）+ 紧凑暗炭灰三联弹匣 MOLLE 胸挂与迷你对讲机；
    - 贴身流线型山野突击小背囊（彻底告别旧版绿色大方块）+ 半指皮革战术手套与古铜加固指虎护拳 + 修身炭灰多袋战术工装裤/硬壳护膝/深棕越野作战靴；
  - 网格按 `Shaoyu_Head / HeadGear / UpperBody / TacticalGear / ScarfTail / Backpack` 与 `Shaoyu_LowerLegs / LowerBoots` 清晰分层，保证 1P 低头同样展示真实平滑蒙皮双腿与战靴。
- **24 段真实骨骼动作库与精准双手据枪（Quaternius UAL + KayKit CC0 重定向 + Blender 2-Bone IK 精校）**：
  - 通过精确世界空间四元数重定向引擎，将 Quaternius Universal Animation Library（CC0）与 KayKit Character Animations 1.1（CC0）真实人形步态/战斗动作无损迁移至 55 骨骨架：`Idle_Stance`、`Walk_Fwd`、`Jog_Fwd`、`Sprint_Fwd`、`Walk_Back`、`Strafe_Left`、`Strafe_Right`、`Crouch_Idle`、`Crouch_Walk`、`Prone_Crawl`、`Jump_Start / Loop / Land`、`Rifle_Reload`、`Knife_Idle / Slash_1 / Slash_2`、`Hit_React`；
  - 在 Blender 4.5 中以真实 YS-04 卡宾枪坐标直接求解双臂解析 2-Bone IK 与五指局部弯折，生成精准抵肩据枪动作（`Rifle_LowReady` 枪口斜下低戒备、`Rifle_Aim` 枪托稳抵右肩窝 + 右手贴握把/食指搭扳机 + 左手托护木、`Rifle_Fire`、`Rifle_Crouch_Aim`、真实贴地俯卧 `Prone_Idle`），并专为 `[V]`「天生神力」制作全套 **`Shaoyu_GroundSlam`**（砸地瞬间步枪自动斜背挂至背后 `Weapon_Back`，右拳古铜指虎全力砸地，彻底杜绝旧版步枪指天）。
- **Godot 4.7.2 现代 TPS 骨骼控制架构（`game/scripts/player_body.gd`）**：
  - 全面重构为 **`Skeleton3D` + `AnimationTree`（`AnimationNodeBlendTree` 上下半身骨骼分层融合 + `AnimationNodeOneShot` 重拳触发）**；
  - 叠加自定义 **`AimSpineModifier`（`SkeletonModifier3D`）** 实时将镜头俯仰与 Q/E 探头按比例分配至脊柱/胸腔/头部，内置 **`TwoBoneIK3D`** 左臂护木挂点，并启用 Godot 4.7.2 原生 **`SpringBoneSimulator3D`** 驱动朱砂红围巾飘带随奔跑与转向实时迎风飘动；
  - `BoneAttachment3D`（`Weapon_R` / `Weapon_Back`）精准同步 YS-04 涂装/瞄具/消音器/扩容弹匣及 3D 精雕战术匕首（`tactical_knife.glb`），切刀与发动 `[V]` 重拳自动优雅背枪。

## [v0.9.3] - 2026-11-22

交付 **「全阵营离线中文配音、15/20 分钟三营节奏、极简现代战术 HUD 与主角 3D 实体化 1P/3P 视角切换」**，全面补全角色声画沉浸感、现代极简 HUD 观感与真正有身体可切第三人称的游侠体验（100% 原创自研 Blender 4.5 模型与本地离线音频）：

- **全阵营 & 首领本地离线中文配音包（`tools/build_cn_voice_pack.py` / `game/assets/voice_cn/*.ogg` / `game/data/audio/cn_voice_manifest.json` / `main.gd` / `combat.gd` / `word_soldier.gd` / `cave_warden.gd`）**：
  - 合成 **63 条本地离线 24kHz OGG 中文语音**（仅 `1.36 MB`），按阵营/首领差异化配置多套中文神经声线与 `ffmpeg` 声学后处理（降调、哈夫克战术对讲机电台滤波、玄铁词尊空谷混响、古洞石卫溶洞石室回声）：
    - 普通阿萨拉士兵（8 条：“来！咱俩练练！”、“别让他们跑了，围上去！”等）；
    - 赤枭·赛伊德（10 条）与阿萨拉军阀·雷斯（10 条）经典风格化战斗与技能台词；
    - 哈夫克特勤（8 条）冷峻安保无线电指令；
    - 烟山雾隐帮全系 27 条：普通雾隐词兵（8）、铁面词卫（7）、玄铁词尊（7）与古洞循音石卫（5）。
  - 支持靠近敌营/首领/古洞（`18–34m`）按概率与独立冷却随机触发喊话，及开战/切阶段/放技能精准配音 + 左上角紧凑电台字幕；**英语单词读音拥有绝对最高优先级**（播报英语时自动压低敌方中文喊话），并在 `⚙ 设置` 新增独立中文配音音量滑块与试听按钮。
- **对局时长与扫荡营地规则升级（`rules.gd` / `main.gd` / `combat.gd` / `performance_tour.gd`）**：
  - 普通行动对局限时由 `8 分钟 → 15 分钟（900s）`，机密行动由 `8 分钟 → 20 分钟（1200s）`；
  - 普通与机密双模式撤离所需攻克营地统一由 `2 座 → 3 座`（`Rules.REQUIRED_OUTPOSTS = 3`，完美适配烟山 6 营与阿萨拉 5 营）。
- **《三角洲行动》风格极简现代化战术 HUD 重构（`game/scripts/hud_widgets.gd` / `main.gd`）**：
  - 顶部正中精简为通透高可读英语学习条（中文提示 + `[🔊 X]` 发音标 + 可选例句 + 细倒计时条）；
  - 左上角瘦身为单行半透明图标状态条（`★ 积分 · 🎯 正确率 · ⚑ 营地/3 · 🔑 密钥 · ⏱ 时间 · FPS`），动态目标微标与电台字幕按需出现；
  - 左下角实装自绘矢量 **人物姿态剪影（站/蹲/趴/探头 + 1P/3P 边框标）** + 纤细护盾/血条 + 紧凑背包微标；
  - 右下角升级为大字号弹药数 + 枪/刀矢量剪影 + 横排 4 格 `52×44` 半透明战术图标（`[H]` 医疗 / `[G]` EMP / `[T]` 能量 / `[V]` 少羽技能含实时冷却填充）；
  - **彻底移除底部 712px 常驻按键长文与空交互提示**，正面视野大幅释放；按 **`[F1]`** 可随时展开/收起完整战况与按键速查卡。
- **主角「少羽」3D 实体身体 + 第一人称 / 第三人称自由切换（`tools/build_v093_player_hero.py` / `game/assets/slice/player_shaoyu.glb` / `game/scripts/player_body.gd` / `player.gd` / `rangers.gd`）**：
  - Blender 4.5 精建 `1.74m` 全身可动 3D 游侠模型（苍青冲锋衣、赤金领巾、战术背包与天线下挂、额头琥珀护目镜、护膝短靴，同步挂载玩家当前涂装与配件的 YS-04 卡宾枪及战术匕首，切刀时步枪自动斜背身后）；
  - 实时全身程序化动作覆盖呼吸待机、8 向走跑冲刺、跳跃落地、蹲伏、`[Z]` 俯卧匍匐爬行、`[Q/E]` 左右探头、开火后坐、换弹、挥刀及 `[V]` 天生神力砸地重拳；
  - **1P 真实身体感**：默认第一人称下隐藏头/臂/背包、保留下半身，低头即可直接看到少羽真实的双腿与战靴；
  - **3P 越肩防穿墙 + 零视差射击 + 智能开镜**：按 **`[P]` 或 `[F5]`** 秒切第三人称越肩视角（`⚙ 设置` 可选默认第三人称），内置物理防穿墙弹簧臂、屏幕正中准星零视差射击与近战；装配红点或 2 倍镜时按右键自动无缝切入 1P 光学开镜，松手丝滑退回第三人称！

## [v0.9.2] - 2026-11-22

交付阿萨拉堡垒终极封版 **「完全体 · 沙漠清障、双首领专属武装绝技与全拾取精雕重塑」**，系统性根治实机反馈的全部 4 类沙漠地图问题，全面重做赛伊德与雷斯专属《三角洲行动》/「零号大坝」武装技能体系，并以 Blender 4.5 精雕全图 3D 战术拾取物与沙漠秘藏（100% 原创自研数字资产，圆满收官 `v0.9.x`）：

- **阿萨拉沙漠地图 4 大实机问题彻底清零（`ahsarah_layout.gd` / `ahsarah_world.gd` / `world_loot.gd` / `combat.gd` / `word_soldier.gd` / `mandel_event.gd`）**：
  1. **根治营地士兵消失与穿模暗射**：将全部 4 座外围战斗营地中心移至开阔广场，手校全部 5 区 `COMBAT_COVER_POSITIONS` 露天掩体点并改用沙漠砂岩+沙袋掩体（取代江南白墙）；升级 `combat.gd` `clear_shot(at)` 为双向物理射线检测（彻底拦截单面背面透穿射击），并在 `word_soldier.gd` 新增实时地面防沉降与边界守卫 `_clamp_above_ground()`；
  2. **1.0m 精细地形与零穿模建筑台地**：将 `ahsarah_world.gd` 地形步长由 `2.0m` 加密至 **`1.0m`**（`181×221` 网格 `79,200` 三角面，与 `fast_height_grid` 1:1 精确对齐）；扩展行政门楼、水泥高架梯脚（`delta = 0.000m`）、大坝泄洪密室及集装箱台地，深嵌峡谷坡面巨石消除底部漏光；
  3. **全图实体化碰撞（零虚假空壳模型）**：新增 `_make_mesh_solid()`（`create_trimesh_collision()`）全面实心化零号巨坝墙、巴别雷达塔、水泥筒仓、哈夫克变电站、战术沙漠吉普、沙袋工事、军火堆、绿洲泉眼、沙漠巨石与 60 段石块围墙；补齐行政门楼门柱/拱胁/遮阳柱、双翼楼梯下方实心砌体、巴克什穹顶浴场侧柱、砂岩凉亭墙顶/陶罐、高架钢桥护栏与曼德尔破译站实体碰撞，并收紧防卡缝边界墙；
  4. **18 处地面战利品与隐藏秘藏全部地上露天化**：重新勘校全部 8 处地面刷货桌与 10 处隐蔽暗格（全部通过空中垂直射线实测 `0` 埋地/`0` 卡楼），同步修复西翼哨所军火箱、零号大坝高台特勤秘箱与巴克什弹药箱定位，并以沙漠军用木脚箱（`ahsarah_loot_table`）+ 风蚀砂岩赤陶罐暗格（`ahsarah_desert_stash`）取代江南石案与鸟窝。
- **阿萨拉双首领专属武装技能与 5 条全新离线战斗音效（`combat.gd` / `word_soldier.gd` / `tools/generate_sfx.py`）**：
  - 彻底告别与烟山首领同质化的模板复用，新增 5 条自研离线 16-bit PCM 战斗音效（`game/assets/sfx/` 扩至 **43 条 WAV**）：`saeed_lmg_burst.wav`、`saeed_fire_bolt.wav`、`reis_shotgun_blast.wav`、`gramophone_chord.wav`、`dam_artillery_siren.wav`；
  - **普通模式首领「赤枭·赛伊德」（`_step_saeed_boss_ai`）**：专属 **M249 轻机枪 5–6 发曳光扇面扫射**（蓄力警示 + 真实弹道）、**赤红斗篷战术翻滚 + 3 发精雕 3D 火焰燃烧弩箭齐射**（落地引燃持续 `6.2s` 的立体火焰灼烧区 `fire_zones`）与 **荒漠烟幕突袭换位**（同步衔接双盾/三盾英语识词矩阵与 `赤枭·` 专属词盾标识），停用烟山迫击炮循环；
  - **机密模式首领「阿萨拉军阀·雷斯」（`_step_reis_boss_ai`）**：专属 **肩扛古董留声机交响声波震荡环**（2–3 道可起跳越过的扩张金色音浪 `sonic_rings`）、**重甲霰弹突袭**（7 弹丸 S12K 烈焰扇面齐射）、**3 枚旋转精雕 3D 破片手雷抛投**（落地倒计时红圈引爆）、二轮召唤 **2 名精锐阿萨拉近卫词盾护卫**，以及取代烟山「倒悬镜像烟山」的阿萨拉独占终极技——**「零号大坝重炮泄洪齐射」**（拉响大坝空袭警报、中庭 3 束猩红激光信标标定、从北端零号巨坝坝顶倾泻 6 枚重炮弹幕，恪守非致命 `10 HP` 压血与 `4.5s` 炮管冷却喘息窗）。
- **Blender 4.5 精雕全图战术拾取物与医疗包入包修复（`tools/build_v092_tactical_pickups.py` / `slice_world.gd` / `ahsarah_world.gd` / `main.gd`）**：
  - Blender 4.5 新建 8 组多材质 PBR 精雕模型（`v092_tactical_pickups.glb`，196 KB）：北约橄榄绿带黄铜弹带 **军用弹药箱**（`pickup_ammo_crate`）、象牙白红十字硬壳 **野战医疗箱**（`pickup_medkit`）、带拉环/压片与发光青色电容核 **战术 EMP 烟雾雷**（`pickup_smoke_emp`）、金属易拉罐 + 自动注射针 **肾上腺素能量饮**（`pickup_energy_stim`）、沙漠风蚀砂岩赤陶暗格（`ahsarah_desert_stash`）、沙漠军用木脚箱（`ahsarah_loot_table`）及 Boss 专属 3D 投射物（`boss_incendiary_bolt` / `boss_frag_grenade`）；
  - 同步在 **阿萨拉堡垒（14 处，含绿洲南营补给桌）** 与 **烟山基地（19 处）** 双地图全面替换旧版简易方块/圆柱，并顺带修复 `main.gd` 拾取 `medkit` 误记入能量饮（`stims`）的历史小 Bug。

## [v0.9.1] - 2026-11-22

交付阿萨拉堡垒第 2 阶段深度升级 **「立体堡垒、曼德尔砖破译攻坚与沙漠生态」**，全面提升地图立体纵深、核心动态目标玩法与沙漠生灵活力（100% 原创自研 Blender 4.5 模型与离线音频）：

- **阿萨拉多层可进入立体建筑与战略捷径（`tools/build_v091_ahsarah_fortress.py` / `ahsarah_layout.gd` / `ahsarah_world.gd`）**：
  - Blender 4.5 精建 6 组深埋地基高细节建筑与设施模型（`v091_ahsarah_fortress.glb`，407 KB）：
    1. **行政堡垒东西双翼二层狙击廊 / 指挥廊（`fortress_interior_wing`）**：取代原单层翼楼，底层三拱贯通，内设平滑石梯（`0 → +3.70m`）通达二层齐胸垛口狙击阳台，俯瞰行政堡垒 Boss 战广场；新增二层 3 阶机密箱「行政堡垒 · 东翼二层指挥箱」与西翼二层狙击弹药补给；
    2. **零号大坝 68m 地下泄洪暗道（`dam_spillway_tunnel`）**：横穿行政堡垒北翼下方贯通西翼哨所与东北停机坪撤离点，配 13 道混凝土加强拱肋、黄色工业警示条、5 盏暖琥珀顶灯与正中偏北幽蓝维护密室（内藏 3 阶「零号大坝泄洪道秘库」），战术雷达同步标出青色虚线与「道」字；
    3. **巴克什穹顶浴场（`brakkesh_grand_bathhouse`）**：全面升级东区集市地标为标志性北非多拱门穹顶大浴场，含主肋大穹顶、双红陶侧穹顶、青釉马赛克腰带、八角中庭泉池与落地三阶石阶，内置「巴克什浴场珍宝箱」；
    4. **水泥厂 +4.2m 可攀登高架钢桥（`cement_elevated_catwalk`）**：工业钢梯塔直通 `+4.29m` 高架狙击栈道，配警示护栏、波纹铁皮掩体与「水泥厂高架狙击补给」；
  - 全图密码箱扩至 **10 个**、战术/补给拾取点扩至 **17 个**，全量平缓台地接地 + 精确旋转斜梯/楼板碰撞。
- **全图动态核心事件「曼德尔砖破译攻坚站」（`game/scripts/mandel_event.gd` / `combat.gd` / `rules.gd` / `minimap.gd` / `main.gd`）**：
  - 在阿萨拉正式行动（普通 / 机密）激活：行政堡垒中庭石台（`mandel_brick_pedestal`）刷新发光旋转曼德尔加密砖 → 按 `[F]` 夺取护送至本局激活的 G.T.I. 破译站（巴克什集市 / 水泥厂广场轮换，雷达以青色菱形「砖」高亮指引）；
  - 按 `[F]` 接入立即引来 **第 1 波阿萨拉卫队词盾拦截小队**；按 `[F]` 打开 **「G.T.I. 曼德尔砖量子破译终端」**（自动安全暂停战场），连续拼写 **3 轮 175 词库高频英语单词**（含中文释义、教材例句、字母骨架、`[🔊 听读音]` 与真实 SRS 拼写记录；第 1 轮通过后外部刷出 **第 2 波哈夫克特勤拦截队**）；
  - 3 轮破译成功奖励 `+90`（机密 `+120`）撤离积分、备弹 `+8`、护盾 `+15`，并在站旁生成实体「曼德尔砖破译秘藏箱」（3 格 `mandel_decode` 严格金字塔概率 + 78% 阿萨拉战区高阶藏品加权，自动打开全物资确认拾取面板）。
- **4 种全骨架动画沙漠生灵 + 341 条离线美式语音 + 严格分图隔离（`tools/build_v091_desert_wildlife.py` / `tools/build_voice_pack.py` / `wildlife.gd`）**：
  - Blender 4.5 新增 4 套带 `Skeleton3D` 与循环 NLA 动作的沙漠生灵（共 28 只活体）：`animal_fennec.glb`（荒漠耳廓狐 8 只）、`animal_camel.glb`（北非单峰驼 4 头）、`animal_falcon.glb`（阿萨拉荒漠猎隼 6 只高空盘旋）、`animal_scarab.glb`（金色沙丘圣甲虫 10 只）；
  - `wildlife.gd` 重构为 `yanshan_root` / `ahsarah_root` 双图隔离并自动置零非活跃地图碰撞层，彻底杜绝跨图穿帮与误伤；离线美式自然女声语音包增量扩至 **341 条 OGG**。
- **30 项成就与 16 款 3D 武器挂件（`achievements.gd` / `weapon.gd` / `combat.gd` / `main.gd`）**：
  - 成就体系由 `24 → 30` 项，新增 6 项「阿萨拉战区」里程碑：踏足零号大坝、赤枭折翼、交响终章、曼德尔破译者、荒漠博物学家、巴克什突围；
  - 挂件库由 `13 → 16` 款，新增 3 款阿萨拉精雕 3D 枪械挂件（瞄准镜侧下方枪轨零穿模外显）：**迷你曼德尔砖**（`charm_mini_mandel`）、**赤枭铜鹰坠**（`charm_fiery_owl`）、**非洲之心微钻**（`charm_heart_africa`）。

## [v0.9.0] - 2026-11-22

交付全新跨界第二战区 **「阿萨拉堡垒（Ahsarah Fortress）· 先行试玩版」**，实现从烟霞古洞机密石卫解锁到阿萨拉普通/机密双模式实战的端到端完整试玩闭环，全部 3D 建筑、角色、藏品模型、贴图与离线语音均为 100% 原创自研数字资产：

- **烟霞古洞「次元石壁」解锁闭环 + 设置快捷解锁开关（`slice_world.gd` / `cave_warden.gd` / `exploration.gd` / `rules.gd` / `main.gd`）**：
  - 在「烟霞古洞」`一线天光 · 洞中寒潭` 正后方北侧岩壁挂载 Blender 4.5 精雕 **「次元石壁」（`dimensional_rift_wall`）**；
  - 玩家在烟山基地 **机密行动** 击败「古洞循音石卫」后，石壁立刻苏醒并发出青金—沙金次元裂隙辉光；靠近按 `[F]` 从 175 词库随机拼对 1 个激活口令词，即永久写入存档 `profile["unlocked_maps"]` 并开放主菜单战区切换卡片（**烟山基地 / 阿萨拉堡垒**）；
  - 同步在 `⚙ 设置` 中新增家长/试玩快捷解锁勾选开关（`unlock_ahsarah_preview`），便于即时开启先行体验，关闭后无损恢复正常进度锁定。
- **多地图引擎架构与 `160m × 200m` 阳光北非荒漠战场「阿萨拉堡垒」（`ahsarah_layout.gd` / `ahsarah_world.gd` / `tools/build_v090_ahsarah_architecture.py` / `tools/generate_v090_desert_textures.py` / `tools/build_v090_ahsarah_horizon.py`）**：
  - 零回归保留烟山基地全部体验，新增可切换多地图核心框架（`active_map_id` / `active_layout` / `switch_map()`），同步适配小地图、探索点、地面/秘藏战利品、生灵、陈向导与 3D 展台；
  - Blender 4.5 精建 13 组高细节风格化沙漠要塞模型（`v090_ahsarah_architecture.glb`，909 KB），融合 **零号大坝**（北端 `114m×40m` 巨型混凝土大坝墙 + 双 `26m` 巴别通讯雷达塔 + 西侧水泥厂筒仓阵 + 东侧白青哈夫克变电站）与 **巴克什**（暖阳北非赭石砂岩拱门古堡、中北行政堡垒双翼城垛与中庭广场、旧城拱顶集市、南侧椰枣棕榈绿洲前哨与 4×4 战术沙漠吉普、东北停机坪撤离点）；
  - 配套 4 张自研 1K 无缝沙漠 PBR 材质（沙地/砂岩/混凝土/荒漠公路）与 `3072×640` 零接缝 360° 阳光沙漠平顶山峡谷全景（`horizon_ahsarah.png`）+ 3D 远景岩壁环。
- **普通 & 机密双模式 + 双专属首领「赤枭·赛伊德」与「阿萨拉军阀·雷斯」（`tools/build_v090_ahsarah_characters.py` / `word_soldier.gd` / `combat.gd` / `rangers.gd`）**：
  - Blender 4.5 精建 4 套角色模型（`v090_ahsarah_characters.glb`：`boss_saeed` / `boss_reis` / `ahsarah_guard` / `haavk_trooper`），还原阿萨拉卫队（卡其军服 + 赤红头巾）与哈夫克集团警卫（纯白护甲 + 青蓝护目镜）鲜明阵营辨识度；
  - **普通行动首领「赤枭·赛伊德」（450 分 / ≥60% 正确率撤离）**：赤红猎隼斗篷与琥珀护目镜，具备敏捷侧向战术翻滚位移、燃烧弹红圈压迫与三阶多盾英语识词对决，融入经典世界观致敬台词；
  - **机密行动首领「阿萨拉军阀·雷斯」（580 分 / ≥80% 正确率撤离）**：鎏金军大衣、墨镜、弹鼓霰弹枪与肩扛旋转古董黄铜留声机，两轮高能对决（一轮 5 面重盾 → 二轮 3 面高速公转金盾 + 超时重炮齐射终极技）与交响战吼台词；
  - 新增 6 处阿萨拉世界观随机 175 词英语拼词情报点；图鉴「👤 人物小记」扩充至 **12 张档案卡**（新增赛伊德 / 雷斯 / 阿萨拉卫队 / 哈夫克集团）。
- **6 件阿萨拉限定藏品（总库 108 → 114 件）+ 严格金字塔爆率 + 337 条离线美式语音（`tools/build_v090_ahsarah_collectibles.py` / `tools/build_voice_pack.py` / `rules.gd` / `loot_ui.gd`）**：
  - Blender 4.5 新增 6 件高精藏品模型（`v090_ahsarah_collectibles.glb`）与 6 张 Cycles 256×256 影棚透明图标：**非洲之心**（T7 大红）、**曼德尔加密砖**（T7 大红）、**阿萨拉王室金杯**（T6 大金）、**军阀古董留声机**（T6 大金）、**赤枭青铜猎徽**（T5 小金）、**巴克什鎏金油灯**（T5 小金），附双层世界观考据卡并全支持营地 3D 展台；
  - 严格遵守 `v0.8.6` 校准后的全局 7 级稀有度爆率金字塔，在阿萨拉战区仅对高阶命中做区域藏品权重倾斜，绝不通胀掉率；离线美式自然女声 OGG 语音包扩至 **337 条**（100% 覆盖 175 词 + 16 句 + 114 藏品）。
- **阿萨拉堡垒实机外观与物理全面精修（`tools/build_v090_ahsarah_architecture.py` / `tools/build_v090_ahsarah_horizon.py` / `ahsarah_layout.gd` / `ahsarah_world.gd` / `main.gd` / `rangers.gd`）**：
  - **全量自然物固体碰撞 + 真岩层沙漠巨石重塑**：以 Blender 4.5 精雕多层风蚀岩块 `desert_boulder_a` / `desert_boulder_b` 取代早期砖纹球体，并为全部 7 组椰枣棕榈树干（3 株独立圆柱碰撞）、14 棵荒漠金合欢树干、全部沙漠巨石、凉亭遮阳木柱与建筑地基补齐实体 `StaticBody3D` 碰撞，彻底根治穿树穿石；
  - **无接缝远景荒漠延伸 + 堆砌石块围墙取代空气墙**：在可玩地形外侧无缝拼接延伸至 `r = 288m` 的外围沙丘裙带（`AhsarahOuterDesertSkirt`）与顶部 18% 纯透明羽化全景消除天际细线；全图四边与零号大坝两侧以 60 段 Blender 4.5 堆砌砂岩半墙（`desert_perimeter_rockwall`）与巨型峡谷岩崖翼墙替代生硬空气墙与大坝侧边断层；
  - **真下凹式绿洲泉潭**：将南侧绿洲池底在地形中真实下凹至 `-1.10m`，动态涟漪水面置入 `-0.34m` 与四周湿沙坡面 360° 自然相交（彻底消除悬浮圆盘），并新增泉眼石台与水岸礁石；
  - **零悬浮建筑地基与多地图彻底隔离**：为全部巴克什凉亭、行政堡垒、水泥筒仓、变电站、雷达塔补齐平缓建筑台地与 `-1.2m` 至 `-14m` 地下深埋基础、实心石阶、带石座遮阳木柱及稳坐石台上的陶罐，并补齐可行走台面与上下台阶斜坡；将烟山飞檐望楼归属 `landscape` 节点彻底消除阿萨拉高空悬浮望楼，同时修复 `rangers.gd` 陈向导模型挂载位置及阿萨拉自由靶场横幅/展台标题。

## [v0.8.6] - 2026-11-22

合并交付**机密旗舰 Boss「雾隐机关王·玄铁词尊」史诗重做 & 终极技「天地万象」**、**`v0.8.5` 实机试玩 8 项深化需求**以及 **`v0.8.6` 晨间试玩 5 项核心精修**（风格统一阳光 3D 远山、望稻亭一体闭合重构、普通首领三阶多盾重构、全图探索随机拼词与概率掉落、古洞石卫反原地蹲狙与普通/机密机制分化）：

- **机密 Boss「雾隐机关王·玄铁词尊」五关节重塑与终极技「天地万象」（`tools/build_v082_bosses.py` / `tools/generate_sfx.py` / `word_soldier.gd` / `combat.gd`）**：
  - **彻底根治远距开镜提前掉落**：玄铁词尊开局完全隐藏于云端（`visible=false, collision_layer=0`）并跳出 `_detect_aimed_camp()` 远距预览；唯有玩家亲自踏入北端直径 38m「云顶青石演武坛」（`≤22m`）才触发雷云光柱天降，落地冲击波将全场地面目标震倒 `1.0s`；
  - **Blender 4.5 五部件关节重塑 + 动作四招式**：拆分为 `overlord_body` / `overlord_head` / `overlord_arm_l` / `overlord_arm_r`（双臂玄铁鎏金巨刃）/ `overlord_halo_ring`（旋转鎏金法轮），实装「瞬步逼近」「红环旋风双刃斩」「直线裂地剑气」「浮游法轮弹幕」与新增合成音效 `boss_slash.wav` / `boss_ultimate.wav`（共 38 条 WAV）；
  - **两轮生命值 + 离体公转词盾**：第一轮 `500 HP`（5 块词盾，连续击破前 2 块后剩余 3 块离体绕身公转）；第二轮 `300 HP` + **`10.0s` 倒计时**（按 1→3 顺序击破 3 块高速公转鎏金词盾即斩杀）；
  - **终极技「天地万象」**：二轮倒计时归零召唤 Blender 4.5 轻量化巨构「倒悬镜像烟山」（`v086_mirror_yanshan.glb`，884 面）携鎏金法阵从天压顶，一次性清空护盾并将血量压至 `10 HP`（非致命），随后撤山留出 `4.5s` 回血喘息窗再重装二轮词盾。
- **普通模式首领「雾隐先锋·铁面词卫」三阶多盾战术重构（`word_soldier.gd` / `combat.gd`）**：
  - 彻底根治“破一次盾后无视单词无脑扫射”：`600 HP`，破盾后仅开放**单发红核暴击脉冲（+45 HP）**随即闭合；二阶起非词盾区域重甲弹开零伤害；
  - **一阶重甲词盾（`>66% HP`）→ 二阶「双盾择词」（`≤66% HP`，左右双肩展开 2 面互异词盾 + 增援侦察蜂 + 冲锋震地）→ 三阶「三盾困阵」（`≤33% HP`，左/右肩 + 玄顶三面互不遮挡词盾 + 横向震荡冲击波）**；单挑末尾自动开启多盾阵，全程保持高含金量英语识词与走位乐趣。
- **「古洞循音石卫」弹道溯源反原地蹲狙 & 普通/机密机制分化（`cave_warden.gd` / `rules.gd`）**：
  - 保留“击核零晕厥 → 立刻 X 护核反击 → 潜行静默 1.5s 放手”核心循环，新增**弹道溯源与强制潜行换位**：开枪后若仍蹲守在开火点 `2.8m`（普通）/ `4.0m`（机密）/ `2.2m`（消音器）内，静默脱搜倒计时冻结并触发 22m 发光**「穿石声波束」**反狙；同步新增**古洞落石红圈**（普通 2 圈 / 机密 3 圈）；
  - **普通与机密机制真分化（不堆血海）**：机密石卫调为 `360 HP`，独占每 6s 一次的**「主动声呐扫描」**（站立或露头蹲伏会被直接锁位连射，唯按 **`[Z]` 匍匐贴地 / `[G]` 烟雾 / 岩柱遮挡**可 100% 规避）与 `<45% HP` **「狂鸣共振」**；石卫掉落接入 `warden_drop` 全局校准概率曲线。
- **全图探索点随机 175 词英语拼写考题与全局金字塔概率掉落（`exploration.gd` / `rules.gd` / `performance_tour.gd`）**：
  - 烟霞古洞「先民竹简」「岩凿壁画」「摩崖石刻」（新增多版轮换风物文献）、4 处战地线报、东岭电台、北脊空投信标及路牌封存箱全部 10 处点位，改为每局从 175 词库抽取 10 个互不重复的随机活词，直接在弹窗内进行英文拼写核验（带拼写轮廓、教材例句语境、`[🔊 听读音]`、单局一次作答锁死与真实学习记录）；
  - 全部探索奖励（含数学与古诗节点）彻底取消固定必出紫/金，统一通过 `rules.gd` `exploration_standard` / `exploration_deep` 概率金字塔抽取。
- **阳光 3D 风格化 360° 远山全景、望稻亭一体闭合重构与江南古建/景观精修（`tools/generate_v086_misty_mountains.py` / `tools/build_v086_architecture.py` / `slice_world.gd` / `main.gd` / `player.gd`）**：
  - 重绘无黑墨勾线的双卷阳光 3D 风格化远山原画拼合为 `3072×640` 零重复 360° `horizon_mountains.png` 与 `horizon_cloud_ribbon.png`，配定制 `UV.y ∈ [0,1]` 全景环网格、3D 远峰视差环与双层飘动云海，与主场景草坡/古建光影浑然一体；
  - Blender 4.5 整体新建 100% 闭合一体成型 **`wangdao_pavilion_complete`**（`2,514` 面：青石台基、无缝南向观景平台、重檐飞角、粉墙高窗、紧贴角柱的 4 盏石灯、亭内石桌茶具、西/南双匾「望稻亭」与 12 级青石步梯），同步修复望稻亭入口牌匾朝向（`yaw = -2.28` 正对西北走近玩家）；全套 `v086_architecture.glb`（`7,522` 面）涵盖飞檐望楼、双层六角茶亭、歇脚棚、2 座山道牌坊、18 盏发光青石灯笼、28 处梯田茶垄、28 组太湖苔石群与 8 张青石游憩凳。
- **山林生灵扩充至 12 种 96 只（`tools/build_v086_wildlife_rigs.py` / `wildlife.gd`）**：
  - 新增 4 种 Blender 4.5 骨骼动画生灵 `animal_deer.glb`（梅花鹿）、`animal_pheasant.glb`（山雉锦鸡）、`animal_turtle.glb`（清溪山龟）、`animal_butterfly.glb`（山涧彩蝶），全山栖息生灵 `52→96` 只，白鹭 `6→10` 只，英文奇植 `8→12` 处。
- **博物藏品扩充至 108 件 + 18 件老模型精修 + 331 条离线美式语音（`tools/build_v086_collectibles.py` / `tools/build_voice_pack.py` / `rules.gd` / `loot_ui.gd` / `world_loot.gd`）**：
  - 新增 44 件精雕 PBR 藏品并重塑 18 件早期简模（`v086_collectibles.glb`，62 件 `120,498` 三角面 + 108 张 Cycles 256×256 影棚图标），大红扩至 9 件、大金 11 件、小金 12 件；新增 8 条博物双层考据卡（共 16 条）；隐蔽秘藏 `14→20` 处；离线美式自然女声 OGG 语音包扩至 **331 条**（100% 覆盖 175 词 + 16 句 + 108 藏品）。
- **经济深度平衡与 5 项资深货币去处（`rules.gd` / `main.gd` / `loot_ui.gd` / `loot_container_ui.gd` / `weapon.gd` / `rangers.gd` / `performance_tour.gd`）**：
  - 收紧 7 级稀有度爆率金字塔尖（普通行动稀缺珍贵，机密行动维持高收益梯度）；
  - 撤离积分门槛提升至普通/自由靶场 **420 分**、机密行动 **520 分**；
  - 军械商店扩为 3 列可滚动 20 项，新增 5 项高阶长期目标：`display_expand`（1200 币，营地 3D 展台 4→8 双层槽）、`safebox_upgrade`（1800 币，安全箱 2→3 格）、`gilded_skin`（2400 币，赤金青绿尊享枪涂装）、`ranger_mastery`（3200 币，少羽 `[V]` 冷却 30s→22s）、`honor_trophy`（5000 币，可复购烟山荣誉金杯）。

## [v0.8.5] - 2026-11-21

落实**「大烟山」3 倍可玩面积扩张方案 A**，并同步解决 `v0.8.4` 实机试玩反馈的两项核心手感问题（古洞循音石卫无晕厥 1.5 秒潜行护核博弈 + 枪械挂件后移至瞄准镜侧下方零穿模）：

- **「大烟山」3 倍可玩面积扩张、营地疏散与云顶青石演武坛（`layout.gd` / `slice_world.gd` / `minimap.gd` / `world_loot.gd` / `exploration.gd` / `wildlife.gd` / `prologue_chapter.tscn` / `prologue.gd` / `performance_tour.gd`）**：
  - 围栏内可玩范围由 `104m × 138m`（`14,352 m²`）扩展至 **`180m × 240m`（`43,200 m²`，精确 `3.01×`，`X∈[-90, 90], Z∈[-200, 40]`）**；
  - 6 座雾隐帮营地间距由 `25–42m` 舒朗拉开至 **`62–176m`**，彻底消除营地拥挤与视野/仇恨串联；
  - **烟霞古洞与迷踪竹石阵**整体刚性迁入西侧独立竹林幽谷（`YANXIA_CAVE_CENTER = (-72, 0, -100)`，距全图最近战斗营地 `≥64m`），彻底杜绝外围营地交火干扰古洞潜行；
  - 北端山巅开辟 **直径 `38m` 的开阔「云顶青石演武坛」**（`CLOUD_ARENA_CENTER = (8, 0, -180)`，平整青石广场 `y = 12.20m` + 8 根盘龙青石柱 + 鎏金法阵地环 + 头顶零树冠遮挡），为 `v0.8.6` 机密「玄铁词尊」与终极技「天地万象」预留宏大舞台；
  - 重构 1-pass `O(N)` `201×261` 连续地形与高度图碰撞、扩展 5 座跨溪木/石桥、`OuterRiceValley` 外延梯田与 `355m` 四重青绿远山环带，优化 `46m` 植被空间分块，全链同步小地图比例尺与中文地标简标（`营`/`望`/`亭`/`洞`/`坛`/`撤`）、单人序章、全部物资/探索/生灵坐标与性能巡检。
- **Blender 4.5 新增 5 组江南人文与演武坛地标（`tools/build_v085_landmarks.py` → `game/assets/slice/v085_landmarks.glb`，总计 `1,574` 面）**：
  - 精雕低面数 PBR 江南地标：中溪**三孔青石拱桥**（`bridge_multi_arch`）、**东岭茶亭**（`tea_hill_pavilion`）、**烟山摩崖石碑**（`cliff_stele`）、**云顶盘龙青石柱**（`arena_dragon_pillar`）与**演武坛石栏台沿**（`arena_altar_rim`）。
- **「古洞循音石卫」无晕厥 1.5 秒潜行护核机制重构（响应 `v0.8.4` 试玩反馈 · `cave_warden.gd` / `rangers.gd`）**：
  - 彻底移除“击中核心 / 累计受创触发长晕厥”设定；
  - **击中核心瞬间**：石卫立刻 X 型交叉合拢双臂青石巨盾护住胸核，并**立即朝玩家施展声波攻击反击**；护核期间正面射击护盾仅触发石盾偏折低擦伤（`10/8` 点）；
  - **1.5 秒潜行静默脱搜**：玩家随即进入潜行静默（`[C]` 蹲伏 / `[Z]` 匍匐 / 静止且不开枪）持续 **`1.5 秒`** 后，石卫即放弃搜索回归巡逻并重新放开双臂，再度暴露 `0.30m` 蓝核；
  - `[G]` 烟雾弹辅助消声脱搜（不再长晕）；少羽 `[V]` 天生神力短暂震开石卫双臂 **`1.0 秒`** 创造补枪窗（不晕厥）。
- **枪械 3D 挂件后移至瞄准镜侧下方枪体零穿模（响应 `v0.8.4` 试玩反馈 · `weapon.gd`）**：
  - 结合 `fp_arms.glb` 全姿态骨骼实测，将全部 13 款成就 3D 挂件挂耳后移至瞄准镜左侧下方的后上机匣枪体（`anchor = Vector3(-0.022, 0.196, 0.092)`，精准落在左手护木 `z=-0.064` 与右手握把 `z=+0.184` 之间的空档，并收紧黄铜挂耳与 `1.16×` 精致比例），彻底消除腰射、奔跑、开镜（ADS）与换弹动作下与前后手的任何穿模或遮挡。

## [v0.8.4] - 2026-11-21

聚焦三大战斗交互与视觉沉浸升级——**枪械挂件左侧外显**、**「古洞循音石卫」Blender 4.5 分件重塑与双臂护核博弈**、以及**全物资双栏选择性确认拾取面板**：

- **枪械 3D 挂件左侧外显重构（R1 · `weapon.gd`）**：
  - 将全部 13 款成就 3D 挂件挂载点由原护木正下方迁至步枪朝向镜头的左前外侧导轨悬臂（`anchor = Vector3(-0.030, 0.184, -0.068)` + 阳极导轨扣 + 黄铜外伸悬臂 `x_local = -0.028`），整体比例放大至 **`1.45×`** 并增强金属/釉面光泽与微弱自发光，限制内向摆角 `[-0.88, +0.16]` 彻底杜绝穿入枪体；
  - 腰射、奔跑、换弹与右键开镜（ADS）下挂件均醒目悬垂于机匣左侧，完全不遮挡左手护木与瞄准准星。
- **「古洞循音石卫」Blender 4.5 分件重塑与双臂护核博弈（R2 · `tools/build_v082_bosses.py` / `cave_warden.gd` / `rangers.gd` / `tools/generate_sfx.py`）**：
  - 在 Blender 4.5 中将 `cave_warden` 拆件重塑为 4 个独立关节子节点：`warden_body`（躯干/肋骨/腿部）、`head_crest`（双角听音冠）、`arm_left_pivot` 与 `arm_right_pivot`（左右厚重青石臂盾，导出 `game/assets/slice/v082_bosses.glb` 并完整保留 `skyfall_overlord`）；
  - 胸口发光蓝核碰撞半径由 `0.56m` 缩小至更精致的 **`0.30m`**（视觉晶核 `0.18m`），并新增正面 `guard_area` 护盾受击盒与专属金属石盾偏折音效 `warden_shield_deflect.wav`（`game/assets/sfx/` 扩至 36 条 WAV）；
  - **受击即护核**：受击后双臂立刻 X 型交叉合拢遮蔽胸核（`2.4–3.2s`），正面射击护盾触发偏折音效、光效与 HUD 提示，仅造成极低擦伤（普通 `10` / 机密 `8` 点）；
  - **追击/破防才露核**：护核计时结束转为大步追击（玩家拉远 `>4.6m` 按 `1.55×` 加速诱使石卫放盾冲锋），或触发累计 `80` 伤失衡硬直、`[G]` 烟雾 EMP 致盲（`5.5s`）、少羽 `[V]` 天生神力震晕（`2.5s`）时，双臂大幅张开暴露 `0.30m` 蓝核（追击暴击 `55/45` 伤，硬直/致盲爆发暴击 `85/70` 伤）；击败后在洞内实体掉落可交互的「石卫战利品包」。
- **全物资双栏选择性确认拾取面板（R3 · `loot_container_ui.gd` / `rules.gd` / `cipher_terminal.gd` / `world_loot.gd` / `exploration.gd` / `main.gd`）**：
  - 全游戏 **100% 物资点位**——密码箱破译、野外补给箱、小队/首领/石卫掉落包、14 处隐蔽鸟巢石缝、探索奖励箱（电台/茶灶/空投/诗碑/数学/壁画）以及**地面/石案单件散落珍宝**——统一交由双栏「选择性搜刮与背包整理」面板确认拾取，不再自动全塞背包；
  - 左栏展示箱内全部物资（保留经典放大镜逐格扫描悬念，支持 `[Space]` 快进跳过），逐件提供 **`[拾取入包]`** 与 **`[🔒 存安全箱]`**；右栏实时联动显示 **「🔒 加密安全箱（2 格）」**（支持 `[移回背包]`）与 **「🎒 随身背包」**（支持 `[存安全箱]` 与红色 `[丢弃腾位]`），满包现场即可取舍换宝；
  - 底部提供 **`[◆ 只拾取蓝品及以上]`**、**`[✓ 全部拾取]`** 与 **`[离开（剩余留箱）]`**；未拾取物品真实保留在原箱子/原地面点位并维持容器可见，回头按 `[F]` 直接续拿，无需重复拼写或重复扫描；
  - 顺带修复成就鎏金弹窗在模态面板开启期间仍叠在界面上方的问题（`achievements.gd` 在 `game.paused` 时自动隐藏并冻结倒计时，关闭面板后恢复显示）。

## [v0.8.3] - 2026-11-21

正式落地 2026-11-20 试玩建议 #13 的 **【游侠】主角与名望世界观架构**，优先完整实装默认游侠「少羽」及其 `[V]` 技能「天生神力」，并为 `v0.9.0` 多游侠招募切换打好底座：

- **可扩展游侠体系 + 默认游侠「少羽」与 `[V]` 主动技能「天生神力」（R1 / R2）**：
  - 新建 `game/scripts/rangers.gd` 统一注册游侠档案（默认解锁「少羽」，预置 `v0.9.0` 名望可招募游侠林听风/苏青禾/竹影预览）；`rules.gd` 无损扩展存档字段 `active_ranger` / `unlocked_rangers` / `reputation` / `character_cards` / `bounties_completed`。
  - 按 **`[V]`** 发动「天生神力」：触发第一人称下砸重拳动作（`weapon.gd`）、3D 金土震地冲击环与飞石扬尘 VFX、合成震地重击音效 `skill_slam.wav`（`tools/generate_sfx.py` 增至 35 条 WAV）及轻度镜头震动（受「减震动」开关保护）；将周围 `7.8m` 内雾隐帮常规词兵 **震倒在地持续 1.5 秒**（`word_soldier.gd` 倒地态：向后平躺、停止移动射击、取消红激光、词盾清晰暴露便于瞄准补枪），对 B 区 Boss 与烟霞古洞循音石卫触发 `1.2–1.5s` 硬直打断；冷却 **30 秒**。
  - 右下角武器卡上方新增独立 **「⚡ 少羽 · [V] 天生神力」技能栏**（就绪时鎏金高亮、冷却时青蓝读秒充能条）。
  - **键位解耦**：`[V]` 专属交给游侠主动技能，匕首近战保留 `[2]` 切刀 + 左键挥砍，并新增 **鼠标中键** 快捷挥刀。
- **营地联络员「陈向导」随机委托、「烟山名望」与「👤 人物小记」角色卡目录（R3）**：
  - 正式行动营地帐篷旁常驻联络员「陈向导」（序章自动让位无重叠），每局自动派发 1 项随机烟山委托（含「天生神力破阵」「清剿雾隐前哨」「战地密电破译」「连珠妙语五连击」「斩首竹林统领」「静步破音石卫」，支持每局 1 次换单），达成即刻结算「烟山名望」与行动币。
  - 图鉴新增第 3 页签 **「👤 人物小记」**（双列卡片排版），收录游侠「少羽」、陈向导、雾隐帮与三大 Boss 共 8 张人物小记卡（击败关键敌人自动解锁）。
- **「古洞循音石卫」热修：严锁烟霞古洞范围 + 弱点蓝核/3D 血条/失衡击倒机制重做**：
  - 修复旧版 42m 领地半径与 38m 听声半径越过洞壁覆盖周边多座营地的问题：现将活动与追击严格限制在烟霞古洞及洞口前庭内（听声 `15m` / 领地 `13.5m` / 坐标硬边界 `x∈[-44.8,-38.4], z∈[-67.8,-53.2]`），彻底杜绝出洞跨营地追杀，撤出洞口即立刻脱战；
  - 平衡为可凭技巧正面击败的合理强度：普通 **280 HP** / 机密 **440 HP**；胸前新增突出发光青蓝晶核（前端独立暴击碰撞箱不被躯干遮挡）与肩上 **3D 悬浮血条**；每枪附带受击后仰、晶核闪烁、石裂音效与实时掉血提示；
  - 伤害与击倒机制清晰：岩甲受击 `20/16` 伤，发光蓝核暴击 `55/45` 伤，**累计受创 80 点自动打入 1.4 秒失衡硬直**（或用 `[G]` 烟雾 EMP 致盲 `5.5s` / 少羽 `[V]` 天生神力震晕 `2.5s`），硬直期间蓝核暴击升至 `85/70` 伤（4 枪即可爆发斩杀）；反击声波间隔放宽至 `2.6s/2.1s`、射程 `9.5m/11.0m`、伤害 `16–24`。
- **远距营地开镜狙词与读音防骚扰热修（R5）**：
  - 根治未开镜转头时隔山扫过周边营地导致不停报读单词的问题：远距狙击锁定范围由 `96m` 收紧为各营地 **`3×` 仇恨半径（约 `46–48m`）**，并增加**地形/障碍物视线遮挡检测（LOS）**与 **`1.2s` 读音防抖**；
  - 仇恨范围外且狙击范围内，**仅在右键开镜（步枪 ADS）瞄准可见营地时**才显示顶部狙词题卡并朗读目标英文词，未开镜时既不读音也不弹出远距题卡（松开右键即清除）；走入营地仇恨半径（约 `15.5m`）触发交火时，无需开镜照常自动读音。
  - 同步优化 `combat.gd` 错题 `1.4s` 答案揭晓锁判断顺序，避免连点射速过快在同一道已锁定错题上被双扣连错。

## [v0.8.2_dev2] - 2026-11-21

响应 `v0.8.2_dev1` 实机试玩反馈，完成 6 项战斗平衡、操作流畅度与场景细节精修，并永久沉淀游戏发展路线图：

- **游戏发展路线图永久归档**：在 `docs/游戏发展路线图.md` 建立清晰可查的近期与中长期版本演进路线（`v0.6.x → v0.8.2_dev2 → v0.8.3 → v0.9.0 → v1.0.0`），并在 `README.md` / `README.txt` 顶部直链入口。
- **匕首近战平衡重做（D2-1）**：普通模式需 **5 刀**、机密模式需 **10 刀** 方可击杀常规词兵（同步实时扣减词兵头顶血条），贴身偶数刀触发词兵近身反击与击退，砍错词兵立即触发高额近身枪托反击；普通首领受刀仅扣 `42/28 HP` 并重拳震退反噬；机密「玄铁词尊」玄铁重甲完全反弹匕首；近战击杀回弹调整为普通 `+6` / 机密 `+4`，杜绝贴脸无脑刀杀。
- **定量弹药经济与 B 区首领强化（D2-2）**：
  - 开局备弹收紧为普通 `16`（背心 `24`）、机密 `12`（背心 `18`），新增 `max_reserve_ammo()` 备弹上限（普通 `48/60`、机密 `36/48`）；
  - 击杀词兵备弹降至 `+2/+1`，清波 `+4/+3`，清营 `+8/+6`，首领击败 `+10/+8`；地面弹药箱启用稀缺限额（普通 6 箱 `+8` 弹 `90s` 刷新、机密 4 箱 `+6` 弹 `150s` 刷新）；
  - 普通行动「雾隐先锋·铁面词卫」升至 **720 HP**（原 450）、基础射击伤害升至 `24`、射击频率与命中率强化，并新增每 `5.5s`（机密 `4.2s`）周期重炮红圈轰炸（半血以下追加预判双红圈），缩短顶部 HUD 副标题确保单行零遮挡。
- **复测输入框光标常驻（D2-3）**：`cipher_terminal.gd` 启用 `keep_editing_on_text_submit = true` 并在每次切题刷新时自动 `grab_focus()`，复测连续回车提交下一题再也不必重新点击输入框。
- **烟霞古洞守卫与掉落梯度校准（D2-4）**：「古洞循音石卫」升至 **620 HP（普通）/ 960 HP（机密）**，岩甲身躯仅受 `8/6` 点伤害，未致盲受击立即释放高能声波反击（`26/40` 伤 + 震退），近距离 `<4.6m` 触发重锤震地（`34/52` 伤）；追击状态锁定洞内壁画与寒潭茶灶交互；普通模式寒潭茶灶与北脊空投改为 **T4 史诗**（先民青铜茶铫 / 军用黑匣子），机密模式升级 **T5 珍品·小金**（翡翠节节高玉佩）。
- **换词瞬间自动朗读与视觉微脉冲（D2-5）**：在 `rules.gd` 新增默认开启的 `auto_speak_on_switch` 设置并在「⚙ 设置」提供开关；词兵击杀换词、远距狙词瞄准换营、靶场切题与玄铁词尊切换下一块词盾瞬间均立即朗读新词英文并闪亮顶部题卡金边 `0.48s`，全程**不记为帮助提示、不扣独立答对**。
- **「林间前哨」靶牌穿坡根治（D2-6）**：将林间前哨 4 块靶牌整体东移 `2.6m` 避开西侧陡坡，并对全图 3 处靶场共 12 块靶牌实行全宽 3.25m 地形采样抬升与动态加长立柱，确保全部靶牌离地 `≥0.90m` 零穿坡。

## [v0.8.2_dev1] - 2026-11-21

响应 C 团队《v0.8.2 综合评审》的全部可落地 P0 工程、教学与体验改进：

- **「烟山初行：望稻亭失联信标」可编辑独立单人序章（C1）**：新建可在 Godot 编辑器直接打开编辑的场景 `game/scenes/prologue_chapter.tscn` 与脚本 `game/scripts/prologue.gd`；主菜单直达推荐新玩家首玩（5–8 分钟）：营地联络员「陈向导」发布任务与可重听英文线索 → 沿南桥/东岭暖金路灯前进 → 3 名雾隐斥候温和词盾交锋 → 望稻亭观景台英文听读线索辨认（答错给提示可温和重试、首答独立性单独入账）与越窑秘色青瓷双层考据 + 烟霞古洞声呐异常悬念 → 返营交付陈向导触发独立序章结算与存档落盘；全程支持按 `[J]` 随时重查任务记录与英文线索。
- **严格今日复习门禁修复与防虚计机制（C3）**：新增可视化持久化设置 `strict_daily_review`（默认开启，跨单元全词库必做，切换单元或关闭拓展词不可绕过）；复测答错后立即展示正解/例句/读音并将错词移至本轮队尾换序重测；看答案后同场或冷却期内再次答对记为 `practiced_completion`（练习完成，**不增加 `independent_correct`**、不虚抬至次日间隔），彻底消除刷分假掌握。
- **挑战成绩与学习证据彻底分离（C4）**：实战中在营地 0 号站热身不再修改 `rules.answered / correct / score / streak`，独立记入 `camp_warmup` 通道；机密五盾「玄铁词尊」按实际剩余未破词盾数（`5→1`）与实际 `[X]` 读音提示状态上报 `learning_store.gd`（最后 1 盾如实记 `one_choice`）；结算主文分列挑战战绩与「独立答对 / 提示与练习 / 下次待练」。
- **自由靶场边界与 HUD 清爽对齐（C2）**：自由靶场 HUD 移除无关的 8 分钟倒计时、撤离差分与营地箱数；「古洞循音石卫」仅在正式战斗行动中激活，狩猎成就仅在正式战斗行动结算，入口说明与实际规则 100% 一致。
- **舒适与无障碍设置 + 文物双层考据卡（C6）**：主菜单与局内 `[Esc]` 暂停均可一键打开「⚙ 舒适、音量与学习设置」（减震动/关震动开关、枪械音效与英语读音独立音量滑块+试听、鼠标灵敏度滑块、严格复习开关）；抑制交互/战斗警报期间生态弹窗争位；3D 藏品检视台对越窑青瓷盏等 8 件核心文化藏品分离展示【烟山物语（游戏设定）】与【器物考据（历史资料）】。
- **三段式硬件性能巡检与安全存档升级（C5 / C7）**：重构 `performance_tour.gd` 彻底修复旧巡检在 `camp-supply-box` 中断问题（拆分为靶场纯训练、正式行动开箱撤离、首营/B区/古洞/望稻亭四景帧时三段独立签收）；补齐首屏 `boot_to_ready / ready_total / first_process_frame / menu_frame_ms` 分段测量；存档升级至 `schema_version = 3`，首次升级自动创建 `profile-backup-pre-v3.json` 备份并保留未知字段，写入失败直接在结算主文醒目提示；`verify_packaged.gd` 升级为 **279/279 离线 OGG + 34/34 WAV 逐条解码核验**，`build_playtest.py --clean` + `release_playtest.py` 启用空目录白名单构建并随包输出 `BUILD_INFO.txt`，同步对齐 `README.md` 与 `game/THIRD_PARTY.txt` 授权口径。

## [v0.8.2] - 2026-11-21

- **敌对势力与首领正式定名「雾隐帮」（#13）**：全图 6 座战斗营地、小兵兵种（雾隐突击兵 / 雾隐侦察蜂 / 雾隐狙击卫）、电台密电与首领体系全面统一为江南神秘帮派「雾隐帮」；普通行动 B 区首领定名「雾隐先锋·铁面词卫」。
- **烟霞古洞听声 Boss「古洞循音石卫」（#2）**：Blender 4.5 独立建模 2.75m 无目古石听声守卫（`v082_bosses.glb/cave_warden`，发光幽蓝声纹肋骨与双角听音冠）；新增 `cave_warden.gd` 听声潜行警戒系统（开枪/冲刺/步行产生噪声，蹲伏 `[C]` 与匍匐 `[Z]` 近乎静音可潜入摸宝），警戒触发扩散青蓝 3D 声波环探测，锁定后在古洞 42m 领地高速追击并发射声波震荡，可用 `[G]` 烟雾 EMP 致盲脱战或击破胸前幽蓝晶核击败（+80 积分、掉高阶秘宝、解锁「静步破音」成就与挂件）。
- **机密行动天降震屏巨型五盾 Boss「雾隐机关王·玄铁词尊」（#12）**：Blender 4.5 独立建模 3.97m 玄铁鎏金巨型机关首领（`v082_bosses.glb/skyfall_overlord`）；机密行动惊动 B 区竹林总坛时伴随高空呼啸与全屏剧烈地震从天而降；左肩甲、右肩甲、左臂盾、右臂盾、胸核共挂 5 块独立可击中英文词盾，顶部 HUD 显示 1→5 顺序破防序列，打错任意一块即怒吼震地、血量回满 500/500 且 5 块词盾重新洗牌；按序全部击破必掉高阶秘宝并解锁「玄铁克星」成就与挂件。
- **枪械写实大翻新与换弹瞄准镜零偏移（V81-9）**：`weapon.gd` 引入统一刚性 `gun_pivot` 将步枪、全息/2x 瞄具、消音器/制退器/握把、枪机、枪口焰与挂件锁定为一体，彻底修复换弹时瞄准镜偏移脱落 Bug；升级阳极氧化钢与哑光聚合物 PBR、枪机往复运动、旋转抛飞黄铜弹壳、星芒枪口焰与三段换弹动作；`tools/generate_sfx.py` 合成真实 5.56mm 步枪声 `shot_rifle.wav`（替代旧激光玩具音）、真实消音步枪声及三段机械换弹音效。
- **烟山成就系统 + 中上方鎏金横幅 + 13 款物理摆动 3D 枪械挂件（V81-10）**：新增 `achievements.gd` 收录 24 项趣味阶梯成就（消灭 10/100/1000/10000 只松鼠「杀了只老鼠？」、野猪「可以吃烤肉了！」、赤狐、鱼虾蟹「清蒸还是红烧？」、白鹭、雾隐词兵、远距狙词、连对 15 题、两大 Boss 与带出大红），实时弹出中上方鎏金解锁横幅；图鉴新增「🎖 成就与挂件」页签，已解锁徽章可一键挂上步枪护木下方并随转身/奔跑/射击/换弹真实摆动。
- **开局前「今日必做复习」门禁（V81-12）**：存在未完成的今日到期/错词复习项时，营地主菜单出击按钮自动上锁并直接引导先完成复测，清零后即时解锁全模式出击。
- **V0.8.1 现场场景与界面 8 项问题全修复（V81-1 ~ V81-8, V81-11）**：
  - 消除望稻亭青石台基、檐口、楼梯台与木挑台顶面共面 Z-fighting 闪烁，并将「东岭梯田观景台」木牌迁至望稻亭高台；
  - 移除坡道上与高清青石板地面冲突的旧版零碎 `BluestoneFlagstones` 碎石板；
  - 重构 `exploration.gd` 弹窗自适应竖向排版，彻底解决烟霞古洞壁画正文被答案按钮遮挡；
  - 在 Blender 4.5 中真正挖通 `yanxia_cave_complex` 洞顶天然喀斯特天窗与石颈，洞内仰望可见真实蓝天白云与倾泻天光；
  - 全周加厚烟霞古洞外壳碰撞体并封严竹石阵衔接夹缝，彻底消除穿模漏洞；
  - 移除 `迷踪竹石阵 · 东侧幽径` 等隐蔽入口剧透悬浮字；
  - `tools/generate_v082_horizon_mountains.py` 重制 100% 实心不透明四重青绿水墨远山，彻底告别透明「幽灵山」；
  - 图鉴主标题精简为 `🏆 烟山奇珍图鉴`。

## [v0.8.1] - 2026-11-21

- **远距精准狙词体验（#3）**：所有营地词兵出生即展示清晰英文词盾（可视距离提升至 `98m`，且在 `98m` 内面向玩家）；玩家开镜或远距瞄准任意未清剿营地时，HUD 顶部实时预览该营地当前目标中文词义、教材语境与倒计时，且远距开火锁定并沿用同一目标词，告别“贴脸才显词”。
- **严格做题纪律：防乱蒙强制换题 + 定时轮换（#4）**：
  - 打错词兵或靶牌后立即揭示正确英文、播放标准美式离线语音并附教材例句，进入 `1.4s` 防刷分锁定期，随后强制刷新该兵单词并切换全新题目，杜绝反复试错蒙 A/B/C/D。
  - 未作答题目开启倒计时自动轮换（**普通行动 / 靶场 `10s`，机密行动 `7s`**），HUD 题卡底部新增红/金/翠渐变倒计时进度条。
- **连错 3 次「狂暴围剿」（#8）**：连续打错词兵 3 次（打对清零）立即触发 `12s`「狂暴围剿」——目标营地全员（含远程狙击时）追击半径扩至 `145m` 全力强袭，敌方伤害倍率跃升至 **普通 `×2.0` / 机密 `×4.0`** 并亮起醒目红警横幅与警报音效。
- **普通 / 机密撤离正确率门槛（#5）**：`rules.can_extract()` 新增正确率硬门槛——**普通行动需 `≥60%`、机密行动需 `≥80%`**（同步展示于 HUD 撤离提示与 B 点撤离信标牌）。
- **自由靶场纯训练化（#15）**：`not combat_mode` 时自动隐藏全部野外物资箱、密码箱、露天刷货与 14 处隐蔽秘藏并屏蔽 `add_loot` / `add_loot_item` 入包，明确区分训练与摸金行动。
- **V0.8.0 试玩 6 项现场体验同步精修（FB-1 ~ FB-6）**：
  - **望稻亭拔高观景台（FB-1）**：抬高东岭望稻亭山坡至 `6.6m` 并新建 `+2.75m` 青石观景台、南向木质挑台与无障碍缓步青石阶（玩家视点达 `10.9m`），彻底越过南侧围栏与树冠，无遮挡俯瞰山下梯田、溪流与徽派村落。
  - **高清山石与江南青石板 PBR 材质（FB-2 / FB-3）**：新增 `tools/generate_v081_stone_textures.py` 产出 `1024×1024` 无缝花岗岩/喀斯特山石与手工江南青石板（albedo/normal/rough），升级世界空间三平面山石着色器与山道青石板路面，近看锐利自然。
  - **清理 4 块遗留空靶牌（FB-4）**：`challenge.gd` 空闲时隐藏 4 块「前往终端/按F开始/单词挑战/探索烟山」靶牌，按 `[F]` 激活终端时再显现。
  - **探索线报单局一错锁死（FB-5）**：战地线报、侦察电台、空投信标、诗碑、数学机关与古迹选择题答错一次即锁死本局该点位并公布正解与读音（不可反复蒙题，下局重置）。
  - **数学近道全宽木栅栏防线（FB-6）**：将东侧近道原 2.8m 孤立木门扩建为横跨山口（`x=1.6..19.4`、两端巨石锚接崖壁与溪岸）的高木栅栏实体防线，中央设可由巡护站数学机关开启的实心木门。

## [v0.8.0] - 2026-11-20

- **7 级稀有度体系与 64 件博物级 PBR 藏品大扩容（#9）**：在原 6 级基础上新增第 5 级 **「珍品·小金」**（海兽葡萄错银铜镜、战备量子加密硬盘、宜兴朱泥水平壶、翡翠节节高玉佩、复古黄铜旁轴相机、御窑青花缠枝盏），并在 `T1 ~ T4` 新增 26 件极具烟山江南韵味与战术风味的独立藏品，全库从 32 件扩充至 **64 件**；全部 64 件均由 Blender 4.5 批产独立多材质 PBR 3D 模型（`game/assets/slice/v072_collectibles.glb`）与 256×256 Cycles 影棚 2D 图标（`game/assets/icons/loot/*.png`），并自动合成补齐至 **279 条**美式自然女声离线 `.ogg` 语音包；旧版存档中的大金/大红在首次载入时自动无损升级至新 7 级体系并开启防误卖锁存。
- **营地「我的仓库」收藏库、🔒 锁存保护、2 格加密安全箱与 4 槽营地 3D 展台（#1）**：
  - 营地主菜单与结算界面新增 **「我的仓库」** 管理面板：支持按「全部 / 金红重宝 / 已锁珍藏 / 常规杂物」筛选，支持 **单件出售**、**🔒 锁存 / 🔓 解锁**（大金与大红带出自动锁存防误卖）、**一键售白/绿/蓝未锁杂物**，以及一键 360° 3D 检视。
  - 在营地东侧阳光草坪建造 **「烟山奇珍 3D 展台」**（最多陈列 4 件从仓库挑选的珍宝，实景自转展示，持久化保存）。
  - 局内 `[B]` 随身背包顶部新增 **「🔒 加密安全箱（2 格）」**：可将大红/大金等重宝随时转移进安全箱，即使阵亡或超时失败，安全箱内的 2 件珍宝仍会稳稳入库并点亮图鉴！
- **普通/机密阶梯爆率校准、隐蔽秘藏与盲盒悬念回归（#6 / #10 / #11）**：
  - 机密行动按 **约 2% 大红 / 5% 大金 / 8% 小金，紫→蓝→绿→白逐级递增** 严格校准；普通行动大金/大红爆率大幅低于机密，真正拉开普通练手与机密高风险高回报的差距。
  - 取消露天大路刷大金/大红与冲天光柱，改在草丛、映山红花丛、桥墩桥角、古樟背根、竹石迷阵石隙与古洞暗影处布设 **14 处超隐蔽秘藏角落**（微光仅在近距可见）。
  - 取消物资箱高能光环、掉落包稀有度剧透灯条与高阶箱体【史诗/大金/大红】品质剧透字样及紫/金霓虹灯效，回归未知盲盒逐格放大镜鉴定的惊喜体验。
- **清爽无遮挡江南山水（#14）**：关闭溪流小鱼、河虾、山蟹、林间生灵与花草头顶的常驻悬浮文字；靠近首次发现时轻提示 2.2 秒并播报英文读音，随后自动隐去，还山水一片清爽通透。

## [v0.7.2] - 2026-11-20

- **32 件藏品独立 PBR 3D 建模大翻新（告别方块与甜甜圈占位）**：为 `rules.gd` 中全部 32 件战利品赋予唯一美术 ID（拆分原先共用的 `rangefinder` / `nvg_lens` / `jade_piece` / `silver_lock` / `censer` / `jade_bi`），通过本地 `tools/generate_v072_textures.py`（15 张自绘文物/战术贴图）与 `tools/build_v072_collectibles.py`（Blender 4.5 批产）导出单包 `game/assets/slice/v072_collectibles.glb`，覆盖露天石案实景摆放与 `[I]` 3D 检视台。
- **32 张博物影棚同源 2D 图标**：在 Blender 4.5 Cycles 影棚灯光下从每件 3D 模型同源渲染 32 张 256×256 透明 RGBA 图标（`game/assets/icons/loot/*.png`），彻底替换 `loot_ui.gd` 原先纯几何方框/圆环代码画法；未解锁图鉴条目展示精致深色剪影，旧档战利品按品名自动兼容升级至对应新美术。
- **交互式 360° 博物 3D 检视台**：`loot_ui.gd` 升级 `[I]` 检视台支持**左键拖拽 360° 自由旋转、鼠标滚轮缩放细看、暂停/恢复自转与重置视角**，新增独立 `WorldEnvironment` 三点影棚布光与紫檀丝绒展台，让大红/大金珍宝（如双龙玉璧、赤金龙印、越窑秘色青瓷盏、古铜虎符、千年紫芝王）纹理与雕工清晰毕现。

## [v0.7.1] - 2026-11-20

- **跨机离线自然英文语音热修**：修复 `game/project.godot` 缺失 `audio/general/text_to_speech=true` 导致独立 Windows 导出包中系统 TTS 静音的硬 Bug；同时新增 `tools/build_voice_pack.py`，为全游戏 247 条英文朗读文本（175 课本词 + 16 教材句 + 32 藏品 + 生灵与探索语料）预先合成美式自然女声（`en-US-JennyNeural`）离线单声道 `.ogg` 语音包并随 PCK 内嵌（总增量约 3.09 MB）。
- **双通道零依赖播音架构**：`main.gd` 新增专用 `voice_player` 优先播放内置离线 `.ogg`（切题自动止音防叠音），对未来自定义新词自动回退至已修复的系统英文 TTS；`combat.gd`、`cipher_terminal.gd` 与 `main.gd` 的听音题/发音按钮统一改为检查 `has_english_voice()`，彻底消除对目标机预先安装 Windows 英语语音包的依赖。
- **成品级音频核验**：`--startup-check` 与 `tools/verify_packaged.gd` 纳入导出包 TTS 开关、247/247 离线 `.ogg` 完整性与流解码校验；`game/tests/learning.gd` 新增无系统语音环境回归，保障跨电脑拷贝解压即清晰发声。

## [v0.7.0] - 2026-11-19

- 新增独立间隔复习模块 `srs_scheduler.gd`（5 级透明梯度：立即 / 1 天 / 3 天 / 7 天 / 15 天），同局重复答题不虚抬复习阶段；掌握数要求独立答对≥2 且高于错次，或跨间隔达到阶段 2，并补充按题计次的 `encounters` 字段。
- 跨局宿敌错词与到期复习词在普通/机密波次与自由靶场中优先必出，战场词盾显示琥珀金边框与「★ 宿敌复习」标记；独立击破奖励额外 +10 分与 +4 护盾，首屏复测升级为「今日到期复测」。
- 为 16 条已校对页码的五上教材句补充经程序核验的 `cloze_targets`（15 条词条覆盖 Unit 1–8），实战/靶场/开箱展示教材原句挖空语境，答错提示与错词本附完整例句及印刷页码。
- 按开发规则收口 `v0.6.7` 首营读词试点：将正面 4 座半身矮垣、外侧 2 座高掩体、词盾高度与交战非瞄准降枪位统一推广至全图 6 处营地，并调整窄面板结算摘要版面防止 720p 截断。

## [v0.6.7] - 2026-11-19

- 地面和外谷共享网格顶点，减少道路与地形的重复求值。巡检记录启动分段和首个菜单帧。
- 失败和放弃时保存学习记录。结算显示现实用时。词包与句库分开统计独立答对，提示和照录可以开箱并进入无提示复测。
- 16 道句型题按教材页码校对，分别标明课文原句与教材词组拓展。
- 普通行动首营降低正面垛口、调整词盾挂点。交战时收起训练站大标牌，改装按钮收进独立面板。
- 根目录与包内启动统一。低负载启动采用 GL Compatibility，F6 在当前后端内切换画质。巡检分别记录靶场、普通首营和 B 区。

## [v0.6.6] - 2026-11-18
### 智战烟山：词兵谨慎掩体战术 AI、移动压制射击、动态随机兵力与 30 秒从容休整
- **词兵「谨慎依托掩体 + 移动中压制开火」战术 AI 重构（`word_soldier.gd` / `combat.gd`）**：
  - 彻底重构词兵遭遇战行为状态机，告别旧版“发现主角即直线贴脸死追”的机械冲锋：将每处营地扩充为 **6 座宽距双排错落分布的徽派「高低垛口半身矮垣」**（中央 `1.84m` 实心高墩完全阻断弹道供退避休整，两侧 `0.72m` 护腿矮翼掩护下肢并 100% 无遮挡露出胸口英文词盾与枪口）及周边 `12m ~ 30m` 山林树石天然掩体锚点；
  - 实装掩体槽位动态评分与无冲突认领系统（`claim_tactical_cover`）：交战触发、被侧翼逼近或英文词盾首枪破损（`1/2`）时，词兵立即疾跑转移至空闲掩体，并在机动换位途中朝玩家进行低命中率 **「移动压制点射（`try_moving_suppression`）」**；
  - 实装「答案词盾防遮挡保护」：携带当前题目英文答案的词兵若被障碍物连续遮挡超 `1.2s`，自动侧向闪身探出或换位至可视掩体，杜绝英文选项躲死墙后无法作答；
  - **普通/机密追击边界差异化**：普通行动采用谨慎驻守与 **`44m` 小范围出营追击**（保持安全对峙距离，退离 `44m` 即回防营地）；机密行动保持 `86m` 纵深追击与交替掩护跃进（Bounding Overwatch）。
- **普通 / 机密差异化随机兵力编队（`combat.gd`）**：
  - **普通行动 · 常规**：每波守军动态随机生成 **`3 ~ 4` 名词兵**，减轻低年级学生同时比对 5 块词盾的阅读负担，同时保障 2 营 6 波得分稳超 `260` 撤离线；
  - **机密行动 · 高危**：每波守军动态随机生成 **`3 ~ 6` 名词兵**，在保留 `×1.35` 战利品估值激励的同时赋予每个营地未知的伏击规模悬念。
- **`15s + 15s = 30s` 充裕波次休整与免战窗口（`combat.gd`）**：
  - 将清波后空营刷新延迟延长至 **`15.0` 秒**，并将新刷出波次的免战不拉仇恨保护延长至 **`15.0` 秒**（合计 **`30.0` 秒安全期**），让玩家从容摸箱、整理背包并安全走远离开营地。
- **全量回归验证（`tests/combat.gd` / `tests/slice.gd`）**：
  - 全量 9 大自动化回归套件扩展至 **`366 / 366`** 项检查 100% 零失败通过（新增 `3~4` / `3~6` 随机兵力、掩体唯一认领、破盾换位移动压制点射、普通 `28m` 小范围追击与 `44m` 脱战、`15s+15s` 双段 30 秒休整严格断言）。

---

## [v0.6.5] - 2026-11-18
### 晴云烟山：对标《太平村·江南云海梯田山境》全图明朗青绿云海美学、Vulkan Forward+ 双档渲染与据点波次休整修复
- **对标《太平村·江南云海梯田山境》全图晴空云海与金绿梯田调色（`slice_world.gd` / `tools/generate_v061_textures.py` / `tools/generate_v055_textures.py`）**：
  - **程序化晴空暖金积云天幕（`shader_type sky`）**：以深邃晴朗钴蓝至天青色渐变天幕替代阴郁铅灰天空，并在天球实时生成向阳暖金奶白、背阴天青蓝灰的立体菜花状云海积云与高空纤云，兼顾明朗通透的少儿视觉体验与国风动画意境；
  - **新海诚/吉卜力式树冠冷暖色相推移**：重绘香樟泼墨团簇、丝绦垂柳、暖琥珀乌桕、春竹与**山茶白花灌木**（`azalea_bough.png`），受光冠顶呈温暖春芽金橄榄绿（`#6c8e42 ~ #82a44c`，零刺眼荧光塑料绿），背光暗部自然承接蓝天冷青绿（`#23464b`），配合球冠外扩法线、相机朝向笔触微片（`Mat_SumiDabLeaf`）与暖阳逆光透叶金边，彻底告别灰暗阴郁与绿团塑料感；
  - **金绿稻浪水镜梯田与四重云海奇峰远山**：重绘山下梯田（`rural_paddies_albedo.png` 阳光金绿稻浪与映天水镜稻田交织）及 360° 四重青黛叠嶂全景（`horizon_mountains.png` 向阳绝壁暖光、背阴青蓝冷调与缠山腰云海雾带），并在山谷两侧山麓布置 `FogVolume` 体积云海玉带环抱古村。
- **全图徽派「粉墙黛瓦·三级马头墙」建筑与 CC0 材质统合（`tools/build_v055_assets.py` / `tools/build_v060_assets.py` / `tools/stage_ink_jiangnan_cc0.py` / `combat.gd`）**：
  - 将山下 24 栋村落民居（`horizon_farmhouse`）与溪畔土地石龛（`wayside_shrine`）全面升级为正统徽派「粉墙黛瓦·三级马头墙」形制，实装 Poly Haven CC0 白灰粉墙（含屋檐微雨渍与墙根春苔）、青黛小青瓦与青石板法线贴图；
  - 将 6 处敌营战术掩体重构为江南「粉墙青瓦青石基座战术矮垣」，消除深黑突兀方块。
- **现代 `Vulkan Forward+` 主管线 + `[F6]` 核显友好双档分级（`project.godot` / `slice_world.gd`）**：
  - 升级 Godot 4.7.2 `Vulkan Forward+` 现代桌面管线（`Filmic` 色阶映射 + `FXAA` 抗锯齿 + 零坡面断层近景青黛飞白轮廓线 + 平滑共享地形/溪床顶点法线）；
  - 游戏中按 `[F6]`（或启动参数 `--low-quality` / `低负载启动.cmd`）一键切换核显均衡档（`0.90×` 渲染倍率 + 轻量解析雾，自动关闭体积雾/SSAO/实时阴影）。
- **关键战斗体验修复：据点波次清剿休整间隔与免战搜刮保护（`combat.gd` / `tests/combat.gd`）**：
  - 修复清完一轮 5 名词兵后下一波立即刷新在掩体并瞬间追击玩家的连轴转问题；
  - 全歼当前波次后，营地进入 **`8.5` 秒空营增援倒计时**（HUD 顶部实时跳秒提示），玩家可从容上前按 `[F]` 搜刮词兵掉落包、换弹与打药；增援抵达掩体后额外享有 **`14.0` 秒休整免战期**不主动追击，搜完可安全撤离营地或主动开枪提前迎战下一轮。
- **全量回归与双档高帧率验证（`tests/combat.gd` / `tests/slice.gd` / `tests/capture_v065.gd`）**：
  - 全量 9 大自动化回归套件扩展至 **`364 / 364`** 项检查 100% 零失败通过（新增 `8.5s` 空营搜刮间隔与 `14s` 近距免战保护严格验证）。

---

## [v0.6.4] - 2026-11-18
### 青绿烟山：第一人称双手锁肩近战重塑、江南青绿水墨树竹着色器与枪械风物精雕
- **根除近战挥刀“孤独断臂”：双肩封口拓扑 + 锁肩正向双骨 IK + 双手武术持刀与青瓷金锋刀光（`tools/build_fp_arms.py` / `player.gd` / `weapon.gd`）**：
  - 针对早期挥刀时肩袖开口前探至镜头前方暴露悬空断臂的三大根因，在 Blender 4.5 为 `fp_arms.glb`（严格保持 `39` 骨骼与 `9` 分区材质）新增 `add_sealed_shoulder_caps()` 向锁骨内侧延伸 `13.5cm` 封闭双侧肩袖管口，并以精确余弦定理锁肩正向双骨 IK（`pose_arm_locked_shoulder`）替代旧版反向手腕推肩算法，将左右肩关节严格锁定在 `Camera3D` 镜头后方（`z_cam = +0.08m`），数学上彻底杜绝任何动作露出肩膀末端；
  - 重构 `[2]` 战术匕首与 `[V]` 快刀动作（`pose_knife_idle` / `pose_knife_windup_a/b` / `pose_knife_slash_a/b` 共 10 组 NLA 姿态）：左手战术半指手套+腕表于左前方格挡戒备，右手正握短刀于右前方蓄势，挥刀采用「蓄力引刀 → 爆发斜劈 → 回防收势」三段式曲线，并沿三维贝塞尔轨迹实时生成面向镜头的 **青瓷金锋新月刀光弧面（`_build_slash_arc`）**，双袖始终自屏幕底角自然延展。
- **江南青绿水墨树竹换代与零树影开销立体体积着色器（`tools/generate_v061_textures.py` / `tools/build_v061_assets.py` / `tools/build_v060_assets.py` / `slice_world.gd`）**：
  - 彻底重绘 6 张轻国风团簇写意植物贴图（`camphor_bough.png` 团簇香樟、`willow_curtain.png` 丝绦垂柳、`maple_tallow_bough.png` **乌桕丹枫金赭朱砂秋叶**、`azalea_bough.png` 映山红、`bamboo_spray.png` **水墨“介/个”字写意竹叶**、`bamboo_culm.png` 粉霜竹节）；
  - 在 Blender 4.5 为 `v061_nature_wildlife.glb` 与 `v060_jiangnan_assets.glb` 树冠逐顶点烘焙三维径向+纵向树冠暗部遮蔽（`COLOR_0`），并在 `slice_world.gd` 实现专属 **`Mat_QingluFoliage` 青绿水墨叶片 Shader**（球冠外扩法线锁定 + 内部花青黛绿 `#1b3b36` 至冠顶春茶嫩绿 `#86bc5e` 三维体积渐变 + Half-Lambert 二阶国风色阶 + 暖金逆光透射边 + GPU 微风轻拂 + **`SPECULAR = 0.0` 零塑料反光**），在不恢复任何镂空树叶动态阴影贴图开销的前提下彻底消除旧版“一坨绿色塑料感”。
- **多材质分件精雕枪刀、野外风物底座与飞檐机关词卫（`tools/build_v064_weapons_and_props.py` / `world_loot.gd` / `word_soldier.gd`）**：
  - 重建 **`rifle.glb`（YS-04 青绿战术卡宾枪）**：拆分为 **6 组独立物理表面材质**（哑光玄铁机匣、苍青软玉护木与枪托、精钢枪管导气箍、防滑握把、错金古铜抛壳挺与拉机柄卡笋、弧形弹匣）并烘焙折角腔体 AO；重建 **`tactical_knife.glb`（竹影青锋战术短刀）**：实装苍青伞绳菱格缠柄、古铜吞口护手与尾环、玄铁血槽及青霜开刃；
  - 新建 **`v064_world_props.glb`** 替换野外简陋几何体：含八角束腰青石须弥座石案（`prop_stone_pedestal`）、28 根枯枝交织三枚鸟蛋的盘枝鸟窝（`prop_bird_nest`）、太湖奇石秘缝（`prop_karst_crevice`）与战术词兵掉落箱（`prop_squad_drop_case`）；
  - 将全山词兵重塑为 **「烟山演武机关词卫」**：哑光青灰陶钢甲片、飞檐古铜肩甲、八角斗笠飞檐盔配鎏金帽圈，以及四角古铜包角高对比度电子词盾。
- **全量回归与标准画质高帧率验证（`tests/slice.gd` / `tests/economy.gd` / `tests/capture_v064.gd`）**：
  - 全量 9 大自动化回归套件扩展至 **`363 / 363`** 项检查 100% 零失败通过（新增双肩后锁不穿帮校验、双手持刀入画校验、10 组骨骼姿态与 `Mat_QingluFoliage` 着色器零高光校验）；
  - 标准画质（开启实时阴影，零树叶阴影贴图开销）多视角实测平均 **`160.6–192.5 FPS`**（南坡青绿溪谷远眺达 **`274.4 FPS`**，`P95 = 8.4 ms`，AMD Radeon RX 6600 `1280×720`）。

---

## [v0.6.3] - 2026-11-16
### 真摸金随机爆率爽感系统、放大镜悬念鉴定与烟山双语奇珍图鉴
- **6 阶稀有度体系、「旷世·大红」奇迹池与动态成色鉴定（`rules.gd` / `tools/generate_sfx.py`）**：
  - 稀有度全面升级为 6 阶（`普通·白` / `精良·绿` / `稀有·蓝` / `史诗·紫` / `传说·大金` / **`旷世·大红 #ff4757`**），扩充至 **31 件中英双语风物与战术藏品**，新增 5 件镇山级「旷世·大红」（【烟山之心·赤金龙印】基准 `980` 币、【相控阵超算雷达心】`880` 币、【诚庄先民双龙玉璧】`790` 币、【烟山千年紫芝王】`720` 币、【越窑秘色青瓷盏】`640` 币）；
  - 引入动态成色鉴定（`战损 0.90×` / `标准 1.00×` / `崭新 1.16×` / `极品孤本 1.34×` + `±4%` 估值浮动），机密行动×极品孤本单件最高估值突破 `1,300` 币；
  - 解除路边常规物资箱旧版品质封顶，赋予全图木箱、树丫鸟窝与奇石秘缝真实的低概率「一发入魂出大红/出大金」奇迹爆率池，完美拼写与机密行动叠乘幸运权重；新增 4 组程序化摸金音效（`loot_scan_tick.wav` / `loot_reveal_common.wav` / `loot_reveal_rare.wav` / `loot_mythic_red.wav` 心跳重低音+赤金号角）。
- **密码箱/战利品包「放大镜逐格悬念扫描揭晓」（`cipher_terminal.gd`）**：
  - 解锁容器后，战利品槽位以 `🔍 大型高能反应 [2×2]` / `🔍 搜索物资槽 [1×1]` 遮罩逐格启动声呐扫描；扫描时长按稀有度递进蓄力（普通 `0.25s` → 传说大金 `0.88s` 提示「✦ 发现金色高价值信号！」→ 旷世大红 `1.18s` 触发红金进度条「⚠ 侦测到超高能奇珍波形！！」与重低音揭晓动效），支持按 `[Space]` 或点击卡片瞬间全开。
- **四大动态野外摸金渠道（`world_loot.gd` / `combat.gd` / `minimap.gd`）**：
  - **露天 3D 刷货台（10 处点位每局随机激活 7–8 处）**：石龛青石案、望稻亭石几、烟霞古洞石案、营地行军案等刷新可见旋转 3D 宝物与品质光环，大金/大红自带冲天光柱，走近按 `[F]` 直接秒摸入包；
  - **掏鸟窝 & 探石缝（6 处）**：垂柳树丫、百年古樟、映山红丛、拱桥芦苇、奇石秘缝与竹海鸟窝支持 `0.9s` 放大镜摸索抽奖；
  - **高能异动物资箱（每局随机 2–3 处）**：野外物资箱随机附带金色高能光环与小地图双环标记，必出绿品以上且大金/大红爆率翻倍；
  - **词兵波次战术掉落包**：全歼任意一波 5 名词兵即在战场掉落免拼写战利品箱；本波零失误精准歼敌自动升阶为 **【精英无瑕战利品箱】**。
- **矢量图标、`[B]` 随身摸金背包、`[I]` 3D 宝物旋转检视台与营地【烟山奇珍图鉴】（`loot_ui.gd` / `player.gd` / `main.gd`）**：
  - 为全部 31 件物品绘制独立程序化矢量图标，新增 HUD 顶部「🔥 出大红了！！ / ✦ 摸出大金！」高光横幅；
  - 新增 `[B]` 4 列随身摸金背包（支持英语发音朗读、低值杂物丢弃腾格、一键转入 3D 检视）、`[I]` 独立 `SubViewport` 双光源 3D 旋转宝物检视台，以及营地主界面 **【🏆 烟山奇珍图鉴 · 摸金大红与江南风物双语馆】**（永久记录生涯带出大红/大金数、单局最高摸金纪录与镇馆之宝）。
- **全量回归与标准画质高帧率验证（`tests/economy.gd` / `tests/slice.gd` / `tests/capture_v063.gd`）**：
  - 全量 9 大自动化回归套件扩展至 **`360 / 360`** 项检查 100% 零失败通过（覆盖 6 阶大红估值与存档持久化、露天 3D 拾取、掏鸟窝、敌军波次掉落包、`[B]` 背包、`[I]` 3D 检视台与营地图鉴馆）；
  - 标准画质（开启实时阴影）4 视角实测平均 **`184.0 FPS`**（南坡溪谷含 3D 露天奇珍视角达 **`253.4 FPS`**，AMD Radeon RX 6600 `1280×720`）。

---

## [v0.6.2.1] - 2026-11-15
### 普通/机密双行动模式与烟霞古洞先民凿刻岩画重塑
- **《三角洲行动》风格「普通行动」与「机密行动」双难度分级（`rules.gd` / `combat.gd` / `word_soldier.gd` / `main.gd`）**：
  - **普通行动 · 常规（`operation_tier = "normal"`）**：融合**单兵轮流主攻令牌**与**半额追击命中率（`×0.50`）**——每波 5 名词兵均展开英文词盾伴随展示供玩家比对答题，但同一时刻**仅 1 名主攻词兵**上前瞄准开火（`受瞄×1`），其余 4 名词兵在 `7.6m–8.8m` 扇形列阵伴随且绝不开火，待主攻兵完成射击或阵亡后再轮换下一名；静止基础命中率由 `78%` 降至 `39%`，彻底告别新手期被 5 兵瞬间围殴致死；
  - **机密行动 · 高危（`operation_tier = "confidential"`）**：保留 `v0.6.2` 高压 5 兵协同包抄齐射与全额锁敌命中（`78%` 静止 / `26%` 冲刺），并配套高风险高回报摸金激励——**全图搜刮战利品与首领核心估值 `×1.35`**（如【烟山统领黄金核心】升至 `513` 币、【烟山先民竹简】升至 `459` 币）、**密码箱史诗/传说大金爆率 `+12%`**、**撤离结算经验 `×1.35`**；
  - 主菜单升级为「普通行动 · 常规」「机密行动 · 高危」「自由靶场」三模式并列入口，支持暂停界面无缝切换行动等级重开，旧版存档藏品名录自动兼容迁移。
- **「烟霞古洞」先民壁画还原历史：无边框原生石壁凿刻岩画（`tools/generate_v062_textures.py` / `tools/build_v062_assets.py` / `slice_world.gd` / `exploration.gd`）**：
  - 移除 `v0.6.2` 初版略显现代画板感的镶嵌青绿彩绘面与对称包边石块，重构为**与溶洞原生起伏岩壁（`_art_wall_x`）100% 共面贴合、无任何矩形边框的先民石壁阴刻岩画**；
  - 离线合成直接采样洞壁喀斯特灰岩基底（`limestone_karst.png`），生成具有粗糙石凿凹坑、千年风化剥落裂纹、凿槽顶唇背阴与下唇亮边、切线空间法线贴图（`mural_yanxia_normal.png` / `chronicle_normal.png`）及有机羽化透明边缘的 **西壁《先民岩凿壁画 · 烟山耕读》** 与 **东壁《石壁阴刻 · 烟霞古洞志》**，研读获 **【史诗】烟霞岩画残拓**。
- **全套双模式自动化回归与标准画质高帧率验证（`tests/combat.gd` / `tests/slice.gd` / `tests/capture_v0621.gd`）**：
  - 全量 9 大自动化回归套件扩展至 **`343 / 343`** 项检查 100% 零失败通过（覆盖普通模式单兵轮攻令牌唯一性、半额命中率、机密模式 `×1.35` 战利品与首领核心估值校验）；
  - 标准画质（开启实时阴影）多视角实测稳定保持 **`200+ FPS`**（溶洞无框岩画实机 `196 FPS`，AMD Radeon RX 6600 `1280×720`）。

---

## [v0.6.2] - 2026-11-15
### 秘境探索：迷踪竹石阵与烟霞古洞（千年烟山秘史）
- **「迷踪竹石阵」多岔太湖奇石与毛竹迷宫（`tools/generate_v062_textures.py` / `tools/build_v062_assets.py` / `layout.gd` / `slice_world.gd`）**：
  - 在西岭「烟山诗碑亭」西北侧（`x = -48.10 .. -35.10, z = -36.50 .. -57.50`）铺设青石板引道与石阵前坪，新建 **`5×6` 多岔奇石翠竹迷宫 + 古洞前庭**，在 Blender 4.5 打造轻量化秘境资产包 `game/assets/slice/v062_bamboo_cave.glb`（总面数仅 `7,648` 三角面，全迷宫奇石与翠竹由 `MultiMesh` 空间分块合批渲染）；
  - **南门牌坊、东侧幽径与 `[C]` 奇石矮拱潜行捷径**：南口立青苔石坊（「迷踪竹石阵」），东侧设溪坡侧门，阵心设净空 `1.25m` 的风蚀太湖奇石矮拱（`KarstCrouchArch`：站立 `1.675m` 物理阻挡，按 **`[C]` 蹲伏** 即可钻过直插北庭，亦支持全程站立沿东西迂回曲径通行）；
  - **西隅古石日晷秘藏、东崖摩崖石刻与引路石灯**：阵内散落 6 盏江南青苔六角引路石灯，西侧幽隅藏有古石日晷基座与深藏密码物资箱，东侧崖壁嵌有朱砂题额 **摩崖石刻《竹石清音》**（按 `[F]` 拓读可自动在雷达揭晓古洞秘藏方位）。
- **「烟霞古洞」双厅纵深溶洞、青绿矿物壁画与先民生活遗迹（`slice_world.gd` / `exploration.gd` / `rules.gd` / `minimap.gd`）**：
  - **可步入式双厅喀斯特古洞（`(-41.60, 6.50, -64.00)`，纵深约 `13m`）**：穿过朱砂镌刻「烟霞古洞」洞门步入潮湿石灰岩洞底（内嵌解析碰撞盒与下沉地面消除草皮穿模），顶悬 18 枚钟乳石笋、洞缘立 8 尊石笋，配置 `24m–32m` 距离淡出无阴影暖光/寒玉点光源（洞外零渲染开销）；
  - **前厅西壁《烟山先民耕读图》与东壁《烟霞古洞志》**：离线程序化绘制唐宋青绿山水矿物壁画（描绘诚庄先民采茶梯田、石桥溪流、望稻亭与洞中夜读）及阴刻《烟霞古洞志》碑刻，道出「暮霭竹烟常绕青石崖壁，故名烟山」的地方渊源；研读壁画即获 **【史诗】烟霞丹青残拓**；
  - **内室「一线天光 · 洞中寒潭」、先民茶灶竹简与 3 级秘藏石匣**：洞顶裂隙斜射半透明天光雾柱（`Mat_SkylightMistBeam`）映亮下沉碧玉寒潭；潭畔完整保留先民 **石砌茶灶（余烬暖光+紫砂陶壶）、圆石书案、越窑青瓷茶具、松脂石灯与展开古竹简**；按 `[F]` 品读可当场饮泉回充 **`+20` 生命与 `+15` 护盾**，并获 **【传说·大金】烟山先民竹简**；东侧暗龛额外部署 **3 级密码箱「烟霞古洞秘藏石匣」**。
- **全套自动化物理/导航验证与标准画质高帧率保持（`tests/slice.gd` / `tests/capture_v062.gd`）**：
  - 全量 9 大自动化回归套件共 **`339 / 339`** 项检查 100% 零失败通过（含奇石矮拱站立阻挡 vs `[C]` 蹲伏实机物理穿过、古洞全程步行进入、三大历史遗迹交互回血与大金入包）；
  - 标准画质（开启实时阴影）4 视角实测平均帧率达 **`216.9 FPS`**（`P95 = 5.6 ms`，AMD Radeon RX 6600 `1280×720`）。

---

## [v0.6.1.2] - 2026-11-14
### 词兵波次与仇恨机制重塑、高空飞鸟受击判定与标准画质高帧率优化
- **全山 6 营地 × 3 波 × 5 词兵待命/拉怪与分层部位判定（`layout.gd` / `combat.gd` / `word_soldier.gd` / `minimap.gd`）**：
  - 将全图战斗布局扩展为 **6 处山地营地**（林间古道营地、山道拦截营地、B区竹林统领营、西岭山坡营地、东坡茶岭营地、西北高地营地），每处营地固定 **3 波 × 每波 5 名词兵**；
  - **彻底根除交战中途原地复活**：追击中阵亡的词兵保持淘汰状态（`5 → 4 → 3 → 2 → 1 → 0`），系统严格从当前存活追兵携带的英文单词中抽取中文出题；唯有全歼本波全部 5 名追兵后，下一波才在**营地原出生地刷新并保持巡逻待命（`PATROL`）**，玩家需返回营地警戒圈或主动开火拉怪才会触发新一波追击；肃清全部 3 波即永久占领该营地；
  - **部位分层击杀（1 枪爆头 vs 2 枪破词盾）**：独立划分头顶光学核心弱点（`head_area`）与胸前全息电子词盾（`shield_area`）；命中正确词兵头部 **1 枪直接秒杀**（B区统领为 1 枪重创破防），命中全息词盾/躯干则需 **2 枪击毙**（第 1 枪打裂词盾 `1/2` 且单词继续显示，第 2 枪彻底粉碎击杀）；
  - **打错零伤害 + 波次敌攻叠加惩罚**：误击错误单词的词兵（无论射击还是刀砍）对敌方造成 **0 生命 / 0 护盾伤害**，并使本波剩余敌军攻击力叠加 **`+25%`**（`1.00× → 1.25× → 1.50× → 1.75× → 2.00×`，全歼本波或脱离追击后重置）。
- **高空盘旋白鹭与起飞山鸟真实受击反馈（`wildlife.gd` / `main.gd`）**：
  - 修复天际盘旋的 6 只高空白鹭（`sky_egrets`）缺失碰撞体及卡宾枪射程上限（`85m`）不足的问题：将射击射线有效距离扩展至 `155m`，为全部高空白鹭与起飞状态山鸟挂载高空受击判定球体；命中后触发金色暴击准星、受击音效与漫天白羽化光粒子，盘旋消散并于 `15s` 后重返天际。
- **标准画质渲染与 CPU/GPU 全链路性能优化（`slice_world.gd` / `layout.gd` / `wildlife.gd` / `word_soldier.gd` / `minimap.gd`）**：
  - 关闭全图 Alpha-Scissor 镂空树冠与毛竹叶的双向实时阴影贴图投射（消除每帧约 37.5 万无 Early-Z 镂空三角面的阴影光栅化开销），新增单次合批柔和树冠地影（`CanopyShadeDiscs`）保留自然林下斑驳暗影，近景建筑/角色/地形实时阴影保持开启；
  - 为 `MultiMeshInstance3D` 引入 **`36m × 36m` 空间区块分块（Spatial Sector Chunking）**，恢复 GPU 视锥体剔除（Frustum Culling）与按区块远距隐藏；
  - 新增预烘焙 `O(1)` 双线性地形高度网格（`Layout.fast_height`）替代每帧百余次 38 段溪流折线距离求值，并为远距待命词兵/野生动物骨骼、全图 `Label3D` 3D 文字标签及 `20Hz` 战术小地图补齐距离休眠与节流重绘；标准画质（开启实时阴影）多视角基准实测由 `v0.6.1.1` 的约 `31–39 FPS` 跃升至平均 **`168.9 FPS`**（`P95 = 8.8 ms`，AMD Radeon RX 6600 `1280×720`）。

---

## [v0.6.1.1] - 2026-11-14
### 战术身法、桥梁缓坡与生灵骨骼动作精修
- **第一人称战术身法与《三角洲行动》风格键位（`player.gd` / `main.gd` / `exploration.gd` / `challenge.gd`）**：
  - 实装 **`[C]` 蹲伏（Crouch）** 与 **`[Z]` / `[Ctrl]` 卧倒（Prone）** 三态身法：视角高度（`1.58m → 1.04m → 0.46m`）与胶囊体碰撞盒底部严格锚定平顺插值，起身前执行 5 射线头顶净空防卡模检测（`can_stand_to`），蹲/趴同步降低移速、枪口后坐力（`×0.74` / `×0.52`）与敌方命中率；
  - 实装 **`[Q]` / `[E]` 混合掩体探头（Lean Left / Right）**：无缝兼顾 **长按闪身探头（`>= 0.22s` 松键自动回正）** 与 **短按切换探头（`< 0.22s` 锁定/再按回正）**，带侧向防穿墙射线限幅与冲刺自动收身；
  - 交互键统一调整为 **`[F]`**（开箱破译/奇植采集/碑刻/电台/撤离），读音重播调整为 **`[X]`**（密码终端保留 `[Tab]`），HUD 新增实时姿态显示（如 `姿态：蹲伏·右探`）。
- **全图跨溪桥梁与东岸上山缓坡重整（`layout.gd` / `slice_world.gd`）**：
  - 为南桥（`z = 7.0` → 望稻亭）、中桥（`z = -24.0` → 东岭崖台）、上游木桥（`z = -46.5` → 东岭侦察电台）与北段汀步（`z = -73.5` → 东南竹海）新增平缓登山支线（`BRANCHES`），加宽引桥衔接鞍部、调顺东坡高程锚点并铺设青石板古道，彻底解决过桥后陡壁卡脚爬不上山的问题（`tests/navigation.gd` 纯步行零跳跃实测通过）。
- **硬核搜打撤生命机制与高坡锁敌修复（`combat.gd` / `word_soldier.gd` / `main.gd`）**：
  - **取消脱战自动回血/自动回盾**：离开交战区后生命值与护盾不再凭空恢复，需通过 `[H]` 应急医疗包（`+45 HP / +25 盾`）、`[T]` 肾上腺素能量饮（`+12 HP / +18 盾` + 持续回盾）、`[F]` 山野奇植标本或实战 3 连击奖励（`+6 盾`）恢复；
  - 修复高斜坡与敌后锁敌丢失 Bug：按最近存活词兵距离与 `8.0s` 警戒记忆维持前哨锁定，升级双高度斜坡视线检测与水平射程判定，激活全小队 4 名词兵协同迎战（深度战术 AI 留待 `v0.7.0` 专项升级）。
- **9 类野生动物真实骨骼动画、松鼠爬树与野猪反击冲撞（`tools/build_v0611_wildlife_rigs.py` / `wildlife.gd`）**：
  - 在 Blender 4.5 导出 9 套独立 `Skeleton3D + AnimationPlayer` 骨骼蒙皮资产（`game/assets/slice/wildlife/animal_*.glb`）：野猪、赤狐、野兔四足奔跑摆腿，天际 6 只白鹭与林间山鸟真实扇翅/滑翔交替（翼展 `1.45m`），锦鲤、河虾与山蟹全骨骼游动横行，彻底告别静态模型平移；
  - **松鼠受惊爬树**：受惊后冲向最近香樟/青枫树干，四爪抱树垂直向上攀爬（`Climb` 骨骼动作）并在高处树干警觉张望；
  - **小野猪反身冲撞（Gore）**：紧追逃跑野猪（`< 8.8m`）有概率激怒其调头亮出象牙獠牙猛冲，实战撞中玩家造成 **`15` 点直接生命伤害 + `5` 点护盾损耗** 并附带物理击退。

---

## [v0.6.1] - 2026-11-14
### 江南山林水系与生灵精修
- **真实下切凹槽鹅卵石山溪与南界无缝出流（`layout.gd` / `slice_world.gd`）**：
  - 将山间小溪重构为下切约 `0.52m`、两岸微隆 `+0.38m` 的真实 U 型凹槽河道，铺设 Poly Haven CC0 湿润鹅卵石河床（`StreamChannelBed`）并与 `ContinuousGround` 岸坡材质 100% 同公式融合，沿岸贴坡排布 MultiMesh 卵石、芦苇（`prop_reed_clump`）与香蒲（`prop_cattail_clump`），消除早期溪水悬浮路面无边界问题；
  - 将内侧 `1m` 连续高精度地形扩展至 `[-60..60] × [-120..36]`，外围 `OuterRiceValley` 重构为 `1m → 2m → 8m` 三级无 T 型裂缝过渡网格，彻底修复南侧栅栏外地皮翘起与空白裂缝；小溪自北泉（`z = -111`）穿过南栅栏顺坡直汇山下江南灌溉水渠（`z = 166`）；
  - 重做围栏立柱与斜切横档算法：涉溪木桩严格垂直深扎入凹槽溪底，相邻立柱间横档采用平行斜切矩阵严丝合缝连接，同步清除围栏外悬空巨石。
- **江南乡土乔木、有节毛竹林与坡野植被换代（`tools/generate_v061_textures.py` / `tools/build_v061_assets.py` / `tools/build_v060_assets.py`）**：
  - 结合 Poly Haven CC0 树皮扫描贴图与自研边缘色彩外扩（RGB Dilation）植物枝叶贴图，在 Blender 4.5 构建 **江南香樟（`tree_camphor`）**、**江南垂柳（`tree_willow`）**、**乌桕/三角枫（`tree_maple_tallow`）**、**有节毛竹与竹丛（`bamboo_culm_single` / `bamboo_clump`）**、**映山红花丛（`prop_azalea_bush`）**，并同步重做「百年古樟」树冠层次，彻底告别早期大坨色块与简陋贴片树；
  - 远景诚庄村落全面移除欧式尖顶圣诞雪松，沿岸与村舍旁换植江南垂柳、香樟、乌桕与毛竹丛；在山坡与栅栏旁合批铺设 900+ 野草丛、映山红灌木、林下蕨类与苔藓倒木，并配合核显视距分级剔除保障流畅帧率。
- **8 类开放社区与自建山野水生生灵（`wildlife.gd` / `tools/fetch_v061_assets.py` / `tools/generate_sfx.py`）**：
  - 引入 Polyfork（CC BY 4.0）与 Blender 精修动物模型，全图栖息扩充至 **8 大物种共 52 只互动生灵 + 5 只远空盘旋白鹭**：野兔（×8）、小松鼠（×7）、**藏于映山红灌木丛受惊冲锋的小野猪（×5）**、**山坡敏捷赤狐（×5）**、**枝头/溪畔受惊振翅高飞的山斑鸠与白鹭（×9）**、溪流锦鲤（×7）、溪石山蟹（×5）及**向后弹尾逃逸的清溪河虾（×6）**，配套合成 `boar_charge.wav` 与 `bird_flap.wav`。
- **战术终端 HUD 排版修复（`main.gd`）**：
  - 扩展左上角战术终端面板高度并优化行高间距，修复实战多条件任务文本折行与下方行动提示重叠问题。

---

## [v0.6.0] - 2026-11-13
### 古今交织：江南地标重塑
- **程序化书法碑匾与江南人文地标资产包（`tools/generate_v060_textures.py` / `tools/build_v060_assets.py`）**：
  - 在 Blender 4.5 新建轻量化江南古建与地标资产包 `game/assets/slice/v060_jiangnan_assets.glb`（总面数 `16,376` 三角面，面向 Vega 8 核显性能预算设计）：含双层重檐歇山式「望稻亭」（`7,160` 面）、缓坡青石单孔拱桥与护岸翼墙（`1,544` 面）、古道界碑（`84` 面）、四柱飞檐「烟山诗碑亭」（`3,308` 面）、虬枝红绸百年古樟（`1,204` 面）、土地石龛（`3,052` 面）与青石板古道单块单元（`24` 面）；
  - 通过 Python PIL 离线渲染题字牌匾与阴刻青石碑文贴图（`plaque_wangdao.png`、`stele_poem.png`、`stele_boundary.png`），直接烘焙至 GLB 材质中（不随仓分发系统字体文件）。
- **五大江南核心人文景观实装与流线重整（`layout.gd` / `exploration.gd` / `slice_world.gd`）**：
  - **东岭「望稻亭」观景台（`(33.5, 20.8)`）**：朝南俯瞰诚庄稻田与农舍山岚全景，配可登临石阶斜坡、美人靠围栏、石桌茶器及「望稻亭」木匾；
  - **溪谷「青石单孔拱桥」与「古道界碑」**：替代中游简易木桥并设无卡跳缓坡拱面与八字翼墙，桥西畔立「烟山古境 / 东望诚庄稻田 / 西入竹溪幽林」青石界碑；
  - **西岭「烟山诗碑亭」**：以传统四柱飞檐诗碑亭替代早期方尖碑造型，亭檐悬挂「烟山诗碑亭 · 按 [E] 研读」提示牌，保持 `[E]` 古诗研读与交互兼容；
  - **北麓「百年古樟与土地石龛」 + `MultiMesh` 青石板古道**：百年老樟系红绸庇荫供奉双烛暖光的土地石龛（低负载模式自动关闭点光源），沿主路线贴合山坡倾角铺设青石板古道（`MultiMeshInstance3D` 单次批渲染）；
  - 主菜单更新为 `v0.6.0 · 古今交织：江南地标重塑` 与五大地标简报，保留前序战术、双武器、生态与跑酷全部机制。

---

## [v0.5.6] - 2026-11-13
### 远景光影协同与立体山岚视野调优
- **统一环境色调映射与天空球漫反射（`slice_world.gd`）**：
  - 将 `Environment` 从 `TONE_MAPPER_LINEAR` 升级为 `TONE_MAPPER_FILMIC`（柔和压制高光过曝），并切换 `AMBIENT_SOURCE_SKY`（天空球环境光权重 `0.78`），太阳俯角微调至 `-47°`、阴影覆盖距延展至 `56m`；同步匹配 `#6b8ea0 → #bdcbc0` 天际线色温与 `#b1c3b7` 青岚远景指数雾。
- **修复稻田过曝、草坡衔接与菲涅耳泛白问题（`tools/generate_v055_textures.py` / `slice_world.gd`）**：
  - 重新标定 `rural_paddies_albedo.png` 江南梯田反射率与草地斑驳，使 `OuterRiceValley` 近坡端直接复用 `ContinuousGround` 泥草材质与法线实现零接缝过渡；移除会在日照下产生二次增亮的预烘焙泛白雾色及低角度水田镜面炫光（`SPECULAR = 0.02`），消除远景刺眼亮斑。
- **3D 外围浅山群与农舍松林植被协同（`slice_world.gd` / `tools/build_v055_assets.py`）**：
  - 基于中心差分平滑法线扩建 `[-288..288] × [-332..244]` 的连续起伏 **3D 浅山浅丘**包裹盆地，与 `HorizonMountainsSkirt`（日照方位角随动山岚环幕）无接缝融合；
  - 移除 Kenney 远景松木误导出的 `metallic=1.0` 青色金属反光并替换为温润松青材质，将树群簇拢分布于村舍旁与浅山脊；重构农舍灰泥白墙与石砌底座（关闭日间发光窗），并优化南坡排水支流河床与柔性渐变，彻底告别平面拼贴与断层观感。

---

## [v0.5.5] - 2026-11-13
### 烟山生境与全景视野：山间溪流、动植物生态与围栏稻田远景
- **贯穿全图的山间活水溪流与 3 座可通行木桥（`layout.gd` / `slice_world.gd` / `minimap.gd`）**：
  - 沿 `STREAM_Z_MIN (-111)` 至 `STREAM_Z_MAX (26)` 开凿蜿蜒河床，生成水面高度自北向南严格稳降（`>= 0.018m/m`）的澄澈活水溪流（`MountainStreamWater`），并在 `z = 7.0, -24.0, -46.5` 架设 3 座带缓坡引桥与木护栏的实木山溪桥，小地图同步绘制蓝色溪道与桥面标记。
- **4 类动态林栖与水生动物（`wildlife.gd` / `tools/build_v055_assets.py` / `main.gd`）**：
  - 在 Blender 4.5 制作低模轻量化生态模型组 `v055_eco_assets.glb`，全图投放 24 只生灵：**小野兔（×6）**、**小松鼠（×5）**、**溪流小鱼（×8）** 与 **溪石螃蟹（×5）**；
  - 采用独立碰撞层 `HIT_LAYER = 16` 实现零干扰判定：靠近平原/树旁小兔与松鼠或开火声波及均会惊动其受惊逃跑；卡宾枪射击（含自由靶场）或 `[2]/[V]` 匕首挥砍命中后化作林间微光约 `1.85s` 消散并定期在远处重生；首次近距离发现各物种播报英文语音与 `+5` 分。
- **坡野奇花异草与 8 处英文 `[E]` 植物标本点（`wildlife.gd` / `slice_world.gd` / `tools/generate_sfx.py`）**：
  - MultiMesh 合批生成 240+ 株野红花、金黄花、山紫花、红蘑菇与林间灌丛，并点缀自建**溪畔夜光幽兰（`flora_glow_orchid`）** 与 **朱果奇蕨（`flora_berry_fern`）**；新增 8 处 `[E]` 交互植物学单词/例句辨识点，首次辨识 `+5` 积分并在实战回复生命护盾，配套合成 `animal_flee.wav`、`animal_hit.wav`、`flora_collect.wav`。
- **实木围栏边界取代空气墙 + 360° 立体梯田稻田、农舍与远山全景（`slice_world.gd` / `tools/generate_v055_textures.py`）**：
  - 在 `x = ±52m`、`z = -112m / +26m` 沿起伏山坡铺设连续山腰木栅栏及隐形围界碰撞体（`FencePerimeterWall`），彻底消除早期透明空气墙与虚无边际；栏外铺开无缝程序贴图 `rural_paddies_albedo.png` 驱动的 **3D 江南梯田稻田（`OuterRiceValley`）**、24 栋白墙黑瓦农舍、山下林木、南侧水田支流及 360° **远山青岚环幕（`HorizonMountainsSkirt` / `horizon_mountains.png`）**。

---

## [v0.5.4] - 2026-11-13
### 立体跳格子探索、幽谷石窟秘宝、双语战地线报与雷达空投支线
- **3 条真实物理校验「立体跳格子（Parkour）」攀爬寻宝路线（`layout.gd` / `tactical_props.gd` / `slice_world.gd` / `main.gd`）**：
  - 全跳台步高控制在 `0.50m–0.64m`（角色跳跃峰值 `0.961m`）且平台宽度 `>= 1.40m`，并在 `tests/slice.gd` 中通过真实 `CharacterBody3D` 按键走跳逐阶实测登顶；
  - **路线 A · 西岭集装箱高台叠跳（`PARKOUR_CONTAINERS`）**：经垫脚石→木栈板→下层集装箱顶（藏【深藏物资箱 #8】）→侧翼悬梯→上层集装箱顶，拾取【货柜高台备弹箱】并破译 **Tier 2【西岭货柜暗箱】**；
  - **路线 B · 竹林补给棚顶脚手架（`SHELTER_BAMBOO`）**：沿补给棚东侧至北侧 5 级实木脚手架爬上实心棚顶，中层平台提供【棚侧烟雾EMP】，屋顶安置 **Tier 2【竹林棚顶精密箱】**（原地面位置升级至棚顶）；
  - **路线 C · 烟山观察哨悬崖螺旋塔跳（`WATCHTOWER`）**：升级为 7 级外围螺旋钢木平台，二层放置【观察哨备弹箱】，登顶三层摘取 **Tier 2【观察哨顶层秘宝】**。
- **幽谷石窟大金与 4 处深藏秘宝箱（`tactical_props.gd` / `slice_world.gd`）**：
  - 将 **Tier 3 传说级【山崖秘窟空投箱】** 迁入山道西侧泛着琥珀提灯暖光的幽谷石窟（`CAVE_GROTTO`）洞室内部；
  - 沿双岩裂谷（`CLEFT_CACHE`）、货柜中层顶、东岭崖龛（`EAST_OVERLOOK`）与东南竹海崖隅（`SE_BAMBOO_CACHE`）新增 4 只深藏常规物资箱（`45` 币高回报，全图常规箱扩充至 10 只、密码金库箱扩充至 5 只、野外战术补给扩展至 16 处）。
- **双语战地线报网（4 处）+ 侦察电台 / 卫星空投支线（2 处）（`exploration.gd` / `minimap.gd` / `grade5a.json`）**：
  - 新增 4 处战地线报板（`prop_intel_board`），以五年级上册核心空间介词（`on top of` / `between` / `behind` / `inside` / `beside`）配离线 TTS 英文朗读引导寻宝，破译即 `+20/+25` 分并在小地图消除对应秘宝迷雾；
  - 新增 **【东岭侦察电台】**（`RECON_RADIO`）抢修与 **【北脊紧急空投信标】**（`AIRDROP_BEACON`）激活支线：破译电台立享 **全图战术雷达扫描**（点亮所有高台暗箱与隐藏物资），并奖励 `+45` 分、`+1` 烟雾EMP、`+1` 备弹匣及史诗战利品；空投信标奖励 `+40` 分、`+2` 备弹匣与大金空投奖励，并新增 `radio_scan.wav`、`airdrop_call.wav` 合成音效与 Blender 4.5 `parkour_intel_assets.glb`。

---

## [v0.5.3] - 2026-11-13
### 双武器近战、枪匠配件 2.0、局内道具与 B 区重装首领战
- **双武器切换与 Blender 手持战术匕首（`tools/build_fp_arms.py` / `tools/build_v053_assets.py` / `weapon.gd` / `player.gd`）**：
  - 扩展 `fp_arms.glb` 至 **8 套 NLA 骨骼动作**（新增 `pose_knife_idle`、`pose_knife_slash_a`、`pose_knife_slash_b`），并通过 Godot `BoneAttachment3D("hand.R")` 精确锚定自建军规战术直刀（`tactical_knife.glb`），持刀全手抓握零穿模；
  - 支持 `[1]` / `[2]` / 滚轮在「YS-04 卡宾枪」与「战术匕首」间切换，持刀提升 `+12%` 移速，支持 `[V]` 一键快刀；背后处决小兵造成 `115` 致命近战伤害并稳定回收 `+1` 弹匣备弹，彻底打通近战风险回报循环。
- **实战有限备弹与野外战术补给（`rules.gd` / `slice_world.gd` / `combat.gd` / `player.gd`）**：
  - 区分自由靶场（无限弹药）与「部署战术行动」实战（有限备弹，初始 `2×` 弹匣，空弹触发干火提示）；沿山路新增 7 处 `5.56 军用弹药箱`、3 处 `[G] 烟雾/EMP 手雷` 与 3 处 `[T] 肾上腺素能量饮` 3D 拾取点（`tactical_pickups.glb`）。
- **枪匠 2.0 三槽位实装配件与 `[G]` / `[T]` 战术道具（`rules.gd` / `main.gd` / `weapon.gd` / `combat.gd`）**：
  - 营地商店升级为 3×5（15 项）枪匠改装台：支持点击已购配件在同槽位间切换或卸下（`optic` / `muzzle` / `grip`），实装 **2 倍战术棱镜**（`36°` 开镜视野+透视绿点）、**钛合金消音器**（低噪消焰不惊扰未警戒敌军）、**双室制退器**（后坐力 `-35%`）、**战术直角握把**（开镜速度提升与平移加速）及 **模块化携行弹挂**（4× 起步弹匣）、**特战腰带**（2 雷 + 2 针）；
  - 实战中 `[G]` 投掷烟雾/EMP 手雷麻痹 `9m` 内敌军 `3.8s` 并生成持续 `8s` 的战术烟雾区阻断狙击激光；`[T]` 肾上腺素能量饮恢复 `+12 HP / +18 护盾` 并提供 `10s` `+24%` 移速与持续回盾。
- **B 区重装首领「铁甲词尊 · 烟山统领」与反绕过平衡（`word_soldier.gd` / `combat.gd` / `rules.gd`）**：
  - 在 B 区竹林部署 450 HP 重装首领（`BOSS_WARDEN`），包含重甲减伤（体命中 `6` / 爆头 `16`）、词盾破防开启胸口反应堆核心弱点（4.2s 暴击 `42` HP）、3 阶段转场召唤侦察机与地面红圈蓄力轰炸（24 HP 警告预警，冲刺跑出闪避）；
  - 击败首领奖励 +60 分、传说大金【烟山统领黄金核心（380 币）】、解锁随机研发图纸，并清除 B 区主阵地；同时修复实战营地 0 号靶场刷分漏洞（实战不计分），正式撤离要求 `>= 260 分 + 攻克 >= 2 前哨 + 击败 B 区首领`。

---

## [v0.5.2] - 2026-11-12
### Blender 4.5 + CC0 社区高模：写实人体雕刻级第一人称战术手臂与 39 骨骼绑定
- **告别程序化抽象几何体手臂（`tools/build_fp_arms.py` / `game/assets/slice/fp_arms.glb` / `weapon.gd`）**：
  - **官方 CC0 真实人体雕刻模型引入**：引入 Blender Studio 官方 CC0 `Human Base Meshes Bundle v1.4.1`（`GEO-body_male_realistic` 多级雕刻解剖手部与前臂拓扑，保留拇指大鱼际肌群、指腹肉垫、指节褶皱与独立指甲盖细节）及 ambientCG CC0 1K 织物/皮革 PBR 扫描贴图（`Fabric030`、`Leather026`）；
  - **多层战术装具与材质精修**：基于雕刻面组（FaceSets）与拓扑边环构建防刮格纹（Ripstop）橄榄绿战术作战服衣袖、无锯齿战术束口、哑光微纤/皮革半指战术手套、碳纤维指节护甲、真实暖肤色裸露指节与独立指甲材质，并在左手腕装配 3D 战术遥测腕表（含尼龙表带与青绿微光屏幕）；
  - **39 骨骼蒙皮与 5 套战术动作姿态**：为左右上臂、前臂、桡尺骨防拧转扭转骨（`forearm_twist`）、手掌及十指完整三节指骨建立 **39 根 `Skeleton3D` 骨骼** 与平滑解剖权重，内置腰射（`pose_hip`）、全息开镜（`pose_ads`，拇指前伸 C-clamp 握法且 **100% 零遮挡准星**）、开火食指扣动扳机（`pose_fire`）、换弹左手下探抓握并拔插弹匣（`pose_reload_reach` / `pose_reload_pull`）五套骨骼动作实时插值；
  - **森林涂装联动与合规溯源**：解锁「森林涂装」时自动切换林地迷彩防刮布衣袖贴图（`arm_sleeve_forest.jpg`），全部 CC0 社区资产哈希与转换记录完整写入 `game/THIRD_PARTY.txt` 与 `game/licenses/Slice-CC0-sources.txt`。

---

## [v0.5.1] - 2026-11-12
### 第一人称拟真战术手臂与枪械联动
- **解决步枪悬空问题（`weapon.gd`）**：为 YS-04 卡宾枪构建拟真第一人称双臂握持骨骼——含防刮格纹（Ripstop）战术护袖、魔术贴袖口、碳纤维护指战术手套、露指贴合握把指节与左手腕钛金属战术手环；右手食指随开火扣动扳机，左手平时稳托前护木，**换弹时左手自动下探握持弹匣协同拔插**，开镜（ADS）时零遮挡全息瞄具视野，且装备「森林涂装」时袖口迷彩同步切换。

### 营地帐篷、补给箱与全图道具写实化改造
- **告别早期简陋卡通白模（`tactical_props.gd` / `slice_world.gd` / `exploration.gd` / `word_soldier.gd`）**：
  - **可进入前线指挥帐篷**：替换原无贴图卡通帐篷，采用做旧橄榄绿帆布缝线纹理、钢管 A 字桁架、地钉拉绳、木质防潮地台、内置暖光营灯与作战地图桌；
  - **营地军需细节**：重做加强筋金属油桶、军械无线电工作台、石刻纹理方尖碑与硬表面双涵道侦察无人机机体；
  - **三级差异化宝箱建模**：常规物资箱（军规木箱+青色单字密码锁）、Tier 1 前哨补给箱（托盘加固箱）、Tier 2 史诗精密金库箱（枪灰紫光防护箱，开箱掀盖）、Tier 3 传说大金空投舱（金边防撞滑撬+顶部金色信标灯，开箱掀盖）。

### 阶梯式英语解锁机制（单词 → 词组 → 课本整句）
- **常规物资箱改为「英文单词拼写」解锁**：全图 6 处常规物资箱由免试直捡升级为 **1 关核心英文单词拼写开箱**（无门槛限制，完美拼对额外 `+10` 积分并提升精良/稀有品质概率，雷达同步显示青色物资点）。
- **高价值/大金密码箱升级为「多关连破（词组+整句）」**：
  - **前哨补给箱（Tier 1）**：`核心单词 → 重点词组` 双关连破；
  - **竹林精密箱（Tier 2，史诗/大金）**：`重点词组 → 五上教材短句` 双关连破；
  - **山道特级空投箱（Tier 3，高爆传说大金）**：`进阶词汇 → 重点词组 → 五上课本完整句子` 三重加密破译！
- **人性化等价判分**：智能兼容句末标点省略（`. ! ?`）、常见缩写与展开互换（如 `It's` ↔ `It is`、`don't` ↔ `do not`、`Let's` ↔ `Let us`）及英美拼写变体（`favourite` ↔ `favorite`），支持 `[Tab]` 键快捷听取标准发音。

### 细节打磨与 Bug 修复
- **满包开箱防丢金与一键置换**：修复 `v0.5.0` 中背包满格时无法开箱或替换按钮（`_swap_lowest`）为空实现的问题；现在即使满包也可正常破译开箱，未装入的高价值大金自动暂存箱内并按价值降序排列，支持一键替换背包最低值物资！
- **错词本点击真发音**：修复局末错词复盘界面「点击单词可听标准发音」未绑定点击事件的遗留问题，支持点击任意错词实时朗读。
- **跨局状态复位**：修复开箱掀盖角度与暂存战利品在新开局时的完整重置，以及自由靶场暂停后点击继续按钮的模式保持。

---

## [v0.5.0] - 2026-11-12
### 核心战斗与撤离平衡性重塑（告别无脑通关）
- **三大战术兵种与山道三哨所防线**：移除开局强制等待 35 秒的枯燥靶场限制，直接部署进入 **林间前哨（4波）**、新增 **山道拦截哨（3波）** 与 **B·竹林重兵阵地（5波）** 三大交战区；引入 **突击词盾机甲**、**浮空侦察无人机（高速绕翼包抄）** 与 **重装激光狙击卫兵（28米超远红外激光锁定）** 三类差异化敌人，索敌半径扩至 `19–24m`，每小队同时开火上限提升至 3 名。
- **撤离门槛大幅升级**：撤离积分需求由 `100` 分提升至 **`260` 分**，且实战模式下 **必须至少攻克 1 处词兵前哨** 方可激活 B 点信标，撤离信标坚守读条延长至 **5 秒**。
- **可充能战术护盾与应急医疗包**：新增 `30` 点自动充能纳米护盾（升级后 `60` 点）与 `[H]` 键应急医疗包（恢复 `+45` 生命与 `+25` 护盾），攻克前哨额外奖励 `+30` 积分与医疗包补给。

### 高价值密码箱拼写破译与摸金爽感升级
- **准确英文拼写开箱（`CipherTerminal`）**：全图设普通、金库、特级空投三级密码箱；开启时弹出战术破译终端，需根据中文释义与字母骨架提示 **键盘准确输入英文单词** 解锁。前 2 次内准确拼出触发 **「完美破译」**（`+25` 积分并大幅提升史诗/传说爆率）；连续拼错 2 次自动展示完整拼写并朗读发音，引导孩子对照输入解锁（零卡死、强记忆）。
- **五级稀有度战利品与藏品图鉴**：新增 **普通（白）/ 精良（绿）/ 稀有（蓝）/ 史诗（紫）/ 传说·大金（金）** 5 级物资体系（含量子词典原型机、烟山古铜虎符等 15 种特色藏品），支持 HUD 彩色品质胶囊与营地大金图鉴收集。
- **军需商店扩充至 9 项升级**：新增全息精准瞄具、二阶战术弹鼓（20发）、纳米护盾核心、急救扩容包等实用战术改装。
- **全套战术音效与打击反馈**：补齐命中清脆音、错误警报音、密码按键/开箱音、史诗出金音效与准星动态命中反馈（`×`）。

### 画面精修与学习深度进化
- **第一人称步枪与战术 HUD 重做**：彻底移除突兀的绿色圆柱体假手臂，升级双色金属枪身与 **机瞄全息反射镜（右键开镜光学中心精准对齐）**；将原先拥挤的 11 块面板精简为清爽的 **四角战术 HUD**；修复山坡巨石悬空问题，为木棚、路牌、观察哨与掩体赋予木纹/金属质感材质，并优化远景竹林物理碰撞体数量。
- **离线标准英文发音与听音辨词**：接入 Windows 原生离线英文语音（`[Q]` 键随时重听发音，答题与破译同步朗读，实战穿插电台听音辨词题）。
- **智能干扰项与掌握度追踪**：升级同词性/相近长度/同首字母干扰项算法，杜绝靠短语长度或大写盲猜；新增单字掌握度持久化追踪（`mastery`），并将五上数学与古诗支线扩充为各 6 题随机题池（选项顺序自动打乱）。

---

## [v0.4.0] - 2026-11-07
- 构建约 100 米 A 山脚营地至 B 竹林补给点连续地形山路、竹林 MultiMesh 植被与扫描岩石。
- 初版 YS-04 步枪动画、两处词兵巡逻区、三处跨学科探索点（英语 `next to`、数学平移、古诗《山居秋暝》）与 100 分撤离闭环。
