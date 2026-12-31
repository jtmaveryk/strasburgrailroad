begin()
# Open gambrel shelter. Horizontal lap siding, flared eaves, hay box and small stock door.
for s in [-1, 1]:
    for j in range(12):
        box(s * 6.85, 0, 0.32 + j * 0.687, 0.28, 13.5, 0.653, pick(aged + timber))
    for y in [-6.76, 6.76]:
        box(s * 6.8, y, 4.14, 0.48, 0.51, 8.6, edge)
    for i in range(3):
        box(s * (4.11 + i * 1.08), -6.66, 4.16, 0.97, 0.4, 8.43, pick(timber))
    box(s * 3.51, -6.93, 4.17, 0.4, 0.32, 8.46, "3c3b28")
    box(s * 4.43, 6.66, 4.16, 4.89, 0.30, 8.3, oak)
    for j in range(12):
        box(s * 5.24, -6.96, 0.34 + j * 0.685, 2.91, 0.22, 0.635, pick(timber))
    for j in range(8):
        z = 8.41 + j * 0.66
        x = 7.19 - 0.819 * (z - 8.33) if z < 11.71 else max(0.24, (13.63 - z) * 2.40)
        box(0, s * 6.75, z, 2 * x, 0.42, 0.63, pick(timber))
    box(0, s * 6.87, 8.32, 13.94, 0.6, 0.42, edge)
box(0, 6.65, 6.1, 4.17, 0.46, 4.48, oak)
box(0, 6.73, 1.09, 4, 0.48, 2.23, edge)
box(0, -7.24, 8.36, 8, 0.57, 0.27, "444031")
box(0, 0, -0.19, 13.8, 13.52, 0.42, "57412c")
box(2.33, 2, 0.29, 6.85, 6, 0.56, "b38c4f")
for y in [-1, 5]:
    box(2.33, y, 0.46, 7, 0.25, 0.85, oak)
for x in [-1.1, 5.7]:
    box(x, 2, 0.46, 0.28, 6, 0.85, oak)
tube((-4.4, -2.3, 0.1), (-4.4, -2.3, 1.51), 0.88, "30413a", 12, 1.09)
tube((-4.4, -2.3, 1.51), (-4.4, -2.3, 1.58), 1, "466363", 12)
gambrel(15.2, 15.38, 7.94, 11.93, 13.79, 0.295, "664537", False)
finish("AnimalLodge", "Wood")
begin()
for s in [-1, 1]:
    for i in range(14):
        box(s * 6.09, 0, 0.41 + i * 0.75, 0.36, 15.91, 0.70, pick(timber))
    for y in [-7.91, 7.91]:
        box(s * 6.1, y, 5.29, 0.49, 0.51, 10.67, edge)
    poly(
        [
            (-6.3, s * 7.82, -0.31),
            (6.3, s * 7.82, -0.31),
            (6.3, s * 7.82, 10.5),
            (0, s * 7.82, 13.74),
            (-6.3, s * 7.82, 10.5),
        ],
        s * 0.23 * Y,
        oak,
    )
    for i in range(13):
        x = i - 6
        h = 13.93 - abs(x) * 0.53
        box(x, 8.09 * s, h / 2 - 0.12, 0.964, 0.19, h, pick(timber))
    box(0, s * 8.3, 10.23, 12.64, 0.28, 0.29, edge)
door(0, -8.33, 0.19, 5.84, 9.4)
window(0.21, 8.33, 6, 3.41, 3.19)
for s in [-1, 1]:
    i = len(verts)
    window(0, 0, 5.84, 3.39, 3.4)
    place(i, s * 6.39, -2.35, 0, s * pi / 2)
