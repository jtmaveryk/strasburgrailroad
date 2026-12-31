begin()
# Open bow wagon on dished spoked wheels, with tongue and bolster.
for s in [-1, 1]:
    y = s * 5.6
    r = 2.02 if s < 0 else 2.46
    tube((-5.2, y, r), (5.2, y, r), 0.23, iron)
    box(0, y, (r + 3.4) / 2, 6.6, 0.92, 3.4 - r, edge)
    for q in [-1, 1]:
        x = q * 4.69
        tube((x - 0.59, y, r), (x + 0.59, y, r), 0.46, "622a1e", 10)
        tube((x - 0.62 * q, y, r), (x + 0.68 * q, y, r), 0.23, iron, 10)
        for j in range(24):
            a = j * pi / 12
            b = a + pi / 12

            def rim(angle, radius):
                return (x, y + radius * cos(angle), r + radius * sin(angle))

            beam(rim(a - 0.009, r - 0.15), rim(b + 0.009, r - 0.15), 0.27, 0.33, "713828", X)
            beam(rim(a - 0.009, r - 0.025), rim(b + 0.009, r - 0.025), 0.082, 0.36, iron, X)
            if j % 2 == 0:
                beam((x, y, r), rim(a, r - 0.2), 0.14, 0.21, "7b3826", X)
for j in range(19):
    box(0, (j - 9) * 0.84, 3.65, 8.38, 0.82, 0.34, "754735")
for s in [-1, 1]:
    box(s * 2.46, 0, 3.29, 0.42, 16.5, 0.54, "783628")
    for j in range(5):
        box(4.03 * s, 0, 4.02 + j * 0.52, 0.32, 16, 0.496, pick(["4b595a", "616957", "4d5c56", "5d6e64"]))
    for y in [-7.55, -3.8, 0, 3.8, 7.55]:
        box(4.23 * s, y, 4.97, 0.22, 0.21, 3.04, edge)
        for z in [3.76, 5.71]:
            tube((4.2 * s, y, z), (4.41 * s, y, z), 0.076, iron)
    for j in range(4):
        box(0, 7.92 * s, 4.0 + j * 0.52, 7.82, 0.24, 0.494, "536459")
for q in [-1, 1]:
    beam((q * 2.17, -5.9, 2.76), (0, -12.55, 0.68), 0.29, 0.31, aged[1], X)
tube((0, -12.1, 0.86), (0, -16.74, 0.26), 0.19, aged[0])
box(0, -16.74, 0.29, 2.26, 0.26, 0.31, iron)
finish("PioneerWheels", "Wood")
begin()
for i in range(6):
    y = i * 3.25 - 8.125
    for j in range(16):
        a = pi * j / 16
        b = a + pi / 16

        def arch(t, y, r=4.49):
            return (cos(t) * r, y, 6.03 + sin(t) * r * 1.14)

        beam(arch(a - 0.006, y), arch(b + 0.006, y), 0.14, 3.27, "ebe2cc" if j % 3 else "e7dbc2")
        beam(arch(a - 0.01, y, 4.5), arch(b + 0.01, y, 4.5), 0.28, 0.22, "cfc3a7")
    for t in [-1, 1]:
        box(4.47 * t, y, 5.89, 0.16, 3.27, 0.62, "d5cab3")
finish("WagonCanvas", "Fabric")
begin()
for q in [-1, 1]:
    poly(
        [(-4.47, q * 8.19, 3.75), (4.47, q * 8.19, 3.75)]
        + [(4.47 * cos(t * pi / 16), q * 8.19, 6.04 + 5 * sin(t * pi / 16)) for t in range(17)],
        Y * q * 0.16,
        "dfd7c0",
    )
    for i in range(5):
        box(q * 4.47, 0, 4.02 + 0.53 * i, 0.13, 16.53, 0.54, "ded5bd")
    box(q * 4.52, 0, 5.15, 0.14, 16.9, 1.26, "f2e9d5")
finish("FixinCover", "Fabric")
begin()
# Gingham table with an A-frame trestle.
for s in [-1, 1]:
    y = 4.23 * s
    for q in [-1, 1]:
        beam((q * 2.9, y, 0), (q * 1.4, y, 3.4), 0.45, 0.29, oak)
        box(q * 2.9, 0, 1.78, 1.35, 11.94, 0.23, pick(timber))
    box(0, y, 1.48, 6.72, 0.29, 0.39, edge)
    box(0, y, 3.19, 4.13, 0.3, 0.32, edge)
    beam((0, 0, 3.22), (0, y, 1.55), 0.28, 0.27, oak, X)
box(0, 0, 3.45, 4.25, 12, 0.29, oak)
box(0, 0, 3.63, 4.32, 12.15, 0.12, "eedbbf")
for i in range(6):
    box(-1.98 + i * 0.72, 0, 3.7, 0.36, 12.14, 0.038, "c66c60")
for j in range(17):
    box(0, -5.86 + j * 0.714, 3.722, 4.31, 0.35, 0.03, "b95246")
    for q in [-1, 1]:
        box(q * 2.16, -5.86 + j * 0.714, 3.44, 0.06, 0.354, 0.56, "bd4f44")
for q in [-1, 1]:
    box(q * 2.13, 0, 3.44, 0.051, 12.15, 0.56, "e4d0ad")
box(0, 0, 3.98, 0.86, 1.21, 0.52, "8d3024")
box(0, 0, 4.29, 0.75, 1.07, 0.105, cream)
finish("PicnicGingham", "Wood")
