# Secondary barns and the open feed sheds, in site coordinates (Z up).
begin("BridgeOutbuildings")
placeXY(56, 35)
shell(45, 91, 15, 7, 0, 2, 1.45)
for side in (0, 180):
    wall(side, 45.5, door, 0, 22, 12.3, 14, 1)
    wall(side, 45.5, vent, 17.9, 3)
    wall(side, 45.5, door, -17, 3.5, 7.4, 7, 2)
    wall(side, 45.5, window, 17, 7, 4, 3)
for side in (90, -90):
    wall(side, 22.5, row, [-38, -26, -14, -2, 10, 22, 34], 10.6, 3.6, 2.3)
    for y in [-44, 0, 44]:
        cyl(side / 90 * 22.95, y, -0.5, 0.2, 15, 11, 8)
# Shaded open equipment lean-to on the near side
box(-26, 0, 10, 8, 81, 0.48, 14, M.Rotation(radians(-12), 3, "Y"))
box(-29.4, 0, 8.94, 0.58, 81, 0.67, 9)
for y in range(-39, 40, 13):
    box(-29.45, y, 4.4, 0.64, 0.64, 9.7, 0)
    rod((-29.45, y, 6.7), (-26.7, y, 9.45), 0.45, 7)
box(-26, 0, 0.12, 8, 81, 0.8, 12)


def haybay(x, y, angle, w, d, h, r, n, back=True):
    placeXY(x, y, angle)
    box(0, 0, 0.22, w + 0.6, d + 0.5, 1.4, 12)
    roof(w, d, h, r, 2, 1.42)
    for j in range(n + 1):
        t = d * (j / n - 0.5)
        for s in (-1, 1):
            box(s * (w / 2 - 0.35), t, h / 2, 0.67, 0.7, h + 0.25, 10)
            rod((s * (w / 2 - 0.35), t, h - 3.35), (s * (w / 2 - 3.25), t, h - 0.4), 0.44, 10)
            rod((s * w / 2, t, h), (0, t, h + r - 0.38), 0.49, 7)
            if j == 0 or j == n:
                rod((s * w / 2, t, h - 3), (s * w / 2, t + (-3 if j else 3), h - 0.4), 0.4, 7)
        box(0, t, h - 0.24, w, 0.52, 0.62, 10)
        box(0, t, h + r * 0.46, 0.46, 0.46, r, 10)
    for s in (-1, 1):
        box(s * w / 2, 0, h - 0.2, 0.48, d + 1, 0.8, 0)
        box(s * w / 2, 0, 1.25, 0.53, d, 1.65, 5)
    if back:
        box(0, d / 2, h * 0.5, w, 0.6, h, 0)


haybay(190, 86, 90, 35, 46, 12.5, 5, 4)
# Staggered square hay stacks, strapped and packed against the back of the shelter.
for i in range(4):
    for j in range(3):
        for k in range(3 if i + j < 4 else 2):
            x = (i - 1.5) * 7.05
            y = 17 - j * 5.6
            box(x, y, k * 2.85 + 2.09, 6.9, 5.5, 2.77, 10 if (i + j + k) % 4 else 12)
            for s in (-1, 1):
                box(x + 1.95 * s, y, k * 2.85 + 2.09, 0.14, 5.62, 2.86, 7)
for i in range(4):
    lathe(-12 + i * 7, -12, [(0.87, 2.84), (1.3, 3.22), (6.52, 3.22), (6.9, 2.84)], 9, 12)
haybay(122, 219, 0, 19, 69, 10.6, 3.4, 6)
haybay(149, 157, 90, 18.6, 36, 11.3, 3.5, 3, False)
# Covered passage between pens
placeXY(122, 173)
box(0, 0, 9.1, 16, 26, 0.64, 2, M.Rotation(radians(-3), 3, "X"))
for x in (-7, 7):
    for y in (-10, 9):
        box(x, y, 4.42, 0.56, 0.56, 9.4, 10)
placeXY(165, 222, 90)
shell(34, 44, 12, 4.5, 0, 2, 2)
for s in [0, 180]:
    wall(s, 22, door, 0, 22, 9, 10, 0)
    wall(s, 22, vent, 13.1, 2.5)
for s in [-90, 90]:
    wall(s, 17, row, [-15, -5, 5, 15], 7.4, 3.4, 2.4)
# Milkhouse and two field huts
for x, y, w, d, m in [(88, 279, 9, 10, 2), (159, 299, 9.3, 14, 3), (-206, 257, 12, 18, 3)]:
    placeXY(x, y)
    shell(w, d, 8.6, 2.4, 0, m)
    wall(0, d / 2, door, 0, w * 0.5, 6.8, 7, 0)
    wall(-90, w / 2, window, 0, 5, 2, 2)
finish()

begin("BridgePaddocks")
placeXY(0, 0)


def rail(points, material=10, depth=3.7, spacing=10):
    for j, ((x, y), (u, v)) in enumerate(zip(points, points[1:])):
        n = math.ceil(math.hypot(u - x, v - y) / spacing)
        for i in range(0 if j == 0 else 1, n + 1):
            box(x + (u - x) * i / n, y + (v - y) * i / n, depth / 2 - 0.3, 0.52, 0.54, depth + 0.88, material)
        for z in [0.9, depth * 0.61, depth - 0.16]:
            rod((x, y, z), (u, v, z), 0.34, material)


