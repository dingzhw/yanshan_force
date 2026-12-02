"""Generate v0.10.0_dev2 Jingtang Primary School PBR textures, township shop signs & classroom signage.

Key visual anchors:
- Warm orange / terracotta small exterior ceramic wall tiles ('小块橘色外墙瓷砖') PBR (albedo/normal/rough)
- Cream mosaic trim tiles, courtyard brick pavers, brick-red EPDM running track, street asphalt
- Modern non-Jiangnan school gate plaque ('鲸塘中心小学'), 1F Lobby Honor Wall ('荣誉榜')
- 8 authentic side-by-side Chinese county-town shopfront signboards across the street:
    文博书店·学生文具 / 鲸塘便民超市 / 老周五金水暖店 / 菜鸟驿站·鲸塘快递 /
    阿香早餐包子铺 / 康泰大药房 / 新时尚理发店 / 诚心修车·电动车行
- Traffic sign ('前方学校 减速慢行'), Classroom 3D Green Chalkboard, Rear Blackboard Newspaper & Bulletin
All JPEGs are written cleanly via Pillow without APP2 ICC profiles for 100% Godot 4.7.2 compatibility.
"""
from __future__ import annotations

import pathlib
import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = pathlib.Path(__file__).resolve().parents[1]
OUT_DIR = ROOT / "game" / "assets" / "slice"


def load_font(size: int) -> ImageFont.FreeTypeFont | ImageFont.ImageFont:
    font_candidates = [
        ROOT / "game" / "assets" / "font" / "NotoSansSC.ttf",
        ROOT / "third_party" / "noto-sans-sc" / "NotoSansSC[wght].ttf",
    ]
    for fp in font_candidates:
        if fp.exists():
            try:
                f = ImageFont.truetype(str(fp), size)
                try:
                    f.set_variation_by_axes([700])
                except Exception:
                    pass
                return f
            except Exception:
                pass
    return ImageFont.load_default()


def build_orange_small_tile_pbr():
    """1024x1024 seamless small rectangular orange ceramic wall tiles (classic Chinese primary school)."""
    W, H = 1024, 1024
    rng = np.random.default_rng(20261129)
    cols, rows = 16, 32
    tw, th = W // cols, H // rows
    grout = 4

    albedo = np.zeros((H, W, 3), dtype=np.float32)
    height = np.zeros((H, W), dtype=np.float32)
    rough = np.full((H, W), 0.88, dtype=np.float32)
    albedo[:, :] = np.array([204.0, 196.0, 186.0], dtype=np.float32)
    micro = rng.normal(0.0, 3.2, (H, W, 1)).astype(np.float32)

    for r in range(rows):
        y0 = r * th
        y1 = y0 + th
        x_shift = (tw // 2) if (r % 2 == 1) else 0
        for c in range(cols + 1):
            tile_id = (r * 97 + (c % cols) * 31) % 997
            trng = np.random.default_rng(10000 + tile_id)
            base_r = trng.uniform(210.0, 236.0)
            base_g = trng.uniform(112.0, 138.0)
            base_b = trng.uniform(56.0, 76.0)
            if trng.random() < 0.14:
                base_r -= 14.0
                base_g -= 16.0
                base_b -= 10.0
            elif trng.random() < 0.14:
                base_r += 8.0
                base_g += 14.0
                base_b += 12.0

            tile_r = trng.uniform(0.36, 0.46)
            x_start = c * tw - x_shift
            ix0 = x_start + grout // 2
            ix1 = x_start + tw - grout // 2
            iy0 = y0 + grout // 2
            iy1 = y1 - grout // 2

            for gx in range(ix0, ix1):
                wx = gx % W
                dx = min(gx - ix0, ix1 - 1 - gx)
                bx = min(1.0, (dx + 0.5) / 3.0)
                col_slice = slice(iy0, iy1)
                ys = np.arange(iy0, iy1, dtype=np.float32)
                dy = np.minimum(ys - iy0, (iy1 - 1) - ys)
                by = np.minimum(1.0, (dy + 0.5) / 3.0)
                bev = np.minimum(bx, by)
                grad = 1.0 + 0.04 * (1.0 - (ys - iy0) / max(1.0, float(iy1 - iy0)))
                albedo[col_slice, wx, 0] = base_r * grad
                albedo[col_slice, wx, 1] = base_g * grad
                albedo[col_slice, wx, 2] = base_b * grad
                height[col_slice, wx] = 0.25 + 0.75 * bev
                rough[col_slice, wx] = tile_r

    albedo = np.clip(albedo + micro, 0.0, 255.0).astype(np.uint8)
    Image.fromarray(albedo, "RGB").save(OUT_DIR / "jingtang_orange_tile_albedo.jpg", format="JPEG", quality=92, optimize=True)

    gx_arr = (np.roll(height, -1, axis=1) - np.roll(height, 1, axis=1)) * 2.2
    gy_arr = (np.roll(height, -1, axis=0) - np.roll(height, 1, axis=0)) * 2.2
    nx, ny, nz = -gx_arr, gy_arr, np.ones_like(height)
    inv = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz)
    nrgb = np.stack([(nx * inv * 0.5 + 0.5) * 255.0, (ny * inv * 0.5 + 0.5) * 255.0, (nz * inv * 0.5 + 0.5) * 255.0], axis=-1)
    Image.fromarray(np.clip(nrgb, 0, 255).astype(np.uint8), "RGB").save(OUT_DIR / "jingtang_orange_tile_normal.jpg", format="JPEG", quality=92, optimize=True)

    r_u8 = np.clip(rough * 255.0 + rng.normal(0.0, 4.0, (H, W)), 0, 255).astype(np.uint8)
    Image.fromarray(r_u8, "L").save(OUT_DIR / "jingtang_orange_tile_rough.jpg", format="JPEG", quality=90, optimize=True)


