# Mill lane dairy. The long milking wing points up the lane, with a taller
# cross gable at its south end. All dimensions below are in farm-local studs.
def _bb_gable(yard):
    # Stone first storey, vertical boards above, and a recessed loft opening.
    clear = 8.4 if yard else 7.02
    for s in (-1, 1):
        box(s * (27 + clear) / 2, -0.21, 7.15, 27 - clear, 0.44, 0.42, 9)
    box(0, -0.18, 27, 53.5, 0.38, 0.32, 9)
    for i in range(-9, 10):
        x = i * 2.7
        top = 42.8 - abs(x) * 16 / 27
        low = 29.2 if abs(x) < 7 else 7.34
        if abs(x) < 2:
            low = 38.5
        box(x, -0.075, (low + top) / 2, 0.13, 0.19, top - low, 0)
    vent(35, 4.8)
    for s in (-1, 1):
        box(2.46 * s, -0.36, 35, 0.25, 0.35, 6.1, 9)
        box(0, -0.36, 35 + s * 2.95, 5.16, 0.35, 0.24, 9)
    row([-19, -11, 11, 19], 17, 2.65, 4.9)
    if yard:
        row([-21, -14, 14, 21], 4.1, 3.65, 2.65)
        door(0, 16, 13.4, 0, 0)
        door(0, 11.8, 9.4, 0, 0, 17.5)
        # Hood, hay trolley rail and brackets over the two sliding panels.
        box(0, -1.57, 28.5, 14, 3.48, 0.28, 2, M.Rotation(0.18, 3, "X"))
        box(0, -1.83, 27.8, 0.42, 4.03, 0.38, 3)
        for s in (-1, 1):
            rod((6.3 * s, 0, 25.6), (6.3 * s, -2.98, 28.1), 0.24, 9)
            box(s * 6.3, -1.37, 28.14, 0.22, 2.87, 0.2, 9, M.Rotation(0.18, 3, "X"))
            box(s * 4.5, -0.65, 13.77, 0.62, 0.52, 0.78, 3)
            box(s * 3.6, -0.65, 27.3, 0.52, 0.43, 0.68, 3)
    else:
        # Facing the livestock sheds.
        door(0, 13.2, 11.4, 7, 1)
        row([-20, -13, 13, 20], 4.12, 3, 2.36)
        door(0, 9, 8.8, 0, 0, 17)


def _bb_spout(x, y, h):
    # Bent spout from the overhanging eave to the wall and drain boot.
    s = 1 if x > 0 else -1
    rod((x + s * 1.17, y, h - 0.75), (x + s * 0.47, y, h - 1.8), 0.39, 11)
    cyl(x + s * 0.47, y, -0.26, 0.235, h - 1.3, 11, 8)
    cyl(x + s * 0.47, y, -0.28, 0.30, 1.61, 3, 8)
    for z in [3.5, h - 3.1]:
        box(x + s * 0.36, y, z, 0.8, 0.65, 0.27, 3)


begin("BridgeBankBarn")
placeXY(69.5, 187, 90)
shell(54, 77, 27, 16, 0, 2, 7)
wall(180, 38.5, _bb_gable, True)
wall(0, 38.5, _bb_gable, False)
# South wall of the bank barn. Leave the silo conveyors clear above the
# short row of livestock windows.
wall(-90, 27, door, -16, 18.6, 14, 0, 0)
wall(-90, 27, door, 1.5, 4.5, 8.5, 7, 2)
wall(-90, 27, row, [-33, -28, -4.3, 8, 15, 22, 29, 35], 4.1, 2.85, 2.54)
wall(-90, 27, row, [-31, -24, -8, -1, 8, 25], 19.5, 3.05, 4.1)
wall(-90, 27, door, -16, 8.25, 7.75, 0, 0, 16.5)
for a, b in [(-38.5, -25.7), (-6.3, -1.15), (4.15, 38.5)]:
    box(-27.21, -(a + b) / 2, 7.16, 0.44, b - a, 0.38, 9)
for i in range(-13, 14):
    y = i * 2.76
    lo = 15 if 5.4 < y < 26 else 7.4
    box(-27.06, y, (lo + 26.8) / 2, 0.16, 0.125, 26.8 - lo, 0)
# A lower roof butts into the north face from x=36..76.
wall(90, 27, door, -22.5, 12, 10.5, 0, 1)
wall(90, 27, row, [-34, -12], 5, 3.3, 3.8)
wall(90, 27, row, [-34, -27, -20, -13], 18.6, 3, 4.3)
for a, b in [(-38.5, -28.9), (-16.1, -7)]:
    box(27.21, (a + b) / 2, 7.16, 0.44, b - a, 0.38, 9)
for s in (-1, 1):
    box(s * 28.19, 0, 26.1, 0.48, 79.2, 0.4, 11)
    for y in [-36.5, 36.5]:
        _bb_spout(s * 27, y, 27)

