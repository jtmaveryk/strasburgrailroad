# Service yard and open pens south of the main silos.
def fence(path, m=7, h=4, n=9):
    for j, ((x, y), (u, v)) in enumerate(zip(path, path[1:])):
        N = math.ceil(math.hypot(x - u, y - v) / n)
        for i in range(int(j > 0), N + 1):
            box(x + (u - x) * i / N, y + (v - y) * i / N, h * 0.5 - 0.36, 0.48, 0.48, h + 1.05, m)
        for z in (1, h * 0.61, h - 0.06):
            rod((x, y, z), (u, v, z), 0.28, m)


def gate(x, y, x2, y2):
    for a in [0, 0.5, 1]:
        box(x + (x2 - x) * a, y + (y2 - y) * a, 2.12, 0.3, 0.3, 4.44, 11)
    for z in [0.72, 1.6, 2.48, 3.36, 4.24]:
        rod((x, y, z), (x2, y2, z), 0.18, 11)
    rod((x, y, 0.72), (x2, y2, 4.24), 0.19, 14)


def openBarn(w, d, h, r, metal, n, endwall=False):
    box(0, 0, -0.44, w + 0.83, d + 0.83, 1.4, 12)
    roof(w, d, h, r, metal, 1.6)
    for i in [-1, 1]:
        box(w * i * 0.5, 0, 1.32, 0.54, d, 2.58, 5)
        box(w * i * 0.5, 0, h - 0.64, 0.72, d + 1, 1.32, 0)
    for j in range(n + 1):
        y = d * (j / n - 0.5)
        box(0, y, h - 0.36, w, 0.58, 0.74, 7)
        for i in [-1, 1]:
            x = i * w * 0.5
            box(x, y, h * 0.5, 0.68, 0.71, h, 10)
            box(x, y, 1.8, 0.83, 0.81, 3.6, 5)
            rod((x, y, h - 3.82), (x - i * 3.98, y, h - 0.53), 0.48, 10)
            rod((x, y, h), (0, y, h + r - 0.32), 0.53, 7)
            rod((0, y, h - 0.21), (x * 0.56, y, h + r * 0.436), 0.35, 10)
            if j in (0, n):
                rod((x, y, h - 3), (x, y + (-1 if j else 1) * 3.25, h - 0.38), 0.45, 10)
        box(0, y, h + r * 0.47, 0.5, 0.5, r, 10)
    if endwall:
        box(0, d * 0.5, h * 0.5, w, 0.74, h, 0)
    for j in [-1, 1]:
        y = j * d * 0.5
        add([(-w * 0.5, y, h), (w * 0.5, y, h), (0, y, h + r)], [(0, 1, 2) if j < 0 else (2, 1, 0)], 0)
        box(0, y, h - 0.14, w + 1, 0.64, 0.78, 9)


begin("RedYard")
placeXY(149, -175, 90)
openBarn(28, 61, 12.3, 5.6, 6, 5)
box(14, 0, 6.2, 0.58, 61, 12, 0)
box(0, 30.5, 6.15, 28, 0.64, 12.3, 0)
box(0, -30.5, 6.15, 28, 0.64, 12.3, 0)
wall(0, 30.5, vent, 14.6, 1.84)
wall(180, 30.5, vent, 14.6, 1.84)
for y in range(-24, 27, 12):
    box(11.5, y, 2.21, 3, 10, 3.5, 10)
    box(11.5, y, 4.04, 2.6, 9.45, 0.22, 13)
placeXY(232, -190, -90)
openBarn(50, 54, 13, 8, 2, 4, True)
for i in (-1, 1):
    box(i * 25, 0, 3.23, 0.68, 54, 5.7, 0)
    for j in range(-23, 25, 7):
        box(i * 25, j, 8, 0.28, 0.4, 7, 7)
    for j in range(3):
        box(i * 25, 0, 6.6 + 1.4 * j, 0.28, 54, 0.16, 14)
for x in range(-18, 21, 12):
    box(x, 5, 2.37, 8.3, 31, 4.28, 10)
    for y in (-7, 0, 7, 14):
        box(x, y, 4.7, 8.06, 6.8, 0.43, 7)
for j in (-1, 1):
    cyl(j * 9, -25, 0.04, 0.31, 12.6, 10, 8)
    rod((j * 9, -25, 9), (j * 13, -25, 12.35), 0.42, 7)
placeXY(0, 0)
fence([(118, -189), (118, -231), (193, -231), (193, -224), (226, -224), (226, -215)], 10)
fence([(139, -189), (139, -221), (118, -221)], 10)
fence([(162, -189), (162, -227), (139, -227)], 10)
fence([(179, -189), (179, -215)], 10)
fence([(186, -189), (186, -160), (222, -160), (222, -164)], 10)
gate(179, -215, 179, -231)
gate(186, -189, 205, -189)
gate(193, -224, 193, -206)
for x in (122, 143, 165):
    box(x, -203, 1.25, 3.21, 15.6, 2.95, 5)
    box(x, -203, 2.79, 2.77, 15, 0.23, 8)