def build_cream_tile_pavers_and_asphalt():
    rng = np.random.default_rng(20261130)
    W, H = 512, 512

    # 1) Cream-white small exterior trim mosaic tiles
    img = np.full((H, W, 3), [216.0, 212.0, 204.0], dtype=np.float32)
    cols, rows = 8, 16
    tw, th = W // cols, H // rows
    for r in range(rows):
        for c in range(cols):
            v = rng.uniform(-5.0, 5.0)
            img[r * th + 2 : (r + 1) * th - 2, c * tw + 2 : (c + 1) * tw - 2] = [242.0 + v, 236.0 + v, 224.0 + v]
    img = np.clip(img + rng.normal(0, 2.5, (H, W, 1)), 0, 255).astype(np.uint8)
    Image.fromarray(img, "RGB").save(OUT_DIR / "jingtang_cream_tile_albedo.jpg", format="JPEG", quality=90, optimize=True)

    # 2) School courtyard brick pavers
    pav = np.full((H, W, 3), [170.0, 168.0, 164.0], dtype=np.float32)
    pcols, prows = 8, 8
    pw, ph = W // pcols, H // prows
    for r in range(prows):
        for c in range(pcols):
            is_warm = ((r + c) % 4 == 0)
            v = rng.uniform(-7.0, 7.0)
            col = [208.0 + v, 186.0 + v, 168.0 + v] if is_warm else [196.0 + v, 194.0 + v, 188.0 + v]
            pav[r * ph + 3 : (r + 1) * ph - 3, c * pw + 3 : (c + 1) * pw - 3] = col
    pav = np.clip(pav + rng.normal(0, 4.5, (H, W, 1)), 0, 255).astype(np.uint8)
    Image.fromarray(pav, "RGB").save(OUT_DIR / "jingtang_plaza_paving_albedo.jpg", format="JPEG", quality=90, optimize=True)

    # 3) Brick-red rubber EPDM running track
    trk = np.zeros((H, W, 3), dtype=np.float32)
    trk[:, :] = [184.0, 78.0, 62.0]
    trk += rng.normal(0.0, 7.5, (H, W, 3))
    for ly in (6, 128, 256, 384):
        trk[ly : ly + 5, :] = [242.0, 240.0, 236.0]
    Image.fromarray(np.clip(trk, 0, 255).astype(np.uint8), "RGB").save(OUT_DIR / "jingtang_track_albedo.jpg", format="JPEG", quality=90, optimize=True)

    # 4) County-town dark grey asphalt street surface
    asp = np.full((H, W, 3), [74.0, 78.0, 84.0], dtype=np.float32)
    asp += rng.normal(0.0, 9.0, (H, W, 3))
    # Subtle pebble speckles
    speck = rng.random((H, W)) > 0.96
    asp[speck] += 26.0
    Image.fromarray(np.clip(asp, 0, 255).astype(np.uint8), "RGB").save(OUT_DIR / "jingtang_street_asphalt.jpg", format="JPEG", quality=88, optimize=True)

    # 5) Warm terrazzo classroom & lobby floor tile (512x512, soft speckled cream-stone — ZERO glare!)
    ter = np.full((H, W, 3), [194.0, 190.0, 182.0], dtype=np.float32)
    gsize = 128
    for r in range(4):
        for c in range(4):
            v = rng.uniform(-4.0, 4.0)
            ter[r * gsize + 2 : (r + 1) * gsize - 2, c * gsize + 2 : (c + 1) * gsize - 2] = [218.0 + v, 214.0 + v, 205.0 + v]
    ter += rng.normal(0.0, 3.0, (H, W, 1))
    dots = rng.random((H, W)) > 0.975
    ter[dots] = [162.0, 158.0, 150.0]
    Image.fromarray(np.clip(ter, 0, 255).astype(np.uint8), "RGB").save(OUT_DIR / "jingtang_terrazzo_floor.jpg", format="JPEG", quality=90, optimize=True)


