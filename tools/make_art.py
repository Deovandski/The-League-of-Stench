#!/usr/bin/env python3
"""Draw the League's cut-out puppets and effects as SVG files, plus the app icons.

    python3 tools/make_art.py

Every hero is drawn on the same 400 x 640 canvas, feet on y = 620, so they stand in one line like the
reference picture (legacy/photo_2026-11-15_12-30-11.jpg). Each hero is split into parts that move on
their own (cape, body, head, the "action" head, and arms or a tail where they need to move). Every part
uses the full canvas, so the parts line up by themselves; the pivots (neck, shoulders, tail base) are
written to game/data/rigs.json for the game to rotate them around.

Writes:
  game/art/heroes/<id>/<part>.svg      the puppet parts
  game/art/heroes/<id>/portrait.svg    every idle part in one picture (website, icons)
  game/art/fx/*.svg                    gas cloud, stink lines, the bean emblem
  game/data/rigs.json                  part order and pivots (generated: re-run this script, don't edit)
  game/web/icon_*.png, public/icons/*  app icons (needs rsvg-convert)

Placeholders are replaceable: a hand-made SVG or PNG with the same name and canvas drops in.
The same input always gives the same files.
"""
from __future__ import annotations

import json
import math
import pathlib
import shutil
import subprocess

ROOT = pathlib.Path(__file__).resolve().parent.parent
ART = ROOT / "game/art"
W, H = 400, 640

INK = "#1b2410"
SKIN = "#f4c59e"
SKIN_SHADE = "#dc9b74"
WHITE = "#fffdf4"
STINK = "#8fd42b"
STINK_DARK = "#5b9a12"

# ---------------------------------------------------------------------------------------------------------------
# Small drawing kit
# ---------------------------------------------------------------------------------------------------------------
Pt = tuple[float, float]


def f(n: float) -> str:
    return f"{n:.1f}".rstrip("0").rstrip(".")


def smooth(points: list[Pt], closed: bool = True, tension: float = 1.0) -> str:
    """A smooth path through the points (Catmull-Rom turned into cubic Béziers)."""
    n = len(points)
    if n < 3:
        return "M" + " L".join(f"{f(x)},{f(y)}" for x, y in points)
    d = [f"M{f(points[0][0])},{f(points[0][1])}"]
    last = n if closed else n - 1
    for i in range(last):
        p0 = points[(i - 1) % n] if closed or i > 0 else points[0]
        p1 = points[i % n]
        p2 = points[(i + 1) % n]
        p3 = points[(i + 2) % n] if closed or i + 2 < n else points[-1]
        c1 = (p1[0] + (p2[0] - p0[0]) / 6 * tension, p1[1] + (p2[1] - p0[1]) / 6 * tension)
        c2 = (p2[0] - (p3[0] - p1[0]) / 6 * tension, p2[1] - (p3[1] - p1[1]) / 6 * tension)
        d.append(f"C{f(c1[0])},{f(c1[1])} {f(c2[0])},{f(c2[1])} {f(p2[0])},{f(p2[1])}")
    if closed:
        d.append("Z")
    return " ".join(d)


def shape(points: list[Pt], fill: str, sw: float = 5, stroke: str = INK, tension: float = 1.0, extra: str = "") -> str:
    return f'<path d="{smooth(points, True, tension)}" fill="{fill}" stroke="{stroke}" stroke-width="{f(sw)}" stroke-linejoin="round" {extra}/>'


def poly(points: list[Pt], fill: str, sw: float = 5, stroke: str = INK) -> str:
    d = "M" + " L".join(f"{f(x)},{f(y)}" for x, y in points) + " Z"
    return f'<path d="{d}" fill="{fill}" stroke="{stroke}" stroke-width="{f(sw)}" stroke-linejoin="round"/>'


def line(points: list[Pt], sw: float = 4, stroke: str = INK, smooth_it: bool = True, extra: str = "") -> str:
    d = smooth(points, False) if smooth_it and len(points) > 2 else "M" + " L".join(f"{f(x)},{f(y)}" for x, y in points)
    return f'<path d="{d}" fill="none" stroke="{stroke}" stroke-width="{f(sw)}" stroke-linecap="round" stroke-linejoin="round" {extra}/>'


def ell(cx: float, cy: float, rx: float, ry: float, fill: str, sw: float = 5, stroke: str = INK, rot: float = 0) -> str:
    t = f' transform="rotate({f(rot)} {f(cx)} {f(cy)})"' if rot else ""
    return f'<ellipse cx="{f(cx)}" cy="{f(cy)}" rx="{f(rx)}" ry="{f(ry)}" fill="{fill}" stroke="{stroke}" stroke-width="{f(sw)}"{t}/>'


def limb(a: Pt, b: Pt, wa: float, wb: float, fill: str, bulge: float = 0.0, sw: float = 5) -> str:
    """A sausage from a to b, wa/wb thick at each end; bulge pushes the middle out on one side (a muscle)."""
    dx, dy = b[0] - a[0], b[1] - a[1]
    ln = math.hypot(dx, dy) or 1
    ux, uy = dx / ln, dy / ln
    nx, ny = -uy, ux
    m = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
    wm = (wa + wb) / 2
    pts = [
        (a[0] + nx * wa, a[1] + ny * wa),
        (m[0] + nx * (wm + bulge), m[1] + ny * (wm + bulge)),
        (b[0] + nx * wb, b[1] + ny * wb),
        (b[0] + ux * wb * 0.8, b[1] + uy * wb * 0.8),
        (b[0] - nx * wb, b[1] - ny * wb),
        (m[0] - nx * wm, m[1] - ny * wm),
        (a[0] - nx * wa, a[1] - ny * wa),
        (a[0] - ux * wa * 0.8, a[1] - uy * wa * 0.8),
    ]
    return shape(pts, fill, sw)


def mirror(points: list[Pt], cx: float = 200) -> list[Pt]:
    return [(2 * cx - x, y) for x, y in reversed(points)]


def bean(cx: float, cy: float, s: float, fill: str, sw: float = 3.5) -> str:
    """The League's bean emblem (on most chests in the reference picture)."""
    pts = [(-0.9, -0.2), (-0.55, -0.85), (0.15, -0.95), (0.8, -0.6), (0.95, 0.1), (0.6, 0.75),
           (0.0, 0.85), (-0.35, 0.45), (-0.75, 0.45)]
    return shape([(cx + x * s, cy + y * s) for x, y in pts], fill, sw)


def emblem(cx: float, cy: float, r: float, ring: str, inner: str, kind: str = "bean") -> str:
    out = [ell(cx, cy, r, r * 0.9, ring, 4)]
    if kind == "bean":
        out.append(bean(cx, cy, r * 0.58, inner))
    elif kind == "bottle":
        b = [(cx - r * .18, cy - r * .7), (cx + r * .18, cy - r * .7), (cx + r * .2, cy - r * .3), (cx + r * .38, cy - r * .05),
             (cx + r * .38, cy + r * .68), (cx - r * .38, cy + r * .68), (cx - r * .38, cy - r * .05), (cx - r * .2, cy - r * .3)]
        out.append(poly(b, inner, 3.5))
        out.append(line([(cx - r * .38, cy + r * .2), (cx + r * .38, cy + r * .2)], 3))
    elif kind == "eye":
        out.append(shape([(cx - r * .6, cy), (cx, cy - r * .42), (cx + r * .6, cy), (cx, cy + r * .42)], WHITE, 3.5, tension=.9))
        out.append(ell(cx, cy, r * .2, r * .2, inner, 3))
    return "".join(out)


_CLIP = 0


