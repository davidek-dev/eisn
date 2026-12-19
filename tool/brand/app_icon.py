"""Renders app icon candidates for eisn. and a preview sheet to compare them.

Each candidate is built the way Android adaptive icons are: a background
colour, a transparent foreground and a monochrome layer for themed icons
(Android 13+), all on the 108 dp canvas. Launchers show the inner 72 dp
through their mask; everything that matters stays in the 66 dp safe zone.

The wordmark in the app is Text in the default face (Roboto on Android),
"eisn" at weight 200 with display tracking and "." at weight 900 in the
accent colour (lib/core/design/wordmark.dart). The candidates use the same
font file. Roboto is not in the repository: pull the variable font from an
Android 12+ device or emulator and pass it with --roboto:

    adb pull /system/fonts/Roboto-Regular.ttf

Doto, the dot-matrix face, is read from assets/fonts/doto/.

Per candidate the script writes foreground.png, background.png,
monochrome.png and legacy.png (layers combined, unmasked) at 1024 px, the
inputs for flutter_launcher_icons and flutter_native_splash. preview.png
is 960 px wide, the Pixel 9 Pro screen at its default resolution, so icons
show at real home screen size when the sheet is viewed full width.

Usage:
    pip install pillow
    python tool/brand/app_icon.py --roboto path/to/Roboto-Regular.ttf --out OUT
"""

import argparse
import math
from dataclasses import dataclass, field
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
DOTO = ROOT / "assets" / "fonts" / "doto" / "Doto-Variable.ttf"

# Colours from lib/core/design/tokens.dart.
DARK = {"bg": "#0A0A0B", "fg": "#F2F2F0", "accent": "#F58E84"}
LIGHT = {"bg": "#F4F3F0", "fg": "#121214", "accent": "#CB2F43"}

# Adaptive icon geometry in dp.
CANVAS_DP = 108
VISIBLE_DP = 72
SAFE_DP = 66

LAYER_PX = 1024
PX_PER_DP = LAYER_PX / CANVAS_DP

# Preview: Pixel 9 Pro at 960 x 2142 px, density 360 dpi (2.25 px per dp).
SHEET_W, SHEET_H = 960, 2142
DENSITY = 2.25
ICON_DP = 54  # Pixel launcher icon on the default 5 x 5 grid, approximate.
LABEL_SP = 13

# Themed icons take their colours from the wallpaper; these stand in for a
# neutral blue wallpaper.
THEMED = {"dark": ("#1F2A33", "#BFD7EA"), "light": ("#D6E6F2", "#13324A")}

# Display tracking from tokens.dart: -1.5 px at TypeScale.step(3) (63.5 px).
WORDMARK_TRACKING_EM = -1.5 / (15 * 1.618**3)

AXIS_TAGS = {b"Weight": "wght", b"Width": "wdth", b"Italic": "ital", b"Roundness": "ROND"}


def rgb(hex_colour: str) -> tuple[int, int, int]:
    h = hex_colour.lstrip("#")
    return tuple(int(h[i : i + 2], 16) for i in (0, 2, 4))


def load_font(path: Path, size: float, **axes: float) -> ImageFont.FreeTypeFont:
    font = ImageFont.truetype(str(path), max(1, round(size)))
    values = []
    for axis in font.get_variation_axes():
        tag = AXIS_TAGS[axis["name"]]
        values.append(axes.get(tag, axis["default"]))
    font.set_variation_by_axes(values)
    return font


@dataclass
class Glyph:
    """One character of a glyph run: the text, its font and its role.

    With circle set, the glyph's ink box is replaced by a true circle of
    the box's smaller side times circle_scale, for a period that should
    read as one round dot.
    """

    text: str
    font: Path
    axes: dict
    accent: bool = False
    circle: bool = False
    circle_scale: float = 1.0


@dataclass
class Candidate:
    number: int
    slug: str
    title: str
    glyphs: list[Glyph]
    em_dp: float  # font size in dp on the 108 dp canvas
    mode: dict = field(default_factory=lambda: DARK)
    tracking_em: float = 0.0
    nudge_dp: tuple[float, float] = (0.0, 0.0)  # optical correction


