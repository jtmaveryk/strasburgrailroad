# Cherry Crest Adventure Farm / west barnyard. Plan coordinates are studs parallel to rail and uphill.
import bpy, json, os, random, math
from math import *
from mathutils import Vector, Matrix

bpy.ops.wm.read_factory_settings(use_empty=True)
random.seed(834)
parts = {}
sites = {}
batch = 0


def define(n):
    global stack
    stack = parts.setdefault(n, [])


def lot(n):
    global batch
    batch = n
    sites[n] = []


def put(label, key, x, y, a=0, h=0):
    sites[batch].append([label, key, x, y, a, h])


def B(x, y, z, w, d, h, k="oak", a=0, b=0, r=0, kind="B", tag=""):
    stack.append([kind, k, x, y, z, w, d, h, a, b, r, tag])


def O(x, y, z, w, d, h, k, a=0):
    B(x, y, z, w, d, h, k, a, 0, 0, "O")


def C(x, y, z, w, d, k, a=0, b=-90):
    B(x, y, z, w, d, d, k, a, b, 0, "C")


def L(u, v, w, k="oak", d=0):
    stack.append(["L", k, *u, *v, w, d])


def board(x, y, z, w, h, s, a=0, col="red"):
    B(x, y, z, w, 0.19, h, col, a, 0, 0, "S", s)


def pad(x, y, w, d, k="Ground", a=0):
    stack.append(["P", k, x, y, w, d, a])


def chain(path, kind="F"):
    for (x, y), (u, v) in zip(path, path[1:]):
        stack.append([kind, "s", x, y, u, v])


def frame(w, d, h, x=0, y=0, n=2):
    for i in range(n + 1):
        u = x - w / 2 + w * i / n
        for k in [-1, 1]:
            v = y + k * d / 2
            B(u, v, h / 2 - 0.35, 0.46, 0.46, h + 0.7, "oak")
            B(u, v, 0.35, 0.49, 0.49, 0.58, "iron")
            for j in [-1, 1]:
                if (i > 0 and j < 0) or (i < n and j > 0):
                    L((u, v, h - 2.2), (u + j * 2, v, h - 0.2), 0.31, "wood")
    for k in [-1, 1]:
        B(x, y + k * d / 2, h - 0.23, w + 0.48, 0.48, 0.53, "wood")


def roof(w, d, h, rise, x=0, y=0, roof="tin", rim="cream", n=9, closed=False):
    l = hypot(d / 2, rise)
    ang = degrees(atan2(rise, d / 2))
    for s in [-1, 1]:
        v = y + s * d / 4
        B(x, v, h + rise / 2, w, l + 0.07, 0.23, roof, 0, 0, -s * ang)
        B(x, y + s * d / 2, h - 0.12, w, 0.18, 0.39, rim)
        for i in range(n + 1):
            u = x + (i / n - 0.5) * (w - 0.22)
            B(u, v, h + rise / 2 + 0.13, 0.066, l, 0.09, "seam" if roof == "tin" else roof, 0, 0, -s * ang)
        for j in [-1, 1]:
            u = x + j * w / 2
            B(u, v, h + rise / 2 - 0.05, 0.18, l + 0.19, 0.35, rim, 0, 0, -s * ang)
            if closed:
                B(
                    u - j * 0.74,
                    v,
                    h + rise / 2 - 0.03,
                    0.17,
                    d / 2,
                    rise,
                    closed,
                    0 if s > 0 else 180,
                    0,
                    0,
                    "W",
                )
    B(x, y, h + rise + 0.13, w + 0.27, 0.37, 0.18, roof)


def hut(w, d, h, sign, wood="cedar", top="tin", window=True):
    B(0, 0, 0.01, w + 0.55, d + 0.55, 1.15, "stone")
    B(0, 0, h / 2 + 0.25, w, d, h - 0.5, wood)
    for s in [-1, 1]:
        for j in [-1, 1]:
            B(j * w / 2, s * d / 2, h / 2, 0.37, 0.37, h, "wood")
        B(0, s * d / 2, h - 0.35, w, 0.35, 0.5, "wood")
        for i in range(1, int(d)):
            B(s * w / 2, -d / 2 + i, h / 2 + 0.2, 0.1, 0.14, h - 0.44, wood)
    for i in range(1, int(w)):
        B(-w / 2 + i, -d / 2, h / 2 + 0.2, 0.14, 0.12, h - 0.47, wood)
    roof(w + 1.52, d + 2.3, h, 3.8, roof=top, rim="trim", n=int(w * 0.65), closed=wood)
    if window:
        for s in [-1, 1]:
            xx = s * w * 0.29
            yy = -d / 2 - 0.11
            B(xx, yy, 5.6, w * 0.27, 0.12, 3.7, "glass")
            for j in [-1, 1]:
                B(xx + j * w * 0.136, yy - 0.1, 5.6, 0.17, 0.18, 3.95, "trim")
                B(xx, yy - 0.1, 5.6 + j * 1.84, w * 0.27, 0.2, 0.19, "trim")
            B(xx, yy - 0.1, 5.6, 0.085, 0.12, 3.65, "trim")
            B(xx, yy - 0.45, 3.74, w * 0.31, 1.28, 0.2, "wood")
        door(0, -d / 2 - 0.12, 3.6)
    if sign:
        board(0, -d / 2 - 1.26, h - 0.28, min(w - 1, len(sign) * 1.08 + 1), 2.03, sign)


def door(x, y, w=4):
    B(x, y, 4, w, 0.24, 7.35, "bark")
    for j in [-1, 1]:
        B(x + j * w * 0.5, y - 0.13, 4, 0.25, 0.21, 7.62, "trim")
        L((x - j * w * 0.47, y - 0.14, 0.55), (x + j * w * 0.47, y - 0.14, 7.35), 0.16, "wood")
    B(x, y - 0.14, 7.68, w + 0.5, 0.24, 0.32, "trim")


def steps(x, y, h, w, steps=3):
    for i in range(steps):
        z = h * (i + 1) / steps
        B(x, y - (steps - i) * 1.05 + 0.53, z / 2 - 0.12, w, 1.08, z + 0.24, "wood")
        B(x, y - (steps - i) * 1.05 + 0.53, z, w + 0.24, 1.14, 0.13, "oak")