def eye(cx: float, cy: float, r: float, look: Pt = (0, 0), lid: float = 0.0, lid_color: str = SKIN, sw: float = 4) -> str:
    """A cartoon eye; lid 0..1 closes it from the top."""
    out = [ell(cx, cy, r, r * 1.15, WHITE, sw)]
    out.append(f'<circle cx="{f(cx + look[0] * r * .45)}" cy="{f(cy + look[1] * r * .45)}" r="{f(r * .42)}" fill="{INK}"/>')
    out.append(f'<circle cx="{f(cx + look[0] * r * .45 - r * .14)}" cy="{f(cy + look[1] * r * .45 - r * .16)}" r="{f(r * .13)}" fill="{WHITE}"/>')
    if lid > 0:
        # the lid is the top of the eye's own ellipse, cut off with a clip, so it follows the eye's curve
        global _CLIP
        _CLIP += 1
        cid = f"lid{_CLIP}"
        top = cy - r * 1.15
        y = top + lid * r * 2.3
        out.append(f'<clipPath id="{cid}"><ellipse cx="{f(cx)}" cy="{f(cy)}" rx="{f(r)}" ry="{f(r * 1.15)}"/></clipPath>')
        out.append(f'<rect x="{f(cx - r - 2)}" y="{f(top - 2)}" width="{f(2 * r + 4)}" height="{f(y - top + 2)}" fill="{lid_color}" clip-path="url(#{cid})"/>')
        out.append(f'<path d="M{f(cx - r * .98)},{f(y)} Q{f(cx)},{f(y + r * .22)} {f(cx + r * .98)},{f(y)}" fill="none" stroke="{INK}" stroke-width="{f(sw)}" stroke-linecap="round"/>')
        out.append(ell(cx, cy, r, r * 1.15, "none", sw))
    return "".join(out)


def shut_eye(cx: float, cy: float, r: float, happy: bool = True, sw: float = 5) -> str:
    """A squeezed-shut eye: ^ when happy, a > < squint otherwise."""
    if happy:
        return line([(cx - r, cy + r * .2), (cx, cy - r * .5), (cx + r, cy + r * .2)], sw)
    return line([(cx - r, cy - r * .4), (cx + r * .2, cy), (cx - r, cy + r * .4)], sw, smooth_it=False)


def svg(*parts: str) -> str:
    body = "\n  ".join(p for p in parts if p)
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">\n  {body}\n</svg>\n'


def glove(c: Pt, r: float, fill: str, rot: float = 0) -> str:
    return ell(c[0], c[1], r, r * 1.1, fill, 5, rot=rot)


def boot(x0: float, x1: float, top: float, fill: str, toe: float = 14) -> str:
    """A boot from top down to the ground (620), toe sticking out to the outside."""
    mid = (x0 + x1) / 2
    out_dir = -1 if mid < 200 else 1
    pts = [(x0, top), (x1, top), (x1 + 2, 590)]
    if out_dir > 0:
        pts += [(x1 + toe, 600), (x1 + toe, 619), (x0 - 4, 619), (x0 - 3, 595)]
    else:
        pts += [(x1 + 4, 619), (x0 - toe, 619), (x0 - toe, 600), (x0 - 2, 590)]
    return shape(pts, fill, 5, tension=.55)


# ---------------------------------------------------------------------------------------------------------------
# The heroes (A Liga da Inhaca). Names, colours and poses come from the reference picture.
# ---------------------------------------------------------------------------------------------------------------
def bufa() -> dict:
    """Super Bufa (Raul): round, all in green, a green hood and mask, fart clouds behind."""
    g, gd, gl = "#4cb848", "#2f8a33", "#8edc6a"
    cape = shape([(120, 268), (280, 268), (322, 420), (340, 560), (300, 548), (262, 572), (220, 552), (180, 574),
                  (140, 550), (96, 566), (84, 430)], gd, tension=.8)
    legs = [
        limb((168, 470), (160, 575), 30, 24, g),
        limb((232, 470), (240, 575), 30, 24, g),
        boot(136, 186, 560, gd), boot(214, 264, 560, gd),
    ]
    body = shape([(130, 272), (270, 272), (318, 352), (326, 440), (296, 506), (200, 530), (104, 506), (74, 440),
                  (82, 352)], g, tension=.9)
    belly_shade = f'<path d="M100,452 Q200,548 300,452 Q296,500 200,522 Q104,500 100,452 Z" fill="{gd}" opacity=".45"/>'
    belt = shape([(96, 478), (304, 478), (300, 500), (200, 516), (100, 500)], gd, 4.5, tension=.6)
    buckle = f'<rect x="186" y="486" width="28" height="22" rx="5" fill="{gl}" stroke="{INK}" stroke-width="4"/>'
    arms = [
        limb((96, 300), (70, 440), 30, 24, g, bulge=6),
        limb((304, 300), (330, 440), 30, 24, g, bulge=-6),
        glove((66, 458), 26, gd, -15), glove((334, 458), 26, gd, 15),
    ]
    body_svg = [*legs, body, belly_shade, belt, buckle, *arms, emblem(200, 370, 40, gl, g)]

    def head(action: bool) -> str:
        hood = shape([(200, 112), (262, 136), (282, 200), (268, 262), (200, 290), (132, 262), (118, 200), (138, 136)], g, tension=.95)
        face = shape([(200, 176), (246, 188), (258, 232), (240, 270), (200, 282), (160, 270), (142, 232), (154, 188)], SKIN, 4.5)
        mask = shape([(134, 196), (266, 196), (262, 232), (200, 226), (138, 232)], gd, 4.5, tension=.7)
        parts = [hood, face]
        if action:
            # cheeks puffed, eyes squeezed: pushing out a silent-but-deadly one
            parts += [ell(156, 250, 20, 16, "#f2a183", 0), ell(244, 250, 20, 16, "#f2a183", 0), mask,
                      shut_eye(176, 211, 13, happy=False), line([(237, 202), (223, 211), (237, 220)], 5, smooth_it=False),
                      shape([(186, 258), (214, 258), (210, 270), (190, 270)], "#8a3b2b", 4, tension=.7),
                      line([(150, 182), (176, 192)], 5), line([(250, 182), (224, 192)], 5)]
        else:
            parts += [ell(158, 252, 16, 11, "#f2a183", 0), ell(242, 252, 16, 11, "#f2a183", 0), mask,
                      eye(176, 212, 12, (0.2, 0.1)), eye(224, 212, 12, (0.2, 0.1)),
                      line([(176, 256), (200, 268), (226, 254)], 5)]
        return svg(*parts)

    return {
        "parts": {"cape": svg(cape), "body": svg(*body_svg), "head": head(False), "head_action": head(True)},
        "pivots": {"cape": [200, 270], "head": [200, 285]},
        "fx": {"origin": [110, 560], "dir": [-1, 0.1]},
    }