def glyph_masks(c: Candidate) -> tuple[Image.Image, Image.Image]:
    """Returns the foreground and accent masks on the 1024 px canvas.

    The run is drawn on one baseline on a larger scratch canvas, then its
    rendered ink box is centred on the canvas and moved by the optical
    nudge. Measuring the pixels avoids relying on font metrics, which some
    variable fonts report for their default instance.
    """
    size = c.em_dp * PX_PER_DP
    scratch = 2 * LAYER_PX
    fg = Image.new("L", (scratch, scratch), 0)
    accent = Image.new("L", (scratch, scratch), 0)
    x, baseline = scratch / 4, scratch * 0.6
    for g in c.glyphs:
        font = load_font(g.font, size, **g.axes)
        draw = ImageDraw.Draw(accent if g.accent else fg)
        if g.circle:
            l, t, r, b = font.getbbox(g.text, anchor="ls")
            d = min(r - l, b - t) * g.circle_scale
            cx, cy = x + (l + r) / 2, baseline + (t + b) / 2
            draw.ellipse((cx - d / 2, cy - d / 2, cx + d / 2, cy + d / 2), fill=255)
        else:
            draw.text((x, baseline), g.text, font=font, fill=255, anchor="ls")
        x += font.getlength(g.text) + c.tracking_em * size
    l, t, r, b = ImageChops.lighter(fg, accent).getbbox()
    ox = round(LAYER_PX / 2 - (l + r) / 2 + c.nudge_dp[0] * PX_PER_DP)
    oy = round(LAYER_PX / 2 - (t + b) / 2 + c.nudge_dp[1] * PX_PER_DP)
    out = []
    for mask in (fg, accent):
        layer = Image.new("L", (LAYER_PX, LAYER_PX), 0)
        layer.paste(mask, (ox, oy))
        out.append(layer)
    return out[0], out[1]


def layers(c: Candidate) -> dict[str, Image.Image]:
    fg_mask, accent_mask = glyph_masks(c)
    size = (LAYER_PX, LAYER_PX)
    foreground = Image.new("RGBA", size, (0, 0, 0, 0))
    foreground.paste(Image.new("RGBA", size, rgb(c.mode["fg"]) + (255,)), mask=fg_mask)
    foreground.paste(Image.new("RGBA", size, rgb(c.mode["accent"]) + (255,)), mask=accent_mask)
    background = Image.new("RGBA", size, rgb(c.mode["bg"]) + (255,))
    monochrome = Image.new("RGBA", size, (255, 255, 255, 0))
    monochrome.putalpha(ImageChops.lighter(fg_mask, accent_mask))
    legacy = Image.alpha_composite(background, foreground)
    return {
        "foreground": foreground,
        "background": background,
        "monochrome": monochrome,
        "legacy": legacy,
    }


def shape_mask(shape: str, px: int) -> Image.Image:
    """A launcher mask at px size: circle or squircle (superellipse n = 4)."""
    scale = 4
    s = px * scale
    mask = Image.new("L", (s, s), 0)
    draw = ImageDraw.Draw(mask)
    if shape == "circle":
        draw.ellipse((0, 0, s - 1, s - 1), fill=255)
    else:
        n, r = 4, s / 2
        pts = []
        for i in range(720):
            a = 2 * math.pi * i / 720
            ca, sa = math.cos(a), math.sin(a)
            x = r + r * math.copysign(abs(ca) ** (2 / n), ca)
            y = r + r * math.copysign(abs(sa) ** (2 / n), sa)
            pts.append((x, y))
        draw.polygon(pts, fill=255)
    return mask.resize((px, px), Image.LANCZOS)


def visible(img: Image.Image) -> Image.Image:
    """Crops the 72 dp the launcher shows from the 108 dp canvas."""
    inset = (CANVAS_DP - VISIBLE_DP) / 2 * PX_PER_DP
    return img.crop((round(inset), round(inset), round(LAYER_PX - inset), round(LAYER_PX - inset)))


def launcher_icon(lay: dict, shape: str, px: int, themed: tuple[str, str] | None = None) -> Image.Image:
    if themed is None:
        full = lay["legacy"]
    else:
        bg, fg = themed
        full = Image.new("RGBA", (LAYER_PX, LAYER_PX), rgb(bg) + (255,))
        tint = Image.new("RGBA", (LAYER_PX, LAYER_PX), rgb(fg) + (255,))
        full.paste(tint, mask=lay["monochrome"].getchannel("A"))
    icon = visible(full).resize((px, px), Image.LANCZOS)
    icon.putalpha(shape_mask(shape, px))
    return icon


def wallpaper(w: int, h: int, top: str, bottom: str) -> Image.Image:
    grad = Image.linear_gradient("L").resize((w, h))
    return Image.composite(
        Image.new("RGBA", (w, h), rgb(bottom) + (255,)),
        Image.new("RGBA", (w, h), rgb(top) + (255,)),
        grad,
    )


def layer_diagram(lay: dict, px: int, mode: dict) -> Image.Image:
    """The full 108 dp canvas with the 72 dp visible and 66 dp safe circles."""
    img = lay["legacy"].resize((px, px), Image.LANCZOS)
    draw = ImageDraw.Draw(img)
    k = px / CANVAS_DP
    line = rgb(mode["fg"]) + (110,)
    overlay = Image.new("RGBA", img.size, (0, 0, 0, 0))
    od = ImageDraw.Draw(overlay)
    for dp in (VISIBLE_DP, SAFE_DP):
        inset = (CANVAS_DP - dp) / 2 * k
        od.ellipse((inset, inset, px - inset, px - inset), outline=line, width=2)
    od.rectangle((0, 0, px - 1, px - 1), outline=line, width=2)
    img = Image.alpha_composite(img, overlay)
    del draw
    return img