def pin(x, y, z, k="oak"):
    B(x, y, z / 2 - 0.25, 0.42, 0.42, z + 0.5, k)


def postSign(t, w=17, k="red"):
    for j in [-1, 1]:
        pin(j * w * 0.43, 0, 10.45)
    B(0, 0, 10.46, w + 2.5, 0.52, 0.59, "wood")
    for j in [-1, 1]:
        C(j * w * 0.39, 0, 9.83, 1.1, 0.1, "iron")
    board(0, 0, 8.4, w * 0.84, 2.52, t, 0, k)


def radial(x, y, r, i, n):
    a = 2 * pi * i / n
    return x + cos(a) * r, y + sin(a) * r


def ring(x, y, z, r, k, th=0.13, N=14, axis=0):
    def p(i):
        a = 2 * pi * i / N
        return (
            (x + r * cos(a), y + r * sin(a), z)
            if axis == 0
            else ((x, y + r * cos(a), z + r * sin(a)) if axis == 1 else (x + r * cos(a), y, z + r * sin(a)))
        )

    for i in range(N):
        L(p(i), p(i + 1), th, k)


def wheels(x, y, z, r, k="cream", axis=0):
    C(x, y, z, 0.73 if r < 1.5 else 1.12, r * 2, "rubber", axis, 0)
    C(x, y, z, 0.80 if r < 1.5 else 1.18, r * 1.26, k, axis, 0)
    C(x, y, z, 0.9 if r < 1.5 else 1.26, r * 0.55, "iron", axis, 0)


def seat(x, y, a=0):
    stack.append(["T", "s", x, y, a, 0])


def gate(t, w):
    postSign(t, w)


def path(points, w=11, k="Ground"):
    for (x, y), (u, v) in zip(points, points[1:]):
        pad((x + u) / 2, (y + v) / 2, hypot(x - u, y - v) + w * 0.55, w, k, degrees(atan2(v - y, u - x)))


def surface(k, rows, c=False):
    stack.append(["Q", k, rows, c])


def bent(x, y, z, w, d, h, k, slope=0):
    # ridged canvas bands
    for i, j in enumerate([-1, 1]):
        B(x, y + j * d / 4, z + h / 2, w, hypot(d / 2, h), 0.14, k, 0, 0, -j * degrees(atan2(h, d / 2)))


def tire(x, y, z, r, w, k="rubber", axis=0):
    def pt(t, s, r0):
        a = t * tau / 22
        return (
            (x + s, y + r0 * cos(a), z + r0 * sin(a))
            if axis == 0
            else (x + r0 * cos(a), y + s, z + r0 * sin(a))
        )

    surface(
        k,
        [
            [pt(t, w * s, r * j) for t in range(22)]
            for s, j in [
                (-0.45, 0.57),
                (-0.5, 0.78),
                (-0.42, 0.92),
                (-0.28, 1),
                (0.28, 1),
                (0.42, 0.92),
                (0.5, 0.78),
                (0.45, 0.57),
            ]
        ],
        True,
    )


def blocker(x, y, z, w, d, h, a=0):
    B(x, y, z, w, d, h, "earth", a, 0, 0, "H")


# Inner loop with its timber pit shed on the west straight
lot(1)
define("loop")


# Tangent continuous, two rail contours with breaks at loading platform
def track(t):
    if t < 1:
        return (-95 + t * 190, -24, 0)
    if t < 2:
        return (95 + 24 * sin((t - 1) * pi), -24 * cos((t - 1) * pi), (t - 1) * 180)
    if t < 3:
        return (95 - 190 * (t - 2), 24, 180)
    return (-95 - 24 * sin((t - 3) * pi), 24 * cos((t - 3) * pi), 180 + 180 * (t - 3))


for q in range(4):
    n = 12 if q % 2 == 0 else 7
    for i in range(n):
        x, y, a = track(q + (i + 0.5) / n)
        pad(x, y, (190 if q % 2 == 0 else 26 * pi) / n + 5, 19, "Sand", a)
    for s in [-1, 1]:
        for i in range(n):

            def edge(t):
                x, y, a = track(t)
                return x - s * 8 * sin(radians(a)), y + s * 8 * cos(radians(a))

            if q == 2 and s == -1 and 8 <= i <= 10:
                continue
            chain([edge(q + i / n), edge(q + (i + 1) / n)])
pad(-55, 43, 54, 26)
pad(-56, 69, 14, 47)
pad(-51, 99, 14, 28, "Ground", -15)
put("Country Road Carts", "loop", -115, 224, 39)
define("station")
frame(39, 19, 10, n=3)
roof(42, 22, 10, 4, roof="tin", rim="wood", closed="cedar", n=23)
for i in [-19.5, -6.5, 6.5, 19.5]:
    for y in [-9, 9]:
        L((i, y, 9.6), (i, 0, 13.7), 0.29, "wood", 0.31)
    B(i, 0, 9.57, 0.35, 19, 0.38, "wood")
B(0, 9.4, 1.45, 26, 0.35, 2.89, "cedar")
B(0, 9.4, 3, 26, 0.9, 0.19, "honey")
board(0, 11.26, 9.25, 23, 2.45, "Country Road Carts", 180)
board(0, -11.26, 9.25, 23, 2.45, "Country Road Carts")
for j in [-1, 1]:
    for a in [-1, 1]:
        B(j * 18.9, 0, 2 + a, 0.3, 18, 0.33, "wood")
chain([(-14, 10), (-14, 17), (12, 17)])
chain([(1, 10), (1, 13), (-9, 13)])
pad(0, 13, 45, 22)


def localpt(x, y, ox=-115, oy=224, rot=39):
    a = radians(rot)
    return ox + x * cos(a) - y * sin(a), oy + y * cos(a) + x * sin(a)


