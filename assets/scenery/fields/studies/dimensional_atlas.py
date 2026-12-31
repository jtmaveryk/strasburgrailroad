from pathlib import Path

src = Path(__file__).with_name("atlas.py").read_text()
exec(src[: src.index("def save(")])
base = {}


def save(n):
    base[n] = A.copy()


exec(src[src.index("init(2048,512)") : src.index("# Tile seamless")])
random.seed(8321)
for name in ("CornEdge", "WheatEdge"):
    init(2048, 512)
    corn = name.startswith("Corn")
    if corn:
        for j in range(6):
            u = j * 288 + 144
            h = U(394, 432)
            fac = U(0.83, 1.1)
            line(u, 1, 0, h, 5, [126, 148, 61])
            for k in range(11):
                v = h * (0.12 + 0.074 * k)
                sign = (-1) ** (k + j)
                d = U(60, 121) * sign * (1 - 0.38 * (k / 10) ** 3)
                color = (
                    np.array(
                        random.choice(
                            [(91, 128, 40), (96, 127, 31), (75, 108, 33), (111, 143, 49), (83, 121, 40)]
                        )
                    )
                    * fac
                )
                if k < 2:
                    color = np.array([132, 116, 50])
                blade(
                    (u, v),
                    (u + d * U(0.17, 0.88), v + U(53, 160)),
                    (u + d, v + U(-88, 29) + 104 * (k / 10) ** 4),
                    U(8.5, 15.5),
                    color,
                    n=28,
                )
            if j % 2 == 0:
                line(u, 176, 23, 74, 11, [124, 147, 41], 2)
                line(u + 21, 245, 5, 15, 4, [178, 112, 48], 3)
            if j != 5:
                for k in range(-4, 5):
                    line(
                        u,
                        h - 15,
                        U(3.4, 8) * k,
                        (1 - abs(k) * 0.143) * U(57, 80),
                        U(1.25, 2.8),
                        [187, 157, 82],
                        3,
                    )
        y, x = np.mgrid[0:512, 0:320]
        s = (x - 160) / 149
        t = y / 512
        f = (0.74 + 0.30 * np.sin(2.8 * t)) * (
            1
            + 0.09 * s
            + 0.034 * np.cos(s * 55)
            + 0.045 * np.sin(s * 12 + t * 5)
            + 0.48 * np.exp(-abs(s) * 25)
        )
        A[:, 1728:, :3] = f[:, :, None] * [96, 134, 41]
        A[:, 1728:, 3] = 255
        A[:, 1728:, 4] = 0.61
        A[:, 1728:, 5] = 0.35 * np.tanh(12 * s) + 0.085 * np.sin(s * 55)
    else:
        for j in range(8):
            x = j * 256 + 128
            for m in range(27):
                u = x + U(-45, 45)
                dx = U(-95, 95)
                ht = U(258, 435) - abs(dx) * 0.40
                f = U(0.68, 1.1)
                line(u, 0, x + dx - u, ht, 2.65, np.array([188, 144, 64]) * f)
                t = U(0.2, 0.69)
                p = u + (x + dx - u) * t
                v = ht * t
                d = U(-50, 50)
                blade(
                    (p, v),
                    (p + 0.4 * d, v + U(80, 150)),
                    (min(x + 110, max(x - 110, p + d)), v + U(40, 96)),
                    U(3, 6),
                    np.array([185, 143, 59]) * f,
                    n=10,
                )
                a = dx * 0.002 + U(-0.13, 0.19)
                p = x + dx
                line(p, ht, 56 * a, 54, 3.5, [174, 124, 53])
                for k in range(10):
                    b = k * 5
                    s = (-1) ** k
                    line(p + b * a, ht + b, s * 6 + 11 * a, 13, 4.4, np.array([228, 184, 94]) * f, 2)
                    if k > 4:
                        line(p + b * a, ht + b, s * 6 + 26 * a, 26, 0.9, [244, 193, 98])
    A = np.concatenate((base[name], A))
    Y, X = np.mgrid[0:1024, 0:2048]
    val = (0.56 + 0.51 * np.minimum(1.0, (Y % 512) / 380)) * (
        1 + 0.056 * np.cos(X * 0.02 + Y * 0.01) + 0.041 * np.cos(X * 0.006)
    )
    rgb = A[:, :, :3] * val[:, :, None] * (
        [0.92, 0.93, 0.97] if corn else [0.99, 0.96, 0.94]
    ) + np.random.normal(0, 2.7, (1024, 2048, 1))
    fill = A[:, :, 3] > 0
    for j in range(5):
        for axis, step in [(0, 1), (0, -1), (1, 1), (1, -1)]:
            take = np.roll(fill, step, axis) & ~fill
            rgb[take] = np.roll(rgb, step, axis)[take]
            fill |= take
    rgb[~fill] = (65, 84, 33) if corn else (159, 118, 48)
    normal = A[:, :, 5:] + np.random.normal(0, 0.021, (1024, 2048, 2))
    png("D_" + name + "_Color", np.dstack((rgb, A[:, :, 3])))
    png(
        "D_" + name + "_Normal",
        127.5 + 127.5 * np.dstack((normal, np.sqrt(np.maximum(0.01, 1 - (normal**2).sum(2))))),
    )
    png("D_" + name + "_Roughness", A[:, :, 4:5] * 255)
    print(name, flush=True)