for x, y in [(129, -196), (150, -193), (168, -197)]:
    box(x, y, 2.7, 8, 7.5, 5.67, 0)
    box(x, y - 3.82, 2.2, 4, 0.19, 4.42, 15)
    box(x, y, 5.95, 8.9, 8.55, 0.53, 9, M.Rotation(0.082, 3, "X"))
finish()
begin("RedFeed")
placeXY(219, -112, 90)
shell(29, 23, 11, 5.6, 0, 14, 3)
wall(0, 11.5, door, 0, 15, 8, 14, 1)
wall(-90, 14.5, row, [-5, 5], 6.9, 3.1, 3)
wall(180, 11.5, door, 2, 4, 7.5, 10, 2)
placeXY(258, -99, 90)
openBarn(18, 53, 9.8, 3.1, 2, 5)
for sign in [-1, 1]:
    for z in range(3, 6):
        box(sign * 9, 0, z, 0.25, 53, 0.18, 14)
# concrete feed bars and manger
box(5, 0, 1.32, 4.7, 48, 2.23, 12)
for y in range(-22, 23, 4):
    box(5, y, 2.5, 4.2, 3.9, 0.18, 13)
for y in range(-24, 25, 2):
    rod((7.9, y, 2.1), (7.9, y + 0.82, 5.37), 0.14, 11)
placeXY(0, 0)
fence([(232, -126), (274, -126)], 14, 3.6)
fence([(234, -74), (274, -74)], 14, 3.6)
gate(233, -126, 233, -110)
finish()

begin("RedTank")
placeXY(376, -119)


def band(r1, r2, z1, z2, m, n=72):
    pts = [
        (r * cos(i * 2 * pi / n), r * sin(i * 2 * pi / n), z)
        for r, z in ((r1, z1), (r2, z1), (r2, z2), (r1, z2))
        for i in range(n)
    ]
    faces = []
    for k in range(4):
        for i in range(n):
            j = (i + 1) % n
            g = (k + 1) % 4
            faces.append((k * n + i, k * n + j, g * n + j, g * n + i))
    add(pts, faces, m)


band(34.6, 36.45, -2.2, 5.6, 5)
band(35.6, 37.2, -1, 0.5, 12)
band(34.34, 36.7, 5.6, 6.01, 9)
band(36.45, 36.54, 0.86, 1.02, 14)
band(36.45, 36.54, 4.21, 4.4, 14)
cyl(0, 0, 0, 34.67, 1.4, 15, 72)
band(33.91, 34.69, 1.36, 1.82, 7)
for i in range(36):
    a = i * pi / 18
    box(36.47 * cos(a), 36.47 * sin(a), 2.95, 0.14, 0.16, 5.18, 12, M.Rotation(a, 3, "Z"))
# Platform, inspection rail, ladder and the feed pipe
box(-36.7, 0, 6.2, 8, 9, 0.42, 14)
for y in (-4, 4):
    for x in (-40, -33):
        box(x, y, 7.81, 0.19, 0.19, 3.15, 11)
    for z in (7.65, 9.39):
        box(-36.5, y, z, 7.2, 0.22, 0.2, 11)
for y in (-1.4, 1.4):
    box(-40.64, y, 3.93, 0.19, 0.2, 8.5, 11)
for i in range(7):
    box(-40.7, 0, 0.54 + i * 0.87, 0.16, 2.92, 0.16, 11)
for x in (-34, -45):
    cyl(x, -6, 0.3, 0.74, 6.7, 14, 12)
rod((-45, -6, 6.79), (-34, -6, 6.79), 1.42, 14)
rod((-45, -6, 0.75), (-60, -6, 0.75), 1.42, 14)
placeXY(0, 0)
# Fanned concrete collection yard, ramp up to the feed building
for a, b in [
    ((274, -125, 3.4), (274, -74, 3.4)),
    ((287, -125, 2.85), (284, -74, 2.98)),
    ((336, -128, 0.68), (341, -103, 0.64)),
]:
    for p in (a, b):
        box(*p, 0.55, 0.55, 1.1, 5)
for a, b in [
    ((274, -126, 3.4), (336, -128, 0.68)),
    ((274, -74, 3.4), (284, -74, 2.98)),
    ((284, -74, 2.98), (341, -103, 0.64)),
]:
    rod(a, b, 0.65, 5)
    for p in [1.47, 2.85]:
        rod(V(a) + V((0, 0, p)), V(b) + V((0, 0, p)), 0.15, 14)
    for i in range(math.ceil((V(a) - V(b)).length / 8)):
        x, y, z = V(a).lerp(V(b), i / math.ceil((V(a) - V(b)).length / 8))
        box(x, y, z + 0.99, 0.24, 0.24, 3.84, 14)
finish()