gambrel(14.15, 17.64, 10.26, 0, 14.21, 0, "49322a", False)
finish("StockShed", "Wood")
begin()
for s in [-1, 1]:
    for t in [-1, 1]:
        beam((s * 4.37, t * 7.92, 0), (s * 6.12, t * 7.92, 10.13), 0.48, 0.51, edge)
    for i in range(15):
        box(s * (4.35 + 0.114 * i), 0, 0.41 + i * 0.659, 0.31, 15.8, 0.54, pick(timber))
    poly(
        [
            (-4.46, s * 7.93, 0),
            (4.46, s * 7.93, 0),
            (6.15, s * 7.93, 10.03),
            (0, s * 7.93, 13.27),
            (-6.15, s * 7.93, 10.03),
        ],
        s * 0.28 * Y,
        oak,
    )
    for q in [-1, 1]:
        box(3.72 * q, s * 8.28, 5.1, 0.32, 0.26, 9.88, trim)
    box(0, s * 8.26, 10, 12, 0.31, 0.42, edge)
for q in [-1, 1]:
    door(1.68 * q, -8.32, 0.19, 3.29, 8.7)
gambrel(13.9, 17.68, 9.7, 0, 13.56, 0, "5c6a60")
finish("CornCrib", "Wood")
begin()
# Walk with a lookout, a long level span, a ramp and protective wire on both sides.
for x, y, h in [(0, 0, 14), (0, 23, 14), (0, 46, 14), (14, 46, 8), (26, 46, 3.85)]:
    box(x, y, h / 2 - 0.54, 0.77, 0.86, h + 1.1, oak)
    for q in [-1, 1]:
        beam((x, y, h - 5), (x + q * 2.58, y, h - 0.5), 0.52, 0.52, oak)
        beam((x, y, h - 5), (x, y + q * 2.74, h - 0.44), 0.46, 0.55, aged[3])
    box(x, y, h - 0.7, 5.25, 0.79, 0.52, edge)
for x, y, w, d in [(0, 0, 7, 7), (0, 46, 7, 7)]:
    for i in range(9):
        box(x, y + (i - 4) * 0.77, 13.83, w, 0.75, 0.37, pick(aged))
    for q in [-1, 1]:
        box(x + q * 2.91, y, 13.41, 0.42, d, 0.53, edge)
for j in range(53):
    box(0, 3.81 + j * 0.735, 13.86, 3.63, 0.71, 0.29, pick(timber))
for s in [-1, 1]:
    box(s * 1.5, 23, 13.52, 0.4, 39.31, 0.55, edge)
    beam((3.43, s * 1.52 + 46, 13.52), (34.29, s * 1.52 + 46, 0.08), 0.46, 0.48, edge)
for i in range(43):
    t = (i + 0.5) / 43
    x = 3.43 + 30.9 * t
    beam((x - 0.35, 46, 14.03 - 13.44 * t), (x + 0.35, 46, 13.73 - 13.44 * t), 0.24, 3.65, pick(timber))
    if i % 2 == 0:
        box(x, 46, 14.076 - 13.44 * t, 0.21, 3.38, 0.23, edge)
finish("GoatTrestle", "Wood")
begin()


def net(a, b):
    a = Vector(a)
    b = Vector(b)
    n = round((a - b).length / 0.87)
    for i in range(n + 1):
        pt = a.lerp(b, i / n)
        tube(
            pt - Z * 0.23,
            pt + Z * 4.79,
            0.077 if i % 6 == 0 else 0.033,
            "59392a" if i % 6 == 0 else "473a32",
            4,
        )
    for i in range(8):
        h = Z * (0.13 + 0.65 * i)
        tube(a + h, b + h, 0.035 if i < 7 else 0.065, "4d4136", 4)


for s in [-1, 1]:
    net((s * 1.8, 3.5, 14), (s * 1.8, 42.5, 14))
    net((3.5, 46 + 1.8 * s, 14), (34.36, 46 + 1.8 * s, 0.55))
    net((s * 3.5, -3.5, 14), (s * 3.5, 3.5, 14))
    net((s * 1.8, 3.5, 14), (s * 3.5, 3.5, 14))
    net((s * 1.8, 42.5, 14), (s * 3.5, 42.5, 14))
    net((3.5, 46 + s * 1.8, 14), (3.5, 46 + s * 3.5, 14))
net((-3.5, -3.5, 14), (3.5, -3.5, 14))
net((-3.5, 42.5, 14), (-3.5, 49.5, 14))
net((-3.5, 49.5, 14), (3.5, 49.5, 14))
finish("WalkWire", "Metal")