def chule() -> dict:
    """Super Chulé (Jorge): tall and skinny, a tattered yellow suit, giant smelly boots."""
    y, yd, yl = "#f2be42", "#cf8f24", "#ffe08a"
    cape = poly([(162, 232), (240, 232), (262, 330), (270, 470), (256, 452), (246, 500), (232, 468), (218, 512),
                 (200, 474), (186, 520), (172, 470), (156, 506), (146, 458), (134, 476), (140, 330)], "#e48a2c")
    legs = [limb((182, 400), (176, 548), 15, 13, y), limb((220, 400), (226, 548), 15, 13, y),
            line([(170, 470), (184, 478)], 3.5), line([(232, 478), (218, 470)], 3.5)]

    def big_boot(cx: float, side: int) -> str:
        pts = [(cx - 26, 532), (cx + 26, 532), (cx + 30, 572), (cx + 30 + side * 30 if side > 0 else cx + 34, 590),
               (cx + 34 + (side > 0) * 32, 619), (cx - 34 - (side < 0) * 32, 619), (cx - 34 - (side < 0) * 30 if side < 0 else cx - 32, 590), (cx - 30, 572)]
        return shape(pts, "#8a7442", 5, tension=.6)

    boots = [big_boot(170, -1), big_boot(232, 1),
             ell(140, 604, 14, 7, "#6fa83a", 0), ell(178, 580, 9, 6, "#6fa83a", 0), ell(250, 600, 15, 7, "#6fa83a", 0),
             ell(266, 578, 8, 5, "#6fa83a", 0), line([(158, 548), (182, 548)], 3.5), line([(156, 560), (184, 560)], 3.5),
             line([(220, 548), (244, 548)], 3.5), line([(218, 560), (246, 560)], 3.5),
             line([(110, 619), (300, 619)], 0.1)]
    body = shape([(160, 228), (242, 228), (250, 290), (238, 360), (236, 410), (166, 410), (162, 360), (152, 290)], y, tension=.8)
    tatters = [poly([(170, 380), (180, 396), (188, 382), (196, 400), (206, 384)], yd, 3),
               line([(214, 300), (222, 318), (230, 302)], 3.5), line([(170, 330), (178, 342)], 3.5)]
    belt = shape([(162, 392), (238, 392), (240, 410), (160, 410)], "#a8742e", 4, tension=.4)
    arms = [limb((160, 240), (136, 410), 15, 12, y, bulge=3), limb((242, 240), (264, 410), 15, 12, y, bulge=-3),
            glove((134, 424), 15, y, -10), glove((266, 424), 15, y, 10),
            line([(130, 330), (142, 338)], 3.5), poly([(150, 290), (156, 300), (146, 304)], yd, 3)]
    body_svg = [*legs, *boots, body, *tatters, belt, *arms, emblem(200, 278, 22, yl, y)]

    def head(action: bool) -> str:
        neck = limb((200, 196), (200, 236), 13, 13, SKIN)
        hair = shape([(152, 120), (162, 88), (180, 98), (190, 72), (206, 92), (222, 70), (232, 96), (252, 86), (254, 122),
                      (246, 146), (158, 146)], "#6b4a2b", 4.5, tension=.6)
        face = shape([(204, 100), (244, 116), (252, 160), (240, 202), (204, 216), (166, 202), (156, 160), (164, 116)], SKIN, 4.5)
        stubble = "".join(f'<circle cx="{f(x)}" cy="{f(yy)}" r="1.8" fill="{INK}" opacity=".55"/>'
                          for x, yy in [(176, 190), (186, 198), (198, 202), (212, 200), (224, 194), (232, 186), (182, 184), (220, 186), (204, 194)])
        nose = line([(204, 150), (212, 172), (202, 176)], 4)
        parts = [neck, face, stubble, hair, nose]
        if action:
            # a proud whiff: chin up, eyes closed, a smug grin
            parts += [shut_eye(182, 150, 11), shut_eye(226, 150, 11), line([(182, 186), (206, 196), (228, 184)], 5),
                      line([(168, 132), (192, 134)], 4.5), line([(214, 134), (238, 132)], 4.5)]
        else:
            parts += [eye(182, 152, 11, (0, 0.3), 0.45), eye(226, 152, 11, (0, 0.3), 0.45),
                      line([(172, 166), (182, 170), (192, 166)], 3, extra='opacity=".6"'),
                      line([(216, 166), (226, 170), (236, 166)], 3, extra='opacity=".6"'),
                      line([(186, 192), (204, 186), (222, 192)], 4.5),
                      line([(170, 134), (192, 140)], 4.5), line([(214, 140), (236, 134)], 4.5)]
        return svg(*parts)

    return {
        "parts": {"cape": svg(cape), "body": svg(*body_svg), "head": head(False), "head_action": head(True)},
        "pivots": {"cape": [200, 234], "head": [200, 232]},
        "fx": {"origin": [200, 590], "dir": [0, -1]},
    }


def suvaco() -> dict:
    """Super Suvaco (Beto): the big muscly one in purple, flexing, clouds from both armpits."""
    p, pd, pl = "#8e4fc6", "#6a3299", "#c79bf0"
    legs = [limb((176, 446), (170, 548), 30, 22, SKIN, bulge=4), limb((224, 446), (230, 548), 30, 22, SKIN, bulge=-4),
            boot(144, 196, 520, p), boot(204, 256, 520, p),
            line([(146, 520), (196, 520)], 0.1)]
    torso = shape([(118, 206), (282, 206), (292, 250), (262, 330), (250, 420), (200, 448), (150, 420), (138, 330), (108, 250)], SKIN, tension=.8)
    singlet = shape([(148, 214), (168, 214), (176, 256), (224, 256), (232, 214), (252, 214), (262, 300), (248, 420),
                     (226, 470), (200, 486), (174, 470), (152, 420), (138, 300)], p, tension=.7)
    abs_lines = [line([(200, 364), (200, 450)], 3.5, pd), line([(180, 384), (220, 384)], 3.5, pd),
                 line([(182, 412), (218, 412)], 3.5, pd), line([(150, 330), (170, 352)], 3.5, pd), line([(250, 330), (230, 352)], 3.5, pd)]
    chest = [line([(160, 236), (200, 250), (240, 236)], 3.5, SKIN_SHADE)]
    body_svg = [*legs, torso, *chest, singlet, *abs_lines, emblem(200, 310, 34, pl, p),
                limb((180, 160), (220, 160), 26, 26, SKIN)]

    def arm(side: int) -> str:
        sx = 200 + side * 88
        shoulder = (sx, 222)
        elbow = (200 + side * 168, 214)
        fist = (200 + side * 150, 112)
        return svg(
            ell(sx, 226, 34, 30, SKIN, 5),
            limb(shoulder, elbow, 30, 24, SKIN, bulge=10 * -side),
            limb(elbow, fist, 24, 20, SKIN, bulge=4 * side),
            line([(200 + side * 112, 200), (200 + side * 140, 192)], 3.5, SKIN_SHADE),
            ell(fist[0], fist[1] - 6, 28, 30, p, 5),
            line([(fist[0] - 16, fist[1] - 14), (fist[0] + 16, fist[1] - 14)], 3.5),
            line([(200 + side * 100, 244), (200 + side * 120, 254)], 3, SKIN_SHADE),
            # the armpit hair that gives him his name
            line([(200 + side * 96, 236), (200 + side * 104, 248)], 2.5), line([(200 + side * 104, 232), (200 + side * 112, 246)], 2.5),
        )

    def head(action: bool) -> str:
        hair = shape([(150, 92), (164, 50), (204, 34), (248, 44), (262, 84), (252, 104), (148, 104)], "#5a3a22", 4.5, tension=.8)
        face = shape([(200, 66), (248, 80), (258, 130), (246, 172), (200, 190), (154, 172), (142, 130), (152, 80)], SKIN, 4.5)
        jaw = line([(166, 170), (200, 184), (234, 170)], 3, SKIN_SHADE)
        nose = line([(200, 116), (208, 138), (196, 142)], 4)
        parts = [face, jaw, hair, nose, ell(146, 128, 8, 13, SKIN, 4), ell(254, 128, 8, 13, SKIN, 4)]
        if action:
            parts += [shut_eye(178, 112, 12), shut_eye(222, 112, 12),
                      shape([(170, 150), (230, 150), (222, 174), (200, 180), (178, 174)], "#7a2b22", 4.5, tension=.6),
                      f'<rect x="178" y="151" width="44" height="9" fill="{WHITE}"/>',
                      line([(162, 92), (192, 98)], 6), line([(208, 98), (238, 92)], 6)]
        else:
            parts += [eye(178, 114, 11, (0.2, 0)), eye(222, 114, 11, (0.2, 0)),
                      shape([(170, 152), (230, 152), (220, 170), (200, 175), (180, 170)], WHITE, 4.5, tension=.6),
                      line([(176, 160), (224, 160)], 2.5),
                      line([(162, 96), (192, 92)], 6), line([(208, 92), (238, 96)], 6)]
        return svg(*parts)

    return {
        "parts": {"body": svg(*body_svg), "arm_l": arm(-1), "arm_r": arm(1), "head": head(False), "head_action": head(True)},
        "pivots": {"head": [200, 186], "arm_l": [112, 222], "arm_r": [288, 222]},
        "order": ["arm_l", "arm_r", "body", "head"],
        "fx": {"origin": [120, 250], "origin2": [280, 250], "dir": [-1, 0.2]},
    }


