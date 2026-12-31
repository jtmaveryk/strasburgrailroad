from pathlib import Path

exec(Path(__file__).with_name("atlas.py").read_text().split("def save(")[0])
random.seed(175)
np.random.seed(195)


def grain(x, y, ang, scale, fac):
    # spikelets alternate along a gently bowed rachis
    side = 1 if ang > 0.0 else -1
    tone = np.array(random.choice([[238, 195, 109], [236, 185, 85], [229, 184, 96], [244, 203, 131]])) * fac
    for k in range(13):
        s = (-1) ** k
        t = k / 13
        a = ang + t * 0.29 * side
        ux, uy = sin(a), cos(a)
        w = (1.0 - 0.42 * t**2) * scale
        dx = ux * 10 * w + uy * 4 * s * w
        dy = uy * 10 * w - ux * 4 * s * w
        if k % 2 == 0 or k > 7:
            l = U(14, 28) * w
            line(x + dx * 0.73, y + dy * 0.73, l * ux + uy * 5 * s, l * uy - ux * 5 * s, 0.73, tone * 1.08, 3)
        line(x, y, 4.5 * scale * ux, 4.5 * scale * uy, 1.5 * w, tone * 0.75)
        blade(
            (x - uy * s * w, y + ux * s * w),
            (x + dx * 0.57 + uy * s * w, y + dy * 0.57 - ux * s * w),
            (x + dx, y + dy),
            2.92 * w,
            tone * U(0.83, 1.13),
            2,
            0.72,
            5,
        )
        x += ux * 3.62 * scale
        y += uy * 3.62 * scale


def straw(x, to, h, fac, sg, cluster=False, hashead=True):
    drift = to - x
    a = drift / h + U(-0.1, 0.19) + sg
    b = U(16, 46)
    knee = x + 0.4 * drift - b * a
    color = np.array(random.choice([[195, 152, 76], [187, 151, 86], [212, 177, 102], [176, 144, 72]])) * fac
    blade((x, -2), (knee, h * 0.73), (to, h), U(1.3, 2.4), color, 1, 0.73, 10)
    for t in (U(0.16, 0.36), U(0.45, 0.65)):
        r = 1 - t
        X = x * r * r + 2 * knee * r * t + to * t * t
        Y = h * (1.46 * t * r + t * t)
        d = U(17, 42) * random.choice([-1, 1]) if cluster else U(-95, 95)
        blade(
            (X, Y),
            (X + d * 0.61, Y + U(60, 94)),
            (X + d, Y + U(-5, 78)),
            U(2.6, 5.5),
            color * U(0.77, 1.05),
            0,
            0.78,
            8,
        )
        line(X - 1, Y, 2, 3, 2.6, color * 0.83)
    if hashead:
        grain(to, h, a, U(0.81, 1.15), fac)


def wheat():
    global A
    init(2048, 512)
    state = random.getstate()
    for j in range(860):
        x = U(0, W)
        h = U(182, 342)
        blade(
            (x, -4),
            (x + U(-28, 28), h * 0.6),
            (x + U(-80, 80), h),
            U(1.5, 3.1),
            np.array([175, 133, 65]) * U(0.66, 1.19),
            1,
            0.83,
            7,
        )
    random.setstate(state)
    for j in range(272):
        x = U(0, W)
        straw(
            x,
            x + U(-76, 81),
            U(319, 399) + 14 * sin(x * 0.02),
            U(0.78, 1.05),
            U(-0.33, 0.26) + 0.19 * cos(x * 0.01),
        )
    back = A
    init(2048, 512)
    for i in range(8):
        x = i * 256 + 128
        # vary the number and angle of leading seed heads in each group
        for j in range(8):
            straw(x + U(-39, 39), x + U(-72, 72), U(198, 324), U(0.78, 1.03), 0.25, True, False)
        n = [8, 11, 7, 12, 8, 9, 10, 7][i]
        for j in random.sample(range(n), n):
            u = (j + U(0.24, 0.76)) / n - 0.5
            straw(
                x + u * 90 + U(-23, 23),
                x + u * 174,
                U(363, 423) - 24 * abs(u),
                U(0.89, 1.1),
                u * 0.55 + 0.32 * cos(i * 7) + U(-0.15, 0.17),
                True,
            )
    A = np.concatenate((back, A))


