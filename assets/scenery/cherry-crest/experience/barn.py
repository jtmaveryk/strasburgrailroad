# Barn floor at zero. Visitor gable faces +Y. Road on the left.
begin()
for s in [-1, 1]:
    box(21.8 * s, 0, 7.45, 0.44, 83.7, 15.1, edge)
    for i in range(68):
        y = (i - 33.5) * 1.23
        box(22.07 * s, y, 7.48, 0.17, 1.208, 15.06, pick(timber))
        box(22.18 * s, y + 0.61, 7.52, 0.135, 0.16, 14.95, pick(aged))
    for z in [0.54, 14.45]:
        box(22.18 * s, 0, z, 0.34, 84, 0.52, edge)
    # End facade with clear entry, broken roofline, hayloft and open sliders.
    j = len(verts)
    poly(
        [
            (-22, -42, 12.35),
            (22, -42, 12.35),
            (22, -42, 15),
            (14, -42, 24),
            (0, -42, 28.2),
            (-14, -42, 24),
            (-22, -42, 15),
        ],
        Y * 0.42,
        edge,
    )
    for q in [-1, 1]:
        box(q * 14.75, -41.78, 6, 14.5, 0.42, 13, edge)
        for i in range(18):
            x = (i + 0.5) * 22 / 18
            b = 12.4 if i < 6 else 0
            h = 28.2 - 0.30 * x if x < 14 else 24 - (x - 14) * 1.125
            box(q * x, -42.10, (h + b) / 2, 1.197, 0.27, h - b, pick(timber))
            box(q * (x - 0.567), -42.26, (h + b) / 2, 0.095, 0.12, h - b, oak)
        box(q * 7.57, -42, 6.25, 0.60, 1.05, 12.5, edge)
        door(q * 11.69, -42.47, 0.22, 7.5, 11.78)
        box(q * 21.73, -42, 7.56, 0.63, 0.79, 15.12, edge)
        for z in (5.0, 10):
            box(q * 7.24, -42.39, z, 0.19, 0.22, 0.63, iron)
    box(0, -42.39, 12.74, 35.6, 0.5, 0.6, edge)
    box(0, -42.67, 12.65, 35, 0.08, 0.16, iron)
    door(0, -42.42, 13.33, 5.3, 9.3)
    box(0, -42.38, 23.3, 6.35, 0.91, 0.47, edge)
    box(0, -43, 23.5, 1.21, 0.77, 0.54, iron)
    box(0, -43.37, 23.34, 0.98, 0.1, 0.36, cream)
    place(j, rot=(pi if s == 1 else 0))
# Cross braced timber frames, roof posts and loft joists
for y in range(-40, 41, 16):
    box(0, y, 14.06, 43.6, 0.69, 0.78, edge)
    for q in [-1, 1]:
        box(21.18 * q, y, 7, 0.8, 0.82, 14.2, oak)
        beam((21 * q, y, 9.5), (16 * q, y, 14), 0.53, 0.55, oak)
        beam((21.2 * q, y, 14.5), (13.9 * q, y, 23.5), 0.63, 0.54, oak)
        beam((13.9 * q, y, 23.5), (0, y, 27.57), 0.54, 0.5, oak)
        beam((0, y, 14.1), (13.8 * q, y, 23.4), 0.39, 0.39, oak)
    box(0, y, 20.95, 0.59, 0.56, 13.6, oak)
finish("DiscoveryTimber", "Wood")
begin()
gambrel(47, 87.4, 14.17, 24.4, 28.66, 0.304, "534b46")
for y in [-21, 21]:
    box(0, y, 30.97, 4.02, 4.02, 5.8, "5b3020")
    for s in range(4):
        i = len(verts)
        box(0, -2.04, 31.46, 3.29, 0.1, 3.73, "271e18")
        for j in range(8):
            box(0, -2.13, 30.14 + j * 0.39, 3.19, 0.22, 0.235, "8a4c2c")
        for q in [-1, 1]:
            box(1.93 * q, -2, 31.35, 0.32, 0.43, 5.3, edge)
        place(i, 0, y, 0, s * pi / 2)
    box(0, y, 33.70, 4.8, 4.8, 0.42, edge)
    for j in range(3):
        a = [2.96, 1.51, 0.66, 0.16]
        h = [33.96, 34.65, 35.93, 37.04]
        add(
            [
                (q * a[k], y + r * a[k], h[k])
                for k in [j, j + 1]
                for q, r in [(-1, -1), (-1, 1), (1, 1), (1, -1)]
            ],
            [(0, 1, 2, 3), (4, 7, 6, 5)] + [(k, (k + 1) % 4, (k + 1) % 4 + 4, k + 4) for k in range(4)],
            "554839",
        )
    tube((0, y, 36.85), (0, y, 37.93), 0.135, iron)
for q in [-1, 1]:
    box(q * 23.52, 0, 13.98, 0.36, 87.72, 0.28, "352e28")
    for s in [-1, 1]:
        tube((q * 22.79, s * 41.62, 0.12), (q * 22.79, s * 41.62, 13.46), 0.17, "332b26")
        tube((q * 22.79, s * 41.62, 13.32), (q * 23.52, s * 41.62, 13.96), 0.17, "332b26")
