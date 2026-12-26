"""Every 3D model of the game: vehicles, passengers, garage, road blocks and the decor of all locations.

    blender --background --factory-startup --python tools/blender/gen_models.py [-- name name ...]

Writes assets/models/*.glb. One unit is the width of a lane. Vehicles look along +X.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
from geo import *  # noqa: E402,F403

DARK_GREY, GREY, PALE = rgb("2b3240"), rgb("8a94a6"), rgb("e9eef5")
TYRE, HUB = rgb("262a33"), rgb("cfd6e0")
WINDOW = rgb("27405f")
WOOD, WOOD_D = rgb("b87a45"), rgb("8a5630")
LEAF, SNOW = rgb("5fbf4a"), rgb("ffffff")
MODELS = {}


def model(fn):
    MODELS[fn.__name__] = fn
    return fn


def rrect(y, hx, hz, r, xs=(), zs=(), nc=4, cx=0.0, cz=0.0):
    """Rounded rectangle ring; xs / zs: extra points on the straight sides (window posts)."""
    r = min(r, hx * 0.98, hz * 0.98)
    pts = []

    def arc(px, pz, a0):
        for i in range(nc + 1):
            a = math.radians(a0 + 90 * i / nc)
            pts.append(V(cx + px + r * math.sin(a), y, cz + pz + r * math.cos(a)))

    lim_x, lim_z = hx - r - 1e-3, hz - r - 1e-3
    # clamped, not dropped: every ring of a shell needs the same number of points
    side_x = [clamp(x, -lim_x, lim_x) for x in sorted(xs)]
    side_z = [clamp(z, -lim_z, lim_z) for z in sorted(zs)]
    pts += [V(cx + x, y, cz + hz) for x in side_x]
    arc(hx - r, hz - r, 0)
    pts += [V(cx + hx, y, cz + z) for z in reversed(side_z)]
    arc(hx - r, -(hz - r), 90)
    pts += [V(cx + x, y, cz - hz) for x in reversed(side_x)]
    arc(-(hx - r), -(hz - r), 180)
    pts += [V(cx - hx, y, cz + z) for z in side_z]
    arc(-(hx - r), hz - r, 270)
    return pts


def shell(profile, hx, hz, r, xs=(), zs=(), cx=0.0, color=WHITE, code=PAINT, nc=4):
    """Rounded box from a side profile: [(y, inset), ...]."""
    rings = []
    for y, d in profile:
        # insets move the straight-side points too, so the posts stay in line
        rings.append(rrect(y, hx - d, hz - d, max(0.03, r - d * 0.6), xs, zs, nc, cx))
    return loft(rings, color, code, cap1=True)


def wheel(x, z, r=0.17, w=0.13):
    s = 1 if z > 0 else -1
    t = lathe([(r * 0.92, -w / 2), (r, -w * 0.25), (r, w * 0.25), (r * 0.92, w / 2), (r * 0.6, w / 2)], 10, TYRE, MATTE)
    h = lathe([(r * 0.6, w / 2 - 0.02), (r * 0.5, w / 2), (0.0, w / 2 + 0.012)], 7, HUB, METAL)
    return (t + h).rot(rx=90 * s).move(x, r, z)


def side_windows(x0, x1, n, post=0.07):
    """Break points and window spans between x0 and x1."""
    w = (x1 - x0 - post * (n - 1)) / n
    spans = [(x0 + i * (w + post), x0 + i * (w + post) + w) for i in range(n)]
    return [x for s in spans for x in s], spans


def coach(L, n_win, height=0.80, bellows=None, wheels=None, vents=(), ac=None, cap=0.0):
    """City bus. The roof is what the camera sees, so it carries the details."""
    hx, hz = L / 2 - 0.03, 0.42
    x0, x1 = -hx + 0.20, hx - 0.30
    xs, spans = side_windows(x0, x1, n_win)
    zs = (-0.27, 0.27)
    y1, y2 = height * 0.56, height * 0.86
    prof = [(0.13, 0.05), (0.17, 0.0), (0.24, 0.0), (y1 - 0.05, 0.0), (y1, 0.0), (y2, 0.035), (height * 0.93, 0.05),
            (height * 0.98, 0.085), (height, 0.15)]
    g = shell(prof, hx, hz, 0.17, xs, zs)

    def glass(p):
        if not (y1 < p.y < y2):
            return False
        if p.x > hx - 0.16:
            return True  # windscreen, round the corners
        if p.x < -hx + 0.08:
            return abs(p.z) < 0.27
        return any(a < p.x < b for a, b in spans) and abs(p.z) > hz * 0.8

    g.paint(WHITE, DARK, lambda p: p.y < 0.24)
    g.paint(WHITE, LIGHT, lambda p: y1 - 0.05 < p.y < y1 and p.x < hx - 0.1)
    g.paint(WINDOW, GLASS, glass)
    # roof: a light panel with a frame, hatches, air conditioner
    top = height
    g += shell([(top - 0.02, 0.0), (top + 0.018, 0.012), (top + 0.022, 0.03)], hx - 0.24, hz - 0.17, 0.10, code=LIGHT)
    for x in vents:
        g += rbox((x, top + 0.04, 0), (0.24, 0.05, 0.27), 0.02, PALE, MATTE)
        g += rbox((x, top + 0.066, 0), (0.15, 0.012, 0.18), 0.004, GREY, MATTE)
    if ac:
        x, w = ac
        g += rbox((x, top + 0.065, 0), (w, 0.10, 0.40), 0.035, PALE, MATTE, 0.94)
        for i in range(3):
            g += rbox((x - w * 0.28 + i * w * 0.28, top + 0.117, 0), (w * 0.13, 0.012, 0.27), 0.003, DARK_GREY, MATTE)
    # route sign, lights, bumpers, mirrors
    g += rbox((hx - 0.055, height * 0.92, 0), (0.09, 0.07, 0.42), 0.02, DARK_GREY, MATTE)
    g += rbox((hx - 0.008, height * 0.92, 0), (0.02, 0.035, 0.32), 0.004, rgb("ffd45e"), GLOW)
    g += rbox((hx - 0.01, 0.17, 0), (0.09, 0.09, 0.74), 0.03, PALE, MATTE)
    g += rbox((-hx + 0.01, 0.17, 0), (0.07, 0.09, 0.74), 0.03, GREY, MATTE)
    for z in (-0.28, 0.28):
        g += ellipsoid((hx - 0.005, 0.30, z), (0.035, 0.055, 0.075), color=rgb("fff6cf"), code=GLOW)
        g += rbox((-hx + 0.004, 0.33, z * 1.08), (0.03, 0.12, 0.09), 0.01, rgb("ff4038"), GLOW)
        s = 1 if z > 0 else -1
        g += rbox((hx - 0.10, height * 0.70, s * (hz + 0.035)), (0.06, 0.15, 0.05), 0.02, DARK_GREY, MATTE)
    for x in wheels or (-hx + 0.42, hx - 0.48):
        for z in (-hz + 0.03, hz - 0.03):
            g += wheel(x, z)
    if bellows:
        # the accordion of an articulated bus
        n = 5
        a, b = bellows
        for i in range(n):
            x = lerp(a, b, (i + 0.5) / n)
            w = (b - a) / n
            g += shell([(0.16, 0.02), (0.20, 0.0), (height * 0.95, 0.03), (height + 0.045, 0.10)], w * 0.42, hz + 0.022, 0.03,
                       cx=x, color=DARK_GREY if i % 2 == 0 else rgb("434c5e"), code=MATTE, nc=2)
    return g


@model
def bus_s():
    return coach(2.0, 2, 0.80, vents=(-0.52,))


@model
def bus_m():
    return coach(3.0, 4, 0.82, vents=(0.88,), ac=(-0.88, 0.52))


@model
def bus_l():
    return coach(4.0, 6, 0.84, vents=(1.36, 0.68), ac=(-1.20, 0.80))


@model
def bus_xl():
    return coach(6.0, 9, 0.88, bellows=(-0.98, -0.48), vents=(2.35, 1.62, 0.85), ac=(-1.95, 0.95), wheels=(-2.5, -0.2, 0.35, 2.4))


@model
def bus_limo():
    L, hz, h = 5.0, 0.40, 0.62
    hx = L / 2 - 0.04
    g = shell([(0.12, 0.05), (0.16, 0.0), (0.30, 0.0), (0.36, 0.015), (0.40, 0.07)], hx, hz, 0.19)
    g.paint(WHITE, DARK, lambda p: p.y < 0.16)
    xs, spans = side_windows(-1.75, 1.25, 6, 0.06)
    zs = (-0.24, 0.24)
    cab = shell([(0.37, 0.0), (0.41, 0.015), (h - 0.05, 0.07), (h - 0.015, 0.10), (h, 0.16)], 1.72, 0.36, 0.16, [x + 0.25 for x in xs], zs, cx=-0.25)
    cab.paint(WINDOW, GLASS, lambda p: 0.41 < p.y < h - 0.05 and (p.x > 1.30 or p.x < -1.80 or any(a < p.x < b for a, b in spans)))
    g += cab
    g += shell([(h - 0.02, 0.0), (h + 0.016, 0.012), (h + 0.02, 0.03)], 1.38, 0.20, 0.08, cx=-0.25, code=LIGHT)
    g += rbox((-1.05, h + 0.028, 0), (0.46, 0.02, 0.26), 0.008, WINDOW, GLASS)
    g += rbox((0.68, h + 0.028, 0), (0.40, 0.02, 0.26), 0.008, WINDOW, GLASS)
    # bonnet lines, chrome
    g += rbox((1.98, 0.405, 0), (0.62, 0.02, 0.30), 0.01, WHITE, LIGHT)
    g += rbox((hx - 0.005, 0.24, 0), (0.05, 0.13, 0.32), 0.02, PALE, METAL)
    g += rbox((hx - 0.02, 0.15, 0), (0.08, 0.06, 0.70), 0.02, PALE, METAL)
    g += rbox((-hx + 0.02, 0.15, 0), (0.08, 0.06, 0.70), 0.02, PALE, METAL)
    for z in (-0.27, 0.27):
        g += ellipsoid((hx - 0.015, 0.27, z), (0.04, 0.05, 0.07), color=rgb("fff6cf"), code=GLOW)
        g += rbox((-hx + 0.008, 0.29, z), (0.03, 0.06, 0.14), 0.01, rgb("ff4038"), GLOW)
        g += rbox((0.0, 0.285, z / 0.27 * (hz + 0.002)), (4.2, 0.018, 0.012), 0.003, PALE, METAL)
    for x in (-1.78, 1.72):
        for z in (-hz + 0.04, hz - 0.04):
            g += wheel(x, z, 0.155, 0.12)
    return g


# --------------------------------------------------------------------------------------------
# Passengers: round toy people, everything in the ticket colour. From above the hat tells them apart.
# --------------------------------------------------------------------------------------------

def person(hat, arms="down"):
    """The face looks up a little, so that the camera above sees it. `hat` is made for a head at the origin."""
    g = lathe([(0.0, 0.18), (0.17, 0.20), (0.225, 0.30), (0.20, 0.46), (0.13, 0.58), (0.08, 0.62)], 10, WHITE, PAINT)
    for s in (-1, 1):
        g += tube([(0.0, 0.24, s * 0.095), (0.01, 0.07, s * 0.105)], [0.085, 0.08], 6, WHITE, DARK)
        g += ellipsoid((0.045, 0.045, s * 0.105), (0.115, 0.05, 0.075), 7, 4, WHITE, DARK)
        if arms == "up":
            g += tube([(0, 0.49, s * 0.15), (0.03, 0.62, s * 0.33), (0.05, 0.84, s * 0.40)], [0.06, 0.055, 0.065], 5, WHITE, PAINT)
        else:
            g += tube([(0, 0.49, s * 0.16), (0.03, 0.37, s * 0.27), (0.10, 0.27, s * 0.27)], [0.06, 0.055, 0.06], 5, WHITE, PAINT)
    h = ellipsoid((0, 0, 0), (0.265, 0.255, 0.265), 13, 8, WHITE, PAINT)
    for s in (-1, 1):
        h += ellipsoid((0.225, 0.045, s * 0.10), (0.055, 0.08, 0.06), 7, 4, rgb("ffffff"), MATTE)
        h += ellipsoid((0.268, 0.05, s * 0.094), (0.028, 0.05, 0.036), 5, 3, rgb("1d2433"), MATTE)
    h += tube([(0.232, -0.065, -0.08), (0.262, -0.098, 0.0), (0.232, -0.065, 0.08)], 0.02, 4, rgb("7a1f2b"), MATTE)
    return g + (h + hat).rot(rz=34).move(0, 0.80, 0)


# No light paint on people: a pale red cap would pass for pink.

@model
def passenger_1():  # rucksack and a tuft of hair
    hat = Geo()
    for a in (-35, 0, 35):
        hat += cone((0.0, 0.2, 0.03 * a / 35), (-0.05, 0.38, 0.13 * a / 35), 0.06, 5, WHITE, DARK)
    g = person(hat)
    g += rbox((-0.22, 0.43, 0), (0.17, 0.30, 0.29), 0.05, WHITE, DARK)
    return g


@model
def passenger_2():  # cap, peak to the back
    hat = ellipsoid((-0.01, 0.06, 0), (0.285, 0.24, 0.285), 13, 5, WHITE, DARK, 0, 90)
    hat += ellipsoid((-0.27, 0.075, 0), (0.18, 0.03, 0.19), 10, 4, rgb("ffffff"), MATTE)
    hat += ellipsoid((-0.01, 0.30, 0), (0.05, 0.03, 0.05), 5, 3, rgb("ffffff"), MATTE)
    return person(hat, "up")


@model
def passenger_3():  # bobble hat
    hat = ellipsoid((-0.02, 0.09, 0), (0.275, 0.24, 0.28), 12, 5, WHITE, DARK, 0, 90)
    hat += torus((-0.02, 0.10, 0), 0.26, 0.05, 12, 5, rgb("ffffff"), MATTE)
    hat += ellipsoid((-0.02, 0.36, 0), (0.10, 0.095, 0.10), 7, 5, rgb("ffffff"), MATTE)
    return person(hat)


@model
def passenger_4():  # two buns
    hat = ellipsoid((-0.05, 0.03, 0), (0.265, 0.265, 0.285), 12, 7, WHITE, DARK, -10, 90)
    for s in (-1, 1):
        hat += ellipsoid((-0.07, 0.25, s * 0.19), (0.11, 0.105, 0.11), 8, 5, WHITE, DARK)
        hat += torus((-0.06, 0.185, s * 0.165), 0.075, 0.024, 8, 4, rgb("ffffff"), MATTE)
    return person(hat, "up")


@model
def passenger_5():  # headphones
    band = []
    for i in range(9):
        a = math.radians(-90 + 180 * i / 8)
        band.append((-0.01, 0.30 * math.cos(a), 0.30 * math.sin(a)))
    hat = tube(band, 0.04, 5, rgb("ffffff"), MATTE, caps=False)
    for s in (-1, 1):
        hat += ellipsoid((-0.01, 0, s * 0.285), (0.105, 0.115, 0.06), 8, 5, WHITE, DARK)
    return person(hat)


# --------------------------------------------------------------------------------------------
# The lot
# --------------------------------------------------------------------------------------------

@model
def garage():
    g = shell([(0.0, 0.0), (0.74, 0.0), (0.78, 0.02)], 0.46, 0.48, 0.05, color=rgb("f3e9d8"), code=MATTE, nc=2)
    # roof in the colour of the next bus
    g += shell([(0.74, 0.0), (0.80, 0.0), (0.90, 0.03), (0.92, 0.06)], 0.51, 0.52, 0.10, code=PAINT, nc=4)
    g += shell([(0.91, 0.0), (0.95, 0.01), (0.955, 0.03)], 0.40, 0.40, 0.12, code=DARK, nc=4)
    # gate and shutter
    g += rbox((0.462, 0.32, 0), (0.02, 0.62, 0.80), 0.008, rgb("39414f"), MATTE)
    for i in range(3):
        g += rbox((0.476, 0.60 - i * 0.075, 0), (0.02, 0.055, 0.76), 0.008, PALE if i % 2 == 0 else GREY, MATTE)
    for s in (-1, 1):
        g += rbox((0.49, 0.33, s * 0.42), (0.05, 0.66, 0.06), 0.015, WHITE, PAINT)
        g += ellipsoid((0.50, 0.70, s * 0.36), (0.045, 0.045, 0.045), 8, 5, rgb("ffd45e"), GLOW)
    return g


@model
def block_stripes():  # one lane long, repeated along the barrier
    g = Geo()
    for s in (-1, 1):
        g += rbox((s * 0.40, 0.05, 0), (0.12, 0.10, 0.46), 0.03, DARK_GREY, MATTE)
        g += rbox((s * 0.40, 0.22, 0), (0.08, 0.32, 0.10), 0.02, GREY, MATTE)
    for i in range(4):
        x = -0.375 + i * 0.25
        g += rbox((x, 0.33, 0), (0.25, 0.21, 0.16), 0.035, rgb("ff8a1f") if i % 2 == 0 else rgb("ffffff"), MATTE)
    g += ellipsoid((0.0, 0.48, 0), (0.07, 0.07, 0.07), 9, 6, rgb("ffcf3a"), GLOW)
    return g


@model
def block_hedge():
    g = rbox((0, 0.10, 0), (0.98, 0.20, 0.44), 0.04, rgb("d9a06a"), MATTE)
    for i, x in enumerate((-0.34, -0.02, 0.31)):
        g += ellipsoid((x, 0.29, 0.02 * (i - 1)), (0.21, 0.19, 0.20), 11, 7, WHITE, PAINT)
    for x, z, c in ((-0.36, 0.09, "ff6fa8"), (-0.08, -0.10, "ffd23e"), (0.16, 0.08, "ffffff"), (0.36, -0.06, "ff6fa8")):
        g += ellipsoid((x, 0.45, z), (0.055, 0.045, 0.055), 7, 4, rgb(c), MATTE)
    return g


@model
def block_logs():
    g = Geo()
    for z, y, x in ((-0.125, 0.12, 0.0), (0.125, 0.12, 0.02), (0.0, 0.33, -0.01)):
        g += tube([(-0.47 + x, y, z), (0.47 + x, y, z)], 0.125, 9, WOOD, MATTE, caps=False)
        for s in (-1, 1):
            g += tube([(s * 0.47 + x, y, z), (s * 0.482 + x, y, z)], [0.125, 0.10], 9, rgb("efc58d"), MATTE)
    return g


@model
def block_candy():
    g = Geo()
    for i in range(8):
        x = -0.4375 + i * 0.125
        g += tube([(x - 0.0625, 0.22, 0), (x + 0.0625, 0.22, 0)], 0.15, 10, rgb("ff4f7b") if i % 2 == 0 else rgb("ffffff"), MATTE, caps=False)
    for s in (-1, 1):
        g += ellipsoid((s * 0.42, 0.17, 0), (0.09, 0.17, 0.19), 10, 6, rgb("8be0d0"), MATTE)
    return g


# --------------------------------------------------------------------------------------------
# Decor. PAINT parts take the tint of the location (green, autumn, blossom, snow...)
# --------------------------------------------------------------------------------------------

def trunk(h, r=0.11, color=WOOD_D):
    return tube([(0, -0.02, 0), (0.02, h * 0.5, 0.01), (0, h, 0)], [r * 1.25, r, r * 0.8], 7, color, MATTE)


@model
def tree_round():
    g = trunk(0.62)
    for x, y, z, r, k in ((0, 1.02, 0, 0.50, PAINT), (0.30, 0.84, 0.16, 0.33, DARK), (-0.27, 0.86, 0.22, 0.34, PAINT),
                          (-0.10, 0.86, -0.31, 0.34, DARK), (0.08, 1.32, 0.03, 0.31, LIGHT)):
        g += ellipsoid((x, y, z), (r, r * 0.92, r), 13, 8, WHITE, k)
    return g


@model
def tree_tall():
    g = trunk(0.5, 0.09)
    g += lathe([(0.0, 0.34), (0.27, 0.44), (0.34, 0.72), (0.27, 1.12), (0.14, 1.48), (0.0, 1.66)], 12, WHITE, PAINT)
    g += lathe([(0.0, 1.10), (0.20, 1.20), (0.13, 1.50), (0.0, 1.70)], 10, WHITE, LIGHT).move(0.02, 0, 0.02)
    return g


@model
def fir():
    g = trunk(0.4, 0.10)
    for r, y, h in ((0.56, 0.28, 0.52), (0.45, 0.62, 0.48), (0.32, 0.95, 0.44)):
        n = 10
        cone_g = lathe([(0.0, y + 0.06), (r, y), (r * 0.55, y + h * 0.45), (0.05, y + h)], n, WHITE, PAINT)
        g += cone_g
        g += lathe([(r * 0.56, y + h * 0.44), (r * 0.33, y + h * 0.70), (0.0, y + h + 0.015)], n, WHITE, LIGHT)
    return g


@model
def bush():
    g = Geo()
    for x, y, z, r, k in ((0, 0.24, 0, 0.32, PAINT), (0.30, 0.17, 0.06, 0.23, DARK), (-0.29, 0.18, 0.05, 0.24, DARK), (0.05, 0.40, -0.05, 0.20, LIGHT)):
        g += ellipsoid((x, y, z), (r, r * 0.85, r), 11, 7, WHITE, k)
    return g


@model
def flowers():
    g = ellipsoid((0, 0.02, 0), (0.42, 0.07, 0.34), 12, 4, WHITE, PAINT, 0, 90)
    for x, z, c, h in ((-0.22, 0.10, "ff5f8f", 0.20), (0.05, 0.18, "ffd23e", 0.24), (0.24, -0.02, "ffffff", 0.19),
                       (-0.05, -0.12, "b56bff", 0.23), (-0.28, -0.14, "ffd23e", 0.17), (0.18, -0.20, "ff5f8f", 0.20)):
        g += tube([(x, 0.03, z), (x, h - 0.02, z)], 0.02, 4, LEAF, MATTE)
        for i in range(5):
            a = i * 2 * math.pi / 5
            g += ellipsoid((x + 0.062 * math.cos(a), h, z + 0.062 * math.sin(a)), (0.045, 0.022, 0.045), 5, 3, rgb(c), MATTE)
        g += ellipsoid((x, h + 0.012, z), (0.034, 0.028, 0.034), 6, 3, rgb("ff9d2e"), MATTE)
    return g


@model
def bench():
    g = Geo()
    for z in (-0.14, 0.0, 0.14):
        g += rbox((0, 0.27, z), (1.0, 0.045, 0.11), 0.015, WOOD, MATTE)
    for y in (0.42, 0.55):
        g += rbox((0, y, -0.24), (1.0, 0.09, 0.04), 0.015, WOOD, MATTE)
    for x in (-0.38, 0.38):
        g += rbox((x, 0.13, 0.0), (0.06, 0.26, 0.36), 0.015, DARK_GREY, MATTE)
        g += rbox((x, 0.40, -0.21), (0.05, 0.40, 0.04), 0.012, DARK_GREY, MATTE)
    return g


@model
def lamp():
    g = lathe([(0.13, 0.0), (0.13, 0.05), (0.06, 0.10), (0.04, 0.16), (0.035, 1.25)], 9, DARK_GREY, MATTE)
    g += ellipsoid((0, 1.36, 0), (0.15, 0.16, 0.15), 12, 8, rgb("fff0b8"), GLOW)
    g += lathe([(0.17, 1.46), (0.10, 1.54), (0.0, 1.58)], 9, DARK_GREY, MATTE)
    return g


@model
def fountain():
    stone, water = rgb("dfe5ee"), rgb("63c8f5")
    g = lathe([(0.86, 0.0), (0.90, 0.06), (0.88, 0.26), (0.80, 0.29), (0.74, 0.26), (0.73, 0.18)], 22, stone, MATTE)
    g += lathe([(0.74, 0.19), (0.0, 0.20)], 22, water, GLASS)
    g += lathe([(0.13, 0.18), (0.09, 0.40), (0.12, 0.48), (0.36, 0.54), (0.40, 0.60), (0.34, 0.61)], 16, stone, MATTE)
    g += lathe([(0.35, 0.585), (0.0, 0.595)], 16, water, GLASS)
    g += lathe([(0.06, 0.58), (0.05, 0.78), (0.10, 0.84), (0.0, 0.90)], 10, stone, MATTE)
    for i in range(6):
        a = i * math.pi / 3
        p = [(math.cos(a) * d, y, math.sin(a) * d) for d, y in ((0.05, 0.86), (0.20, 1.0), (0.36, 0.90), (0.48, 0.60), (0.55, 0.22))]
        g += tube(p, [0.02, 0.03, 0.032, 0.03, 0.04], 5, rgb("b9ecff"), GLASS)
    return g


# beach
@model
def palm():
    pts = [(0, 0, 0), (0.06, 0.4, 0), (0.16, 0.8, 0.02), (0.30, 1.2, 0.04)]
    g = tube(pts, [0.13, 0.105, 0.09, 0.08], 8, rgb("c08a52"), MATTE)
    for i in range(4):
        t = i / 4 + 0.1
        g += torus((0.02 + 0.24 * t * t, 0.15 + t * 0.95, 0.03 * t), 0.115 - 0.03 * t, 0.018, 8, 3, rgb("9a6a3a"), MATTE)
    top = V(0.30, 1.22, 0.04)
    for i in range(8):
        a = i * 2 * math.pi / 8 + 0.2
        d = V(math.cos(a), 0, math.sin(a))
        side = V(-math.sin(a), 0, math.cos(a))
        r = 0.72 if i % 2 == 0 else 0.60
        rings = []
        for t, w, y in ((0.0, 0.05, 0.02), (0.25, 0.14, 0.13), (0.55, 0.17, 0.09), (0.82, 0.12, -0.10), (1.0, 0.0, -0.30)):
            c = top + d * (r * t) + V(0, y, 0)
            rings.append([c + side * w + V(0, -0.05, 0), c + V(0, 0.02, 0), c - side * w + V(0, -0.05, 0), c + V(0, -0.03, 0)])
        g += loft(rings, WHITE, PAINT if i % 2 == 0 else LIGHT, flip=True)
    for a in (0.4, 2.4, 4.4):
        g += ellipsoid((0.30 + 0.10 * math.cos(a), 1.13, 0.04 + 0.10 * math.sin(a)), (0.075, 0.075, 0.075), 8, 5, rgb("7a4a26"), MATTE)
    return g


@model
def parasol():
    g = tube([(0, 0, 0), (0.04, 1.05, 0)], 0.03, 6, rgb("f4f4f4"), MATTE)
    n = 12
    top, rim, mid = V(0.04, 1.16, 0), [], []
    for i in range(n):
        a = 2 * math.pi * i / n
        rim.append(V(0.04 + 0.66 * math.sin(a), 0.86, 0.66 * math.cos(a)))
        mid.append(V(0.04 + 0.40 * math.sin(a), 1.06, 0.40 * math.cos(a)))
    c = loft([rim, mid, [top] * n], WHITE, PAINT)
    c.f = [(idx, WHITE if ((i % n) // 2) % 2 == 0 else rgb("ffffff"), PAINT if ((i % n) // 2) % 2 == 0 else MATTE) for i, (idx, _, _) in enumerate(c.f)]
    g += c
    under = loft([[p + V(0, -0.02, 0) for p in rim], [top + V(0, -0.06, 0)] * n], rgb("e8e2d4"), MATTE, flip=True)
    g += under
    g += ellipsoid((0.04, 1.18, 0), (0.045, 0.05, 0.045), 7, 4, rgb("ffffff"), MATTE)
    g += rbox((0.10, 0.02, 0.62), (0.95, 0.03, 0.40), 0.012, rgb("ffffff"), MATTE)
    for i in range(3):
        g += rbox((-0.22 + i * 0.32, 0.028, 0.62), (0.13, 0.025, 0.40), 0.008, WHITE, PAINT)
    return g


@model
def beach_ball():
    g = ellipsoid((0, 0.24, 0), (0.24, 0.24, 0.24), 12, 8, WHITE, MATTE)
    cols = ("ff4b5c", "ffffff", "2fa8ff", "ffffff", "ffcc2e", "ffffff")
    out = []
    for idx, _, _ in g.f:
        p = g.fc(idx)
        k = int((math.atan2(p.x, p.z) + math.pi) / (2 * math.pi) * 6) % 6
        out.append((idx, rgb(cols[k]), MATTE))
    g.f = out
    return g.rot(rx=28, rz=20, pivot=(0, 0.24, 0))


@model
def sandcastle():
    s, d = rgb("f0c987"), rgb("d9ab66")
    g = lathe([(0.52, 0.0), (0.46, 0.10), (0.42, 0.12)], 12, d, MATTE, cap1=True)
    g += rbox((0, 0.24, 0), (0.46, 0.28, 0.46), 0.03, s, MATTE)
    for x in (-0.25, 0.25):
        for z in (-0.25, 0.25):
            g += lathe([(0.13, 0.08), (0.115, 0.44), (0.15, 0.48), (0.15, 0.55), (0.11, 0.56), (0.0, 0.52)], 9, s, MATTE).move(x, 0, z)
    g += lathe([(0.15, 0.3), (0.13, 0.62), (0.0, 0.84)], 9, s, MATTE)
    g += tube([(0, 0.8, 0), (0, 1.02, 0)], 0.014, 4, WOOD_D, MATTE)
    g += rbox((0.085, 0.96, 0), (0.16, 0.10, 0.015), 0.004, rgb("ff4b5c"), MATTE)
    g += rbox((0, 0.20, 0.235), (0.14, 0.22, 0.02), 0.008, WOOD_D, MATTE)
    return g


@model
def surfboard():
    g = ellipsoid((0, 0.06, 0), (0.72, 0.045, 0.20), 20, 6, WHITE, PAINT)
    g += ellipsoid((0, 0.075, 0), (0.70, 0.045, 0.05), 16, 4, rgb("ffffff"), MATTE)
    g += cone((-0.52, 0.09, 0), (-0.62, 0.24, 0), 0.05, 5, DARK_GREY, MATTE)
    return g


# desert
@model
def cactus():
    c = WHITE
    g = tube([(0, 0, 0), (0, 0.55, 0), (0, 1.05, 0)], [0.17, 0.18, 0.15], 10, c, PAINT)
    g += tube([(0.1, 0.42, 0), (0.36, 0.44, 0), (0.42, 0.55, 0), (0.42, 0.82, 0)], [0.09, 0.10, 0.10, 0.09], 8, c, PAINT)
    g += tube([(-0.1, 0.58, 0), (-0.32, 0.60, 0), (-0.38, 0.70, 0), (-0.38, 0.92, 0)], [0.08, 0.09, 0.09, 0.08], 8, c, DARK)
    for x, y in ((0.0, 1.14), (0.42, 0.90), (-0.38, 0.99)):
        g += ellipsoid((x, y, 0), (0.075, 0.05, 0.075), 7, 4, rgb("ff6fa8"), MATTE)
    return g


@model
def cactus_ball():
    g = ellipsoid((0, 0.22, 0), (0.28, 0.25, 0.28), 12, 8, WHITE, PAINT)
    g += ellipsoid((0.27, 0.13, 0.12), (0.17, 0.15, 0.17), 10, 6, WHITE, DARK)
    g += ellipsoid((0, 0.47, 0), (0.09, 0.055, 0.09), 8, 4, rgb("ffd23e"), MATTE)
    g += ellipsoid((0.27, 0.28, 0.12), (0.06, 0.04, 0.06), 7, 4, rgb("ff6fa8"), MATTE)
    return g


@model
def rock():
    import random
    rnd = random.Random(4)
    g = Geo()
    for x, z, r, h, k in ((0, 0, 0.42, 0.42, PAINT), (0.38, 0.14, 0.25, 0.24, DARK), (-0.32, 0.20, 0.22, 0.20, LIGHT)):
        e = ellipsoid((x, h * 0.35, z), (r, h * 0.75, r * 0.85), 8, 5, WHITE, k)
        e.deform(lambda p: V(p.x + rnd.uniform(-1, 1) * r * 0.09, max(p.y + rnd.uniform(-1, 1) * h * 0.07, 0), p.z + rnd.uniform(-1, 1) * r * 0.09))
        g += e
    return g


# winter
@model
def snowman():
    g = ellipsoid((0, 0.26, 0), (0.33, 0.29, 0.33), 14, 8, SNOW, MATTE)
    g += ellipsoid((0, 0.66, 0), (0.24, 0.22, 0.24), 12, 8, SNOW, MATTE)
    g += ellipsoid((0, 0.96, 0), (0.18, 0.17, 0.18), 12, 7, SNOW, MATTE)
    g += cone((0, 0.96, 0.16), (0.02, 0.94, 0.38), 0.045, 6, rgb("ff8a1f"), MATTE)
    for s in (-1, 1):
        g += ellipsoid((s * 0.07, 1.01, 0.155), (0.026, 0.026, 0.02), 6, 3, rgb("1d2433"), MATTE)
        g += tube([(s * 0.2, 0.70, 0), (s * 0.42, 0.86, 0.03), (s * 0.50, 0.98, 0.03)], 0.02, 4, WOOD_D, MATTE)
    g += torus((0, 0.83, 0), 0.165, 0.05, 14, 6, rgb("ff4b5c"), MATTE)
    g += rbox((0.10, 0.70, 0.215), (0.09, 0.24, 0.04), 0.012, rgb("ff4b5c"), MATTE)
    g += lathe([(0.25, 1.09), (0.25, 1.12), (0.15, 1.125), (0.14, 1.32), (0.0, 1.33)], 12, DARK_GREY, MATTE)
    g += lathe([(0.152, 1.125), (0.15, 1.18)], 12, rgb("ff4b5c"), MATTE)
    return g


@model
def gift():
    g = rbox((0, 0.20, 0), (0.44, 0.38, 0.44), 0.03, WHITE, PAINT)
    g += rbox((0, 0.40, 0), (0.50, 0.09, 0.50), 0.025, WHITE, LIGHT)
    for sz in ((0.10, 0.465, 0.515), (0.515, 0.465, 0.10)):
        g += rbox((0, 0.235, 0), sz, 0.01, rgb("ffd23e"), MATTE)
    for s in (-1, 1):
        g += ellipsoid((s * 0.10, 0.52, 0), (0.12, 0.055, 0.075), 8, 5, rgb("ffd23e"), MATTE)
    return g


# autumn
@model
def pumpkin():
    g = Geo()
    for i in range(8):
        a = 2 * math.pi * i / 8
        g += ellipsoid((0.15 * math.cos(a), 0.20, 0.15 * math.sin(a)), (0.17, 0.20, 0.17), 9, 6, rgb("ff8b22") if i % 2 == 0 else rgb("f0761a"), MATTE)
    g += tube([(0, 0.34, 0), (0.02, 0.44, 0), (0.08, 0.50, 0.02)], [0.05, 0.035, 0.03], 6, rgb("6b8a3a"), MATTE)
    return g


@model
def mushroom():
    g = Geo()
    for x, z, k in ((0, 0, 1.0), (0.30, 0.12, 0.62)):
        m = lathe([(0.10, 0.0), (0.08, 0.12), (0.07, 0.24)], 9, rgb("fff3de"), MATTE)
        m += lathe([(0.05, 0.22), (0.26, 0.21), (0.25, 0.30), (0.15, 0.42), (0.0, 0.46)], 13, rgb("f0483e"), MATTE)
        for a, d, y in ((0.3, 0.17, 0.375), (1.9, 0.18, 0.365), (3.4, 0.15, 0.39), (5.0, 0.18, 0.365), (0, 0, 0.455)):
            m += ellipsoid((d * math.cos(a), y, d * math.sin(a)), (0.045, 0.022, 0.045), 6, 3, rgb("ffffff"), MATTE)
        g += m.scale(k).move(x, 0, z)
    return g


@model
def log():
    g = tube([(-0.5, 0.15, 0), (0.5, 0.15, 0)], 0.15, 10, WOOD_D, MATTE, caps=False)
    for s in (-1, 1):
        g += tube([(s * 0.5, 0.15, 0), (s * 0.512, 0.15, 0)], [0.15, 0.12], 10, rgb("efc58d"), MATTE)
    g += tube([(0.12, 0.24, 0), (0.18, 0.42, 0.05)], [0.05, 0.04], 6, WOOD_D, MATTE)
    g += ellipsoid((-0.18, 0.28, 0.02), (0.22, 0.05, 0.12), 9, 4, rgb("7fae3f"), MATTE)
    return g


# sweets
@model
def lollipop():
    g = tube([(0, 0, 0), (0, 0.85, 0)], 0.035, 6, rgb("ffffff"), MATTE)
    r = 0.36
    disc = lathe([(0.0, -0.07), (r * 0.9, -0.07), (r, 0.0), (r * 0.9, 0.07), (r * 0.6, 0.085), (r * 0.3, 0.09), (0.0, 0.092)], 20, WHITE, PAINT)
    out = []
    for idx, _, _ in disc.f:
        p = disc.fc(idx)
        a = math.atan2(p.x, p.z) / (2 * math.pi) + math.hypot(p.x, p.z) / r * 0.55
        k = int((a % 1.0) * 6) % 2
        out.append((idx, rgb("ffffff") if k else WHITE, MATTE if k else PAINT))
    disc.f = out
    # leans back so that the camera sees the face
    return g + disc.rot(rx=38).move(0, 1.05, 0.03)


@model
def donut():
    g = torus((0, 0.17, 0), 0.30, 0.17, 18, 10, rgb("e8a659"), MATTE)
    t = torus((0, 0.185, 0), 0.30, 0.176, 18, 10, WHITE, PAINT)
    t.f = [f for f in t.f if t.fc(f[0]).y > 0.20]
    g += t
    import random
    rnd = random.Random(2)
    for i in range(16):
        a, d = rnd.uniform(0, 6.28), 0.30 + rnd.uniform(-0.09, 0.09)
        b = rnd.uniform(0, 3.14)
        x, z = d * math.cos(a), d * math.sin(a)
        y = 0.185 + math.sqrt(max(0, 0.176 ** 2 - (d - 0.30) ** 2)) + 0.004
        g += tube([(x - 0.035 * math.cos(b), y, z - 0.035 * math.sin(b)), (x + 0.035 * math.cos(b), y, z + 0.035 * math.sin(b))], 0.017, 4,
                  rgb(("ffffff", "ffd23e", "63c8f5", "8be06a")[i % 4]), MATTE)
    return g


@model
def cupcake():
    g = lathe([(0.20, 0.0), (0.28, 0.28), (0.29, 0.30)], 14, rgb("f4b45e"), MATTE)
    g.f = [(idx, rgb("f4b45e") if (i % 14) % 2 == 0 else rgb("e0954a"), k) for i, (idx, c, k) in enumerate(g.f)]
    for r, y, h, k in ((0.32, 0.36, 0.11, PAINT), (0.24, 0.50, 0.10, LIGHT), (0.15, 0.62, 0.09, PAINT)):
        g += ellipsoid((0, y, 0), (r, h, r), 14, 6, WHITE, k)
    g += ellipsoid((0, 0.74, 0), (0.075, 0.075, 0.075), 9, 6, rgb("ff3b4e"), MATTE)
    return g


@model
def candy_cane():
    pts = [(0, 0, 0), (0, 0.75, 0)]
    for i in range(1, 9):
        a = math.pi * i / 8
        pts.append((0.17 - 0.17 * math.cos(a), 0.75 + 0.19 * math.sin(a), 0))
    pts.append((0.34, 0.64, 0))
    g = Geo()
    # equal steps for even stripes
    dense, step = [], 0.09
    for i in range(len(pts) - 1):
        a, b = Vector(pts[i]), Vector(pts[i + 1])
        n = max(1, round((b - a).length / step))
        dense += [a + (b - a) * (j / n) for j in range(n)]
    dense.append(Vector(pts[-1]))
    for i in range(len(dense) - 1):
        g += tube([dense[i], dense[i + 1] + (dense[i + 1] - dense[i]) * 0.05], 0.07, 8, rgb("ff4f7b") if i % 2 == 0 else rgb("ffffff"), MATTE, caps=i in (0, len(dense) - 2))
    return g


@model
def gumdrop():
    g = lathe([(0.24, 0.0), (0.25, 0.10), (0.21, 0.26), (0.12, 0.36), (0.0, 0.39)], 13, WHITE, PAINT)
    g += lathe([(0.17, 0.0), (0.18, 0.08), (0.15, 0.18), (0.08, 0.25), (0.0, 0.27)], 11, WHITE, LIGHT).move(0.34, 0, 0.14)
    return g


# city
@model
def hydrant():
    c = rgb("f0483e")
    g = lathe([(0.18, 0.0), (0.18, 0.06), (0.12, 0.08), (0.12, 0.42), (0.16, 0.44), (0.16, 0.49), (0.11, 0.58), (0.04, 0.62), (0.0, 0.66)], 12, c, MATTE)
    for s in (-1, 1):
        g += tube([(s * 0.10, 0.31, 0), (s * 0.21, 0.31, 0)], 0.06, 8, rgb("ffd23e"), MATTE)
    g += tube([(0, 0.31, 0.10), (0, 0.31, 0.20)], 0.07, 8, rgb("ffd23e"), MATTE)
    return g


@model
def traffic_light():
    g = lathe([(0.13, 0.0), (0.12, 0.05), (0.04, 0.09), (0.035, 0.95)], 9, DARK_GREY, MATTE)
    g += rbox((0, 1.18, 0), (0.26, 0.60, 0.20), 0.05, rgb("39414f"), MATTE)
    for y, c in ((1.36, "ff4038"), (1.18, "ffcf3a"), (1.00, "37e07a")):
        g += ellipsoid((0, y, 0.10), (0.075, 0.075, 0.045), 9, 5, rgb(c), GLOW)
    g += rbox((0, 1.50, 0.02), (0.30, 0.04, 0.26), 0.015, rgb("39414f"), MATTE)
    return g


@model
def planter():
    g = rbox((0, 0.16, 0), (0.66, 0.32, 0.66), 0.05, rgb("e6ebf2"), MATTE, 1.06)
    g += rbox((0, 0.32, 0), (0.58, 0.03, 0.58), 0.01, rgb("6b4a34"), MATTE)
    g += ellipsoid((0, 0.62, 0), (0.33, 0.32, 0.33), 13, 8, WHITE, PAINT)
    g += ellipsoid((0.05, 0.80, 0.03), (0.20, 0.17, 0.20), 10, 6, WHITE, LIGHT)
    return g


@model
def kiosk():
    g = rbox((0, 0.36, 0), (0.86, 0.72, 0.62), 0.04, rgb("fff3de"), MATTE)
    g += rbox((0, 0.44, 0.31), (0.62, 0.30, 0.03), 0.01, WINDOW, GLASS)
    g += rbox((0, 0.26, 0.36), (0.72, 0.045, 0.14), 0.012, WOOD, MATTE)
    # striped awning
    n = 6
    for i in range(n):
        x = -0.43 + 0.86 * (i + 0.5) / n
        a = rbox((x, 0.0, 0.0), (0.86 / n, 0.045, 0.40), 0.012, WHITE if i % 2 == 0 else rgb("ffffff"), PAINT if i % 2 == 0 else MATTE)
        g += a.rot(rx=24).move(0, 0.70, 0.46)
    g += rbox((0, 0.76, 0), (0.94, 0.09, 0.70), 0.03, WHITE, DARK)
    # a giant ice cream on the roof
    g += cone((0, 1.22, 0), (0, 0.78, 0), 0.13, 9, rgb("e0954a"), MATTE)
    g += ellipsoid((0, 1.26, 0), (0.17, 0.15, 0.17), 11, 7, rgb("ff9ec4"), MATTE)
    g += ellipsoid((0.02, 1.42, 0), (0.12, 0.11, 0.12), 10, 6, rgb("fff6e6"), MATTE)
    return g


# blossom garden
@model
def stone_lantern():
    s = rgb("b9c0c9")
    g = lathe([(0.24, 0.0), (0.22, 0.08), (0.10, 0.12), (0.09, 0.50), (0.22, 0.56), (0.22, 0.62)], 8, s, MATTE, cap1=True)
    g += rbox((0, 0.74, 0), (0.26, 0.24, 0.26), 0.02, rgb("ffd88a"), GLOW)
    for x in (-0.12, 0.12):
        for z in (-0.12, 0.12):
            g += rbox((x, 0.74, z), (0.06, 0.25, 0.06), 0.01, s, MATTE)
    g += lathe([(0.36, 0.84), (0.33, 0.90), (0.14, 1.0), (0.05, 1.04), (0.07, 1.10), (0.0, 1.18)], 8, s, MATTE)
    return g


@model
def torii():
    c = rgb("ee4b3b")
    g = Geo()
    for x in (-0.48, 0.48):
        g += tube([(x, 0, 0), (x * 0.94, 1.06, 0)], [0.075, 0.065], 9, c, MATTE)
        g += lathe([(0.12, 0.0), (0.11, 0.09)], 9, DARK_GREY, MATTE, cap1=True).move(x, 0, 0)
    g += rbox((0, 0.80, 0), (1.12, 0.09, 0.09), 0.02, c, MATTE)
    g += rbox((0, 1.08, 0), (1.34, 0.10, 0.15), 0.025, c, MATTE)
    g += rbox((0, 1.16, 0), (1.52, 0.07, 0.21), 0.02, DARK_GREY, MATTE)
    g += rbox((0, 0.94, 0), (0.16, 0.20, 0.06), 0.015, rgb("ffd23e"), MATTE)
    return g


@model
def bamboo():
    g = Geo()
    for x, z, h, t in ((0, 0, 1.25, 0.05), (0.17, 0.10, 0.95, -0.03), (-0.15, 0.09, 1.08, -0.06), (0.03, -0.17, 0.85, 0.03)):
        n = max(3, round(h / 0.26))
        for i in range(n):
            y0, y1 = h * i / n, h * (i + 1) / n
            g += tube([(x + t * y0, y0, z), (x + t * y1, y1 - 0.02, z)], [0.055, 0.047], 7, WHITE, PAINT, caps=i == n - 1)
            g += torus((x + t * y1, y1 - 0.015, z), 0.05, 0.014, 7, 3, WHITE, DARK)
        for a in (0.5, 2.6, 4.7):
            top = V(x + t * h, h - 0.06, z)
            d = V(math.cos(a), 0, math.sin(a))
            g += ellipsoid((0, 0, 0), (0.17, 0.02, 0.05), 8, 3, WHITE, LIGHT).rot(rz=18).rot(ry=-math.degrees(a)).move(*(top + d * 0.15))
    return g


@model
def ground():  # the quad under everything
    g = Geo()
    g.v = [V(-0.5, 0, 0.5), V(0.5, 0, 0.5), V(0.5, 0, -0.5), V(-0.5, 0, -0.5)]
    g.f = [((0, 1, 2, 3), WHITE, MATTE)]
    return g


# night
@model
def neon_sign():
    g = tube([(0, 0, 0), (0, 0.72, 0)], 0.045, 7, DARK_GREY, MATTE)
    g += rbox((0, 1.02, 0), (0.86, 0.60, 0.12), 0.06, rgb("2a2350"), MATTE)
    frame = [(-0.37, 0.80), (0.37, 0.80), (0.37, 1.24), (-0.37, 1.24)]
    for i in range(4):
        a, b = frame[i], frame[(i + 1) % 4]
        g += tube([(a[0], a[1], 0.065), (b[0], b[1], 0.065)], 0.026, 5, WHITE, GLOW)
    # an arrow made of light
    for p in (((-0.22, 1.02), (0.20, 1.02)), ((0.06, 1.14), (0.21, 1.02)), ((0.06, 0.90), (0.21, 1.02))):
        g += tube([(p[0][0], p[0][1], 0.07), (p[1][0], p[1][1], 0.07)], 0.03, 5, rgb("fff27a"), GLOW)
    return g


def main():
    names = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    out = os.path.join(ROOT, "assets", "models")
    total = 0
    for name, fn in MODELS.items():
        if names and name not in names:
            continue
        bpy.ops.wm.read_factory_settings(use_empty=True)
        g = fn()
        vehicle = name.startswith("bus")
        if name == "ground":
            ao = [1.0] * sum(len(idx) for idx, _, _ in g.f)
        else:
            ao = bake_ao(g, 0.35, 0.55 if vehicle else 0.6)
            g, ao = quantize(g, ao)
        ob = make_object(name, g, ao, vc_material("default"), 40.0)
        path = os.path.join(out, name + ".glb")
        export_glb(path, [ob])
        total += os.path.getsize(path)
        print("MODEL %-14s %5d tris %4d K" % (name, g.tris(), os.path.getsize(path) // 1024))
    print("MODEL total %d K" % (total // 1024))


if __name__ == "__main__":
    main()