put("Country Road Carts", "station", *localpt(-55, 34), 39)
for j, k in enumerate(["red", "navy"]):
    define("surrey" + str(j))
    for y in [-2.63, 2.63]:
        C(0, y, 1.24, 5.7, 0.26, "iron", 0, 0)
        for s in [-1, 1]:
            x = 2.55 * s
            tire(x, y, 1.2, 1.2, 0.69)
            C(x, y, 1.2, 0.77, 1.41, "steel", 0, 0)
            C(x, y, 1.2, 0.88, 0.55, "iron", 0, 0)
            for t in range(5):
                u, z = radial(y, 1.2, 0.46, t, 5)
                C(x, u, z, 0.79, 0.15, "rubber", 0, 0)
    B(0, 0, 1.47, 4.7, 6.38, 0.35, k)
    for y in [-0.9, 1.82]:
        B(0, y, 2.35, 4.29, 1.52, 0.36, "orange")
        B(0, y + 0.68, 3.08, 4.32, 0.26, 1.56, "orange", 0, 0, -8)
        for s in [-1, 1]:
            B(s * 1.53, y, 1.95, 0.23, 1.31, 0.85, "iron")
            if y > 0:
                continue
            L((s * 2, -2.61, 1.6), (s * 2, -2.61, 5.75), 0.13, "iron")
            L((s * 2, 2.61, 1.6), (s * 2, 2.61, 5.75), 0.13, "iron")
        if y < 0:
            L((-1, -2.75, 1.64), (-1, -2.24, 3.42), 0.17, "iron")
            ring(-1, -2.24, 3.42, 0.65, "rubber", 0.105, 10)
    for i in range(7):

        def stripe(u):
            x = -2.77 + 0.79 * (i + u)
            z = 6.27 - 0.062 * x * x
            return [
                (x, -3.42, z),
                (x, 3.42, z),
                (x, 3.42, z - 0.4 - 0.21 * sin(u * pi)),
                (x, 3.3, z - 0.4 - 0.21 * sin(u * pi)),
                (x, 3.3, z - 0.11),
                (x, -3.3, z - 0.11),
                (x, -3.3, z - 0.4 - 0.21 * sin(u * pi)),
                (x, -3.42, z - 0.4 - 0.21 * sin(u * pi)),
            ]

        surface(k if i % 2 == 0 else "cream", [stripe(u) for u in [0, 0.15, 0.5, 0.85, 1]])
    for s in [-1, 1]:
        B(2 * s, 0, 5.73, 0.19, 5.7, 0.18, "iron")
        B(2 * s, 0, 2.31, 0.15, 5.86, 0.21, k)
        C(1.54 * s, -3.19, 1.51, 0.21, 0.56, "cream", 90, 0)
        B(s * 1.02, -1.82, 1.85, 0.59, 0.51, 0.14, "rubber")
    B(0, -3.31, 1.21, 5.3, 0.24, 0.24, "iron")
    blocker(0, 0, 1.5, 5, 6, 3)
for i, t in enumerate([0.04, 0.35, 0.79, 1.32, 2.23, 2.77, 2.85, 3.61]):
    x, y, a = track(t)
    put("Country Road Carts", "surrey" + str(i % 2), *localpt(x, y), 90 + a + 39)
define("sign")
postSign("Pedal Cart Rides", 21)
put("Country Road Carts", "sign", *localpt(-94, 41), 219)

lot(2)
# Canopied jumping pads, banded vinyl, timber knee walls, steel lattice arches.
define("jump")
pad(0, 0, 164, 84, "Sand")
pad(0, -44, 36, 20, "Ground")
chain([(-11, -39), (-79, -39), (-79, 39), (79, 39), (79, -39), (11, -39)])
for x in [-78, -27, 27, 78]:
    for s in [-1, 1]:
        B(x, s * 37.8, 8.6, 0.68, 0.68, 18.8, "post")
        B(x, s * 37.8, 1.4, 1.12, 1.12, 3.35, "stone")
        L((x, s * 37.8, 11), (x, s * 30, 19), 0.43, "steel")
        B(x, s * 37.8, 17.5, 1.32, 1.32, 0.7, "iron")
for s in [-1, 1]:
    for z in [16.3, 18]:
        B(0, s * 37.8, z, 158, 0.25, 0.24, "steel")
    for i in range(52):
        L(
            (-78 + i * 3, s * 37.8, 16.3 if i % 2 else 18),
            (-75 + i * 3, s * 37.8, 18 if i % 2 else 16.3),
            0.14,
            "steel",
        )
for i in range(13):
    x = -78 + i * 13
    for s in [-1, 1]:
        for z in [17.9, 16.6]:
            L((x, s * 38, z), (x, 0, z + 10.2), 0.21, "steel")
        for j in range(10):
            L(
                (x, s * 3.8 * j, 26.8 - 1.02 * j + (j % 2) * 1.3),
                (x, s * 3.8 * (j + 1), 25.78 - 1.02 * j + (1 - j % 2) * 1.3),
                0.128,
                "seam",
            )
for s in [-1, 1]:
    for j in range(4):
        B(0, s * (j + 0.5) * 9.5, 28.18 - 2.55 * (j + 0.5), 158, 0.13, 0.16, "steel")
    B(0, 19 * s, 23.32, 158, 39.55, 0.14, "net", 0, 0, -15 * s)
for x in [-52, 0, 52]:
    for s in [-1, 1]:
        B(x + s * 22, 0, 0.48, 0.55, 65, 1.3, "pine")
        B(x, s * 32, 0.48, 44, 0.55, 1.3, "pine")
    for j, colr in enumerate(["red", "yellow", "green", "blue", "orange", "green", "yellow", "red"]):

        def sl(t):
            u = (j + t) / 4 - 1
            f = math.sqrt(max(0.001, 1 - u**8))
            g = math.sqrt(max(0.001, 1 - u**4))
            return [
                (
                    x + f * 20.9 * copysign(abs(cos(a * pi / 16)) ** 0.7, cos(a * pi / 16)),
                    u * 30.5,
                    0.45 + g * 4.1 * sin(a * pi / 16) ** 0.8,
                )
                for a in range(17)
            ] + [(x - f * 20.9, u * 30.5, -0.28), (x + f * 20.9, u * 30.5, -0.28)]

        surface(colr, [sl(t) for t in [0, 0.17, 0.5, 0.83, 1]])
    for i in range(-3, 4):
        blocker(x, i * 8, 1.92 - (abs(i) / 3) ** 4, 34, 8, 4.2)
board(0, -38.40, 15.9, 26, 3.78, "Barnyard Jump")
for s in [-1, 1]:
    pin(s * 12, -37.83, 17.46)
    for j in range(3):
        seat(s * (24 + j * 20), -44)
