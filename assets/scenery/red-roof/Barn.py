# The bank barn's western doors face the approach drive. The lower dairy
# wing projects from its other long wall and opens onto the holding yard.
def _rr_spout(sign, edge, y, z):
    x = sign * (edge + 0.44)
    rod((sign * (edge + 1.18), y, z), (x, y, z - 1.3), 0.37, 11)
    cyl(x, y, -0.14, 0.216, z - 0.96, 11, 8)
    cyl(x, y, -0.4, 0.295, 1.43, 14, 8)
    for k in (3, z - 3):
        box(x, y, k, 0.84, 0.57, 0.22, 3)


def _rr_slide():
    # The two sliding panels sit on either side of a dark open centre bay.
    box(0, -0.28, 9, 19.45, 0.8, 18.28, 7)
    box(0, -0.72, 8.85, 16.9, 0.2, 17.6, 15)
    for s in (-1, 1):
        x = s * 14.62
        box(x, -0.79, 9.08, 13.55, 0.44, 18, 5)
        for j in range(-3, 4):
            box(x + 1.8 * j, -1.04, 9.12, 0.15, 0.17, 17.72, 11)
        for j in (-1, 1):
            box(x + 6.72 * j, -1, 9.08, 0.41, 0.24, 18.14, 14)
            box(x, -1, 9.08 + j * 8.88, 13.69, 0.27, 0.31, 14)
            box(x + 4.5 * j, -0.97, 18.3, 0.55, 0.41, 0.89, 3)
        box(s * 8.7, -1.21, 4.5, 0.19, 0.28, 1.5, 15)
        box(s * 7.6, -0.85, 8.8, 0.45, 0.51, 17.7, 10)
    box(0, -0.78, 18.7, 47, 0.54, 0.44, 3)
    box(0, -1, 19.11, 47.4, 1.96, 0.26, 11, M.Rotation(0.15, 3, "X"))
    box(0, -1.82, 0.12, 19, 3.32, 0.42, 12)
    for x in (-34.9, 34.9):
        box(x, -0.29, 9.1, 18.95, 0.56, 18, 0)
        for j in range(-4, 5):
            box(x + 1.99 * j, -0.61, 9.1, 0.13, 0.13, 17.8, 0)
        for j in (-1, 1):
            box(x + j * 9.24, -0.6, 9.1, 0.22, 0.22, 18.18, 9)
        box(x, -0.61, 18.23, 18.7, 0.19, 0.29, 9)
        box(x, -0.61, 0.52, 18.7, 0.22, 0.64, 12)
    for s in (-1, 1):
        box(23.27 * s, -0.22, 9.15, 3.48, 0.44, 18.3, 5)
        box(23.27 * s, -0.56, 17.66, 0.72, 0.63, 0.46, 3)
        box(23.27 * s, -0.61, 17.39, 0.57, 0.51, 0.21, 9)


def _rr_gable(silo_end):
    box(0, -0.17, 23.81, 56.63, 0.37, 0.35, 9)
    for i in range(-9, 10):
        x = i * 2.81
        top = 39.54 - abs(x) * 16 / 28.5
        box(x, -0.055, (24 + top) / 2, 0.13, 0.16, top - 24, 0)
    for x, z in ((-10.7, 27.2), (0, 32.8), (10.7, 27.2)):
        box(x, -0.2, z, 2.24, 0.42, 2.52, 9)
        box(x, -0.46, z, 1.81, 0.18, 2.09, 15)
        for k in (-1, 0, 1):
            box(x, -0.6, z + 0.53 * k, 1.92, 0.2, 0.1, 14)
    if silo_end:
        row([-22, -16, 17, 23], 4.5, 3.15, 3.01)
        door(-6, 7, 9.1, 14, 0)
        for a, b in [(-28.5, -10), (-2, 28.5)]:
            box((a + b) / 2, -0.24, 8.9, b - a, 0.55, 0.45, 9)
        row([-21, -13, -5], 15.3, 2.4, 4.69)
    else:
        for a in (-1, 1):
            box(a * 17.6, -0.24, 8.9, 21.6, 0.55, 0.45, 9)
        row([-24, -17, -10, 10, 17, 24], 4.6, 2.89, 3.48)
        door(0, 12, 9.62, 0, 0)
        door(0, 10.1, 9.81, 0, 0, 12)
        for x in (-20, -12, 12, 20):
            box(x, -0.21, 16.62, 1.37, 0.46, 4.37, 14)
            box(x, -0.49, 16.62, 0.92, 0.19, 3.96, 8)


def _rr_hopper(x, y, z):
    box(x, y, z + 0.32, 2.4, 2.1, 0.76, 9)
    box(x, y, z + 1.34, 1.67, 1.54, 1.43, 14)
    for k in range(3):
        box(x, y, z + 0.86 + k * 0.37, 1.82, 1.76, 0.13, 11)
    box(x, y, z + 2.08, 2.22, 2.03, 0.23, 9)