def preview(cands: list[Candidate], all_layers: list[dict], roboto: Path) -> Image.Image:
    sheet = Image.new("RGBA", (SHEET_W, SHEET_H), rgb(DARK["bg"]) + (255,))
    draw = ImageDraw.Draw(sheet)
    title_font = load_font(roboto, 40, wght=300)
    small = load_font(roboto, 22, wght=400)
    label = load_font(roboto, LABEL_SP * DENSITY, wght=400)
    icon_px = round(ICON_DP * DENSITY)

    draw.text((32, 40), "eisn. app icon candidates", font=title_font, fill=rgb(DARK["fg"]))
    draw.text(
        (32, 96),
        f"icons at {ICON_DP} dp, real size when viewed full width  ·  circle, squircle, themed",
        font=small,
        fill=(131, 131, 134),
    )

    block_h = (SHEET_H - 150) // len(cands)
    band_h = (block_h - 44) // 2
    for i, (c, lay) in enumerate(zip(cands, all_layers)):
        y0 = 150 + i * block_h
        draw.text((32, y0 + 4), f"{c.number}  {c.title}", font=small, fill=rgb(DARK["fg"]))
        for j, (name, top, bottom, text) in enumerate(
            (
                ("dark", "#26303F", "#0D1118", (255, 255, 255)),
                ("light", "#EDE6DA", "#C9D6E0", (20, 20, 22)),
            )
        ):
            by = y0 + 40 + j * band_h
            sheet.alpha_composite(wallpaper(620, band_h - 8, top, bottom), (24, by))
            icons = [
                launcher_icon(lay, "circle", icon_px),
                launcher_icon(lay, "squircle", icon_px),
                launcher_icon(lay, "circle", icon_px, THEMED[name]),
            ]
            for k, icon in enumerate(icons):
                cx = 24 + 110 + k * 200
                ix = cx - icon_px // 2
                iy = by + (band_h - 8 - icon_px - 36) // 2
                sheet.alpha_composite(icon, (ix, iy))
                draw.text((cx, iy + icon_px + 4), "eisn.", font=label, fill=text, anchor="ma")
        diagram_px = min(2 * band_h - 40, SHEET_W - 670)
        diagram = layer_diagram(lay, diagram_px, c.mode)
        dx = 660 + (SHEET_W - 660 - diagram_px) // 2
        sheet.alpha_composite(diagram, (dx, y0 + 40))
        draw.text(
            (dx + diagram_px // 2, y0 + 46 + diagram_px),
            "108 dp · 72 visible · 66 safe",
            font=load_font(roboto, 18, wght=400),
            fill=(131, 131, 134),
            anchor="ma",
        )
    return sheet.convert("RGB")


def candidates(roboto: Path) -> list[Candidate]:
    thin = {"wght": 200}
    heavy = {"wght": 900}
    dots = {"wght": 900, "ROND": 100}
    wordmark = [Glyph(ch, roboto, thin) for ch in "eisn"] + [Glyph(".", roboto, heavy, accent=True)]
    return [
        Candidate(
            1,
            "e-dot-dark",
            "e. in Roboto, dark",
            [Glyph("e", roboto, thin), Glyph(".", roboto, heavy, accent=True)],
            em_dp=62,
            tracking_em=WORDMARK_TRACKING_EM,
        ),
        Candidate(
            2,
            "dot-dark",
            "the dot alone, dark",
            [Glyph(".", roboto, heavy, accent=True, circle=True)],
            em_dp=150,
        ),
        Candidate(
            3,
            "dot-matrix-dark",
            "e in Doto dot matrix with a solid dot, dark",
            [Glyph("e", DOTO, dots), Glyph(".", DOTO, dots, accent=True, circle=True, circle_scale=0.6)],
            em_dp=60,
            tracking_em=-0.25,
        ),
        Candidate(
            4,
            "wordmark-dark",
            "eisn. wordmark, dark",
            wordmark,
            em_dp=30,
            tracking_em=WORDMARK_TRACKING_EM,
        ),
        Candidate(
            5,
            "e-dot-light",
            "e. in Roboto, light",
            [Glyph("e", roboto, thin), Glyph(".", roboto, heavy, accent=True)],
            em_dp=62,
            mode=LIGHT,
            tracking_em=WORDMARK_TRACKING_EM,
        ),
    ]


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--roboto", type=Path, required=True, help="variable Roboto-Regular.ttf")
    parser.add_argument("--out", type=Path, required=True, help="output directory, outside the repo")
    args = parser.parse_args()

    cands = candidates(args.roboto)
    all_layers = []
    for c in cands:
        lay = layers(c)
        all_layers.append(lay)
        folder = args.out / f"{c.number}-{c.slug}"
        folder.mkdir(parents=True, exist_ok=True)
        for name, img in lay.items():
            img.save(folder / f"{name}.png")
    args.out.mkdir(parents=True, exist_ok=True)
    sheet = args.out / "preview.png"
    preview(cands, all_layers, args.roboto).save(sheet)
    print(f"wrote {sheet}")


if __name__ == "__main__":
    main()