def gate(x, y, u, v):
    for z in [0.5, 1.46, 2.4, 3.44, 4.3]:
        rod((x, y, z), (u, v, z), 0.19, 11)
    for f in (0, 0.5, 1):
        box(x + (u - x) * f, y + (v - y) * f, 2.4, 0.26, 0.26, 4, 11)
    rod((x, y, 0.45), (u, v, 4.28), 0.18, 11)


rail([(150, 113), (186, 113), (186, 157), (168, 157)], 7, 4.4)
rail([(130, 152), (130, 113)], 7, 4.4)
rail([(150, 149), (150, 113)], 7, 4.4)
rail([(168, 149), (168, 113)], 7, 4.4)
rail([(133, 191), (182, 191), (182, 205)], 10, 4.1)
rail([(133, 245), (133, 263), (192, 263), (192, 240)], 10, 4.1)
rail([(77, 247), (104, 247), (104, 282), (84, 282)], 10, 4.1)
gate(130, 113, 150, 113)
gate(168, 149, 185, 149)
for x in (139, 158, 177):
    box(x, 126, 0.6, 3, 19, 1.65, 5)
    box(x, 126, 1.46, 2.48, 18.46, 0.16, 8)
# Drive corrals
rail([(166, 175), (201, 175), (229, 147), (249, 147)])
rail([(199, 239), (205, 245), (246, 245)])
# Post-and-rail garden with pedestrian gates, alternating furrows
rail([(-199, 187), (-199, 109), (-92, 109), (-92, 164), (-115, 164)])
rail([(-199, 187), (-155, 187)])
rail([(-146, 187), (-146, 180), (-136, 180)])
gate(-155, 187, -146, 187)
rail([(-92, 109), (-38, 109), (-38, 170), (-73, 170)])
rail([(-206, 286), (-206, 326), (-39, 326), (-39, 299)])
rail([(-206, 248), (-206, 223), (-191, 223)])
for i in range(10):
    x = -185 + i * 8.5
    box(x, 139, 0.18, 7.85, 43, 0.76, 10 if i % 3 else 7)
    if i in (3, 6):
        continue
    for j in range(12):
        y = 119 + j * 3.61
        box(
            x + random.uniform(-0.5, 0.5),
            y,
            1.05,
            4.6,
            3.16,
            random.uniform(0.95, 1.74),
            13,
            M.Rotation(random.uniform(-0.12, 0.12), 3, "Z"),
        )
# Wrapped silage in the field margin
for x, s, e, r in [
    (43, -100, -25, 4.7),
    (54, -95, -29, 4.6),
    (89, -84, 37, 4.1),
    (100, -82, 42, 4.15),
    (111, -79, 33, 4.1),
]:
    placeXY(x, s, 0, r - 0.25)
    R = R @ M.Rotation(-pi / 2, 3, "X")
    l = e - s
    profile = [(0, 0.39 * r), (0.8, 0.83 * r), (2, r)]
    for j in range(1, round(l / 7)):
        a = 2 + (l - 4) * j / round(l / 7)
        profile.extend([(a - 0.6, r), (a, r - 0.09), (a + 0.6, r)])
    lathe(0, 0, profile + [(l - 2, r), (l - 0.8, 0.83 * r), (l, 0.39 * r)], 9, 12)
finish()

# Long rounded settling pond, continuous liner and flat reflective surface.
begin("BridgeLagoon")
placeXY(270, 294, -5)
N = 64


def oval(a, b, h):
    def power(t):
        return math.copysign(abs(t) ** 0.64, t)

    return [(a * power(cos(i * 2 * pi / N)), b * power(sin(i * 2 * pi / N)), h) for i in range(N)]


layers = [(84, 42, -1.6), (76, 34, 1.89), (74, 32, 2.1), (73, 31, 2.09), (69.6, 27.6, 0.45), (69.6, 27.6, -1)]
for a, b, m in zip(layers, layers[1:], [13, 14, 5, 12, 15]):
    add(oval(*a) + oval(*b), [(i, (i + 1) % N, N + (i + 1) % N, N + i) for i in range(N)], m)
add(oval(69.7, 27.7, 0.68), [tuple(range(N))], 8)
# Concrete service apron and intake
box(-78, 0, 0.61, 15, 39, 1.35, 5)
box(-72, 0, 1.42, 7, 29, 0.48, 5, M.Rotation(radians(12), 3, "Y"))
for x, y in [(67, 0), (-43, -24)]:
    for a in (-2.6, 2.6):
        for b in (-2, 2):
            cyl(x + a, y + b, -0.7, 0.3, 4.2, 14, 8)
    box(x, y, 3.32, 8, 6, 0.54, 11)
    box(x, y, 4.55, 3.3, 3.3, 2.21, 0)
    box(x, y, 5.8, 3.72, 3.72, 0.32, 14)
    for v in (-1, 1):
        for dx in (-3, 3):
            box(x + dx, y + v * 2.7, 4.81, 0.17, 0.17, 2.93, 11)
        box(x, y + v * 2.7, 6.18, 6.2, 0.17, 0.17, 11)
rod((67, 0, 3.28), (76, 0, 3.28), 1, 11)
rod((76, 0, 3.28), (83, 0, 0.55), 1, 11)
rod((-43, -24, 3.28), (-43, -32, 3.28), 0.76, 11)
rod((-43, -32, 3.28), (-43, -38, 0.35), 0.76, 11)
placeXY(0, 0)
rail([(174, 304), (187, 335), (309, 335), (349, 324), (355, 299), (349, 255), (267, 250)], 7, 3.9, 12)
finish()