def build_campus_signage():
    # 1) Modern School Gate Signboard ('鲸塘中心小学')
    sign = Image.new("RGB", (1024, 256), (176, 46, 34))
    dr = ImageDraw.Draw(sign)
    dr.rectangle([10, 10, 1013, 245], outline=(245, 206, 102), width=6)
    dr.rectangle([20, 20, 1003, 235], outline=(228, 168, 72), width=2)
    f_big = load_font(104)
    f_sub = load_font(34)
    title = "鲸塘中心小学"
    tb = dr.textbbox((0, 0), title, font=f_big)
    tw = tb[2] - tb[0]
    dr.text(((1024 - tw) // 2 + 3, 31), title, font=f_big, fill=(92, 22, 16))
    dr.text(((1024 - tw) // 2, 28), title, font=f_big, fill=(255, 234, 152))
    sub = "JINGTANG PRIMARY SCHOOL"
    sb = dr.textbbox((0, 0), sub, font=f_sub)
    dr.text(((1024 - (sb[2] - sb[0])) // 2, 166), sub, font=f_sub, fill=(252, 240, 210))
    sign.save(OUT_DIR / "jingtang_gate_sign.png", format="PNG", optimize=True)

    # 2) Main Building 1F Lobby Honor Wall ('鲸塘中心小学 · 荣誉榜')
    hw = Image.new("RGB", (1024, 512), (246, 240, 228))
    dr = ImageDraw.Draw(hw)
    dr.rectangle([0, 0, 1024, 134], fill=(182, 48, 36))
    dr.rectangle([14, 14, 1010, 498], outline=(226, 164, 62), width=7)
    f_h1 = load_font(62)
    f_h2 = load_font(36)
    f_h3 = load_font(30)
    t1 = "★ 鲸塘中心小学 · 教学主楼一楼大厅 ★"
    b1 = dr.textbbox((0, 0), t1, font=f_h1)
    dr.text(((1024 - (b1[2] - b1[0])) // 2, 28), t1, font=f_h1, fill=(255, 238, 168))
    motto = "校训：勤学 · 善思 · 乐群 · 强体"
    bm = dr.textbbox((0, 0), motto, font=f_h2)
    dr.text(((1024 - (bm[2] - bm[0])) // 2, 164), motto, font=f_h2, fill=(176, 56, 36))
    dr.line([(90, 228), (934, 228)], fill=(216, 164, 96), width=3)
    guide_lines = [
        "← 左侧西楼梯间 / 右侧东楼梯间 →  按 [F] 选择楼层",
        "二楼 · 五年级（1）班教室：班长小林【黑板三关】+ 小美【听音闪电战】",
        "一楼大厅出正门：南望校前街八间乡镇商铺 / 西去操场参加单词派对",
    ]
    for i, gl in enumerate(guide_lines):
        gb = dr.textbbox((0, 0), gl, font=f_h3)
        dr.text(((1024 - (gb[2] - gb[0])) // 2, 260 + i * 70), gl, font=f_h3, fill=(44, 54, 68) if i != 1 else (28, 102, 72))
    hw.save(OUT_DIR / "jingtang_honor_wall.png", format="PNG", optimize=True)

    # 3) Classroom 3D Green Chalkboard Texture
    rng = np.random.default_rng(20261201)
    cb_arr = np.full((512, 1024, 3), [28.0, 66.0, 46.0], dtype=np.float32)
    yy, xx = np.mgrid[0:512, 0:1024]
    dust = np.exp(-(((xx - 512.0) / 360.0) ** 2 + ((yy - 270.0) / 170.0) ** 2)) * 16.0
    cb_arr += dust[:, :, None] + rng.normal(0, 2.8, (512, 1024, 1))
    cb = Image.fromarray(np.clip(cb_arr, 0, 255).astype(np.uint8), "RGB")
    dr = ImageDraw.Draw(cb)
    dr.rectangle([18, 18, 1006, 494], outline=(196, 224, 206), width=3)
    f_cb1, f_cb2, f_cb3 = load_font(54), load_font(36), load_font(28)
    lines = [
        ("Welcome to Grade 5(1) English Class!", f_cb1, (255, 244, 184), 46),
        ("五年级（1）班 · 英语黑板互动课堂", f_cb2, (238, 250, 242), 130),
        ("1. Fill in the blank  ·  2. Match words  ·  3. Listen & Spell", f_cb3, (176, 238, 212), 214),
        ("靠近黑板或班长小林按 [F] 答题 → 赢取【博学星徽 ★】", f_cb2, (255, 222, 128), 312),
        ("找英语课代表小美按 [F] 挑战【听音闪电战】赢【聪耳星徽 ★】", f_cb3, (186, 244, 236), 406),
    ]
    for txt, fn, col, y in lines:
        bb = dr.textbbox((0, 0), txt, font=fn)
        dr.text(((1024 - (bb[2] - bb[0])) // 2, y), txt, font=fn, fill=col)
    cb.save(OUT_DIR / "jingtang_chalkboard.png", format="PNG", optimize=True)

    # 4) Rear Classroom Blackboard Newspaper ('五年级（1）班英语角黑板报')
    rb = Image.new("RGB", (1024, 384), (32, 68, 52))
    dr = ImageDraw.Draw(rb)
    dr.rectangle([14, 14, 1010, 370], outline=(248, 208, 118), width=4)
    f_r1, f_r2 = load_font(48), load_font(30)
    r_title = "★ 英语角黑板报 · ENGLISH CORNER ★"
    bt = dr.textbbox((0, 0), r_title, font=f_r1)
    dr.text(((1024 - (bt[2] - bt[0])) // 2, 34), r_title, font=f_r1, fill=(255, 232, 148))
    r_lines = [
        "Today's Words: library · playground · classroom · science · computer",
        "每周英语之星：小林 · 小美 · 阿明   |   指导老师：韩老师",
        "小提示：课后去西侧操场找阿明比拼单词射击赛，再来找韩老师开大副本！",
    ]
    for i, rl in enumerate(r_lines):
        bl = dr.textbbox((0, 0), rl, font=f_r2)
        dr.text(((1024 - (bl[2] - bl[0])) // 2, 134 + i * 70), rl, font=f_r2, fill=(230, 248, 236))
    rb.save(OUT_DIR / "jingtang_rear_board.png", format="PNG", optimize=True)

    # 5) Campus Noticeboard Poster (Updated for 7-Star Campus Quest Storyline!)
    nb = Image.new("RGB", (1024, 512), (248, 242, 230))
    dr = ImageDraw.Draw(nb)
    dr.rectangle([0, 0, 1024, 108], fill=(224, 108, 44))
    dr.rectangle([14, 14, 1010, 498], outline=(218, 104, 42), width=6)
    f_h = load_font(50)
    f_b = load_font(28)
    h_txt = "★ 鲸塘中心小学 · 校园七星单词派对 ★"
    hb = dr.textbbox((0, 0), h_txt, font=f_h)
    dr.text(((1024 - (hb[2] - hb[0])) // 2, 24), h_txt, font=f_h, fill=(255, 248, 226))
    body_lines = [
        "1. 校门找门卫张大叔：寻回校前街与广场遗落的 3 件英文失物",
        "2. 进教学楼走楼梯上二楼教室：找小林闯黑板三关 + 找小美听音闪电战",
        "3. 去西侧塑胶操场：与阿明同学比拼 60 秒英语单词射击大赛",
        "4. 迎击东篮球场与后院矮楼的 3 伙雾隐帮机密窃贼 + 收集 4 处校园线索",
        "5. 每亮 1 颗星皆获副本增益！找升旗台韩老师开启【天空圣斗士】大副本！",
    ]
    for idx, bl in enumerate(body_lines):
        dr.text((44, 136 + idx * 68), bl, font=f_b, fill=(52, 44, 38) if idx < 4 else (196, 60, 24))
    nb.save(OUT_DIR / "jingtang_bulletin.png", format="PNG", optimize=True)

    # 6) Street Traffic Sign ('前方学校 减速慢行')
    ts = Image.new("RGB", (512, 512), (28, 92, 186))
    dr = ImageDraw.Draw(ts)
    dr.rectangle([14, 14, 498, 498], outline=(248, 250, 255), width=10)
    # Yellow warning triangle top half
    dr.polygon([(256, 48), (112, 266), (400, 266)], fill=(250, 206, 42), outline=(28, 28, 32))
    f_t1, f_t2 = load_font(78), load_font(62)
    for txt, fn, y, col in [("!", f_t1, 140, (28, 28, 32)), ("前方学校", f_t2, 300, (255, 255, 255)), ("减速慢行", f_t2, 392, (255, 232, 118))]:
        bb = dr.textbbox((0, 0), txt, font=fn)
        dr.text(((512 - (bb[2] - bb[0])) // 2, y), txt, font=fn, fill=col)
    ts.save(OUT_DIR / "jingtang_road_sign.png", format="PNG", optimize=True)


def build_township_shop_signboards():
    """Generate 8 authentic, colorful Chinese county-town shopfront fascia signboards (1024x256 each)."""
    shops = [
        # (filename, bg_rgb, border_rgb, main_text, main_rgb, sub_text, sub_rgb)
        ("jingtang_shop_0.png", (184, 36, 36),  (252, 214, 96),  "文博书店 · 学生文具",  (255, 246, 178), "小学教辅 · 练习本 · 笔袋美术用品", (255, 234, 218)),
        ("jingtang_shop_1.png", (232, 112, 26), (255, 244, 186), "鲸塘便民超市",        (255, 255, 255), "零食冷饮 · 日用百货 · 粮油副食",  (255, 242, 194)),
        ("jingtang_shop_2.png", (24, 78, 164),  (228, 240, 255), "老周五金水暖店",      (255, 255, 255), "电料开关 · 水管配件 · 现场配钥匙", (186, 224, 255)),
        ("jingtang_shop_3.png", (22, 126, 224), (255, 216, 62),  "菜鸟驿站 · 鲸塘快递",  (255, 255, 255), "快递收发 · 包裹寄存 · 乡镇便民点", (255, 234, 136)),
        ("jingtang_shop_4.png", (166, 34, 28),  (250, 200, 82),  "阿香早餐包子铺",      (255, 236, 148), "现蒸肉包 · 现磨豆浆 · 葱油拌面",  (255, 244, 224)),
        ("jingtang_shop_5.png", (24, 134, 74),  (236, 255, 240), "✚ 康泰大药房",        (255, 255, 255), "医保定点 · 家庭常备 · 免费量血压", (214, 255, 226)),
        ("jingtang_shop_6.png", (36, 42, 66),   (238, 86, 98),   "新时尚理发店",        (255, 238, 206), "精剪造型 · 学生特惠理发 · 洗剪吹", (196, 224, 255)),
        ("jingtang_shop_7.png", (234, 184, 26), (26, 64, 138),   "诚心修车 · 电动车行",  (22, 46, 108),   "补胎换电瓶 · 自行车配件维修",      (42, 56, 86)),
    ]
    f_main = load_font(94)
    f_sub = load_font(36)
    for fname, bg, border, mtxt, mcol, stxt, scol in shops:
        im = Image.new("RGB", (1024, 256), bg)
        dr = ImageDraw.Draw(im)
        # Authentic subtle horizontal panel stripes + crisp border frame
        dr.rectangle([0, 178, 1024, 256], fill=(max(0, bg[0] - 24), max(0, bg[1] - 24), max(0, bg[2] - 24)))
        dr.rectangle([10, 10, 1013, 245], outline=border, width=6)
        mb = dr.textbbox((0, 0), mtxt, font=f_main)
        mw = mb[2] - mb[0]
        dr.text(((1024 - mw) // 2 + 3, 27), mtxt, font=f_main, fill=(24, 24, 28))
        dr.text(((1024 - mw) // 2, 24), mtxt, font=f_main, fill=mcol)
        sb = dr.textbbox((0, 0), stxt, font=f_sub)
        sw = sb[2] - sb[0]
        dr.text(((1024 - sw) // 2, 188), stxt, font=f_sub, fill=scol)
        im.save(OUT_DIR / fname, format="PNG", optimize=True)


def main():
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    build_orange_small_tile_pbr()
    build_cream_tile_pavers_and_asphalt()
    build_campus_signage()
    build_township_shop_signboards()
    print("[TEXTURES] Generated Jingtang PBR tiles, 8 Chinese township shop signs, honor wall & classroom signage!")


if __name__ == "__main__":
    main()