def bafo() -> dict:
    """Super Bafo (Carlos): blue suit and hood, hands on hips, breath you can see."""
    b, bd, bl = "#3f7fe0", "#2a58ab", "#9cc3ff"
    cape = shape([(132, 214), (268, 214), (310, 360), (340, 590), (290, 574), (250, 600), (200, 578), (150, 600),
                  (110, 574), (60, 590), (90, 360)], bd, tension=.8)
    legs = [limb((180, 410), (172, 560), 22, 18, b), limb((220, 410), (228, 560), 22, 18, b),
            boot(148, 194, 548, bd), boot(206, 252, 548, bd)]
    body = shape([(128, 212), (272, 212), (276, 280), (248, 380), (244, 420), (156, 420), (152, 380), (124, 280)], b, tension=.8)
    chest = [line([(160, 260), (200, 274), (240, 260)], 3.5, bd), line([(200, 300), (200, 380)], 3, bd)]
    belt = shape([(150, 392), (250, 392), (252, 416), (148, 416)], "#e8c94a", 4.5, tension=.4)
    arms = [limb((134, 228), (86, 330), 22, 18, b, bulge=4), limb((86, 330), (150, 396), 18, 16, b),
            limb((266, 228), (314, 330), 22, 18, b, bulge=-4), limb((314, 330), (250, 396), 18, 16, b),
            glove((150, 398), 19, bd, 30), glove((250, 398), 19, bd, -30)]
    body_svg = [*legs, body, *chest, belt, *arms, emblem(200, 290, 30, bl, b)]

    def head(action: bool) -> str:
        neck = limb((200, 190), (200, 222), 18, 20, b)
        hood = shape([(200, 54), (246, 68), (262, 120), (258, 180), (200, 204), (142, 180), (138, 120), (154, 68)], b, tension=.95)
        face = shape([(150, 132), (250, 132), (246, 176), (226, 196), (200, 202), (174, 196), (154, 176)], SKIN, 4.5, tension=.8)
        parts = [neck, hood, face]
        if action:
            # roaring out a cloud of bad breath
            parts += [shape([(172, 150), (228, 150), (232, 182), (200, 214), (168, 182)], "#7a1f22", 4.5, tension=.8),
                      ell(200, 198, 16, 8, "#e0566b", 0), f'<path d="M178,152 L222,152 L218,160 L182,160 Z" fill="{WHITE}"/>',
                      ell(178, 112, 15, 9, WHITE, 4), ell(222, 112, 15, 9, WHITE, 4),
                      line([(160, 96), (190, 106)], 6), line([(240, 96), (210, 106)], 6)]
        else:
            parts += [ell(178, 112, 14, 10, WHITE, 4), ell(222, 112, 14, 10, WHITE, 4),
                      f'<circle cx="182" cy="113" r="5" fill="{INK}"/><circle cx="226" cy="113" r="5" fill="{INK}"/>',
                      line([(176, 176), (200, 182), (226, 170)], 5), line([(182, 150), (192, 158), (186, 166)], 3.5)]
        return svg(*parts)

    return {
        "parts": {"cape": svg(cape), "body": svg(*body_svg), "head": head(False), "head_action": head(True)},
        "pivots": {"cape": [200, 216], "head": [200, 214]},
        "fx": {"origin": [204, 190], "dir": [1, 0.15]},
    }


def arroto() -> dict:
    """Super Arroto (Clara): pink suit, long red hair, hands on hips, a soda-bottle emblem, big burps."""
    pk, pkd, red, redd = "#f28fb0", "#d2678b", "#d83c3c", "#a82a2a"
    cape = shape([(150, 214), (250, 214), (300, 360), (330, 590), (284, 572), (240, 598), (200, 576), (160, 598),
                  (116, 572), (72, 590), (100, 360)], red, tension=.8)
    legs = [limb((184, 408), (178, 556), 18, 14, pk), limb((216, 408), (222, 556), 18, 14, pk),
            boot(158, 198, 520, red, 10), boot(202, 242, 520, red, 10)]
    body = shape([(150, 212), (250, 212), (254, 270), (234, 340), (248, 410), (200, 432), (152, 410), (166, 340), (146, 270)], pk, tension=.8)
    belt = shape([(166, 348), (234, 348), (236, 366), (164, 366)], red, 4, tension=.4)
    arms = [limb((154, 226), (114, 318), 16, 13, pk), limb((114, 318), (166, 360), 13, 12, pk),
            limb((246, 226), (286, 318), 16, 13, pk), limb((286, 318), (234, 360), 13, 12, pk),
            glove((166, 360), 15, red, 30), glove((234, 360), 15, red, -30)]
    body_svg = [*legs, body, line([(176, 250), (200, 262), (224, 250)], 3, pkd), belt, *arms, emblem(200, 290, 26, "#ffd0de", "#e85050", "bottle")]

    def head(action: bool) -> str:
        hair_back = shape([(200, 74), (254, 92), (276, 150), (284, 230), (258, 262), (232, 236), (200, 250), (168, 236),
                           (142, 262), (116, 230), (124, 150), (146, 92)], "#e2562c", 4.5, tension=.9)
        neck = limb((200, 184), (200, 222), 12, 13, SKIN)
        face = shape([(200, 96), (238, 110), (246, 150), (234, 186), (200, 200), (166, 186), (154, 150), (162, 110)], SKIN, 4.5)
        fringe = shape([(150, 140), (158, 100), (200, 84), (244, 98), (252, 138), (232, 116), (214, 128), (196, 110), (176, 126), (164, 116)], "#e2562c", 4.5, tension=.7)
        parts = [hair_back, neck, face, fringe, ell(170, 168, 10, 6, "#f59a9a", 0), ell(230, 168, 10, 6, "#f59a9a", 0)]
        if action:
            parts += [shut_eye(180, 144, 11), shut_eye(220, 144, 11),
                      ell(200, 180, 16, 13, "#8a2430", 4.5), ell(200, 186, 9, 5, "#e0566b", 0)]
        else:
            parts += [eye(180, 146, 10, (0.15, 0)), eye(220, 146, 10, (0.15, 0)),
                      line([(170, 132), (176, 128)], 3), line([(230, 132), (224, 128)], 3),
                      shape([(182, 172), (218, 172), (212, 184), (200, 188), (188, 184)], WHITE, 4, tension=.6)]
        return svg(*parts)

    return {
        "parts": {"cape": svg(cape), "body": svg(*body_svg), "head": head(False), "head_action": head(True)},
        "pivots": {"cape": [200, 216], "head": [200, 214]},
        "fx": {"origin": [204, 186], "dir": [1, -0.3]},
    }


def ramela() -> dict:
    """Super Ramela (Afonso): orange suit, yellow cape, sleepy eyes, rubbing the crust out of them."""
    o, od, ye = "#f39a2e", "#cc731a", "#f6d03c"
    cape = shape([(164, 234), (246, 234), (280, 370), (300, 590), (262, 574), (226, 596), (190, 574), (152, 596),
                  (118, 574), (110, 370)], ye, tension=.8)
    legs = [limb((186, 400), (180, 556), 17, 14, o), limb((220, 400), (226, 556), 17, 14, o),
            boot(160, 200, 530, ye, 10), boot(206, 246, 530, ye, 10)]
    body = shape([(164, 232), (246, 232), (250, 290), (236, 360), (240, 412), (166, 412), (170, 360), (158, 290)], o, tension=.8)
    belt = shape([(166, 390), (240, 390), (242, 408), (164, 408)], ye, 4, tension=.4)
    arms = [limb((164, 244), (142, 340), 15, 12, o), limb((142, 340), (150, 410), 12, 11, o), glove((150, 418), 14, ye)]
    body_svg = [*legs, body, belt, *arms, emblem(200, 290, 24, ye, od, "eye")]

    arm_r = svg(limb((244, 244), (280, 320), 15, 12, o, bulge=-3), limb((280, 320), (244, 200), 12, 11, o),
                ell(240, 190, 13, 15, ye, 5, rot=-20), line([(232, 184), (244, 178)], 3))

    def head(action: bool) -> str:
        neck = limb((204, 200), (204, 236), 12, 13, SKIN)
        face = shape([(204, 118), (242, 132), (250, 172), (238, 208), (204, 222), (170, 208), (160, 172), (168, 132)], SKIN, 4.5)
        hair = shape([(160, 150), (156, 116), (176, 98), (190, 108), (206, 92), (220, 108), (240, 100), (252, 130),
                      (250, 156), (238, 136), (218, 128), (196, 136), (176, 130)], "#7b5530", 4.5, tension=.7)
        ears = [ell(160, 172, 7, 12, SKIN, 4), ell(250, 172, 7, 12, SKIN, 4)]
        parts = [neck, *ears, face, hair, line([(204, 168), (212, 186), (202, 190)], 4)]
        if action:
            parts += [eye(186, 166, 11, (0.3, 0)), shut_eye(226, 168, 11, happy=False),
                      ell(200, 206, 10, 8, "#7a2b22", 4),
                      ell(244, 176, 5, 4, "#c6d84a", 2.5), ell(250, 184, 4, 3, "#c6d84a", 2.5)]
        else:
            # sleepy, with the "ramela" (eye crust) still stuck in the corners
            parts += [eye(186, 166, 10, (0, 0.2), 0.55), eye(224, 166, 10, (0, 0.2), 0.55),
                      ell(174, 174, 4, 3, "#c6d84a", 2), ell(236, 174, 4, 3, "#c6d84a", 2),
                      line([(192, 204), (204, 200), (216, 204)], 4.5)]
        return svg(*parts)

    return {
        "parts": {"cape": svg(cape), "body": svg(*body_svg), "arm_r": arm_r, "head": head(False), "head_action": head(True)},
        "pivots": {"cape": [205, 236], "head": [204, 234], "arm_r": [244, 244]},
        "order": ["cape", "body", "head", "arm_r"],
        "fx": {"origin": [246, 182], "dir": [1, -0.2]},
    }