def finish(name):
    Y, X = np.mgrid[0:1024, 0:2048].astype("f")
    s = (Y % 512) / 512
    corn = name == "CornEdge"
    k = (0.56 + 0.49 * np.minimum(1.0, s * 1.29)) if corn else (0.59 + 0.52 * np.minimum(1.0, s * 1.28))
    val = k * (1 + 0.05 * np.cos(X * 0.02 + Y * 0.01) + 0.035 * np.cos(X * 0.006))
    rgb = A[:, :, :3] * val[:, :, None] * (
        [0.93, 0.94, 0.97] if corn else [0.99, 0.99, 0.99]
    ) + np.random.normal(0, 2.9, (1024, 2048, 1))
    fill = A[:, :, 3] > 0
    for j in range(6):
        for axis, step in [(0, 1), (0, -1), (1, 1), (1, -1)]:
            take = np.roll(fill, step, axis) & ~fill
            rgb[take] = np.roll(rgb, step, axis)[take]
            fill |= take
    rgb[~fill] = (66, 88, 36) if corn else (182, 144, 76)
    normal = A[:, :, 5:] + np.random.normal(0, 0.018, (1024, 2048, 2))
    png("E_" + name + "_Color", np.dstack((rgb, A[:, :, 3])))
    png(
        "E_" + name + "_Normal",
        127.5 + 127.5 * np.dstack((normal, np.sqrt(np.maximum(0.01, 1 - (normal**2).sum(2))))),
    )
    png("E_" + name + "_Roughness", A[:, :, 4:5] * 255)
    print(name, flush=True)


wheat()
finish("WheatEdge")


def cornfield():
    global A
    for band in [0, 1]:
        init(2048, 512)
        if not band:
            state = random.getstate()
            for j in range(78):
                x = U(0, W)
                line(x, 0, U(-43, 43), U(130, 265), U(3, 6), np.array([81, 102, 38]) * U(0.63, 1.12))
                for k in range(3):
                    v = U(25, 118)
                    d = U(-112, 123)
                    blade(
                        (x, v),
                        (x + d * 0.55, v + U(52, 111)),
                        (x + d, v + U(-47, 58)),
                        U(8, 14),
                        np.array([80, 110, 38]) * U(0.59, 1.16),
                        n=20,
                    )
            random.setstate(state)
        for j in range(6 if band else 16):
            x = j * 288 + 144 if band else j * 128 + U(-36, 36)
            h = U(393, 430) if band else U(372, 445)
            lean = 0 if band else U(-43, 42)
            f = U(0.87, 1.12)
            line(x, -2, lean, h + 2, 5, [121, 139, 56])
            for k in range(11):
                t = 0.178 + 0.064 * k
                u = x + t * lean
                v = h * t
                sg = (-1) ** (k + j)
                reach = (U(77, 127) if band else U(67, 178)) * (1 - 0.35 * (k / 10) ** 3)
                c = (
                    np.array(
                        random.choice(
                            [(92, 123, 47), (80, 112, 39), (102, 135, 45), (68, 101, 45), (105, 134, 53)]
                        )
                    )
                    * f
                    * (0.81 + t * 0.3)
                )
                if k < 2 and random.random() < 0.33:
                    c = np.array([138, 124, 52])
                # One continuous curled, twisting ribbon. Tips of lower leaves stay off the lane.
                b0 = U(38, 115)
                slope = U(-80, 33) + 140 * t**5
                if k < 2:
                    slope = U(-46, 20)
                blade(
                    (u, v),
                    (u + sg * reach * U(0.1, 0.96), v + b0),
                    (u + sg * reach, v + slope),
                    U(7.5, 14.5),
                    c,
                    n=32,
                )
                if k == 5 and j % 3 != 2:
                    line(u, v, sg * 21, 59, 11, [114, 136, 41], 2)
                    for silk in range(5):
                        line(u + sg * 20 + U(-3, 3), v + 50, sg * U(4, 15), U(8, 17), 1.4, [149, 92, 45], 3)
            if not band or j != 5:
                for k in range(-4, 5):
                    line(
                        x + lean,
                        h - 17,
                        U(3.1, 9) * k,
                        (1 - abs(k) * 0.137) * U(45, 76),
                        U(1.25, 2.45),
                        [195, 164, 84],
                        3,
                    )
        if not band:
            back = A
    y, x = np.mgrid[0:512, 0:320]
    s = (x - 160) / 149
    t = y / 512
    f = (0.75 + 0.30 * np.sin(2.8 * t)) * (
        1 + 0.07 * s + 0.04 * np.cos(s * 59) + 0.038 * np.sin(s * 12 + t * 5) + 0.39 * np.exp(-abs(s) * 25)
    )
    A[:, 1728:, :3] = f[:, :, None] * [93, 126, 44]
    A[:, 1728:, 3] = 255
    A[:, 1728:, 4] = 0.64
    A[:, 1728:, 5] = 0.35 * np.tanh(12 * s) + 0.085 * np.sin(s * 55)
    A = np.concatenate((back, A))


