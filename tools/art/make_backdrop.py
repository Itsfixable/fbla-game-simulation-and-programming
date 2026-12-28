"""Draws the gym backdrop used behind the title screen and other screens.

Pixel art made entirely by code (no AI images, no downloaded art), at 576x324,
which the game shows at exactly 2x (1152x648) with nearest-neighbour scaling.

Run:  python3 tools/art/make_backdrop.py
Writes: art/gym_backdrop.png
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw

W, H = 576, 324
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "art", "gym_backdrop.png")
rng = random.Random(3)

BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0
INK = (6, 9, 22)

# ---------------------------------------------------------------- perspective floor
HOR, K, F = 100.0, 1000.0, 300.0      # horizon row, floor constant, focal length
CAM_H = K / F


def proj(xw, z, h=0.0):
    return 288 + F * xw / z, HOR + F * (CAM_H - h) / z


ys, xs = np.mgrid[0:H, 0:W]
bay = BAYER[ys % 4, xs % 4]

wall = np.zeros((H, W, 3))
wall[:] = (26, 37, 76)
wall[(xs % 36) < 2] = (21, 30, 63)                       # wall panels
wall[ys < 22] = (13, 18, 38)                             # ceiling
wall[(ys >= 88) & (ys <= 91)] = (44, 78, 168)            # school-color stripe
wall[ys == 93] = (190, 145, 55)
bleach = (ys >= 98) & ((xs < 210) | (xs > 366))          # folded bleachers
slat = ((ys - 98) // 4) % 2 == 0
wall[bleach & slat] = (82, 60, 42)
wall[bleach & ~slat] = (64, 46, 33)
wall[bleach & ((ys - 98) % 4 == 3)] = (40, 28, 20)

floor_mask = ys >= 136
z = K / np.maximum(ys - HOR, 1)
xw = (xs - 288) * z / F
court = (np.abs(xw) <= 4.5) & (z >= 4.0) & (z <= 22)
pidx = np.floor(xw / 0.25).astype(int)
seg = np.floor((z + (np.abs(pidx * 7919) % 97) / 97.0 * 2.4) / 2.4).astype(int)
tone = np.abs(pidx * 31 + seg * 17) % 3
maple = np.array([(214, 150, 86), (203, 139, 77), (223, 161, 97)])
paint = np.array([(38, 74, 156), (35, 69, 147), (42, 80, 164)])
floor = np.where(court[..., None], maple[tone], paint[tone]).astype(float)
seam = np.zeros_like(floor_mask)
seam[:, 1:] |= pidx[:, 1:] != pidx[:, :-1]
seam[1:, :] |= seg[1:, :] != seg[:-1, :]
floor[seam & court] = (176, 110, 58)
floor[seam & ~court] = (29, 57, 124)
lw = np.maximum(0.03, 0.55 * z / F)
lz = np.maximum(0.03, 0.55 * z * z / K)
line = (np.abs(np.abs(xw) - 4.5) < lw) & (z >= 4.0) & (z <= 22)
for z0 in (22.0, 13.2, 10.2, 16.2):
    line |= (np.abs(z - z0) < lz) & (np.abs(xw) <= 4.5 + lw)
floor[line] = (236, 236, 242)
img = np.where(floor_mask[..., None], floor, wall)

# ---------------------------------------------------------------- lighting (dithered, few levels)
L_floor = 0.34 + 0.85 * np.exp(-((xw / 6.5) ** 2 + ((z - 17) / 8.5) ** 2))
L_wall = 0.40 + 0.75 * np.exp(-(((xs - 288) / 95.0) ** 2 + ((ys - 105) / 55.0) ** 2))
L = np.where(floor_mask, L_floor, L_wall)
L *= 1 - 0.42 * ((xs - 288) / 288.0) ** 2
levels = np.array([0.26, 0.36, 0.48, 0.62, 0.78, 0.92, 1.06])
q = np.clip(L * (len(levels) - 1) / 1.06 + (bay - 0.5), 0, len(levels) - 1)
Lq = levels[np.round(q).astype(int)]
warm = np.ones((H, W, 3))
warm[Lq > 0.7] = (1.06, 1.0, 0.86)
img = np.clip(img * Lq[..., None] * warm, 0, 255)

# spotlight beam
for y in range(4, 136):
    hw = 8 + 62 * (y - 4) / 132.0
    for x in range(int(288 - hw), int(288 + hw) + 1):
        d = abs(x - 288) / hw
        a = 0.30 * (1 - d * d) * (0.55 + 0.45 * (1 - y / 136.0))
        if BAYER[y % 4, x % 4] < a:
            img[y, x] = np.clip(img[y, x] + (70, 58, 32), 0, 255)

base = Image.fromarray(img.astype(np.uint8)).convert("RGBA")
d = ImageDraw.Draw(base)

# ceiling trusses + lamps
for x0 in range(-40, 620, 72):
    d.line([(x0, 21), (x0 + 36, 2)], fill=(20, 27, 54))
    d.line([(x0 + 36, 2), (x0 + 72, 21)], fill=(20, 27, 54))
for lx in (70, 170, 406, 506):
    d.rectangle([lx - 5, 8, lx + 5, 10], fill=(44, 52, 78))
    d.line([(lx, 2), (lx, 8)], fill=(34, 42, 66))
d.rectangle([281, 0, 295, 4], fill=(40, 46, 70))
d.rectangle([283, 5, 293, 6], fill=(255, 236, 170))


# banners (no text: stars and stripes only)
def banner(cx, face, trim):
    x0, x1, y0, y1 = cx - 13, cx + 13, 28, 70
    d.line([(cx - 16, 26), (cx + 16, 26)], fill=(70, 76, 100))
    d.polygon([(x0, y0), (x1, y0), (x1, y1), (cx, y1 + 7), (x0, y1)], fill=face, outline=trim)
    d.rectangle([x0 + 3, 50, x1 - 3, 51], fill=trim)
    d.rectangle([x0 + 3, 56, x1 - 3, 57], fill=trim)
    sx, sy = cx, 39
    d.line([(sx - 4, sy), (sx + 4, sy)], fill=trim)
    d.line([(sx, sy - 4), (sx, sy + 3)], fill=trim)
    d.line([(sx - 2, sy - 2), (sx + 2, sy + 2)], fill=trim)
    d.line([(sx - 2, sy + 2), (sx + 2, sy - 2)], fill=trim)


for cx, scheme in ((40, 0), (80, 1), (120, 0), (456, 0), (496, 1), (536, 0)):
    banner(cx, (28, 52, 124) if scheme == 0 else (160, 122, 46), (160, 122, 46) if scheme == 0 else (20, 34, 80))
# the empty slot for a state banner, dashed
for yy in range(28, 72, 3):
    d.point([(403, yy), (429, yy)], fill=(150, 116, 52))
for xx in range(403, 430, 3):
    d.point([(xx, 28)], fill=(150, 116, 52))

# stage + trophy
d.rectangle([236, 129, 340, 132], fill=(120, 92, 66))
d.rectangle([236, 133, 340, 140], fill=(58, 40, 30))
d.rectangle([274, 110, 302, 129], fill=(36, 30, 40))
d.rectangle([281, 117, 295, 121], fill=(196, 150, 58))
G_D, G_M, G_L, G_H = (150, 95, 22), (222, 162, 42), (255, 214, 92), (255, 248, 214)


def gold(x, cx, hw):
    t = (x - cx) / max(hw, 1)
    return G_M if t < -0.75 else G_H if t < -0.35 else G_L if t < 0.25 else G_M if t < 0.65 else G_D


for y0, y1, hw in ((104, 109, 11), (100, 103, 8)):
    for y in range(y0, y1 + 1):
        for x in range(288 - hw, 288 + hw + 1):
            d.point((x, y), fill=gold(x, 288, hw))
for y in range(90, 100):
    hw = 3 if y not in (94, 95) else 5
    for x in range(288 - hw, 288 + hw + 1):
        d.point((x, y), fill=gold(x, 288, hw))
for y in range(76, 90):
    hw = int(round(12 - 7 * ((y - 76) / 13.0) ** 1.6))
    for x in range(288 - hw, 288 + hw + 1):
        d.point((x, y), fill=gold(x, 288, hw))
d.line([(276, 76), (300, 76)], fill=G_H)
for side in (-1, 1):
    pts = [(288 + side * 12, 79), (288 + side * 17, 79), (288 + side * 18, 82), (288 + side * 16, 86), (288 + side * 11, 88)]
    d.line(pts, fill=G_M, width=2)
d.ellipse([283, 64, 293, 74], fill=(242, 242, 246), outline=INK)
d.arc([280, 65, 292, 78], 200, 300, fill=(61, 123, 255))

# net (between posts)
ZN = 13.2
pl, yf = proj(-5.5, ZN)
pr, _ = proj(5.5, ZN)
_, yt = proj(0, ZN, 2.24)
_, yb = proj(0, ZN, 1.24)
_, yp = proj(0, ZN, 2.5)
nl, _ = proj(-5.0, ZN)
nr, _ = proj(5.0, ZN)
pl, pr, yf, yt, yb, yp, nl, nr = map(lambda v: int(round(v)), (pl, pr, yf, yt, yb, yp, nl, nr))
arr = np.array(base)
for y in range(yt, yb + 1):
    for x in range(nl, nr + 1):
        if (x - nl) % 3 == 0 or (y - yt) % 3 == 0:
            arr[y, x, :3] = (arr[y, x, :3] * 0.42 + np.array((8, 10, 18)) * 0.58).astype(np.uint8)
base = Image.fromarray(arr)
d = ImageDraw.Draw(base)
for px in (pl, pr):
    d.rectangle([px - 1, yp, px + 1, yf], fill=(150, 158, 176))
    d.rectangle([px - 3, yb + 4, px + 3, yf - 1], fill=(36, 66, 150), outline=INK)
d.rectangle([nl, yt, nr, yt + 1], fill=(238, 240, 248))
d.line([(nl, yb), (nr, yb)], fill=(196, 198, 210))

# ---------------------------------------------------------------- the team, arm in arm, from behind
SKINS = [(236, 190, 152), (140, 92, 62), (214, 160, 118), (226, 176, 136), (100, 64, 44), (186, 128, 86)]
HAIRS = [(196, 156, 84), (24, 18, 18), (40, 28, 22), (128, 60, 36), (24, 18, 18), (92, 58, 32)]


def shade(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c)


team = Image.new("RGBA", (W, H), (0, 0, 0, 0))
t = ImageDraw.Draw(team)
feet = 236
spacing = 26
xs6 = [288 + (i - 2.5) * spacing for i in range(6)]
for i, cx in enumerate(xs6):
    cx = int(cx)
    hgt = [70, 73, 74, 66, 72, 70][i]
    top = feet - hgt
    skin, hair = shade(SKINS[i], 0.8), shade(HAIRS[i], 0.85)
    jersey = shade((232, 178, 44) if i == 3 else (40, 84, 196), 0.8)
    u = hgt / 70.0
    Y = lambda v: int(top + v * u)
    for lx in (cx - 6, cx + 1):                                   # legs
        t.rectangle([lx, Y(44), lx + 4, Y(50)], fill=skin)
        t.rectangle([lx, Y(50), lx + 4, Y(54)], fill=(30, 30, 36) if i % 2 else (210, 210, 216))
        t.rectangle([lx + 1, Y(54), lx + 4, Y(63)], fill=skin)
        t.rectangle([lx, Y(63), lx + 4, Y(66)], fill=(230, 230, 236))
        t.rectangle([lx - 1, Y(66), lx + 5, hgt + top], fill=(236, 236, 240))
    t.rectangle([cx - 8, Y(35), cx + 7, Y(44)], fill=(24, 26, 44))             # shorts
    t.polygon([(cx - 9, Y(13)), (cx + 8, Y(13)), (cx + 9, Y(16)), (cx + 7, Y(36)), (cx - 8, Y(36)), (cx - 10, Y(16))], fill=jersey)
    num = str([7, 12, 3, 1, 14, 9][i])
    t.text((cx - 3 * len(num), Y(19)), num, fill=(20, 30, 70) if i == 3 else (236, 238, 248))
    t.rectangle([cx - 2, Y(9), cx + 2, Y(14)], fill=shade(skin, 0.9))           # neck
    t.ellipse([cx - 5, top, cx + 5, Y(11)], fill=hair)                          # head (hair)
    if i in (0, 5):
        t.polygon([(cx - 2, Y(3)), (cx + 2, Y(3)), (cx + 2, Y(18)), (cx, Y(20)), (cx - 2, Y(18))], fill=hair)  # ponytail
    if i == 0:
        t.rectangle([cx - 11, Y(17), cx - 8, Y(38)], fill=skin)                 # outer arms hang
    if i == 5:
        t.rectangle([cx + 8, Y(17), cx + 11, Y(38)], fill=skin)
for i in range(5):                                                            # arms over shoulders
    a, b = int(xs6[i]), int(xs6[i + 1])
    t.line([(a + 8, top + 16), (b + 6, top + 17)], fill=shade(SKINS[i], 0.8), width=3)
    top = feet - [70, 73, 74, 66, 72, 70][i + 1]
# outline + backlit rim
ta = np.array(team)
alpha = ta[:, :, 3] > 0
ring = np.zeros_like(alpha)
ring[1:] |= alpha[:-1]
ring[:-1] |= alpha[1:]
ring[:, 1:] |= alpha[:, :-1]
ring[:, :-1] |= alpha[:, 1:]
ring &= ~alpha
for x in range(W):
    col = np.where(alpha[:, x])[0]
    if len(col):
        ta[col[0], x, :3] = (ta[col[0], x, :3] * 0.4 + np.array((255, 222, 150)) * 0.6).astype(np.uint8)
ta[ring] = (*INK, 255)
team = Image.fromarray(ta)

# shadows stretching toward the viewer
sh = np.array(base)
for cx in xs6:
    for y in range(feet, feet + 44):
        spread = 5 + (y - feet) * 0.35
        off = (cx - 288) * (y - feet) / 90.0
        for x in range(int(cx + off - spread), int(cx + off + spread)):
            if 0 <= x < W and BAYER[y % 4, x % 4] < 0.85 - (y - feet) / 60.0:
                sh[y, x, :3] = (sh[y, x, :3] * 0.55).astype(np.uint8)
base = Image.fromarray(sh)
base.alpha_composite(team)

# soft vignette so UI text reads well at the edges
arr = np.array(base).astype(float)
vy = np.linspace(-1, 1, H)[:, None]
vx = np.linspace(-1, 1, W)[None, :]
v = 1 - 0.25 * (vx ** 2) - 0.15 * np.clip(vy, 0, 1) ** 2
arr[:, :, :3] *= v[..., None]
os.makedirs(os.path.dirname(OUT), exist_ok=True)
Image.fromarray(arr.astype(np.uint8)).convert("RGB").save(OUT)
print("wrote", os.path.abspath(OUT))