put("Barnyard Jump", "jump", -297, 585, 1)
define("wash")
hut(48, 22, 11, "", wood="cedar", top="iron", window=False)
for s in [-1, 1]:
    door(s * 14, -11.2)
    board(s * 14, -11.47, 8.97, 9, 1.9, "Women" if s < 0 else "Men", 0, "navy")
    for j in [-1, 1]:
        B(s * 6, -11.22, 6 + j * 1.16, 4, 0.17, 0.19, "trim")
    B(s * 6, -11.15, 6, 3.9, 0.12, 2.19, "glass")
for j in range(4):
    x = -23 + j * 15.33
    pin(x, -18, 8.87)
    L((x, -18, 6.57), (x, -14, 9.5), 0.26, "wood")
B(0, -14.83, 9.77, 49, 9, 0.26, "iron", 0, 0, 12)
B(0, -18, 8.73, 47, 0.4, 0.5, "wood")
B(0, -15, 0.15, 49, 9.9, 0.68, "stone")
board(0, -18.31, 8.91, 12, 2.2, "Restrooms", 0, "navy")
pad(0, -3, 55, 42)
put("West restrooms", "wash", -425, 561, 90)
define("hayhut")
hut(29, 22, 10, "Bale Tunnel", wood="red", top="tin", window=False)
for i in [-1, 0, 1]:
    B(i * 8, -11.15, 3.22, 5.8, 0.35, 6.35, "coal")
    for j in [-1, 1]:
        B(i * 8 + j * 3.05, -11.39, 3.23, 0.31, 0.3, 6.53, "trim")
    B(i * 8, -11.39, 6.5, 6.44, 0.31, 0.35, "trim")
for s in [-1, 1]:
    for j in range(4):
        B(s * 17.4, -8 + j * 5, 1.53, 5, 4.88, 3.21, "straw")
        B(s * 17.4, -8 + j * 5, 4.66, 4.88, 4.9, 3.05, "hay")
pad(0, -5, 45, 38)
put("Straw Bale Tunnel", "hayhut", -170, 573)
define("stack")
for j in range(5):
    n = 9 - j * 2
    for a in range(n):
        for b in range(n):
            if j < 4 and 0 < a < n - 1 and 0 < b < n - 1:
                continue
            x = (a - (n - 1) / 2) * 5.25
            y = (b - (n - 1) / 2) * 5.25
            B(
                x,
                y,
                j * 2.9 + 1.32,
                5.19,
                5.2,
                2.93,
                random.choice(["straw", "hay", "b28137"]),
                random.uniform(-1, 1),
            )
            if b in [0, n - 1]:
                for s in [-1, 1]:
                    B(x + s * 1.42, y, j * 2.9 + 1.35, 0.055, 5.23, 2.94, "pine")
pad(0, 0, 54, 54)
put("Straw Bale Tower", "stack", -111, 570)
define("swings")
for s in [-1, 1]:
    for j in [-1, 1]:
        L((s * 19, j * 6.12, -0.9), (s * 19, 0, 14.9), 0.62, "wood")
    B(s * 19, 0, 9, 0.3, 5.1, 0.42, "wood")
B(0, 0, 14.5, 40, 0.64, 0.68, "oak")
for i in range(4):
    x = i * 9.25 - 13.875
    k = ["yellow", "green", "red", "orange"][i]
    for s in [-1, 1]:
        L((x + s * 1.8, 0, 14.2), (x + s * 1.65, 0, 3.1), 0.085, "steel")
        for j in range(9):
            a = j * pi / 9
            b = (j + 1) * pi / 9
            L(
                (x + s * 1.65, 2.35 * cos(a), 3.1 + 4 * sin(a)),
                (x + s * 1.65, 2.35 * cos(b), 3.1 + 4 * sin(b)),
                0.16,
                k,
            )
    B(x, 0, 3.15, 3.66, 4.9, 0.32, "rubber")
    for s in [-1, 1]:
        B(x, s * 2.25, 4, 3.5, 0.24, 1.73, k)
pad(0, 0, 46, 29, "Sand")
put("Tandem Swings", "swings", -46, 575, 3)

lot(3)
define("bales")
pad(0, 0, 50, 53)
# Four roll tunnels with formed corrugations and wooden guides
for x in [-16.2, -5.4, 5.4, 16.2]:
    for s in [-1, 1]:
        B(x + s * 4.33, 0, 0.6, 0.43, 45, 1.43, "pine")
        B(x + s * 4.33, 0, 1.27, 0.47, 45, 0.1, "steel")
    for s in [-1, 1]:
        B(x, s * 22, 0.61, 8.33, 0.37, 1.48, "wood")
    for i in range(2):
        y = (-6 if x < 0 else 4) + (i - 0.5) * 7.8

        def barrel(r, q):
            return [(x + r * cos(j * tau / 22), y + q, 3.83 + r * sin(j * tau / 22)) for j in range(22)]

        rows = [barrel(3.85 if j % 2 else 3.75, j * 0.27 - 3.51) for j in range(27)]
        surface("iron" if i else "seam", rows + [barrel(3.48, 3.51), barrel(3.48, -3.51)], True)
        for s in [-1, 1]:
            surface(
                "rubber",
                [
                    barrel(3.81, s * 3.58),
                    barrel(3.82, s * 3.38),
                    barrel(3.46, s * 3.38),
                    barrel(3.46, s * 3.58),
                ],
                True,
            )
for x in [-21, 0, 21]:
    pin(x, -22, 12)
B(0, -22, 11.85, 43, 0.52, 0.51, "wood")
board(0, -22.4, 11, 20, 2.5, "Round Bale Racers")
put("Round Bale Racers", "bales", -245, 160, -10)
define("loft")
frame(31, 17, 9.8, n=3)
roof(34, 21, 9.8, 3.8, roof="iron", rim="wood", closed="cedar", n=17)
for i in range(39):
    B(-15.2 + i * 0.8, 8.38, 4.94, 0.78, 0.31, 9.85, random.choice(["oak", "wood", "cedar"]))
for s in [-1, 1]:
    for j in range(20):
        B(s * 15.45, 8 - j * 0.84, 4.9, 0.32, 0.819, 9.8, "wood" if j % 3 else "cedar")