cornfield()
finish("CornEdge")
# Wind bands in the wheat, staggered highlights and paired tramlines with soft shoulders
init(1024, 1280, [125, 95, 50])
for i in range(21900):
    x = U(0, 1024)
    y = U(0, 1024)
    gust = sin(x * 0.019 + y * 0.012 + 0.52 * cos(y * 0.022)) + 0.53 * cos(y * 0.033 - x * 0.015)
    a = 0.58 + 0.47 * gust + U(-0.69, 0.69)
    r = U(5, 23)
    dx = r * sin(a)
    dy = r * cos(a)
    c = np.array([199, 163, 94]) * U(0.68, 1.21)
    w = U(0.9, 2.8)
    for v in [y + 128] + ([y + 128 - 1024] if y > 990 else [y + 128 + 1024] if y < 34 else []):
        blade((x, v), (x + dx * 0.4, v + dy * 0.61), (x + dx, v + dy), w, c, 2, 0.84, 3)
A = A[128:1152]
X, Y = np.meshgrid(np.arange(1024), np.arange(1024))
drift = 1.6 * np.sin(Y * 2 * pi / 1024) + 1.15 * np.sin(Y * 6 * pi / 1024)
dist = abs(X - 512 - drift) - 40
tram = (
    1
    - 0.24 * np.exp(-((dist / 6.5) ** 2))
    - 0.055 * np.exp(-((dist / 16) ** 2))
    + 0.052 * np.exp(-(((abs(dist) - 12) / 3.8) ** 2))
)
hues = (
    1
    + 0.041 * np.sin((X * 2 + Y) * 2 * pi / 1024)
    + 0.036 * np.sin((X - Y * 3) * 2 * pi / 1024)
    + 0.044 * np.cos((X * 3 - Y * 2) * 2 * pi / 1024 + 0.67 * np.sin(Y * 8 * pi / 1024))
)
rgb = A[:, :, :3] * (tram * hues)[:, :, None] + np.random.normal(0, 3.3, (1024, 1024, 1))
png("E_WheatCrown_Color", rgb)
n = A[:, :, 5:] * 0.79 + np.random.normal(0, 0.036, (1024, 1024, 2))
n[:, :, 0] += -np.gradient(tram, axis=1) * 7
png("E_WheatCrown_Normal", 127.5 + 127.5 * np.dstack((n, np.sqrt(np.maximum(0.01, 1 - (n**2).sum(2))))))
png("E_WheatCrown_Roughness", (A[:, :, 4:5] * 255 + np.random.normal(0, 3, (1024, 1024, 1))))