def fifi() -> dict:
    """Mascote Gambá (Fifi): the League's scruffy skunk, in a little red cape."""
    k, kl = "#2c2b31", "#4a4952"
    tail = svg(
        shape([(170, 560), (120, 520), (84, 440), (96, 360), (140, 316), (186, 330), (172, 370), (138, 380), (132, 440),
               (160, 500), (200, 540)], k, 5, tension=.9),
        shape([(150, 350), (172, 338), (160, 362), (140, 378), (126, 430), (140, 480), (128, 470), (114, 420), (124, 372)], WHITE, 3.5),
        line([(104, 380), (94, 372)], 3, WHITE), line([(98, 420), (86, 418)], 3, WHITE), line([(176, 334), (190, 322)], 3, k),
    )
    cape = shape([(178, 448), (236, 452), (260, 520), (250, 586), (218, 572), (186, 590), (160, 570), (150, 510)], "#d63535", 4.5, tension=.8)
    body = [
        limb((184, 568), (176, 612), 14, 12, k), limb((222, 568), (230, 612), 14, 12, k),
        ell(170, 614, 16, 7, k, 4), ell(238, 614, 16, 7, k, 4),
        shape([(204, 470), (246, 492), (258, 548), (238, 594), (202, 604), (166, 594), (150, 548), (164, 492)], k, tension=.9),
        shape([(204, 512), (226, 528), (230, 566), (204, 590), (180, 566), (184, 528)], "#cfcfd6", 3.5),
        limb((236, 510), (268, 548), 10, 8, k), ell(272, 552, 9, 8, k, 4),
        limb((172, 510), (150, 540), 10, 8, k), ell(146, 544, 9, 8, k, 4),
        poly([(160, 500), (152, 488), (166, 492)], k, 3.5), poly([(250, 520), (262, 512), (256, 528)], k, 3.5),
        shape([(186, 452), (226, 456), (230, 470), (184, 470)], "#d63535", 4, tension=.5),
    ]

    def head(action: bool) -> str:
        parts = [
            poly([(178, 414), (172, 380), (196, 404)], k, 4.5), poly([(226, 404), (240, 376), (240, 418)], k, 4.5),
            shape([(206, 392), (242, 410), (262, 440), (276, 456), (262, 470), (230, 476), (196, 474), (170, 456), (168, 418)], k, tension=.85),
            shape([(200, 392), (214, 394), (220, 440), (212, 470), (206, 440)], WHITE, 3.5),
            ell(276, 458, 8, 7, "#e88aa0", 3.5),
            poly([(176, 470), (166, 482), (184, 476)], k, 3.5),
        ]
        if action:
            parts += [shut_eye(196, 434, 9, happy=False), shut_eye(234, 434, 9, happy=False),
                      ell(252, 468, 8, 6, "#7a2b22", 3.5)]
        else:
            parts += [eye(194, 434, 10, (0.3, 0.1), sw=3.5), eye(232, 432, 10, (0.3, 0.1), sw=3.5),
                      line([(244, 470), (256, 466)], 3.5, WHITE),
                      line([(184, 418), (200, 424)], 3.5, WHITE), line([(224, 422), (240, 416)], 3.5, WHITE)]
        return svg(*parts)

    return {
        "parts": {"tail": tail, "cape": svg(cape), "body": svg(*body), "head": head(False), "head_action": head(True)},
        "pivots": {"tail": [180, 560], "cape": [206, 452], "head": [206, 476]},
        "order": ["tail", "cape", "body", "head"],
        "fx": {"origin": [120, 330], "dir": [-1, -0.3]},
    }



# ---------------------------------------------------------------------------------------------------------------
# The villains, drawn from Deo's mother's descriptions (game/data/lore.json): no reference picture.
# ---------------------------------------------------------------------------------------------------------------
def fragrancia() -> dict:
    """Capitão Fragrância: "an arrogant, overly clean villain who tries to trap the city in giant bubbles of
    overpowering perfume and soap." Spotless white and lilac, chin up, a perfume sprayer in hand."""
    wh, li, pu, gold = "#fbf8ff", "#c9a3f5", "#8e4fc6", "#e8c94a"
    cape = shape([(140, 214), (260, 214), (300, 360), (330, 600), (290, 582), (250, 604), (200, 584), (150, 604),
                  (110, 582), (70, 600), (100, 360)], pu, tension=.8)
    legs = [limb((182, 412), (176, 566), 18, 15, wh), limb((218, 412), (224, 566), 18, 15, wh),
            boot(150, 196, 550, li, 12), boot(204, 250, 550, li, 12)]
    body = shape([(140, 210), (260, 210), (266, 280), (244, 360), (246, 420), (154, 420), (156, 360), (134, 280)], wh, tension=.8)
    sash = poly([(146, 222), (170, 214), (254, 370), (232, 380)], li, 4)
    belt = shape([(154, 396), (246, 396), (248, 418), (152, 418)], gold, 4.5, tension=.4)
    arm_l = [limb((146, 226), (104, 318), 17, 14, wh), limb((104, 318), (160, 392), 14, 13, wh), glove((160, 394), 16, li, 30)]
    arm_r = [limb((254, 226), (300, 190), 17, 14, wh), limb((300, 190), (316, 120), 14, 13, wh), glove((316, 112), 16, li)]
    sprayer = (shape([(302, 72), (330, 72), (336, 100), (296, 100)], "#efe3ff", 4.5, tension=.4)
               + limb((336, 84), (352, 80), 4, 4, gold) + ell(360, 78, 11, 11, "#d63a8a", 4))
    body_svg = [*legs, body, sash, belt, *arm_l, *arm_r, sprayer, emblem(200, 290, 26, li, "#efe3ff", "bottle")]

    def head(action: bool) -> str:
        neck = limb((200, 176), (200, 214), 13, 14, SKIN)
        face = shape([(200, 88), (240, 102), (248, 144), (236, 182), (200, 196), (164, 182), (152, 144), (160, 102)], SKIN, 4.5)
        hair = shape([(150, 120), (152, 78), (184, 56), (232, 56), (258, 84), (250, 120), (236, 96), (200, 90), (168, 98)], "#f2d27a", 4.5, tension=.7)
        curl = line([(188, 62), (206, 48), (222, 60)], 5, "#d9b75a")
        parts = [neck, face, hair, curl]
        if action:
            # slipping on his own soap: wide eyes, open mouth
            parts += [eye(180, 136, 12, (0, -0.4)), eye(220, 136, 12, (0, -0.4)),
                      ell(200, 176, 14, 16, "#7a2b22", 4.5),
                      line([(166, 114), (190, 108)], 4.5), line([(210, 108), (234, 114)], 4.5)]
        else:
            # smug: half-closed eyes, nose in the air, a curly moustache
            parts += [eye(180, 138, 11, (0.3, -0.2), 0.55), eye(220, 138, 11, (0.3, -0.2), 0.55),
                      line([(166, 118), (192, 124)], 4.5), line([(208, 124), (234, 118)], 4.5),
                      line([(170, 168), (186, 160), (200, 164), (214, 160), (230, 168)], 5, "#d9b75a"),
                      line([(188, 178), (204, 182), (216, 176)], 4)]
        parts.append(line([(200, 140), (210, 156), (198, 158)], 4))
        return svg(*parts)

    return {
        "parts": {"cape": svg(cape), "body": svg(*body_svg), "head": head(False), "head_action": head(True)},
        "pivots": {"cape": [200, 216], "head": [200, 212]},
        "fx": {"origin": [360, 78], "dir": [-1, 0.2]},
    }


