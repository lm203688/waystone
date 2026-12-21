#!/usr/bin/env python3
"""Compose App Store screenshot frames for Waystone: A Bridge Puzzle.
Usage: python3 tools/make_store_shots.py <shots-tall> <shots-ipad> <out_dir>
"""
import math
import os
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONTS = os.path.join(ROOT, "assets", "fonts")
SANS_BOLD = os.path.join(FONTS, "Lato-Bold.ttf")
SANS_SEMI = os.path.join(FONTS, "Lato-Semibold.ttf")

CREAM = (247, 240, 226)
SAND = (231, 216, 191)
NAVY = (23, 34, 52)
AMBER = (238, 166, 62)
DEEP = (18, 29, 46)
RUST = (188, 105, 36)
MIST = (78, 118, 150)
SLATE = (112, 139, 163)
PINE = (45, 82, 88)
MUTED = (101, 113, 126)

KICKER = "W A Y S T O N E   :   A   B R I D G E   P U Z Z L E"
FOOTER = "60 sections · 20 cairns · 10 plates · Ledger & streaks · Offline · No ads · No IAP"

SHOTS = [
    ("01_title.png", "JOIN THE STONES.\nREBUILD THE OLD ROAD.", RUST),
    ("04_stone_selected.png", "TAP A WAYSTONE.\nRING ITS NEIGHBOURS.", MIST),
    ("05_hint_and_bridges.png", "ONE BRIDGE OR TWO.\nA HINT THAT EXPLAINS WHY.", RUST),
    ("08_cairn_restored.png", "RESTORE TWELVE\nMOUNTAIN CAIRNS.", MIST),
    ("26_winter_board.png", "THE WINTER SURVEY.\nSEALED SPANS. FROSTBOUND STONES.", RUST),
    ("16_daily_cairn_result.png", "A DAILY CAIRN\nAND A STREAK TO KEEP.", MIST),
    ("18_weekly_medallion_result.png", "A WEEKLY TRAIL.\nEIGHT COLLECTIBLE MEDALLIONS.", RUST),
    ("32_winter_ending.png", "TWO SURVEYS.\nONE WINTER ROAD.", MIST),
]


def font(path, size):
    try:
        return ImageFont.truetype(path, size)
    except OSError:
        return ImageFont.load_default()


