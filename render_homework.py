#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Kindle 作业看板渲染器（大卡片打卡风）
- 输入 JSON：{"date":"YYYY-MM-DD","items":[{"subject":"数学","task":"...","done":false,"note":"..."}]}
- 输出墨水屏 16 级灰度 PNG
用法:
    python3 render_homework.py --data homework.json --out board.png
    python3 render_homework.py --out board.png          # 用内置样例
"""
import argparse
import datetime as dt
import json
import os

from PIL import Image, ImageDraw

from render_calendar import F, text, hline, BLACK, INK, GRAY, LIGHT, HAIR

WEEK_CN = "一二三四五六日"


def wrap_cjk(d, s, font, max_w):
    """按宽度折行，返回行列表"""
    lines, cur = [], ""
    for ch in s:
        if d.textlength(cur + ch, font=font) <= max_w:
            cur += ch
        else:
            if cur:
                lines.append(cur)
            cur = ch
    if cur:
        lines.append(cur)
    return lines or [""]


def mock_data():
    today = dt.date.today().isoformat()
    return {
        "date": today,
        "items": [
            {"subject": "数学", "task": "口算练习第 12 页，错题订正", "done": False, "note": "注意进位"},
            {"subject": "语文", "task": "抄写第 8 课生字并各组两个词", "done": True, "note": ""},
            {"subject": "英语", "task": "默写 Unit 6 单词，家长签字", "done": False, "note": "听录音跟读 10 分钟"},
            {"subject": "阅读", "task": "课外阅读 30 分钟", "done": False, "note": ""},
        ],
    }


def render(data, W=1072, H=1448, out="board.png"):
    S = H / 1448.0
    px = lambda v: int(round(v * S))
    img = Image.new("L", (W, H), 255)
    d = ImageDraw.Draw(img)
    M = px(76)

    day = dt.date.fromisoformat(data["date"]) if data.get("date") else dt.date.today()
    items = data.get("items", [])
    done = sum(1 for it in items if it.get("done"))
    total = len(items)

    # ===== 页眉 =====
    title = "今日作业"
    text(d, (M, px(108)), title, F(px(64), "bold"), BLACK, anchor="ls")
    prog = f"{done} / {total}" if total else "0 / 0"
    text(d, (W - M, px(118)), prog, F(px(44), "bold"), INK, anchor="rs")

    sub = f"{day.month} 月 {day.day} 日 · {WEEK_CN[day.weekday()]}"
    text(d, (M, px(206)), sub, F(px(30)), GRAY, anchor="ls")
    if total:
        pct = round(done / total * 100)
        text(d, (W - M, px(206)), f"完成 {pct}%", F(px(30)), GRAY, anchor="rs")
    hline(d, M, W - M, px(258))

    # ===== 卡片列表 =====
    if not items:
        text(d, (W / 2, H / 2 - px(20)), "今天没有作业", F(px(48), "bold"), GRAY, anchor="mm")
        text(d, (W / 2, H / 2 + px(50)), "好好休息", F(px(30)), LIGHT, anchor="mm")
    else:
        top = px(306)
        gap = px(24)
        avail = H - top - px(110)
        card_h = min(px(190), (avail - gap * (len(items) - 1)) // len(items))
        tag_w = px(118)
        pad = px(40)
        circle_r = px(34)
        circle_x = M + pad + circle_r
        cy0 = top

        for i, it in enumerate(items):
            y = cy0 + i * (card_h + gap)
            done_flag = bool(it.get("done"))
            subject = it.get("subject", "")
            task = it.get("task", "")
            note = it.get("note", "")

            # 卡片底框
            d.rounded_rectangle([M, y, W - M, y + card_h], radius=px(24),
                                outline=HAIR, width=px(3))

            # 状态圆
            cxc, cyc = circle_x, y + card_h // 2
            if done_flag:
                d.ellipse([cxc - circle_r, cyc - circle_r, cxc + circle_r, cyc + circle_r],
                          fill=BLACK)
                # 白色对勾
                lw = px(8)
                d.line([(cxc - px(16), cyc), (cxc - px(4), cyc + px(14)),
                        (cxc + px(18), cyc - px(14))], fill=255, width=lw, joint="curve")
            else:
                d.ellipse([cxc - circle_r, cyc - circle_r, cxc + circle_r, cyc + circle_r],
                          outline=INK, width=px(5))

            # 科目标签
            tag_x = cxc + circle_r + px(30)
            tag_y = cyc - px(34)
            d.rounded_rectangle([tag_x, tag_y, tag_x + tag_w, tag_y + px(68)],
                                radius=px(14), fill=232)
            text(d, (tag_x + tag_w / 2, tag_y + px(36)), subject,
                 F(px(32), "bold"), GRAY if done_flag else BLACK, anchor="mm")

            # 任务文字（整块垂直居中）
            tx = tag_x + tag_w + px(30)
            avail_w = W - M - pad - tx
            task_font = F(px(38), "bold" if not done_flag else "regular")
            task_color = LIGHT if done_flag else INK
            lines = wrap_cjk(d, task, task_font, avail_w)[:2]
            block_h = len(lines) * px(52) + (px(34) if note else 0)
            ty = y + (card_h - block_h) // 2
            for ln in lines:
                text(d, (tx, ty), ln, task_font, task_color, anchor="ls")
                ty += px(52)

            # 备注
            if note:
                note_lines = wrap_cjk(d, note, F(px(26)), avail_w)[:1]
                text(d, (tx, ty + px(6)), note_lines[0], F(px(26)), LIGHT, anchor="ls")

    # ===== 页脚 =====
    foot_y = H - px(56)
    hline(d, M, W - M, foot_y - px(26))
    text(d, (M, foot_y), "作业看板", F(px(23)), LIGHT, anchor="ls")
    text(d, (W - M, foot_y), data.get("footer", "飞书表格同步 · 自动刷新"),
         F(px(23)), LIGHT, anchor="rs")

    img = img.convert("L").point(lambda v: 255 if v > 238 else (0 if v < 38 else v))
    img.save(out, "PNG", optimize=True)
    return out


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--data", default="")
    ap.add_argument("--width", type=int, default=1072)
    ap.add_argument("--height", type=int, default=1448)
    ap.add_argument("--out", default="board.png")
    a = ap.parse_args()

    if a.data and os.path.exists(a.data):
        with open(a.data, encoding="utf-8") as f:
            payload = json.load(f)
    else:
        payload = mock_data()
    print(render(payload, a.width, a.height, a.out))