placeXY(56, 264.5)
shell(40, 101.45, 15.5, 8.5, 0, 2, 3.1)
# Low rows of milk-house windows, apron doors and pale roof lights.
for s in (-1, 1):
    side = 90 * s
    wall(side, 20, row, [-45, -38, -31, -24, -17, -10, 10, 17, 24, 31, 38, 45], 6.8, 3.55, 3.13)
    wall(side, 20, door, 0, 10.6, 10.8, 0, 1)
    for y in (-28.15, 28.15):
        box(20.18 * s, y, 3.12, 0.42, 44.9, 0.32, 9)
    box(21.2 * s, 0, 14.77, 0.5, 103.6, 0.4, 11)
    for y in [-48, 48]:
        _bb_spout(20 * s, y, 15.5)
    a = s * math.atan2(8.5, 20)
    rot = M.Rotation(a, 3, "Y")
    for y in [-26, 1, 28]:
        xx = s * 6.8
        zz = 24 - 6.8 * 0.425
        for delta, w, d, t, m in [(0.46, 6, 3.4, 0.28, 11), (0.65, 5.38, 2.85, 0.14, 14)]:
            box(xx + sin(a) * delta, y, zz + cos(a) * delta, w, d, t, m, rot)
        box(xx + sin(a) * 0.75, y, zz + cos(a) * 0.75, 0.17, 2.88, 0.13, 11, rot)
wall(180, 50.725, door, 0, 14.3, 11.9, 0, 1)
wall(180, 50.725, row, [-13, 13], 6.8, 3.55, 3.13)
wall(180, 50.725, vent, 18, 3.6)
for y in [-36.2, 36.2]:
    # Ridge vents with a folded metal rain hood.
    box(0, y, 24.42, 1.9, 4.8, 1.03, 11)
    box(0, y, 25, 1.68, 4.4, 0.49, 3)
    box(0, y, 25.31, 2.25, 5.02, 0.26, 2)
finish()


def _bb_band(z, r, width, m):
    # Thin bands follow the shell facets, with no invisible internal end caps.
    pts = [
        (r * cos(i * pi / 12), r * sin(i * pi / 12), zz)
        for zz in [z - width / 2, z + width / 2]
        for i in range(24)
    ]
    add(pts, [(i, (i + 1) % 24, (i + 1) % 24 + 24, i + 24) for i in range(24)], m)


def _bb_silo(r, h, m):
    cyl(0, 0, -4, r + 0.45, 5.15, 12, 24)
    cyl(0, 0, 1.1, r, h - 1.1, m, 24)
    for z in range(3, h - 2, 4):
        _bb_band(z, r + 0.07, 0.145, 14 if m == 4 else 3)
    for z in [1.42, h * 0.34, h * 0.67, h - 1]:
        _bb_band(z, r + 0.13, 0.49, 11)
    # Rounded segmented zinc caps and a separate hatch.
    ring = [
        (h - 0.22, r + 0.19),
        (h + 0.42, r + 0.19),
        (h + 0.39 * r, 0.91 * r),
        (h + 0.67 * r, 0.69 * r),
        (h + 0.84 * r, 0.42 * r),
        (h + 0.9 * r, 0.18 * r),
    ]
    lathe(0, 0, ring, 11, 24)
    for i in range(0, 24, 2):
        a = i * pi / 12
        for (z0, r0), (z1, r1) in zip(ring[1:], ring[2:]):
            rod((r0 * cos(a), r0 * sin(a), z0), (r1 * cos(a), r1 * sin(a), z1), 0.116, 14)
    cyl(0, 0, h + 0.9 * r - 0.1, r * 0.21, 0.46, 3, 16)
    cyl(0, 0, h + 0.9 * r + 0.30, r * 0.235, 0.22, 11, 16)
    # Ladder and stand-off brackets looking toward the entrance drive.
    for s in (-1, 1):
        box(s * 0.89, -r - 0.48, h / 2 + 0.8, 0.18, 0.22, h + 0.76, 11)
    for z in range(2, h + 1, 2):
        box(0, -r - 0.49, z, 1.87, 0.22, 0.17, 11)
    for z in range(4, h, 9):
        for s in (-1, 1):
            box(0.89 * s, -r - 0.24, z, 0.27, 0.94, 0.3, 3)
    # Side fill pipe curves in over the lip of the cap.
    px, py = -(r + 0.67) * 0.707, -(r + 0.67) * 0.707
    cyl(px, py, 0.23, 0.47, h + 0.72, 14, 10)
    for z in range(5, h, 10):
        rod((px * 0.83, py * 0.83, z), (px * 1.05, py * 1.05, z), 0.38, 3)
        cyl(px, py, z - 0.19, 0.56, 0.38, 11, 10)
    rod((px, py, h + 0.65), (px * 0.67, py * 0.67, h + 0.73 * r), 0.82, 14)
    rod((px * 0.67, py * 0.67, h + 0.73 * r), (px * 0.27, py * 0.27, h + 0.85 * r), 0.82, 14)


begin("BridgeTowers")
for x, y, r, h, m, xout in [
    (88, 143, 7.1, 60, 4, 88),
    (103.6, 141, 6.86, 62, 5, 99),
    (119.4, 139.5, 6.74, 58, 4, 105.5),
]:
    placeXY(x, y)
    _bb_silo(r, h, m)
    # Enclosed conveyor to the south wall, tucked below the gutter line.
    a = (0, r - 0.6, 23.5)
    b = (xout - x, 160.5 - y, 16.4)
    rod(a, b, 1.62, 14)
    rod((0, r - 0.6, 22.25), (xout - x, 160.5 - y, 15.15), 0.35, 3)
    for t in (0.08, 0.39, 0.69, 0.93):
        c = V(a).lerp(V(b), t)
        rod(c - V((0, 0, 1.4)), c, 0.26, 3)
finish()