begin("RedBankBarn")
placeXY(158.5, -55.5)
shell(57, 91, 24, 16, 0, 6, 8.8)
wall(-90, 28.5, _rr_slide)
wall(0, 45.5, _rr_gable, True)
wall(180, 45.5, _rr_gable, False)
# Two exposed stretches of the eastern wall flanking the milking room.
wall(90, 28.5, door, -30.5, 12, 10.84, 7, 1)
wall(90, 28.5, row, [-41, -20, 32.6, 41], 5.15, 3.2, 3.3)
wall(90, 28.5, row, [-41, -30, -19, 33, 41], 16.05, 3.15, 4.3)
for s in (-1, 1):
    box(s * 29.69, 0, 23.1, 0.49, 93.32, 0.45, 11)
    for y in (-44, 44):
        _rr_spout(s, 28.5, y, 23.05)
    # Flush narrow translucent sheet lights on the upper roof slope.
    a = s * math.atan2(16, 28.5)
    rot = M.Rotation(a, 3, "Y")
    for y in (-27.3, -9.1, 9.1, 27.3):
        for ht, w, d, t, m in [(0.43, 11.18, 2.81, 0.15, 11), (0.53, 10.79, 2.39, 0.11, 14)]:
            box(10.4 * s + ht * sin(a), y, 40 - 10.4 * 16 / 28.5 + ht * cos(a), w, d, t, m, rot)
        box(10.4 * s + 0.62 * sin(a), y, 40 - 10.4 * 16 / 28.5 + 0.62 * cos(a), 0.2, 2.58, 0.11, 11, rot)
box(0, 0, 40.49, 1.42, 93.42, 0.24, 9)
for y in (-34, -11.4, 11.4, 34):
    _rr_hopper(0, y, 40.45)

# Broken-pitch gambrel with a concrete lower storey. Local -Y faces the tank.
placeXY(231.5, -48.5, 90)
box(0, 0, 1.24, 43.22, 91, 13.52, 5)
profile = [(-21.5, 8), (21.5, 8), (21.5, 13.6), (13.6, 20.64), (0, 23.15), (-13.6, 20.64), (-21.5, 13.6)]
add(
    [(x, y, z) for y in (-45.5, 45.5) for x, z in profile],
    [tuple(range(7)), tuple(range(13, 6, -1))] + [(i, i + 7, (i + 1) % 7 + 7, (i + 1) % 7) for i in range(7)],
    0,
)
for s in (-1, 1):
    for x1, z1, x2, z2 in [(0, 23.15, 13.6, 20.64), (13.6, 20.64, 22.67, 12.56)]:
        a = s * math.atan2(z1 - z2, x2 - x1)
        rot = M.Rotation(a, 3, "Y")
        span = math.hypot(x2 - x1, z1 - z2)
        xx = s * (x1 + x2) / 2
        zz = (z1 + z2) / 2
        box(xx, -0.59, zz, span + 0.13, 92.18, 0.51, 6, rot)
        box(xx, -46.69, zz - 0.08, span + 0.18, 0.29, 0.83, 9, rot)
        for j in range(-12, 13):
            box(xx + 0.3 * sin(a), j * 3.6 - 0.56, zz + 0.3 * cos(a), span, 0.13, 0.14, 6, rot)
    box(s * 13.7, -0.56, 20.89, 0.59, 92.31, 0.28, 6, M.Rotation(0.44 * s, 3, "Y"))
    box(s * 22.67, -0.57, 12.37, 0.29, 92.22, 0.59, 9)
    box(s * 22.79, -0.57, 12.18, 0.44, 92.22, 0.45, 11)
    for y in (-44, 39):
        _rr_spout(s, 21.5, y, 12.26)
    for y in (-45.55, 43.7):
        box(s * 21.49, y, 6.62, 0.55, 0.51, 13.6, 9)
    for y in (-32.4, -11, 10.4, 31.8):
        a = s * math.atan2(7.04, 7.9)
        box(16 * s + 0.44 * sin(a), y, 18.5 + 0.44 * cos(a), 4.14, 1.78, 0.15, 14, M.Rotation(a, 3, "Y"))
    wall(90 * s, 21.5, row, [-40, -33, -26, -19, -12, 2, 9, 16, 23, 30, 37], 4.65, 3.4, 3.77)
    wall(90 * s, 21.5, door, -5, 4.71, 7.8, 7, 2)
    box(21.67 * s, 0, 8.33, 0.52, 91, 0.49, 9)
box(0, -0.55, 23.41, 0.94, 92.44, 0.43, 9)
for y in (-34.5, -12, 10.5, 33):
    _rr_hopper(0, y, 23.45)
