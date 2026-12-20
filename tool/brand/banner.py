"""Renders the README banner for eisn. in a dark and a light variant.

Glyphs are written as SVG paths, so the banner looks the same on every
machine regardless of installed fonts.

The wordmark and tagline use Inter (SIL Open Font License), which must be
installed on the machine. Cairo silently substitutes another face when it
is missing, so check that `git diff docs/assets/` only touches `fill=`
values after a colour change.

Usage:
    pip install cairocffi
    python tool/brand/banner.py
"""

from pathlib import Path

import cairocffi as cairo

OUT = Path(__file__).resolve().parents[2] / "docs" / "assets"
W, H = 1280, 440
# Accent per mode, as in lib/core/design/tokens.dart (Wada coral, EIS-55):
# dark #F58E84 (Coral Red), light #CB2F43 (Scarlet).
THEMES = {
    "dark": {"bg": (0.039, 0.039, 0.043), "fg": (0.95, 0.95, 0.94), "muted": (0.45, 0.45, 0.46), "dim": (0.17, 0.17, 0.18), "accent": (0.961, 0.557, 0.518)},
    "light": {"bg": (0.957, 0.953, 0.941), "fg": (0.07, 0.07, 0.08), "muted": (0.48, 0.48, 0.47), "dim": (0.84, 0.83, 0.81), "accent": (0.796, 0.184, 0.263)},
}

# One run/walk session as dot columns: (run seconds, walk seconds) per interval.
INTERVALS = [(60, 120), (60, 120), (90, 120), (90, 120), (90, 90), (120, 120), (120, 90), (150, 60)]


def rounded_rect(ctx, x, y, w, h, r):
    ctx.new_sub_path()
    ctx.arc(x + w - r, y + r, r, -1.5708, 0)
    ctx.arc(x + w - r, y + h - r, r, 0, 1.5708)
    ctx.arc(x + r, y + h - r, r, 1.5708, 3.1416)
    ctx.arc(x + r, y + r, r, 3.1416, 4.7124)
    ctx.close_path()


def render(theme: str) -> None:
    t = THEMES[theme]
    path = OUT / f"banner-{theme}.svg"
    surface = cairo.SVGSurface(str(path), W, H)
    ctx = cairo.Context(surface)

    rounded_rect(ctx, 0, 0, W, H, 28)
    ctx.set_source_rgb(*t["bg"])
    ctx.fill()

    # Wordmark
    ctx.select_font_face("Inter Display ExtraLight", cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_NORMAL)
    ctx.set_font_size(210)
    x0, baseline = 96, 262
    ctx.move_to(x0, baseline)
    ctx.text_path("eisn")
    ctx.set_source_rgb(*t["fg"])
    ctx.fill()
    adv = ctx.text_extents("eisn")[4]
    ctx.arc(x0 + adv + 22, baseline - 13, 13, 0, 6.2832)
    ctx.set_source_rgb(*t["accent"])
    ctx.fill()

    # Tagline
    ctx.select_font_face("Inter Light", cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_NORMAL)
    ctx.set_font_size(22)
    ctx.set_source_rgb(*t["muted"])
    ctx.move_to(x0 + 6, baseline + 74)
    ctx.text_path("run   /   strength   /   sleep   /   body   /   plan")
    ctx.fill()

    # Dot-matrix session chart: run = tall column, walk = short column
    pitch, r = 15, 4.2
    gx, gy_base = 800, 300
    col = 0
    for i, (run, walk) in enumerate(INTERVALS):
        for secs, is_run in ((run, True), (walk, False)):
            n = round(secs / 15) if is_run else round(secs / 30)
            for k in range(12):
                cx, cy = gx + col * pitch, gy_base - k * pitch
                ctx.arc(cx, cy, r, 0, 6.2832)
                if k < n:
                    last = i >= len(INTERVALS) - 2 and is_run
                    ctx.set_source_rgb(*(t["accent"] if last else (t["fg"] if is_run else t["muted"])))
                else:
                    ctx.set_source_rgb(*t["dim"])
                ctx.fill()
            col += 1
        col += 1

    ctx.select_font_face("Inter Light", cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_NORMAL)
    ctx.set_font_size(15)
    ctx.set_source_rgb(*t["muted"])
    ctx.move_to(gx - 4, gy_base + 40)
    ctx.text_path("run / walk intervals")
    ctx.fill()

    surface.finish()


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for name in THEMES:
        render(name)
        print(f"wrote {OUT / f'banner-{name}.svg'}")