def background(size):
    w, h = size
    img = Image.new("RGB", size, CREAM)
    d = ImageDraw.Draw(img, "RGBA")
    # Warm vertical parchment gradient cream -> pale sand
    for y in range(h):
        t = y / max(1, h - 1)
        col = tuple(int(CREAM[i] + (SAND[i] - CREAM[i]) * t) for i in range(3))
        d.line([(0, y), (w, y)], fill=col)

    # Amber sun halo top-right
    cx, cy = int(w * 0.87), int(h * 0.06)
    for rr, col in ((w * 0.30, AMBER + (34,)), (w * 0.22, AMBER + (56,)), (w * 0.15, SLATE + (46,)), (w * 0.095, AMBER + (255,))):
        d.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], fill=col)

    # Delicate contour lines (survey map feel)
    for k in range(5):
        pts = []
        base = h * (0.16 + k * 0.065)
        for x in range(0, w + 40, max(24, w // 70)):
            pts.append((x, base + math.sin(x / w * (4.2 + k * 0.5) + k * 1.1) * h * 0.013))
        d.line(pts, fill=SLATE + (36,), width=max(2, w // 650))

    # Fine rain streaks in the upper two thirds
    for i in range(54):
        x = int((i * 197.3 + 43) % (w + 120)) - 60
        y = int((i * 331.7 + 29) % (h * 0.66))
        ln = int(h * (0.016 + (i % 5) * 0.006))
        d.line([(x, y), (x - int(ln * 0.32), y + ln)], fill=SLATE + (34,), width=max(2, w // 900))

    # Layered slate mountain silhouettes along the bottom
    layers = [
        (0.085, 248, 241, 226, 140),
        (0.062, 233, 222, 202, 170),
        (0.040, 209, 195, 172, 200),
        (0.022, 190, 176, 153, 220),
    ]
    step = max(20, w // 80)
    for li, (amp, r, g, b, alpha) in enumerate(layers):
        pts = [(0, h)]
        for x in range(0, w + step, step):
            u = x / w
            yv = h * (0.86 + li * 0.032) - math.sin(u * (7.0 + li * 1.6) + li * 1.9) * h * amp \
                 - math.sin(u * (17.0 + li) + li) * h * (amp * 0.30)
            pts.append((x, int(yv)))
        pts.append((w, h))
        d.polygon(pts, fill=(r, g, b, alpha))

    # Scattered amber waystone dots / small bridge ticks
    for i in range(28):
        x = int((i * 271.3 + 61) % (w + 60)) - 30
        y = int((i * 419.7 + 47) % (h * 0.70)) + 10
        rr = max(3, w // 430) + (i % 3) * 2
        col = [AMBER + (80,), MIST + (65,), RUST + (60,)][i % 3]
        d.ellipse([x - rr, y - rr, x + rr, y + rr], fill=col)

    # Footer band
    fb = int(h * 0.052)
    d.rectangle([0, h - fb, w, h], fill=DEEP + (255,))
    d.line([(int(w * 0.08), h - fb), (w - int(w * 0.08), h - fb)], fill=AMBER + (230,), width=max(2, w // 500))
    return img


def rounded_mask(size, radius):
    mask = Image.new("L", size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, size[0] - 1, size[1] - 1], radius=radius, fill=255)
    return mask


def fit_head(draw, text, size, max_w, gap, max_h):
    while size > 36:
        fnt = font(SANS_BOLD, size)
        widest = max(draw.textlength(line, font=fnt) for line in text.split("\n"))
        bbox = draw.multiline_textbbox((0, 0), text, font=fnt, align="center", spacing=gap)
        if widest <= max_w and (bbox[3] - bbox[1]) <= max_h:
            return fnt, size
        size -= 2
    return font(SANS_BOLD, size), size


def compose(shot_path, caption, accent, canvas_size, layout):
    w, h = canvas_size
    img = background((w, h))
    draw = ImageDraw.Draw(img, "RGBA")

    small_font = font(SANS_BOLD, layout["kicker"])
    sw = draw.textlength(KICKER, font=small_font)
    sx = (w - sw) / 2
    ky = layout["kicker_y"]
    draw.text((sx, ky), KICKER, font=small_font, fill=DEEP)
    for side in (-1, 1):
        cx2 = sx + sw / 2 + side * (sw / 2 + layout["kicker"] * 1.4)
        cy2 = ky + layout["kicker"] * 0.58
        rr = layout["kicker"] * 0.25
        draw.ellipse([cx2 - rr, cy2 - rr, cx2 + rr, cy2 + rr], fill=accent)

    head_font, used_size = fit_head(draw, caption, layout["head"], w - 130, layout["head_gap"], layout["head_max_h"])
    lines = caption.split("\n")
    total_h = sum(draw.textbbox((0, 0), ln, font=head_font)[3] for ln in lines) + layout["head_gap"] * (len(lines) - 1)
    cur_y = layout["head_y"]
    for idx, ln in enumerate(lines):
        lw = draw.textlength(ln, font=head_font)
        tx = (w - lw) / 2
        colour = accent if idx == len(lines) - 1 else NAVY
        draw.text((tx + max(3, used_size // 26), cur_y + max(4, used_size // 22)), ln, font=head_font, fill=(23, 34, 52, 55))
        draw.text((tx, cur_y), ln, font=head_font, fill=colour)
        cur_y += draw.textbbox((0, 0), ln, font=head_font)[3] + layout["head_gap"]

    # Stitched rule with three waystone dots
    rule_y = layout["head_y"] + total_h + layout["rule_gap"]
    half = layout["rule_half"]
    cx = w // 2
    draw.line([(cx - half, rule_y), (cx - layout["border"] * 7, rule_y)], fill=DEEP + (150,), width=max(2, layout["border"]))
    draw.line([(cx + layout["border"] * 7, rule_y), (cx + half, rule_y)], fill=DEEP + (150,), width=max(2, layout["border"]))
    for i, col in enumerate((RUST, AMBER, MIST)):
        px = cx + (i - 1) * layout["border"] * 4
        rr = layout["border"] * 2
        draw.ellipse([px - rr, rule_y - rr, px + rr, rule_y + rr], fill=col)

    shot = Image.open(shot_path).convert("RGB")
    sh = layout["shot_h"]
    sw2 = round(shot.width * sh / shot.height)
    if sw2 > layout["shot_max_w"]:
        sw2 = layout["shot_max_w"]
        sh = round(shot.height * sw2 / shot.width)
    shot = shot.resize((sw2, sh), Image.LANCZOS)
    x = (w - sw2) // 2
    y = layout["shot_y"]
    radius = layout["radius"]

    shadow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow)
    sd.rounded_rectangle([x - 14, y + 30, x + sw2 + 14, y + sh + 42], radius=radius + 12, fill=(18, 29, 46, 96))
    shadow = shadow.filter(ImageFilter.GaussianBlur(max(20, layout["head"] // 3)))
    img = Image.alpha_composite(img.convert("RGBA"), shadow).convert("RGB")
    img.paste(shot, (x, y), rounded_mask((sw2, sh), radius))
    draw = ImageDraw.Draw(img, "RGBA")
    draw.rounded_rectangle([x - 6, y - 6, x + sw2 + 5, y + sh + 5], radius=radius + 6,
                           outline=CREAM + (255,), width=max(6, layout["border"] * 2))
    draw.rounded_rectangle([x - 8, y - 8, x + sw2 + 7, y + sh + 7], radius=radius + 8,
                           outline=RUST + (230,), width=max(3, layout["border"]))
    for cxx, cyy, col in ((x + layout["border"] * 5, y + layout["border"] * 5, RUST),
                           (x + sw2 - layout["border"] * 5, y + layout["border"] * 5, MIST)):
        rr = layout["border"] * 2
        draw.ellipse([cxx - rr, cyy - rr, cxx + rr, cyy + rr], fill=CREAM, outline=col, width=max(2, layout["border"]))

    foot_font = font(SANS_SEMI, layout["foot"])
    fw = draw.textlength(FOOTER, font=foot_font)
    draw.text(((w - fw) / 2, layout["foot_y"]), FOOTER, font=foot_font, fill=CREAM)
    return img


def main():
    if len(sys.argv) < 4:
        print("usage: make_store_shots.py <shots-tall> <shots-ipad> <out>")
        sys.exit(2)
    src, src_ipad, out = sys.argv[1], sys.argv[2], sys.argv[3]
    os.makedirs(out, exist_ok=True)
    iphone_layout = dict(kicker=22, kicker_y=48, head=80, head_y=106, head_gap=10,
                         head_max_h=205, rule_gap=24, rule_half=360, shot_y=404, shot_h=2210,
                         shot_max_w=1110, radius=48, border=6, foot=19, foot_y=2792)
    ipad_layout = dict(kicker=30, kicker_y=56, head=102, head_y=122, head_gap=14,
                       head_max_h=225, rule_gap=28, rule_half=520, shot_y=452, shot_h=1950,
                       shot_max_w=1460, radius=54, border=8, foot=25, foot_y=2688)
    for i, (name, caption, accent) in enumerate(SHOTS, 1):
        ip = compose(os.path.join(src, name), caption, accent, (1320, 2868), iphone_layout)
        ip.save(os.path.join(out, "iphone-%02d.png" % i), optimize=True)
        pd = compose(os.path.join(src_ipad, name), caption, accent, (2064, 2752), ipad_layout)
        pd.save(os.path.join(out, "ipad-%02d.png" % i), optimize=True)
        print("wrote", i, name, "iphone", ip.size, "ipad", pd.size)


if __name__ == "__main__":
    main()
