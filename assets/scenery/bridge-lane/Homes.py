# House court by the bridge. Origin and axes shared with the farmyard.
begin("BridgeHomesteads")


def home_stack(x, y, top):
    box(x, y, top / 2 - 1, 2.15, 2.9, top + 2, 12)
    box(x, y, top - 0.68, 2.42, 3.18, 0.55, 5)
    box(x, y, top - 0.15, 2.65, 3.41, 0.32, 3)
    for dy in [-0.63, 0.63]:
        box(x, y + dy, top + 0.31, 0.88, 0.88, 0.64, 10)
        box(x, y + dy, top + 0.64, 0.68, 0.68, 0.04, 15)


def home_porch(span, depth, run, opening=0):
    # Roof pitches away from the house, leaving the upper windows clear.
    angle = math.atan2(1.92, depth)
    pitch = M.Rotation(angle, 3, "X")
    box(0, -depth * 0.5, 10.42, span + 1.45, (depth + 1.8) / cos(angle), 0.38, 3, pitch)
    box(0, -depth - 0.84, 9.11, span + 1.55, 0.34, 0.5, 9)
    box(0, -depth / 2, 1.62, span, depth, 0.53, 5)
    box(0, -depth / 2, -0.62, span - 0.32, depth - 0.32, 4, 12)
    for s in [-1, 1]:
        box(s * (span / 2 + 0.66), -depth / 2, 10.27, 0.28, (depth + 1.84) / cos(angle), 0.48, 9, pitch)
        box(s * (span / 2 - 0.29), -depth / 2, 4.52, 0.27, depth, 0.29, 9)
        for i in range(1, 6):
            box(s * (span / 2 - 0.29), -depth * i / 6, 3.16, 0.17, 0.17, 2.63, 9)
    posts = [-span / 2 + 0.29] + run + [span / 2 - 0.29]
    for a in posts:
        box(a, -depth + 0.29, 5.58, 0.48, 0.48, 7.46, 9)
        box(a, -depth + 0.29, 2.61, 0.71, 0.71, 1.47, 9)
        box(a, -depth + 0.29, 8.67, 0.89, 0.89, 0.53, 9)
    for i, (a, b) in enumerate(zip(posts, posts[1:])):
        if i == opening:
            for j in range(4):
                box((a + b) / 2, -depth - 0.56 - 1.11 * j, 0.82 - j * 0.24, b - a, 1.16, 1.95 - j * 0.48, 5)
        else:
            for z in [2.12, 4.52]:
                box((a + b) / 2, -depth + 0.29, z, b - a, 0.26, 0.25, 9)
            count = round((b - a) / 1.03)
            for j in range(1, count):
                box(a + j * (b - a) / count, -depth + 0.29, 3.24, 0.16, 0.16, 2.4, 9)


def home_sidelights(x):
    door(x, 3.93, 7.12, 7, 2, 1.86)
    for s in [-1, 1]:
        box(x + s * 2.8, -0.23, 6.21, 1.23, 0.42, 5.88, 9)
        box(x + s * 2.8, -0.47, 6.21, 0.83, 0.09, 5.52, 8)
        box(x + s * 2.8, -0.56, 6.19, 0.88, 0.12, 0.14, 9)


# Two-storey white farmhouse with a lower back kitchen and stone flue.
placeXY(-47.5, 258.5, 90)
shell(37, 39, 20.9, 10.3, 0, 3, 1.72)
wall(-90, 18.5, home_porch, 37, 6.65, [-10.7, -3.3, 3.3, 10.7], 2)
wall(-90, 18.5, home_sidelights, 0)
wall(-90, 18.5, row, [-14.3, -7, 7, 14.3], 5.78, 3.15, 4.92, True)
wall(-90, 18.5, row, [-14.3, -7, 0, 7, 14.3], 15.68, 3.15, 5.16, True)
for side in [0, 180]:
    for z in [5.72, 15.68]:
        wall(side, 19.5, row, [-10.8, 10.8], z, 3.49, 5.1, True)
    wall(side, 19.5, vent, 24.48, 2.82)
wall(0, 19.5, window, 0, 15.68, 4.68, 5.1)
home_stack(0, 19.98, 33.28)
for s in [-1, 1]:
    cyl(-19.23, s * 19.41, -1, 0.18, 21.35, 9, 8)
    rod((-19.23, s * 19.41, 0.66), (-20.36, s * 19.41, 0.15), 0.31, 9)