finish("TwinCupolas", "Metal")
begin()
for y in [-15, 15]:
    box(-27.3, y, 4.46, 10.2, 16.8, 9.25, edge)
    for i in range(16):
        box(-32.47, y + (i - 7.5) * 1.04, 4.7, 0.23, 1.017, 9.6, pick(timber))
    for s in [-1, 1]:
        poly(
            [
                (-32.4, y + 8.4 * s, 8),
                (-22.1, y + 8.4 * s, 8),
                (-22.1, y + 8.4 * s, 12.2),
                (-32.4, y + 8.4 * s, 9.6),
            ],
            Y * (s * 0.19),
            oak,
        )
        for i in range(10):
            h = 9.4 + i * 0.275
            box(-31.9 + i * 1.025, y + 8.49 * s, h / 2, 1, 0.20, h, pick(timber))
    beam((-33.5, y, 9.92), (-22.24, y, 12.68), 0.37, 18, "523f34")
    for i in range(15):
        beam((-33.46, y + i * 1.22 - 8.54, 10.13), (-22.24, y + i * 1.22 - 8.54, 12.89), 0.14, 0.13, "796652")
    # Keep the two entrance doors on the inside and the six-light windows on the outside.
    hand = 1 if y > 0 else -1
    i = len(verts)
    win = -3 * hand
    entry = 3.25 * hand
    box(win, 0.13, 5.48, 4.68, 0.27, 4.05, edge)
    box(entry, 0.13, 4.46, 4.83, 0.28, 8.59, edge)
    window(win, 0, 5.48, 4.4, 3.8)
    door(entry, 0, 0.34, 4.53, 8.25)
    box(win, -0.14, 3.49, 4.92, 0.56, 0.16, oak)
    box(win, -0.09, 7.51, 4.88, 0.44, 0.16, oak)
    box(entry, -0.1, 0.145, 4.93, 0.98, 0.375, "594433")
    box(entry, -0.06, 8.72, 4.97, 0.4, 0.23, oak)
    place(i, -32.77, y, 0, -pi / 2)
    i = len(verts)
    door(-2.46, 0, 0.25, 4.17, 8.35)
    window(2.33, 0, 5.12, 3.16, 3.03)
    place(i, -27.26, y + 8.7, 0, pi)
    # Continuous fascia seats under the sheet metal. Corner boards return into the side cladding.
    box(-33.31, y, 9.61, 0.4, 18, 0.42, "40291d")
    box(-32.51, y, 9.5, 0.47, 17.17, 0.50, edge)
    for s in [-1, 1]:
        box(-32.48, y + s * 8.374, 4.61, 0.42, 0.43, 9.56, edge)
        beam((-33.44, y + s * 8.86, 9.69), (-22.26, y + s * 8.86, 12.43), 0.29, 0.23, edge)
i = len(verts)
for x in [-6, 6]:
    door(x, 0, 0.2, 11.84, 10.16)
place(i, -22.41, 0, 0, -pi / 2)
finish("CoopAndLeanTo", "Wood")
begin()
# Counters, glass hatchery, nests and stalls
for s in [-1, 1]:
    for j in range(4):
        y = -29.4 + j * 19.6
        box(16 * s, y, 0.91, 9.81, 17.82, 1.85, pick(aged))
        for k in range(14):
            box(11 * s, y - 8.37 + k * 1.284, 1.06, 0.25, 1.25, 2.02, pick(timber))
        box(16 * s, y, 2.22, 10.45, 18, 0.4, "90683e")
        for k in range(6):
            box(16 * s, y - 7.4 + 2.96 * k, 2.51, 8.55, 2.82, 0.25, pick(["b69352", "be9c58", "ad8a4b"]))
        for k in [-1, 1]:
            box(16 * s, y + k * 8.76, 3.44, 10.1, 0.33, 2.2, edge)
        for k in [-8.75, 0, 8.75]:
            box(10.95 * s, y + k, 3.25, 0.31, 0.34, 2.3, edge)
        box(10.95 * s, y, 4.4, 0.42, 18, 0.32, oak)
        if j % 2:
            for k in [-5, 0, 5]:
                tube((16 * s, y + k, 7.4), (16 * s, y + k, 13.88), 0.074, iron)
                tube((16 * s, y + k, 6.51), (16 * s, y + k, 7.62), 1.47, "842920", 12, 0.38)
                tube((16 * s, y + k, 6.4), (16 * s, y + k, 6.54), 1.26, "ffc978", 12)
        else:
            box(20.96 * s, y, 7, 0.17, 14.32, 6, "34271d")
            for k in [-1, 1]:
                box(20.8 * s, y + k * 3.45, 7, 0.18, 6.19, 5, pick(["ba8843", "6c9077", "a6432c"]))
            for k in [-1, 1]:
                for m in range(3):
                    box(20.58 * s, y + k * 3.45, 6.68 + m * 0.84, 0.12, 3.91 if m == 2 else 5, 0.28, cream)
finish("Hatchery", "Wood")