B(0, 0, 0.13, 31.6, 17.5, 0.49, "stone")
board(0, -10.54, 9.5, 21, 2.57, "West Party Barn")
chain([(-6, -29), (-21, -29), (-21, 10), (21, 10), (21, -29), (6, -29)])
for i in [-1, 1]:
    for j in range(3):
        seat(i * 8, 4 - j * 11, -55)
pad(0, -10, 44, 43)
blocker(0, 8, 5, 31, 0.38, 10)
for j in [-1, 1]:
    blocker(15.45 * j, 0, 5, 0.34, 17, 10)
put("West Party Barn", "loft", -89, 178, 37)
define("tractor")
# Curved cast cowling, rear lugs, differential, grille slats, low step and linkage
for s in [-1, 1]:
    x = 3.37 * s
    tire(x, 3.7, 3.07, 3.08, 1.48)
    C(x, 3.7, 3.07, 1.53, 3.82, "rust", 0, 0)
    C(x, 3.7, 3.07, 1.68, 3.23, "scarlet", 0, 0)
    C(x, 3.7, 3.07, 1.86, 1.26, "iron", 0, 0)
    for i in range(8):
        u, v = radial(3.7, 3.07, 0.91, i, 8)
        C(x, u, v, 1.86, 0.16, "steel", 0, 0)
    for i in range(18):
        a = tau * i / 18
        B(x, 3.7 + 3.06 * cos(a), 3.07 + 3.06 * sin(a), 1.57, 0.20, 0.38, "rubber", 0, 15 * s, degrees(a))
    tire(2.36 * s, -4.45, 1.67, 1.66, 0.86)
    C(2.36 * s, -4.45, 1.67, 0.99, 2.11, "red", 0, 0)
    C(2.36 * s, -4.45, 1.67, 1.11, 1.38, "rust", 0, 0)
    B(s * 2.27, 3.4, 5.1, 0.22, 4, 3.67, "red")
    B(s * 2.79, 3.51, 6.89, 1.22, 3.82, 0.16, "red")
    B(1.85 * s, 1.7, 2.1, 1.27, 2.62, 0.23, "iron")
    B(1.32 * s, -2.6, 4.85, 0.18, 6.04, 0.31, "cream")
    C(s * 1.63, -0.28, 5.27, 0.56, 0.91, "iron", 90, 0)
    C(s * 1.63, -0.58, 5.27, 0.12, 0.72, "cream", 90, 0)
    for i in range(4):
        C(1.15 * s, -1.5 - i * 0.47, 3.66, 1.66, 0.39, "rust")
for y, z, w in [(3.7, 3.07, 7.37), (-4.45, 1.67, 5.23)]:
    C(0, y, z, w, 0.42, "iron", 0, 0)
B(0, -0.6, 2.53, 2.13, 10.3, 1.68, "red")
surface(
    "scarlet",
    [
        [
            (x, y, z)
            for x, z in [
                (-1.39, 4.3),
                (-1.39, 5.31),
                (-1.16, 5.74),
                (-0.77, 5.93),
                (0.77, 5.93),
                (1.16, 5.74),
                (1.39, 5.31),
                (1.39, 4.3),
            ]
        ]
        for y in [-5.83, 0.4]
    ],
)
B(0, -5.61, 3.54, 2.78, 0.45, 2.8, "red")
B(0, -5.92, 4.06, 2.4, 0.18, 2.84, "coal")
for j in range(13):
    B(0, -6.057, 2.76 + 0.216 * j, 2.35, 0.14, 0.086, "scarlet")
B(0, -6.08, 2.15, 3.1, 0.62, 0.46, "iron")
C(-0.76, -2, 7.26, 3.85, 0.27, "iron")
C(-0.76, -2, 7.39, 1.98, 0.51, "steel")
C(0.71, -3.67, 6.07, 0.39, 0.59, "rust")
L((0, 0.22, 4.4), (0, 1.53, 6.58), 0.24, "iron")
ring(0, 1.53, 6.58, 1.23, "rubber", 0.15, 14)
for i in range(3):
    L((0, 1.53, 6.58), (*radial(0, 1.53, 1.23, i, 3), 6.58), 0.11, "iron")
C(0, 3.59, 3.8, 2.34, 0.48, "iron")
O(0, 3.52, 5.05, 3, 2.46, 0.68, "bark")
B(0, 4.61, 5.83, 2.72, 0.39, 1.65, "bark", 0, 0, -9)
blocker(0, 0, 2.6, 4.3, 11, 5)
pad(0, 0, 12, 16)
for i in range(5):
    put("Tractor Display", "tractor", -21 + i * 12, 206 + 9.7 * i, 34)
define("museum")
chain([(-37, -10), (-37, 11), (37, 11), (37, -10)])
for j in [-1, 1]:
    chain([(j * 37, -10), (j * 21, -10)])
for i in [-1, 1]:
    pin(i * 9, -10, 10)
board(0, -10.36, 9.19, 20, 2.72, "Tractor Display")
put("Tractor Display", "museum", 3, 225.4, 39)
define("shaker")
for s in [-1, 1]:
    for j in [-1, 1]:
        L((s * 10.7, j * 8, -0.73), (s * 10, 0, 22), 0.76, "steel")
        B(s * 10.66, j * 7.98, 0, 1.45, 1.47, 1.37, "stone")
    B(s * 10.51, 0, 6.4, 0.39, 11.5, 0.4, "iron")
    for x in [-6, 6]:
        L((x, 0, 21.48), (x, s * 3, 3.33), 0.13, "iron")
B(0, 0, 21.85, 23, 0.77, 0.72, "steel")
for i in range(19):
    a = i * pi / 18
    B(0, 3.11 * cos(a), 4.35 - 2.37 * sin(a), 13.1, 0.49, 0.32, "yellow", 0, 0, 90 + degrees(a))
for s in [-1, 1]:
    for i in range(13):
        a = i * pi / 13
        b = (i + 1) * pi / 13
        L(
            (s * 6, 3.13 * cos(a), 4.35 - 2.5 * sin(a)),
            (s * 6, 3.13 * cos(b), 4.35 - 2.5 * sin(b)),
            0.29,
            "iron",
        )
