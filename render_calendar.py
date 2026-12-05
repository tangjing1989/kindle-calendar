#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Kindle 万年历渲染器 v2
- 输墨水屏优化的 16 级灰度 PNG
- 任意分辨率等比自适应（设计基准 1072x1448）
用法:
    python3 render_calendar.py --out calendar.png
    python3 render_calendar.py --width 600 --height 800 --out kt4.png
    python3 render_calendar.py --date 2026-12-07 --out d.png
"""
import argparse
import calendar
import datetime as dt
import os

from PIL import Image, ImageDraw, ImageFont
import cnlunar

FONT_CANDIDATES = [
    "/System/Library/Fonts/Supplemental/Songti.ttc",
    "/usr/share/fonts/opentype/noto/NotoSerifCJK-Regular.ttc",
    "/usr/share/fonts/opentype/noto/NotoSerifCJK-Bold.ttc",
    "/usr/share/fonts/truetype/noto/NotoSerifCJK-Regular.ttc",
]
FONT_PATH = os.environ.get("CAL_FONT", "")
BLACK, INK, GRAY, LIGHT, HAIR = 0, 20, 105, 158, 196
_CACHE = {}
_FACES = None


def _faces():
    """扫描字体文件里的所有字面，返回 [(index, family, style)]"""
    global _FACES
    if _FACES is not None:
        return _FACES
    cands = [FONT_PATH] if FONT_PATH else []
    cands += [p for p in FONT_CANDIDATES if p not in cands]
    _FACES = []
    for path in cands:
        if not os.path.exists(path):
            continue
        for i in range(16):
            try:
                nm = ImageFont.truetype(path, 24, index=i).getname()
            except Exception:
                break
            _FACES.append((path, i, nm[0], nm[1]))
        if _FACES:
            break
    return _FACES


def F(size, weight="regular"):
    key = (int(size), weight)
    if key in _CACHE:
        return _CACHE[key]
    want = {"black": [("black",), ("bold",)],
            "bold": [("bold",), ("semibold",), ("regular",)],
            "light": [("light",), ("regular",)],
            "regular": [("regular",), ("light",)]}[weight]
    faces = _faces()
    pick = None
    for (style,) in want:
        for f in faces:
            if style.lower() in f[3].lower() and "sc" in f[2].lower():
                pick = f
                break
        if pick:
            break
    if not pick and faces:
        pick = faces[0]
    if pick is None:
        raise SystemExit("找不到中文字体，请用 CAL_FONT 指定宋体/思源宋体路径")
    _CACHE[key] = ImageFont.truetype(pick[0], int(size), index=pick[1])
    return _CACHE[key]


def text(d, xy, s, font, fill=INK, anchor="ls"):
    d.text(xy, s, font=font, fill=fill, anchor=anchor)


def spaced(d, xy, s, font, fill=INK, tracking=0, anchor="ls"):
    if not tracking:
        return text(d, xy, s, font, fill, anchor)
    widths = [d.textlength(ch, font=font) for ch in s]
    total = sum(widths) + tracking * (len(s) - 1)
    x, y = xy
    if anchor[0] == "m":
        x -= total / 2
    elif anchor[0] == "r":
        x -= total
    va = anchor[-1]
    for ch, w in zip(s, widths):
        d.text((x, y), ch, font=font, fill=fill, anchor="l" + va)
        x += w + tracking


def hline(d, x1, x2, y, color=HAIR, w=2):
    d.rectangle([x1, y, x2, y + w - 1], fill=color)


def vline(d, x, y1, y2, color=HAIR, w=2):
    d.rectangle([x, y1, x + w - 1, y2], fill=color)


def lunar(year, month, day):
    return cnlunar.Lunar(dt.datetime(year, month, day, 12, 0), godType='8char')


def sha_dir(day_branch):
    """三合局定煞方：申子辰煞南，寅午戌煞北，亥卯未煞西，巳酉丑煞东"""
    for group, direction in (("申子辰", "南"), ("寅午戌", "北"),
                             ("亥卯未", "西"), ("巳酉丑", "东")):
        if day_branch in group:
            return direction
    return ""


def pick_items(items, n=4, maxlen=4):
    seen, out = set(), []
    for it in sorted(items, key=len):
        if len(it) <= maxlen and it not in seen:
            seen.add(it)
            out.append(it)
        if len(out) >= n:
            break
    return out


def render(date, W=1072, H=1448, out="calendar.png", note=""):
    S = H / 1448.0
    px = lambda v: int(round(v * S))
    img = Image.new("L", (W, H), 255)
    d = ImageDraw.Draw(img)
    M = px(76)

    L = lunar(date.year, date.month, date.day)
    iso_week = date.isocalendar()[1]
    weekday_cn = "星期" + "一二三四五六日"[date.weekday()]
    lunar_month = L.lunarMonthCn.replace("大", "").replace("小", "")
    lunar_big = lunar_month + L.lunarDayCn
    ganzhi = f"{L.year8Char}年 {L.month8Char}月 {L.day8Char}日"
    year_cn = L.lunarYearCn.replace("零", "〇")

    # ===== 页眉 =====
    hy = px(118)
    spaced(d, (M, hy), f"{year_cn} · {L.chineseYearZodiac}年", F(px(26)), GRAY,
           tracking=px(5))
    text(d, (W - arg_w(M), hy), f"第 {iso_week} 周", F(px(26)), GRAY, anchor="rs")
    hline(d, M, W - M, px(150))

    # ===== 主视觉 =====
    big = F(px(276), "light")
    day_str = f"{date.day:02d}"
    base_y = px(516)
    text(d, (M - px(6), base_y), day_str, big, INK, anchor="ls")
    num_w = d.textlength(day_str, font=big)

    rx = M + num_w + px(58)
    vline(d, rx - px(26), px(268), px(470), HAIR, 2)

    text(d, (rx, px(300)), f"{date.month} 月", F(px(44)), GRAY, anchor="ls")
    text(d, (rx, px(372)), weekday_cn, F(px(44)), GRAY, anchor="ls")
    text(d, (rx, px(478)), lunar_big, F(px(94), "bold"), BLACK, anchor="ls")

    nxt = L.nextSolarTerm
    ndate = dt.date(L.nextSolarTermYear, *L.nextSolarTermDate)
    delta = (ndate - date).days
    term_txt = f"{nxt} · {'今天' if delta == 0 else str(delta) + ' 天后'}"

    # ===== 干支信息 =====
    hline(d, M, W - M, px(556))
    text(d, (M, px(602)), ganzhi, F(px(34)), INK, anchor="ls")
    text(d, (W - M, px(602)), term_txt, F(px(30)), LIGHT, anchor="rs")

    new_year = dt.date(date.year + 1, 1, 1)
    left_days = (new_year - date).days
    text(d, (M, px(648)), f"距 {new_year.year} 元旦 {left_days} 天", F(px(26)), LIGHT, anchor="ls")
    text(d, (W - M, px(648)), f"{L.lunarSeasonName} · {L.starZodiac}", F(px(26)), LIGHT, anchor="rs")

    # ===== 宜 / 忌 =====
    top = px(692)
    hline(d, M, W - M, top)
    col = (W - 2 * M) // 2
    vline(d, M + col, top + px(34), top + px(196), HAIR, 2)

    def block(x0, label, items):
        tag = px(50)
        by = top + px(52)
        d.rectangle([x0, by, x0 + tag, by + tag], outline=BLACK, width=2)
        text(d, (x0 + tag / 2, by + tag / 2 + px(2)), label,
             F(px(29), "bold"), BLACK, anchor="ms")
        tx = x0 + tag + px(26)
        avail = col - tag - px(50)
        per_col = 2
        for i, it in enumerate(items):
            cx = tx + (i // per_col) * (avail // 2)
            cy = by + px(34) + (i % per_col) * px(52)
            text(d, (cx, cy), it, F(px(34)), INK, anchor="ls")

    yi = pick_items(L.goodThing, 4) or ["诸事不宜"]
    ji = pick_items(L.badThing, 4) or ["无"]
    block(M, "宜", yi)
    block(M + col + px(30), "忌", ji)

    # 冲煞行
    sy = top + px(232)
    text(d, (M, sy), f"冲{L.chineseZodiacClash.split('冲')[1]} · 煞{sha_dir(L.day8Char[1])}",
         F(px(26)), LIGHT, anchor="ls")
    text(d, (W - M, sy), f"值神 {L.today12DayGod} · {L.today28Star}",
         F(px(26)), LIGHT, anchor="rs")

    # ===== 月历 =====
    grid_rule_y = px(944)
    hline(d, M, W - M, grid_rule_y)
    cols, cw = 7, (W - 2 * M) / 7
    head_y = grid_rule_y + px(40)
    for i, wd in enumerate("一二三四五六日"):
        text(d, (M + cw * (i + 0.5), head_y), wd, F(px(24)), GRAY, anchor="ms")

    lead = date.replace(day=1).weekday()
    ndays = calendar.monthrange(date.year, date.month)[1]
    rows = (lead + ndays + 6) // 7
    foot_y = H - px(56)
    grid_start = head_y + px(38)
    row_h = min(px(70), (foot_y - px(44) - px(52) - grid_start) / max(1, rows - 1))

    terms = {dd: n for n, (m, dd) in L.thisYearSolarTermsDic.items() if m == date.month}
    for day in range(1, ndays + 1):
        idx = lead + day - 1
        cx = M + cw * (idx % 7 + 0.5)
        cy = grid_start + (idx // 7) * row_h
        today = day == date.day
        if today:
            top_pad, h = px(1), px(60)
            d.rounded_rectangle([cx - px(26), cy - top_pad, cx + px(26), cy - top_pad + h],
                                radius=px(9), fill=BLACK)
        text(d, (cx, cy + px(30)), str(day),
             F(px(29), "bold" if today else "regular"), 255 if today else INK, anchor="ms")

        ld = lunar(date.year, date.month, day)
        if day in terms:
            sub, sub_f = terms[day], F(px(18), "bold")
        elif ld.lunarDayCn == "初一":
            sub, sub_f = ld.lunarMonthCn.replace("大", "").replace("小", ""), F(px(17))
        else:
            sub = ld.lunarDayCn[1:] if len(ld.lunarDayCn) == 3 else ld.lunarDayCn
            sub_f = F(px(18))
        text(d, (cx, cy + px(47)), sub, sub_f, 255 if today else LIGHT, anchor="ms")

    # ===== 页脚 =====
    hline(d, M, W - M, foot_y - px(26))
    text(d, (M, foot_y), f"本年第 {date.timetuple().tm_yday} 天 · {L.year8Char}年 {lunar_month}",
         F(px(23)), LIGHT, anchor="ls")
    text(d, (W - M, foot_y), note or "每日 00:05 自动刷新", F(px(23)), LIGHT, anchor="rs")

    img = img.convert("L").point(lambda v: 255 if v > 238 else (0 if v < 38 else v))
    img.save(out, "PNG", optimize=True)
    return out


def arg_w(m):
    return m


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--date", default=None)
    ap.add_argument("--width", type=int, default=1072)
    ap.add_argument("--height", type=int, default=1448)
    ap.add_argument("--out", default="calendar.png")
    ap.add_argument("--note", default="")
    a = ap.parse_args()
    day = dt.date.fromisoformat(a.date) if a.date else dt.date.today()
    print(render(day, a.width, a.height, a.out, a.note))