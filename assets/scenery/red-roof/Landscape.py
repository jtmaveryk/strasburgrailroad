begin("RedGarden")
placeXY(0, 0)
# Stone-edged vegetable plot with parallel planted and fallow rows
for x in (47, 87):
    box(x, 91, 0.22, 0.78, 106, 0.73, 12)
for y in (38, 144):
    box(67, y, 0.22, 40, 0.82, 0.73, 12)
for i in range(8):
    x = 50 + i * 4.8
    box(x, 91, 0.135, 4.44, 102, 0.53, 10 if i in (2, 3) else 7)
    if i in (3, 6):
        continue
    for j in range(26):
        y = 42 + j * 3.87
        r = random.uniform(1.18, 1.92) if i <= 1 else random.uniform(0.9, 1.52)
        box(
            x + random.uniform(-0.38, 0.38),
            y,
            r * 0.57,
            2 * r,
            2.1 * r,
            r * 1.17,
            13,
            M.Rotation(random.uniform(-0.51, 0.51), 3, "Z"),
        )
        if j % 3 == 0:
            box(x - 0.36, y, r * 1.1, 1.1 * r, 0.8 * r, 0.7 * r, 13, M.Rotation(j, 3, "Z"))
# Perimeter of the garden and hedge
fence([(36, 27), (36, 161), (115, 161)], 10, 3.3, 10)
fence([(36, 27), (87, 27)], 10, 3.3, 10)
for j in range(15):
    x = -7 + j * 0.5
    y = 32 + j * 9.55
    h = random.uniform(8.5, 13.8)
    cyl(x, y, -1, 0.4, 4, 7, 7)
    lathe(x, y, [(1.85, 2.22), (3.56, 3.41), (h * 0.74, 1.79), (h, 0.15)], 13, 9)
for j in range(9):
    x = 11 + j * 10
    y = 169
    h = random.uniform(5, 8.2)
    lathe(x, y, [(-0.67, 1.41), (1.4, 2.62), (h * 0.7, 1.6), (h, 0.32)], 13, 8)
# Wooden children's slide, swing and mulched island
box(105, 57, 0.18, 17, 14, 0.5, 10)
for i in (99, 105):
    for j in (53, 59):
        box(i, j, 4, 0.44, 0.44, 8.31, 10)
box(102, 56, 4.54, 7, 7, 0.55, 10)
placeXY(102, 56, 0, 0)
roof(7, 7, 8.05, 2.5, 6, 0.4)
for i in range(6):
    box(-3.3, 0, 0.59 + i * 0.72, 0.37, 3, 0.3, 10)
box(7.5, 0, 2.35, 9.66, 3, 0.26, 11, M.Rotation(0.46, 3, "Y"))
for j in (-1, 1):
    rod((3.4, j * 1.66, 4.91), (12, j * 1.66, 0.67), 0.4, 14)
placeXY(0, 0)
# Garden walk, rear run and paddock
for j in range(6):
    box(107, 82 + j * 4.5, 0.17, 4, 3.87, 0.47, 12)
fence([(143, 145), (184, 146), (216, 135), (240, 115), (240, 78)], 7, 4.05, 10)
gate(240, 78, 227, 78)
cyl(205, 131, -0.25, 5.7, 2.4, 14, 24)
cyl(205, 131, 2.14, 5.32, 0.12, 8, 24)
# Outer stock tank at upper edge of the reference image
placeXY(284, 180, 0, 0.15)
N = 44
for i in range(N):
    a = i * 2 * pi / N
    b = (i + 1) * 2 * pi / N
    rod((31 * cos(a), 18 * sin(a), 1.21), (31 * cos(b), 18 * sin(b), 1.21), 0.85, 14)
    add([(31 * cos(u), 18 * sin(u), z) for z in [-1, 1.24] for u in (a, b)], [(0, 1, 3, 2)], 12)
add([(31 * cos(i * 2 * pi / N), 18 * sin(i * 2 * pi / N), 0.69) for i in range(N)], [tuple(range(N))], 8)
finish()
