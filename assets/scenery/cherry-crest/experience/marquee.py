begin()


def tension(x, y):
    r = max(0, 1 - abs(x) / 30)
    q = max(0, 1 - max(0, abs(y) - 17.5) / 17.5)
    t = max(0, 1 - math.hypot(x / 30, (abs(y) - 17.5) / 17.5))
    return (
        10.75
        + 9.3 * (r * q) ** 1.50
        + 6.77 * t**2.3
        - 0.31 * (sin(pi * x / 10) ** 2 * (1 - q) + sin(pi * y / 8.75) ** 2 * (1 - r))
    )


def sheet(nx, ny, w, L, fun, col):
    vs = []
    fs = []
    N = (nx + 1) * (ny + 1)
    for t in [0, -0.117]:
        for i in range(nx + 1):
            for j in range(ny + 1):
                x = w * (i / nx - 0.5)
                y = L * (j / ny - 0.5)
                vs.append((x, y, fun(x, y) + t))
                k = len(vs) - 1
                if i and j:
                    fs.append((k - ny - 2, k - 1, k, k - ny - 1))
    for k in [0, nx * (ny + 1)]:
        for j in range(ny):
            fs.append((k + j, k + j + 1, k + j + 1 + N, k + j + N))
    for k in [0, ny]:
        for i in range(nx):
            j = k + i * (ny + 1)
            fs.append((j, j + ny + 1, j + ny + 1 + N, j + N))
    add(vs, fs, col)


sheet(30, 32, 60, 70, tension, "eee9dc")
points = (
    [(-30 + 10 * i, -35) for i in range(6)]
    + [(30, -35 + 8.75 * i) for i in range(8)]
    + [(30 - 10 * i, 35) for i in range(6)]
    + [(-30, 35 - 8.75 * i) for i in range(8)]
)
for (x, y), (u, v) in zip(points, points[1:] + points[:1]):
    for j in range(4):
        x1 = x + j * (u - x) / 4
        y1 = y + j * (v - y) / 4
        x2 = x1 + (u - x) / 4
        y2 = y1 + (v - y) / 4
        beam((x1, y1, tension(x1, y1) - 0.28), (x2, y2, tension(x2, y2) - 0.28), 0.69, 0.155, "ddd6c6", Z)
    if abs(x) == 30 and abs(y) == 35:
        for j in range(15):

            def xy(t):
                a = x * t / 15
                b = y * (0.5 + t / 30)
                return (a, b, tension(a, b) + 0.03)

            tube(xy(j), xy(j + 1), 0.075, "f6efe0", 5)
finish("SailclothPeaks", "Fabric")
begin()
for y in [-17.5, 17.5]:
    tube((0, y, -0.62), (0, y, 27.16), 0.255, "ab926a", 10)
    oval(0, y, 27.04, 0.76, 0.76, 0.75, "8c7656")
for x, y in points:
    tube((x, y, -1.1), (x, y, 10.86), 0.145, "e6decb", 8)
    tube((x, y, -0.55), (x, y, 0.7), 0.222, "867969", 8)
    if (abs(y) == 35 and abs(x) > 10) or (abs(x) == 30 and abs(y) > 10):
        u = x + 4 * x / 30 if abs(x) == 30 else x
        v = y + 4 * y / 35 if abs(y) == 35 else y
        tube((x, y, 10.35), (u, v, 0.21), 0.071, "dacbad", 5)
        tube((u, v, -0.3), (u, v, 0.69), 0.096, edge, 6)
finish("MarqueeRig", "Metal")
begin()
# Low, raked banks of split seating, central access aisle.
for s in [-1, 1]:
    for i in range(9):
        y = i * 3 - 12
        z = 1.34 + i * 0.53
        for t in [-1, 1]:
            box(13.4 * s, y + 0.42 * t, z, 20.36, 0.82, 0.31, pick(timber))
        box(13.4 * s, y - 1.26, z - 0.94, 20.21, 0.71, 0.24, aged[3])
        for x in [-8, 0, 8]:
            box(13.4 * s + x, y, z / 2 - 0.42, 0.39, 0.62, z + 0.69, edge)
            box(13.4 * s + x, y, z - 0.29, 0.41, 1.8, 0.28, oak)
    for x in [-8, 0, 8]:
        beam((13.4 * s + x, -13, 0.33), (13.4 * s + x, 13, 4.89), 0.4, 0.45, aged[1], X)
finish("TimberBleachers", "Wood")
begin()
sheet(16, 12, 49, 33, lambda x, y: 13.6 + 2.9 * (x / 24.5) ** 2 + 1.65 * (y / 16.5) ** 2, "353536")
for q in [-1, 1]:
    for s in [-1, 1]:
        tube((q * 24.5, s * 16.5, -1.2), (q * 24.5, s * 16.5, 18.6), 0.25, "60432f")
        tube((q * 24.5, s * 16.5, 18.11), (q * 26.2, s * 18, 0.31), 0.065, "433e38")
finish("ShadeSail", "Fabric")