def sabonete() -> dict:
    """Doutor Sabonete (Dr. Soap): "Capitão Fragrância's assistant who shoots slippery bubbles to trip the
    heroes." A short scientist in a lab coat whose head is a bar of soap, with a bubble blaster."""
    coat, glove_c, soap = "#fbf8ff", "#9fd6e8", "#bfe8f5"
    legs = [limb((182, 520), (178, 586), 16, 14, "#6c757d"), limb((218, 520), (222, 586), 16, 14, "#6c757d"),
            boot(152, 198, 576, "#2c2b31", 10), boot(202, 248, 576, "#2c2b31", 10)]
    coat_body = shape([(150, 360), (250, 360), (268, 450), (272, 536), (128, 536), (132, 450)], coat, tension=.7)
    lapels = poly([(200, 362), (176, 362), (196, 420)], "#e8e8f0", 3.5) + poly([(200, 362), (224, 362), (204, 420)], "#e8e8f0", 3.5)
    pocket = f'<rect x="216" y="430" width="30" height="26" fill="#e8e8f0" stroke="{INK}" stroke-width="3"/>' + line([(224, 430), (224, 416)], 4, "#4cc3d9")
    arm_l = [limb((156, 372), (128, 452), 15, 13, coat), glove((126, 462), 15, glove_c)]
    arm_r = [limb((244, 372), (286, 430), 15, 13, coat), glove((292, 434), 15, glove_c)]
    blaster = (shape([(286, 410), (346, 400), (350, 432), (290, 444)], "#4cc3d9", 4.5, tension=.3) + ell(356, 416, 14, 14, "#e8f8ff", 4)
               + ell(380, 396, 10, 10, "#e8f8ff", 3) + ell(372, 372, 6, 6, "#e8f8ff", 2.5))
    body_svg = [*legs, coat_body, lapels, pocket, *arm_l, *arm_r, blaster]

    def head(action: bool) -> str:
        bar = shape([(140, 250), (164, 230), (236, 230), (260, 250), (260, 340), (236, 362), (164, 362), (140, 340)], soap, 5, tension=.5)
        shine = line([(154, 260), (154, 330)], 7, "#ffffff")
        goggles = ell(178, 286, 20, 18, "#e8f8ff", 5) + ell(222, 286, 20, 18, "#e8f8ff", 5) + line([(198, 286), (202, 286)], 5) + line([(140, 282), (158, 284)], 5) + line([(242, 284), (260, 282)], 5)
        bubbles = ell(160, 222, 10, 10, "#ffffff", 3) + ell(244, 218, 8, 8, "#ffffff", 3)
        parts = [bar, shine, bubbles, goggles]
        if action:
            parts += [f'<circle cx="178" cy="286" r="9" fill="{INK}"/><circle cx="222" cy="286" r="9" fill="{INK}"/>', ell(200, 328, 14, 12, "#7a2b22", 4)]
        else:
            parts += [f'<circle cx="182" cy="290" r="7" fill="{INK}"/><circle cx="226" cy="290" r="7" fill="{INK}"/>',
                      line([(180, 330), (200, 322), (222, 330)], 5), line([(160, 262), (190, 270)], 5), line([(210, 270), (240, 262)], 5)]
        return svg(*parts)

    return {
        "parts": {"body": svg(*body_svg), "head": head(False), "head_action": head(True)},
        "pivots": {"head": [200, 360]},
        "fx": {"origin": [366, 410], "dir": [1, -0.3]},
    }


VILLAINS = {"fragrancia": fragrancia, "sabonete": sabonete}

HEROES = {"bufa": bufa, "chule": chule, "suvaco": suvaco, "bafo": bafo, "arroto": arroto, "ramela": ramela, "fifi": fifi}
DEFAULT_ORDER = ["tail", "cape", "arm_l", "arm_r", "body", "head"]


# ---------------------------------------------------------------------------------------------------------------
# Effects
# ---------------------------------------------------------------------------------------------------------------
def cloud_svg() -> str:
    puffs = [(70, 104, 46), (120, 70, 50), (176, 86, 44), (196, 130, 34), (140, 138, 46), (84, 140, 34), (40, 120, 28)]
    back = "".join(f'<circle cx="{x}" cy="{y}" r="{r + 5}" fill="{INK}"/>' for x, y, r in puffs)
    front = "".join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="{STINK}"/>' for x, y, r in puffs)
    shine = "".join(f'<circle cx="{x - r * .3}" cy="{y - r * .35}" r="{r * .35}" fill="#c9f27a" opacity=".8"/>' for x, y, r in puffs[:4])
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="240" height="190" viewBox="0 0 240 190">{back}{front}{shine}</svg>\n'


def stink_svg() -> str:
    lines = "".join(
        f'<path d="M{x},150 C{x - 14},126 {x + 14},102 {x},78 C{x - 14},54 {x + 14},30 {x},8" fill="none" stroke="{STINK}" '
        f'stroke-width="9" stroke-linecap="round" opacity=".95"/>' for x in (24, 60, 96))
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="120" height="160" viewBox="0 0 120 160">{lines}</svg>\n'


def bean_svg() -> str:
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="200" height="200" viewBox="0 0 200 200">'
            f'{ell(100, 100, 92, 84, "#c9f27a", 8)}{bean(100, 100, 56, STINK, 7)}</svg>\n')


def _svg(w: int, h: int, body: str) -> str:
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">{body}</svg>\n'