pad(0, 0, 28, 34, "Sand")
chain([(-14, -9), (-14, 15), (14, 15), (14, -9)])
board(0, 0, 21.12, 14, 2.53, "Giant Swing")
put("Giant Swing", "shaker", 83, 264, 31)
define("piano")
frame(30, 9, 9, n=2)
roof(32, 12, 9, 3.05, n=16, closed="cedar")
B(0, 4, 4.42, 30, 0.32, 8.8, "cedar")
for j in range(16):
    x = 0.76 * j + 0.93
    B(x, 2.81, 3.57, 0.706, 2.5, 4.1, "cream")
    if j % 7 not in [2, 6]:
        B(x + 0.39, 1.38, 4.12, 0.41, 0.35, 2.91, "black")
    C(x, 3.56, 6.7, 0.15, 0.52, ["red", "blue", "yellow"][j % 3], 90, 0)
for j in range(4):
    for i in range(3):
        x = -12.4 + i * 4.33
        z = 1.35 + 1.92 * j
        C(x, 3.41, z, 0.5, 1.79, "red", 90, 0)
        C(x, 3.08, z, 0.2, 1.36, "black", 90, 0)
        B(x, 2.1, z - 0.76, 2.25, 2.19, 0.16, "wood")
board(7.3, -6.16, 8.65, 14.2, 2.14, "Farm Sounds Piano")
board(-7.5, -6.16, 8.65, 13.74, 2.14, "Wall Ball")
pad(0, -4, 36, 20)
blocker(0, 3.1, 4, 30, 1.3, 8)
put("Wall Ball and Farm Sounds Piano", "piano", -144, 51, 180)

lot(4)


def gallery(n, t):
    w = 11 * n
    frame(w, 13, 10.6, n=n)
    roof(w + 2, 15.4, 10.6, 3, roof="tin", rim="wood", n=n * 6, closed="cedar")
    for j in range(n):
        u = w * (j + 0.5) / n - w / 2
        B(u, 6.5, 1.7, 10.9, 0.62, 3.47, "cedar")
        B(u, 6.5, 3.45, 11, 2.48, 0.28, "oak")
        for i in range(1, 9):
            B(u + 11 * (i / 9 - 0.5), 6.15, 1.66, 0.13, 0.15, 3.28, "wood")
    for s in [-1, 1]:
        for z in [1.2, 3.1]:
            B(s * w / 2, 0, z, 0.21, 13, 0.3, "wood")
    board(0, -7.81, 10, min(w - 1, 25), 2.66, t)
    pad(0, -2, w + 6, 25)
    blocker(0, 6.5, 1.81, w, 1.45, 3.72)


define("apple")
gallery(6, "Apple Blasters")
for i in range(6):
    x = (i - 2.5) * 11
    C(x, 6.5, 3.96, 0.79, 2.35, "steel")
    B(x, 6.52, 5.33, 2.05, 2.86, 2.5, "cream")
    B(x, 4.96, 5.32, 1.75, 0.35, 2.07, "pine")
    for s in [-1, 1]:
        B(x + s * 0.86, 4.52, 5.15, 0.18, 0.51, 1.23, "rubber")
    C(x, 9.33, 5.86, 4, 0.87, "white", 90, 0)
    C(x, 11.31, 5.86, 0.34, 1.04, "steel", 90, 0)
    C(x, 11.51, 5.86, 0.067, 0.74, "coal", 90, 0)
    C(x, 6.73, 7.07, 1.25, 0.92, "tin", 90, -65)
    for s in [-1, 1]:
        pin(x + s * 2, 43, 7.4)
    for j, k in enumerate(["scarlet", "cream", "red"]):
        C(x, 43 - 0.18 * j, 5, 0.28, 5.9 - j * 2.11, k, 90, 0)
    L((x, 43, 7), (x + 0.55, 43, 8.61), 0.31, "bark")
    O(x - 0.74, 43, 8.34, 2.35, 0.34, 1.11, "green")
chain([(-33, 8), (-33, 48), (33, 48), (33, 8)])
put("Apple Blasters", "apple", -421, 32, 64)
define("gallery")
gallery(4, "Paintball Range")
for i in range(8):
    x = (i - 3.5) * 5.25
    C(x, 6, 4, 0.87, 0.25, "steel")
    B(x, 5.78, 4.73, 0.42, 1.64, 0.42, "iron")
    C(x, 7.27, 4.74, 2, 0.26, "iron", 90, 0)
    C(x, 5.99, 5.07, 0.7, 0.18, "iron")
    O(x, 5.7, 5.62, 0.92, 1.62, 0.78, "tin")
    L((x, 5, 4.62), (x, 4.6, 3.88), 0.32, "rubber")
put("Paintball Range", "gallery", -384, 112, 65)
define("rangefront")
hut(20, 15, 10, "Battle Zone", top="seam")
blocker(0, 0, 5, 20, 15, 10)
pad(0, -4, 28, 24)
put("Battle Zone", "rangefront", -348, 183, 64)
define("range")


def screen(points, h):
    for (x, y), (a, b) in zip(points, points[1:]):
        d = hypot(a - x, b - y)
        ang = degrees(atan2(b - y, a - x))
        B((a + x) / 2, (b + y) / 2, h / 2, d, 0.105, h, "net", ang)
        for z in [1, h]:
            L((x, y, z), (a, b, z), 0.16, "iron")
        for j in range(ceil(d / 14) + 1):
            r = j / ceil(d / 14)
            B(x + (a - x) * r, y + (b - y) * r, h * 0.5, 0.34, 0.31, h + 1.88, "post")


def target(x, y, k):
    for s in [-1, 1]:
        B(x + 1.97 * s, y, 2.91, 0.28, 0.28, 6.67, "post")
    B(x, y, 5, 5.74, 0.42, 5.26, "pine")
    for j, c in enumerate([k, "cream", k, "cream", "red"]):
        C(x, y - 0.23 - 0.048 * j, 5.05, 0.063, 4.99 - j * 1.07, c, 90, 0)


screen([(-32, -25), (-32, 27), (32, 27), (32, -25)], 14)
for i in range(5):
    target(-24 + i * 12, 23, "red" if i % 2 else "blue")
for j in range(4):
    target(-18 + j * 12, 5, "green")