placeXY(-46.6, 286)
shell(34, 20, 15.92, 8.79, 0, 4, 1.45)
wall(180, 10, row, [-11, -3.68, 3.68, 11], 6.35, 3.46, 5.04, True)
wall(180, 10, window, 0, 18.25, 3.33, 4.34)
wall(-90, 17, row, [-4.31, 4.31], 6.35, 3.63, 5.04)
wall(90, 17, door, -3.55, 3.97, 7.8, 6, 2, 0.61)
wall(90, 17, window, 4.4, 6.35, 3.59, 5.04)
box(17.76, -3.55, 0.27, 1.86, 6, 0.64, 5)
cyl(3.65, 4.35, 20.1, 0.49, 5.6, 11, 10)
cyl(3.65, 4.35, 25.51, 0.7, 0.25, 3, 10)

# The garden house has a lower long west range, an intersecting high
# ridge at the east end and a small one-storey extension toward the plots.
placeXY(-130, 201)
shell(30, 38, 21.35, 10.32, 0, 3, 1.62)
wall(180, 19, home_porch, 25, 5.65, [-3.15, 3.15], 1)
wall(180, 19, home_sidelights, 0)
wall(180, 19, row, [-8, 8], 5.51, 3.42, 4.9, True)
wall(180, 19, row, [-8, 0, 8], 15.7, 3.42, 5.05, True)
wall(180, 19, window, 0, 25.08, 3.48, 3.89)
wall(0, 19, window, -10.45, 6.35, 3.51, 4.93)
wall(0, 19, row, [-10.45, -1.2, 10.9], 17.39, 3.42, 4.28)
wall(0, 19, vent, 25.08, 2.62)
for z in [5.6, 15.7]:
    wall(90, 15, row, [-12.42, -4.14, 4.14, 12.42], z, 3.46, 5.05, True)
wall(-90, 15, window, 11.51, 6.12, 3.12, 4.64)
wall(-90, 15, window, 11.51, 15.71, 3.12, 4.89)
placeXY(-126, 173.5)
shell(20, 19, 9.93, 5.43, 0, 14, 1.4)
wall(0, 9.5, row, [-4, 4], 5.73, 3.41, 4.5, True)
wall(90, 10, row, [-4.7, 3.67], 5.73, 3.41, 4.5)
wall(-90, 10, door, 2, 3.76, 7.81, 7, 2, 0.45)
box(-10.88, -2, 0.19, 2.03, 5.12, 0.52, 5)

placeXY(-166.5, 211.5, 90)
shell(27, 47, 16.42, 9.33, 0, 4, 1.42)
wall(-90, 13.5, row, [-18.6, -9.3, 0, 9.3, 18.6], 6.36, 3.55, 5.09, True)
wall(90, 13.5, row, [-17.55, -8.63, 8.63, 17.55], 6.23, 3.5, 5.33, True)
wall(90, 13.5, door, 0, 4.53, 8, 7, 2, 0.55)
box(14.32, 0, 0.21, 2.16, 6.2, 0.68, 5)
wall(180, 23.5, row, [-7.8, 7.8], 6.17, 3.71, 5.23, True)
wall(180, 23.5, row, [-7.8, 7.8], 16.78, 3.43, 4.64)
home_stack(0, 23.67, 28.08)
for y in [-10, 10]:
    cyl(2.33, y, 23, 0.43, 3.65, 11, 10)
    cyl(2.33, y, 26.64, 0.63, 0.23, 3, 10)

# Detached carriage garage opening onto the lane between the houses.
placeXY(-139, 265.5)
shell(44, 37, 13.42, 10.92, 0, 3, 1)
for x in [-13.65, 0, 13.65]:
    wall(0, 18.5, door, x, 11.54, 10.66, 9, 1, 0.05)
    for s in [-1, 1]:
        box(x + s * 2.02, -19.2, 3.82, 0.48, 0.24, 0.19, 15)
for x in [-6.83, 6.83]:
    box(x, -18.82, 10.37, 0.55, 0.55, 1.26, 15)
    box(x, -19.07, 10.36, 0.42, 0.23, 0.73, 9)
wall(0, 18.5, vent, 17.93, 3.19)
wall(180, 18.5, vent, 17.93, 3.19)
wall(180, 18.5, row, [-14, 0, 14], 6.45, 3.78, 4.52)
wall(-90, 22, row, [-10, 0, 10], 6.45, 3.41, 4.52)
wall(90, 22, row, [0, 11], 6.45, 3.41, 4.52)
wall(90, 22, door, -11, 4.01, 8.1, 7, 2, 0.13)
finish()