# Single strip of collector panels along the south-facing upper pitch.
a = -math.atan2(2.51, 13.6)
rot = M.Rotation(a, 3, "Y")
for j in range(10):
    y = -19.4 + j * 4.06
    for ht, w, d, t, m in [(0.64, 7.85, 3.98, 0.55, 11), (0.96, 7.44, 3.68, 0.13, 4)]:
        box(-7 + ht * sin(a), y, 23.15 - 7 * 2.51 / 13.6 + ht * cos(a), w, d, t, m, rot)
    box(-7 + 1.05 * sin(a), y, 23.15 - 7 * 2.51 / 13.6 + 1.05 * cos(a), 0.095, 3.72, 0.085, 11, rot)
wall(0, 45.5, door, 0, 13.8, 11.4, 14, 1)
wall(0, 45.5, door, 0, 7.1, 6.35, 0, 0, 13.5)
wall(0, 45.5, row, [-17, -10, 10, 17], 6.7, 3.18, 3)
for x in (-14, 14):
    box(x, -46.85, 4.96, 8.11, 2.72, 1.57, 12)
    for j in (-1, 0, 1):
        box(x + 2.55 * j, -46.15, 10.05, 1.69, 1.27, 1.23, 14)
finish()


def _rr_hoop(z, r, thickness, m, n=24):
    add(
        [
            (r * cos(j * 2 * pi / n), r * sin(j * 2 * pi / n), h)
            for h in (z - 0.5 * thickness, z + 0.5 * thickness)
            for j in range(n)
        ],
        [(j, (j + 1) % n, (j + 1) % n + n, j + n) for j in range(n)],
        m,
    )


def _rr_tower(r, h, m):
    n = 24
    cyl(0, 0, -4, r + 0.42, 5.08, 12, n)
    cyl(0, 0, 1, r, h - 1, m, n)
    for z in range(3, h - 1, 3 if m == 9 else 6):
        _rr_hoop(z, r + 0.064, 0.137 if m == 9 else 0.27, 14 if m == 9 else 11)
    for z in (1.4, h - 0.64):
        _rr_hoop(z, r + 0.14, 0.52, 11)
    if m == 9:
        for i in range(0, n, 2):
            a = 2 * pi * i / n
            box(r * cos(a), r * sin(a), h / 2 + 0.5, 0.094, 0.104, h - 1, 5)
    # Dished silver caps with pressed seams and a central inspection hatch.
    rings = [
        (h - 0.18, r + 0.21),
        (h + 0.35, r + 0.21),
        (h + 2.85, r * 0.92),
        (h + 4.91, r * 0.68),
        (h + 6, r * 0.43),
        (h + 6.41, r * 0.19),
    ]
    lathe(0, 0, rings, 11, n)
    for j in range(0, n, 3):
        a = j * 2 * pi / n
        for (z1, r1), (z2, r2) in zip(rings[1:], rings[2:]):
            rod((r1 * cos(a), r1 * sin(a), z1), (r2 * cos(a), r2 * sin(a), z2), 0.125, 14)
    cyl(0, 0, h + 6.32, 1.49, 0.52, 3, 16)
    cyl(0, 0, h + 6.75, 1.6, 0.3, 11, 16)
    # Galvanized ladder clear of the banding.
    for s in (-1, 1):
        box(s * 0.88, -r - 0.56, h / 2 + 0.92, 0.19, 0.23, h + 0.76, 11)
        for z in range(5, h, 10):
            box(s * 0.88, -r - 0.27, z, 0.3, 1.02, 0.31, 14)
    for z in range(2, h + 2, 2):
        box(0, -r - 0.57, z, 1.88, 0.21, 0.18, 11)
    # Blower line on the southwest quadrant climbs over the cap.
    dx, dy = -0.8, -0.6
    px, py = dx * (r + 0.71), dy * (r + 0.71)
    cyl(px, py, -0.1, 0.43, h + 0.94, 14, 10)
    for z in range(5, h, 12):
        rod((px * 0.84, py * 0.84, z), (px * 1.08, py * 1.08, z), 0.31, 3)
        cyl(px, py, z - 0.19, 0.51, 0.38, 11, 10)
    rod((px, py, h + 0.65), (px * 0.68, py * 0.68, h + 5.38), 0.75, 14)
    rod((px * 0.68, py * 0.68, h + 5.38), (px * 0.28, py * 0.28, h + 6.46), 0.75, 14)
    box(0, r + 0.28, h * 0.45, 2.35, 1.31, h * 0.90, 14)
    box(0, r + 1.12, h * 0.45, 1.78, 0.42, h * 0.90, 11)


begin("RedSilos")
for x, y, h, m, exit_x in ((165, -115, 56, 9, 165), (181, -119, 59, 9, 178), (197, -122, 58, 4, 184)):
    placeXY(x, y)
    _rr_tower(7.1, h, m)
    a = V((0, 7.85, 20.4))
    b = V((exit_x - x, -100.7 - y, 15.71))
    rod(a, b, 1.55, 14)
    rod(a - V((0, 0, 1.55)), b - V((0, 0, 1.55)), 0.37, 3)
    for t in (0.12, 0.47, 0.82):
        c = a.lerp(b, t)
        rod(c - V((0, 0, 1.64)), c, 0.28, 3)
finish()