pad(0, 1, 65, 52, "Ground")
put("Paintball Range", "range", -428, 132, 65)
define("battle")
screen([(-49, -29), (-49, 29), (49, 29), (49, -29), (6, -29)], 11)
screen([(-49, -29), (-6, -29)], 11)
for i in range(15):
    x = (i // 3 - 2) * 18 + random.uniform(-3, 3)
    y = (i % 3 - 1) * 17 + random.uniform(-2, 2)
    if i % 4 == 0:
        B(x, y, 1.53, 7, 3.9, 3.34, "straw")
        B(x, y, 4.7, 6.84, 3.85, 3.08, "hay")
    elif i % 4 in [1, 2]:
        C(x, y, 2.49, 5.25, 3.49, "red")
        for z in [1, 3.94]:
            C(x, y, z, 0.5, 3.58, "yellow")
    else:
        tire(x, y, 3.49, 3.59, 2.52, "rubber", 1)
pad(0, 0, 98, 60)
put("Battle Zone", "battle", -411, 221, 3)
define("ride")
for j in [-1, 1]:
    B(j * 5.25, 0, 3.89, 0.28, 22, 3.27, "green")
    for i in range(6):
        B(j * 5.25, -10 + i * 4, 6.8, 0.17, 0.18, 7.72, "red")
    for y in [-7.7, 7.7]:
        tire(j * 4.68, y, 1.55, 1.55, 1)
        C(j * 4.68, y, 1.55, 1.11, 1.84, "red", 0, 0)
    B(j * 3.42, 0, 3.73, 2.85, 20, 0.31, "wood")
B(0, 0, 3.08, 10.6, 22, 0.42, "wood")
for i in range(12):

    def canopy(t):
        return [
            (x, -11.43 + 1.9 * (i + t), 10.1 - 0.038 * x * x + d)
            for d, xx in [(0, range(-6, 7)), (-0.12, range(6, -7, -1))]
            for x in xx
        ]

    surface("green" if i % 2 == 0 else "cream", [canopy(0), canopy(1)])
blocker(0, 0, 2.53, 10, 21, 5)
pad(0, 0, 16, 27)
put("Farm Tour Wagon Drop Off", "ride", -389, -16, 62)
define("rideSign")
postSign("Farm Tour Wagon", 17)
put("Farm Tour Wagon Drop Off", "rideSign", -366, 7, 64)


def clean(x):
    if isinstance(x, list):
        return [clean(a) for a in x]
    return round(x, 4) if type(x) == float else x


# Assemble, UV-map and triangulate full Blender mesh library. Reuse mesh datablocks for repeated objects.
from mathutils import Euler
import bmesh

V = Vector
colors = {
    "oak": "93673f",
    "wood": "724729",
    "bark": "513222",
    "cedar": "905838",
    "walnut": "5b3923",
    "honey": "b58049",
    "trim": "c1ac87",
    "straw": "b78944",
    "hay": "c29347",
    "rope": "544233",
    "fresh": "9a7146",
    "pine": "847658",
    "post": "645036",
    "tin": "7b8387",
    "seam": "727d81",
    "iron": "35393c",
    "steel": "778186",
    "red": "952e27",
    "scarlet": "b83929",
    "rust": "79392a",
    "navy": "244664",
    "sky": "448398",
    "green": "326048",
    "olive": "566137",
    "blue": "285590",
    "yellow": "d7a539",
    "orange": "ce702a",
    "cream": "cdc4a9",
    "glass": "1e2c32",
    "black": "1b1c1c",
    "coal": "252421",
    "rubber": "252325",
    "stone": "82796c",
    "earth": "6d5034",
    "sand": "b19873",
    "grass": "425931",
    "leaves": "40522b",
    "sage": "546635",
    "bottle": "29412e",
    "white": "c5c4b9",
    "pink": "b77061",
    "aqua": "528c80",
    "net": "202323",
}


def col(k):
    return colors.get(k, k)


rgb = []
mats = {}


def shade(k):
    if k not in mats:
        h = col(k)
        m = bpy.data.materials.new(k)
        c = [(v / 255) ** 2.2 for v in bytes.fromhex(h)]
        m.diffuse_color = (*c, 1)
        m.roughness = 0.71
        mats[k] = m
        rgb.append(h)
    return list(mats.keys()).index(k)


def add(vs, fs, k):
    b = len(vt)
    vt.extend(vs)
    for i, f in enumerate(fs):
        faces.append(tuple(b + j for j in f))
        idx.append(shade(k[i] if type(k) == list else k))


def mat(a, b, r):
    return Euler([radians(r), radians(b), radians(a)], "XYZ").to_matrix()


def loft(rings, k, closed=False):
    n = len(rings[0])
    m = len(rings)
    fs = [
        (j * n + i, j * n + (i + 1) % n, (j + 1) % m * n + (i + 1) % n, (j + 1) % m * n + i)
        for j in range(m if closed else m - 1)
        for i in range(n)
    ]
    if not closed:
        fs += [tuple(reversed(range(n))), tuple(range(n * (m - 1), n * m))]
    add([p for ring in rings for p in ring], fs, k)


def section(p, rot, r, d, z, n):
    return [p + rot @ V((z, r * cos(i * tau / n), d * sin(i * tau / n))) for i in range(n)]


def geo(p):
    kind, k, x, y, z, w, d, h, a, b, r, tag = p
    rot = mat(a, b, r)
    c = V((x, y, z))

    def xf(pt):
        return c + rot @ V(pt)

    if kind == "O":
        n = 12
        loft(
            [
                section(c, rot, d * 0.5 * cos(u), h * 0.5 * cos(u), w * 0.5 * sin(u), n)
                for u in [-1.55, -1.1, -0.65, -0.28, 0, 0.28, 0.65, 1.1, 1.55]
            ],
            k,
        )
    elif kind == "C":
        n = 20 if d > 1.65 else (12 if d > 0.36 else 7)
        if d > 1 and w > 0.21:
            t = min(w * 0.15, d * 0.065)
            loft(
                [
                    section(c, rot, d * 0.5 - u, h * 0.5 - u, xx, n)
                    for xx, u in [(-w * 0.5, t), (-w * 0.5 + t, 0), (w * 0.5 - t, 0), (w * 0.5, t)]
                ],
                k,
            )
        else:
            loft([section(c, rot, d * 0.5, h * 0.5, v * w * 0.5, n) for v in [-1, 1]], k)
    else:
        profile = [(-1, -1), (1, -1), (1, 1), (-1, 1)] if kind != "W" else [(-1, -1), (1, -1), (-1, 1)]
        loft([[xf((w * 0.5 * s, d * 0.5 * i, h * 0.5 * j)) for i, j in profile] for s in [-1, 1]], k)


def tube(p1, p2, w, k, d):
    p, q = V(p1), V(p2)
    if (q - p).length < 0.0001:
        return
    rot = (q - p).to_track_quat("X", "Z").to_matrix()
    if d:
        loft(
            [
                [u + rot @ V((0, i * d / 2, j * w / 2)) for i, j in [(-1, -1), (1, -1), (1, 1), (-1, 1)]]
                for u in [p, q]
            ],
            k,
        )
    else:
        loft([section(u, rot, w / 2, w / 2, 0, 6 if w < 0.26 else 9) for u in [p, q]], k)


def meshOf(key, subset):
    global vt, faces, idx
    vt = []
    faces = []
    idx = []
    for p in subset:
        if p[0] == "L":
            tube(p[2:5], p[5:8], p[8], p[1], p[9])
        elif p[0] == "Q":
            loft([[V(x) for x in row] for row in p[2]], p[1], p[3])
        else:
            geo(p)
    me = bpy.data.meshes.new(key)
    me.from_pydata(vt, [], faces)
    for m in mats.values():
        me.materials.append(m)
    for f, k in zip(me.polygons, idx):
        f.material_index = k
    me.update()
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.to_mesh(me)
    bm.free()
    me.calc_loop_triangles()
    uv = me.uv_layers.new(name="Plank grain")
    for poly in me.polygons:
        axis = max(range(3), key=lambda i: abs(poly.normal[i]))
        for i in poly.loop_indices:
            p = me.vertices[me.loops[i].vertex_index].co
            uv.data[i].uv = (p[1 if axis == 0 else 0] / 9, p[1 if axis == 2 else 2] / 9)
    return me


def compress(me, key):
    sc = min(900, int(32600 / max(abs(p) for v in me.vertices for p in v.co)))
    vs = "".join("%04x" % round(q * sc + 32768) for v in me.vertices for q in (v.co.x, v.co.z, -v.co.y))
    fs = "".join(
        "%04x%04x%04x%02x" % (*t.vertices, t.material_index) for t in me.loop_triangles if t.area > 1.0e-7
    )
    assert len(fs) // 14 < 20000, key
    import hashlib

    digest = hashlib.sha1(
        (vs + fs + str(sc) + str(rgb[: max(p.material_index for p in me.polygons) + 1])).encode()
    ).hexdigest()[:10]
    data = [rgb, vs, fs, sc, digest]
    with open("hillside/" + key + ".pack", "w") as file:
        json.dump(data, file, separators=(",", ":"))
    return [key, digest, len(fs) // 14]


library = {}


def gen(key):
    if key in library:
        return library[key]
    keep = []
    pieces = []
    tri = 0
    objs = []
    meta = []
    for p in parts[key]:
        if p[0] in ("F", "T", "S", "P", "H") or p[1] == "net":
            keep.append(p)
            continue
        pieces.append(p)
    if pieces:

        def bake(ps):
            me = meshOf(key + "_" + str(len(objs)), ps)
            if len(me.loop_triangles) > 18000:
                bpy.data.meshes.remove(me)
                bake(ps[: len(ps) // 2])
                bake(ps[len(ps) // 2 :])
                return
            name = key + "_" + str(len(objs))
            meta.append(compress(me, name))
            objs.append(me)

        bake(pieces)
    library[key] = keep, objs, meta
    return library[key]


bpy.context.scene.unit_settings.scale_length = 0.28
for i, items in sites.items():
    keys = list(dict.fromkeys(t[1] for t in items))
    for key in keys:
        gen(key)
    records = {k: clean(library[k][0]) for k in keys}
    manifest = {k: library[k][2] for k in keys}
    data = dict(id=i, sites=clean(items), parts=records, meshes=manifest)
    path = "hillside/Hill%d.json" % i
    json.dump(data, open(path, "w"), separators=(",", ":"))
    print(path, os.path.getsize(path), len(items), sum(len(manifest[k]) for k in keys))
    coll = bpy.data.collections.new("West " + str(i))
    bpy.context.scene.collection.children.link(coll)
    for label, key, x, y, a, dz in items:
        for me in library[key][1]:
            obj = bpy.data.objects.new(label + " | " + key, me)
            coll.objects.link(obj)
            obj.location = (x, y, dz)
            obj.rotation_euler.z = radians(a)
        for rec in library[key][0]:
            if rec[0] in ("S", "B"):
                me = meshOf(key + " sign", [rec])
                obj = bpy.data.objects.new(rec[-1] or "Canvas", me)
                coll.objects.link(obj)
                obj.location = (x, y, dz)
                obj.rotation_euler.z = radians(a)
                if rec[0] == "S":
                    f = bpy.data.curves.new("Paint", "FONT")
                    f.body = rec[-1]
                    f.align_x = "CENTER"
                    f.align_y = "CENTER"
                    f.extrude = 0.02
                    f.materials.append(mats.get("cream", list(mats.values())[0]))
                    txt = bpy.data.objects.new(f.body, f)
                    coll.objects.link(txt)
                    txt.parent = obj
                    txt.location = V(rec[2:5]) + mat(rec[8], 0, 0) @ V((0, -0.11, 0))
                    txt.rotation_euler = (pi / 2, 0, radians(rec[8]))
                    txt.scale = (min(rec[5] * 1.46 / len(f.body), rec[7]), rec[7] * 0.9, 0.4)
for scr in bpy.data.screens:
    for area in scr.areas:
        if area.type == "VIEW_3D":
            v = area.spaces.active
            v.region_3d.view_distance = 690
            v.region_3d.view_location = (-100, 300, 0)
            v.shading.color_type = "MATERIAL"
            v.clip_end = 6000
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath("blender/CherryCrestWest.blend"))