def ring_svg() -> str:
    """Super Chulé's stink wave: a wobbly ring that grows out of his boots."""
    pts = [(100 + 88 * math.cos(a) + 5 * math.sin(a * 7), 40 + 30 * math.sin(a) + 3 * math.cos(a * 9)) for a in [i * math.tau / 28 for i in range(28)]]
    d = smooth(pts)
    return _svg(200, 80, f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="14"/><path d="{d}" fill="none" stroke="{STINK}" stroke-width="8"/>')


def beam_svg() -> str:
    """Super Suvaco's armpit laser: a tapered beam, narrow at the armpit (left), wide at the end (right)."""
    top = [(0, 26), (60, 20), (120, 16), (180, 10), (240, 6), (300, 2)]
    bot = [(300, 58), (240, 54), (180, 50), (120, 44), (60, 40), (0, 34)]
    outer = smooth(top + bot, tension=.6)
    core = smooth([(0, 28), (150, 20), (300, 14), (300, 46), (150, 40), (0, 32)], tension=.6)
    return _svg(300, 60, f'<path d="{outer}" fill="{STINK}" stroke="{INK}" stroke-width="4"/><path d="{core}" fill="#e6ff9e"/>')


def cone_svg() -> str:
    """Super Bafo's breath wave: a cone from his mouth (left point) spreading right, with wavy stink lines."""
    cone = smooth([(4, 110), (120, 40), (230, 8), (316, 20), (300, 110), (316, 200), (230, 212), (120, 180)], tension=.7)
    waves = "".join(f'<path d="M{x},{110 - h} Q{x + 14},110 {x},{110 + h}" fill="none" stroke="#e6ff9e" stroke-width="6" stroke-linecap="round" opacity=".9"/>'
                    for x, h in [(90, 34), (160, 60), (230, 84)])
    return _svg(320, 220, f'<path d="{cone}" fill="{STINK}" fill-opacity=".85" stroke="{INK}" stroke-width="5"/>{waves}')


def bottle_svg() -> str:
    """Super Arroto's soda bottle (grape soda, like her funny moment)."""
    body = shape([(28, 18), (42, 18), (44, 46), (60, 70), (62, 148), (8, 148), (10, 70), (26, 46)], "#8e4fc6", 4.5, tension=.5)
    shine = line([(18, 80), (18, 136)], 5, "#c79bf0")
    label = f'<rect x="10" y="92" width="50" height="26" fill="#f28fb0" stroke="{INK}" stroke-width="3.5"/>'
    cap = f'<rect x="24" y="6" width="22" height="14" rx="3" fill="#d83c3c" stroke="{INK}" stroke-width="4"/>'
    return _svg(70, 160, body + shine + label + bean(35, 105, 9, STINK, 2.5) + cap)


def crust_svg() -> str:
    """One of Super Ramela's eye-crust bombs."""
    return _svg(48, 48, shape([(24, 6), (38, 14), (42, 28), (32, 42), (16, 40), (6, 26), (12, 12)], "#c6d84a", 4, tension=.8)
                + f'<circle cx="18" cy="18" r="5" fill="#eef59a"/>')


def splat_svg() -> str:
    """Sticky goo where an eye-crust bomb lands."""
    pts = []
    for i in range(16):
        a = i * math.tau / 16
        r = 70 if i % 2 == 0 else 40
        pts.append((90 + r * math.cos(a), 60 + r * 0.6 * math.sin(a)))
    return _svg(180, 120, shape(pts, "#c6d84a", 5, tension=.9) + ell(70, 50, 12, 7, "#eef59a", 0) + ell(112, 68, 8, 5, "#eef59a", 0))


def drone_svg() -> str:
    """One of Capitão Fragrância's perfume drones: a lilac perfume bottle with a pump bulb, a propeller and an angry face."""
    rotor = line([(40, 14), (120, 14)], 8) + f'<rect x="76" y="14" width="8" height="16" fill="{INK}"/>'
    bottle = shape([(56, 30), (104, 30), (122, 60), (122, 118), (100, 134), (60, 134), (38, 118), (38, 60)], "#c9a3f5", 5, tension=.6)
    shine = line([(52, 66), (52, 108)], 6, "#efe3ff")
    neck = f'<rect x="68" y="22" width="24" height="12" fill="#e8c94a" stroke="{INK}" stroke-width="4"/>'
    bulb = limb((122, 74), (146, 66), 5, 4, "#e8c94a") + ell(150, 64, 12, 12, "#d63a8a", 4)
    face = (line([(62, 76), (76, 84)], 5) + line([(98, 84), (112, 76)], 5) + f'<circle cx="72" cy="92" r="6" fill="{INK}"/><circle cx="102" cy="92" r="6" fill="{INK}"/>'
            + line([(74, 116), (88, 110), (100, 116)], 5))
    return _svg(170, 140, rotor + neck + bottle + shine + bulb + face)


def skyline_svg() -> str:
    """A city skyline at night, for the sky minigames."""
    import random
    rnd = random.Random(11)
    out = []
    x = 0
    while x < 1280:
        w = rnd.randint(60, 130)
        h = rnd.randint(90, 250)
        out.append(f'<rect x="{x}" y="{300 - h}" width="{w}" height="{h}" fill="#183010" stroke="{INK}" stroke-width="4"/>')
        for wy in range(300 - h + 16, 290, 28):
            for wx in range(x + 12, x + w - 16, 22):
                if rnd.random() < 0.45:
                    out.append(f'<rect x="{wx}" y="{wy}" width="10" height="14" fill="#c9f27a" opacity=".55"/>')
        x += w + rnd.randint(0, 10)
    return _svg(1280, 300, "".join(out))


def minion_svg() -> str:
    """One of Doutor Sabonete's soap minions: a bar of soap on little legs, with bubbles and an angry face."""
    legs = limb((52, 108), (46, 130), 7, 6, "#9fd6e8") + limb((88, 108), (94, 130), 7, 6, "#9fd6e8")
    feet = ell(42, 132, 12, 6, "#6fb3cc", 4) + ell(98, 132, 12, 6, "#6fb3cc", 4)
    body = shape([(20, 40), (40, 22), (100, 22), (120, 40), (120, 96), (100, 114), (40, 114), (20, 96)], "#bfe8f5", 5, tension=.5)
    shine = line([(34, 44), (34, 88)], 6, "#ffffff")
    label = shape([(44, 52), (96, 52), (96, 70), (44, 70)], "#e8f8ff", 3.5, tension=.3)
    face = (line([(50, 80), (64, 86)], 5) + line([(76, 86), (90, 80)], 5)
            + f'<circle cx="60" cy="93" r="5" fill="{INK}"/><circle cx="80" cy="93" r="5" fill="{INK}"/>' + line([(62, 106), (70, 102), (78, 106)], 4))
    bubbles = ell(30, 18, 9, 9, "#ffffff", 3) + ell(116, 14, 7, 7, "#ffffff", 3) + ell(104, 4, 4, 4, "#ffffff", 2)
    return _svg(140, 140, legs + feet + body + shine + label + face + bubbles)


def ice_svg() -> str:
    """The ice block a villain is frozen in (drawn over them, see-through)."""
    block = shape([(10, 14), (150, 6), (162, 150), (8, 158)], "#bfeaff", 5, tension=.15, extra='fill-opacity=".45"')
    shine = line([(26, 30), (26, 110)], 7, "#ffffff", extra='opacity=".8"') + line([(42, 28), (60, 26)], 6, "#ffffff", extra='opacity=".8"')
    return _svg(170, 165, block + shine)


def toothbrush_svg() -> str:
    """A giant flying toothbrush (Super Bafo is terrified of them), with a blob of minty toothpaste."""
    handle = shape([(10, 50), (170, 40), (176, 52), (12, 66)], "#4cc3d9", 5, tension=.4)
    head = shape([(170, 30), (236, 30), (236, 58), (170, 58)], "#ffffff", 5, tension=.2)
    bristles = "".join(line([(x, 30), (x, 8)], 5, "#e8f8ff") for x in range(178, 234, 8))
    bristle_line = line([(176, 8), (234, 8)], 3)
    paste = shape([(180, 4), (196, -6), (214, 0), (228, 4), (232, 10), (178, 10)], "#9cf2c8", 3.5)
    return _svg(250, 76, f'<g transform="translate(0 10)">{handle}{bristles}{bristle_line}{paste}{head}</g>')


def alarm_svg() -> str:
    """An alarm clock: hitting one wakes Super Ramela right up (he hates them)."""
    bells = ell(30, 26, 18, 14, "#f6d03c", 4.5, rot=-30) + ell(90, 26, 18, 14, "#f6d03c", 4.5, rot=30)
    legs = line([(34, 104), (26, 118)], 6) + line([(86, 104), (94, 118)], 6)
    face = ell(60, 66, 44, 44, "#d83c3c", 5) + ell(60, 66, 34, 34, WHITE, 4)
    hands = line([(60, 66), (60, 42)], 5) + line([(60, 66), (76, 74)], 5) + f'<circle cx="60" cy="66" r="4" fill="{INK}"/>'
    ticks = "".join(f'<circle cx="{f(60 + 28 * math.cos(a))}" cy="{f(66 + 28 * math.sin(a))}" r="2.5" fill="{INK}"/>' for a in [i * math.tau / 12 for i in range(12)])
    shake = line([(8, 60), (0, 66)], 4) + line([(112, 60), (120, 66)], 4)
    return _svg(122, 124, bells + legs + face + ticks + hands + shake)


def eyedrop_svg() -> str:
    """A bottle of eye drops (his other worst enemy), dripping."""
    body = shape([(26, 40), (54, 40), (60, 60), (60, 112), (20, 112), (20, 60)], WHITE, 5, tension=.4)
    label = f'<rect x="24" y="72" width="32" height="22" fill="#4cc3d9" stroke="{INK}" stroke-width="3"/>'
    tip = shape([(32, 40), (48, 40), (44, 14), (40, 6), (36, 14)], "#e8f8ff", 4, tension=.5)
    drop = shape([(40, 124), (48, 138), (40, 146), (32, 138)], "#7fd3f0", 3.5)
    return _svg(80, 152, tip + body + label + drop)


def fan_svg() -> str:
    """A standing fan: it blows the League's stink clouds away (Room Clearer)."""
    stand = limb((80, 120), (80, 196), 8, 8, "#9aa3ab") + ell(80, 200, 46, 12, "#6c757d", 5)
    cage = ell(80, 72, 66, 66, "#e8f8ff", 5)
    blades = "".join(shape([(80, 72), (80 + 52 * math.cos(a - .35), 72 + 52 * math.sin(a - .35)),
                            (80 + 58 * math.cos(a), 72 + 58 * math.sin(a)), (80 + 52 * math.cos(a + .35), 72 + 52 * math.sin(a + .35))],
                           "#4cc3d9", 4, tension=.6) for a in [0.3, 0.3 + math.tau / 3, 0.3 + 2 * math.tau / 3])
    hub = ell(80, 72, 12, 12, "#2a58ab", 4)
    grill = "".join(line([(80 + 66 * math.cos(a), 72 + 66 * math.sin(a)), (80, 72)], 2, INK, extra='opacity=".35"') for a in [i * math.tau / 10 for i in range(10)])
    return _svg(160, 216, stand + cage + blades + grill + hub)


def freshener_svg() -> str:
    """An air freshener can: its spray shrinks stink clouds (Super Bufa's worst enemy)."""
    can = shape([(16, 40), (64, 40), (64, 150), (16, 150)], "#c9a3f5", 5, tension=.15)
    band = f'<rect x="16" y="76" width="48" height="34" fill="#fffdf4" stroke="{INK}" stroke-width="3.5"/>'
    flower = "".join(ell(40 + 9 * math.cos(a), 93 + 9 * math.sin(a), 6, 6, "#f28fb0", 2.5) for a in [i * math.tau / 5 for i in range(5)]) + ell(40, 93, 5, 5, "#f6d03c", 2.5)
    cap = shape([(22, 22), (58, 22), (64, 40), (16, 40)], "#e8e8f0", 4.5, tension=.3)
    nozzle = f'<rect x="34" y="8" width="14" height="16" fill="#6c757d" stroke="{INK}" stroke-width="4"/>'
    return _svg(80, 160, can + band + flower + cap + nozzle)


def bubble_svg() -> str:
    """A slippery soap bubble (Doutor Sabonete's; perfume bubbles are the same, tinted lilac)."""
    return _svg(120, 120, ell(60, 60, 52, 52, "#d8f3ff", 5) + f'<ellipse cx="60" cy="60" rx="52" ry="52" fill="#ffffff" fill-opacity=".25"/>'
                + line([(30, 44), (40, 30), (56, 24)], 7, "#ffffff") + ell(84, 82, 7, 7, "#ffffff", 0))


def deodorant_svg() -> str:
    """A deodorant stick (Super Suvaco's kryptonite)."""
    body = shape([(14, 30), (56, 30), (56, 130), (14, 130)], "#4cc3d9", 5, tension=.15)
    label = f'<rect x="14" y="62" width="42" height="34" fill="#fffdf4" stroke="{INK}" stroke-width="3.5"/>' + line([(24, 74), (46, 74)], 3) + line([(24, 84), (40, 84)], 3)
    top = shape([(16, 10), (54, 10), (56, 30), (14, 30)], "#e8f8ff", 4.5, tension=.3)
    return _svg(70, 140, body + label + top)


def shower_svg() -> str:
    """A shower head on a pipe, hanging from the ceiling (Super Suvaco's other kryptonite)."""
    pipe = limb((70, 0), (70, 40), 9, 9, "#9aa3ab")
    head = shape([(26, 40), (114, 40), (98, 70), (42, 70)], "#c9ccd1", 5, tension=.4)
    holes = "".join(f'<circle cx="{x}" cy="62" r="3" fill="{INK}"/>' for x in range(50, 94, 8))
    return _svg(140, 80, pipe + head + holes)


def snacks_svg() -> str:
    """The League's snack pile at Mount Trashmore: chip bags, cookies and a pretzel."""
    base = shape([(10, 150), (40, 96), (120, 70), (200, 96), (230, 150)], "#c99b62", 5, tension=.7)
    bag1 = shape([(40, 136), (52, 60), (100, 56), (108, 136)], "#f6d03c", 5, tension=.3) + line([(50, 70), (104, 66)], 4) + ell(78, 100, 16, 12, "#d83c3c", 3.5)
    bag2 = shape([(120, 138), (128, 50), (182, 54), (186, 138)], "#4cb848", 5, tension=.3) + line([(128, 64), (182, 66)], 4) + ell(156, 98, 16, 12, "#f6d03c", 3.5)
    cookies = "".join(ell(x, y, 22, 20, "#d9a066", 4.5) + f'<circle cx="{x - 6}" cy="{y - 4}" r="3.5" fill="{INK}"/><circle cx="{x + 7}" cy="{y + 5}" r="3.5" fill="{INK}"/>' for x, y in [(30, 140), (204, 136), (112, 146)])
    pretzel = line([(186, 30), (172, 14), (186, 4), (200, 14), (186, 30), (200, 40)], 8, "#a8742e")
    return _svg(240, 170, base + bag1 + bag2 + cookies + pretzel)


# ---------------------------------------------------------------------------------------------------------------
def inner(svg_text: str) -> str:
    return svg_text.split(">", 1)[1].rsplit("</svg>", 1)[0]


def main() -> None:
    global _CLIP
    rigs: dict = {"canvas": [W, H], "ground_y": 620, "heroes": {}, "villains": {}}
    for hid, fn in [*HEROES.items(), *VILLAINS.items()]:
        kind = "villains" if hid in VILLAINS else "heroes"
        _CLIP = 0
        spec = fn()
        folder = ART / kind / hid
        if folder.exists():
            shutil.rmtree(folder)
        folder.mkdir(parents=True)
        for name, text in spec["parts"].items():
            (folder / f"{name}.svg").write_text(text, encoding="utf-8")
        order = spec.get("order") or [p for p in DEFAULT_ORDER if p in spec["parts"]]
        portrait = svg(*(inner(spec["parts"][p]) for p in order))
        (folder / "portrait.svg").write_text(portrait, encoding="utf-8")
        rigs[kind][hid] = {"order": order, "pivots": spec["pivots"], "fx": spec["fx"], "folder": kind}
    fx = ART / "fx"
    fx.mkdir(parents=True, exist_ok=True)
    (fx / "cloud.svg").write_text(cloud_svg(), encoding="utf-8")
    (fx / "stink.svg").write_text(stink_svg(), encoding="utf-8")
    (fx / "bean.svg").write_text(bean_svg(), encoding="utf-8")
    for name, fn in {"ring": ring_svg, "beam": beam_svg, "cone": cone_svg, "bottle": bottle_svg, "crust": crust_svg,
                     "splat": splat_svg, "drone": drone_svg, "skyline": skyline_svg,
                     "minion": minion_svg, "ice": ice_svg, "toothbrush": toothbrush_svg,
                     "alarm": alarm_svg, "eyedrop": eyedrop_svg, "fan": fan_svg, "freshener": freshener_svg,
                     "bubble": bubble_svg, "deodorant": deodorant_svg, "shower": shower_svg, "snacks": snacks_svg}.items():
        (fx / f"{name}.svg").write_text(fn(), encoding="utf-8")
    rigs["_about"] = "Generated by tools/make_art.py: part order (back to front) and pivots on the 400x640 canvas. Re-run the script; don't edit."
    (ROOT / "game/data/rigs.json").write_text(json.dumps(rigs, indent=1, sort_keys=True) + "\n", encoding="utf-8")
    make_icons()
    print(f"drew {len(HEROES)} heroes and {len(VILLAINS)} villains into {ART.relative_to(ROOT)}/heroes and rigs into game/data/rigs.json")


def make_icons() -> None:
    """App icons: the bean emblem on fart green. Needs rsvg-convert (librsvg)."""
    if not shutil.which("rsvg-convert"):
        print("rsvg-convert not found: icons not remade")
        return
    def icon(margin: float) -> str:
        s = 512 * (1 - 2 * margin)
        o = 512 * margin
        return (f'<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 512 512">'
                f'<rect width="512" height="512" fill="#1f3b0e"/>'
                f'<circle cx="256" cy="256" r="{256 - o * .6}" fill="#2e5a12"/>'
                f'<g transform="translate({o} {o}) scale({s / 200})">{inner(bean_svg())}</g></svg>')
    src = ROOT / "public/icon.svg"
    src.write_text(icon(0.12), encoding="utf-8")
    tmp = ROOT / "tools/.maskable.svg"
    tmp.write_text(icon(0.22), encoding="utf-8")
    jobs = [(src, ROOT / "public/icons/icon-192.png", 192), (src, ROOT / "public/icons/icon-512.png", 512),
            (src, ROOT / "public/icons/apple-touch-icon.png", 180), (tmp, ROOT / "public/icons/icon-maskable-512.png", 512),
            (src, ROOT / "game/web/icon_144.png", 144), (src, ROOT / "game/web/icon_180.png", 180),
            (src, ROOT / "game/web/icon_512.png", 512), (src, ROOT / "game/icon.png", 256)]
    for s, out, size in jobs:
        out.parent.mkdir(parents=True, exist_ok=True)
        subprocess.run(["rsvg-convert", "-w", str(size), "-h", str(size), "-o", str(out), str(s)], check=True)
    tmp.unlink()


if __name__ == "__main__":
    main()
