from pathlib import Path
import json
import math

print("AETHER: Building Eldora Castle")

AIR = 0
GRASS = 1
DIRT = 2
STONE = 3
WOOD = 4
LEAF = 5
GOLD = 6
WHITE = 7
BIRCH = 8
GREEN = 9
DARK = 10
PINE = 11

columns = {}

def put(x, y, z, block):
    x = int(x)
    y = int(y)
    z = int(z)

    if y < 0 or y > 33:
        return

    key = (x, z)

    if key not in columns:
        columns[key] = bytearray(34)

    columns[key][y] = block

def box(x1, y1, z1, x2, y2, z2, block):
    for x in range(x1, x2 + 1):
        for z in range(z1, z2 + 1):
            for y in range(y1, y2 + 1):
                put(x, y, z, block)

def floor(x1, z1, x2, z2, y, block):
    box(x1, y, z1, x2, y, z2, block)

def pillar(x, z, y1, y2, block):
    box(x, y1, z, x, y2, z, block)

def masonry(x, y, z):
    v = (x * 31 + y * 13 + z * 17) % 29

    if v == 0:
        return WHITE

    return STONE

def ring(cx, cz, radius, y, block):
    for x in range(-radius, radius + 1):
        for z in range(-radius, radius + 1):
            d = math.sqrt(x*x + z*z)

            if radius - 0.9 < d <= radius + 0.25:
                put(cx + x, y, cz + z, block)

def disk(cx, cz, radius, y, block):
    for x in range(-radius, radius + 1):
        for z in range(-radius, radius + 1):
            if x*x + z*z <= radius * radius:
                put(cx + x, y, cz + z, block)

def flag(x, z, y):
    pillar(x, z, y, y + 4, DARK)

    for dx in range(1, 6):
        for dy in range(3):
            if dx == 5 and dy == 1:
                continue

            material = PINE

            if dx == 1 or dy == 0:
                material = GOLD

            if dx == 3 and dy == 1:
                material = WHITE

            put(x + dx, y + 4 - dy, z, material)

def tower(cx, cz, height, radius, roof=True):
    disk(cx, cz, radius, 0, STONE)

    for y in range(1, height + 1):
        for x in range(-radius, radius + 1):
            for z in range(-radius, radius + 1):
                d = math.sqrt(x*x + z*z)

                if radius - 1.15 < d <= radius + 0.2:
                    material = masonry(cx + x, y, cz + z)

                    if y in (1, 2, height - 2, height):
                        material = WHITE

                    put(cx + x, y, cz + z, material)

    for y in range(5, height, 6):
        disk(cx, cz, radius - 1, y, WOOD)

        for side in (-1, 1):
            for h in range(y + 1, min(y + 4, height)):
                put(cx + radius * side, h, cz, AIR)
                put(cx, h, cz + radius * side, AIR)

    for dx in range(-1, 2):
        for y in range(1, 5):
            for side in (-1, 1):
                put(cx + dx, y, cz + radius * side, AIR)
                put(cx + dx, y, cz + (radius - 1) * side, AIR)

    disk(cx, cz, radius + 1, height, STONE)
    ring(cx, cz, radius + 1, height + 1, WHITE)

    for degree in range(0, 360, 30):
        a = math.radians(degree)
        x = round(math.cos(a) * (radius + 1))
        z = round(math.sin(a) * (radius + 1))

        put(cx + x, height + 2, cz + z, STONE)

    if roof:
        for i in range(radius + 3):
            r = max(0, radius + 1 - i)

            disk(cx, cz, r, height + 2 + i, DARK)

            if r > 0 and i % 2 == 0:
                ring(cx, cz, r, height + 2 + i, PINE)

        top = height + radius + 4
        put(cx, top, cz, GOLD)

        if top <= 29:
            flag(cx, cz, top)

def hall(x1, z1, x2, z2, height):
    floor(x1, z1, x2, z2, 0, WOOD)

    for y in range(1, height + 1):
        for x in range(x1, x2 + 1):
            for z in (z1, z2):
                wall = masonry(x, y, z)

                if (x - x1) % 5 == 0:
                    wall = WHITE

                if y in (1, height):
                    wall = DARK

                put(x, y, z, wall)

                if 3 <= y <= 5 and (x - x1) % 5 == 2:
                    put(x, y, z, AIR)

        for z in range(z1, z2 + 1):
            for x in (x1, x2):
                wall = masonry(x, y, z)

                if (z - z1) % 5 == 0:
                    wall = WHITE

                if y in (1, height):
                    wall = DARK

                put(x, y, z, wall)

                if 3 <= y <= 5 and (z - z1) % 5 == 2:
                    put(x, y, z, AIR)

    floor(x1 - 1, z1 - 1, x2 + 1, z2 + 1, height, DARK)

    width = x2 - x1

    for i in range(width // 2 + 1):
        left = x1 - 1 + i
        right = x2 + 1 - i
        roof_y = height + 1 + i

        if roof_y > 30:
            break

        for z in range(z1 - 1, z2 + 2):
            put(left, roof_y, z, DARK)
            put(right, roof_y, z, DARK)

            if i % 3 == 0:
                put(left, roof_y, z, PINE)
                put(right, roof_y, z, PINE)

        for x in range(left, right + 1):
            put(x, roof_y, z1, STONE)
            put(x, roof_y, z2, STONE)

    middle = (x1 + x2) // 2

    for x in range(middle - 1, middle + 2):
        for y in range(1, 5):
            put(x, y, z2, AIR)

    for z in range(z1 - 1, z2 + 2):
        put(middle, height + width // 2 + 2, z, GOLD)

def table(cx, cz, length):
    for z in range(cz, cz + length):
        put(cx, 2, z, WOOD)

        if z == cz or z == cz + length - 1:
            put(cx, 1, z, DARK)

        if z % 3 != 0:
            put(cx - 2, 1, z, BIRCH)
            put(cx + 2, 1, z, BIRCH)

        if z % 4 == 0:
            put(cx, 3, z, GOLD)

def bed(x, z):
    put(x, 1, z, PINE)
    put(x, 1, z + 1, PINE)
    put(x, 1, z + 2, WHITE)
    put(x, 2, z + 3, DARK)
    put(x, 1, z + 3, DARK)

def bookcase(x, z, length):
    for i in range(length):
        for y in range(1, 6):
            material = WOOD

            if y in (1, 3, 5):
                material = DARK
            elif i % 4 == 0:
                material = BIRCH
            elif i % 4 == 1:
                material = PINE
            elif i % 4 == 2:
                material = GOLD

            put(x, y, z + i, material)

def tree(x, z):
    pillar(x, z, 1, 5, WOOD)

    disk(x, z, 2, 4, LEAF)
    disk(x, z, 2, 5, LEAF)
    disk(x, z, 1, 6, GREEN)
    put(x, 7, z, LEAF)

def lamp(x, z):
    pillar(x, z, 1, 4, DARK)
    put(x, 5, z, GOLD)
    put(x, 6, z, WHITE)

def fountain(cx, cz):
    disk(cx, cz, 6, 0, WHITE)
    ring(cx, cz, 5, 1, STONE)
    ring(cx, cz, 4, 1, WHITE)
    disk(cx, cz, 3, 0, GOLD)

    disk(cx, cz, 2, 1, STONE)
    disk(cx, cz, 1, 2, WHITE)
    pillar(cx, cz, 3, 6, WHITE)
    disk(cx, cz, 2, 5, STONE)
    ring(cx, cz, 2, 6, WHITE)
    put(cx, 7, cz, GOLD)

def arch(cx, z, radius, height):
    for dx in range(-radius, radius + 1):
        h = height - int((abs(dx) / radius) ** 2 * 3)

        for y in range(1, h + 1):
            put(cx + dx, y, z, AIR)

        put(cx + dx, h + 1, z, WHITE)

    for side in (-1, 1):
        pillar(cx + (radius + 1) * side, z, 1, height, WHITE)

# FOUNDATION

for x in range(-42, 43):
    for z in range(-65, 66):
        block = GRASS

        if abs(x) >= 36 or abs(z) >= 59:
            block = STONE

        put(x, 0, z, block)

# CENTRAL ROADS

for x in range(-4, 5):
    for z in range(-54, 66):
        material = STONE

        if abs(x) == 4:
            material = WHITE

        if abs(x) == 3:
            material = GOLD

        put(x, 0, z, material)

for z in (0, 21, 45):
    for x in range(-35, 36):
        for dz in range(-2, 3):
            block = STONE

            if abs(dz) == 2:
                block = WHITE

            put(x, 0, z + dz, block)

# EXTERIOR WALLS

for side in (-1, 1):
    wx = side * 36

    for z in range(-58, 59):
        for y in range(1, 10):
            for dx in (-1, 0, 1):
                material = masonry(wx + dx, y, z)

                if y in (1, 8, 9):
                    material = WHITE

                put(wx + dx, y, z, material)

        put(wx + side, 10, z, STONE)

        if z % 4 < 2:
            put(wx + side, 11, z, STONE)

        if z % 8 == 0:
            pillar(wx - side, z, 1, 10, WHITE)

        if z % 5 == 0:
            for dx in (-1, 0, 1):
                put(wx + dx, 6, z, AIR)
                put(wx + dx, 7, z, AIR)

for side in (-1, 1):
    wz = side * 59

    for x in range(-36, 37):
        for y in range(1, 10):
            for dz in (-1, 0, 1):
                material = masonry(x, y, wz + dz)

                if y in (1, 8, 9):
                    material = WHITE

                put(x, y, wz + dz, material)

        put(x, 10, wz + side, STONE)

        if x % 4 < 2:
            put(x, 11, wz + side, STONE)

# WALL TOWERS

for x in (-35, 35):
    for z in (-57, -19, 19, 57):
        height = 17

        if abs(z) == 57:
            height = 20

        tower(x, z, height, 5)

# GATEHOUSE

for x in (-9, 9):
    tower(x, 57, 17, 5)

for z in range(54, 61):
    box(-8, 1, z, 8, 13, z, STONE)
    arch(0, z, 4, 8)

floor(-10, 53, 10, 61, 14, DARK)

for x in range(-9, 10):
    if x % 3 != 0:
        put(x, 15, 61, WHITE)
        put(x, 16, 61, STONE)

for x in (-6, 6):
    pillar(x, 61, 4, 12, PINE)
    put(x, 12, 61, GOLD)
    put(x, 8, 61, WHITE)

flag(0, 57, 15)

# ROYAL PALACE

hall(-15, -48, 15, -5, 13)

for x in (-15, 15):
    for z in (-47, -6):
        tower(x, z, 21, 4)

# PALACE ENTRANCE

for z in (-6, -5, -4):
    arch(0, z, 3, 7)

for x in (-7, 7):
    pillar(x, -4, 1, 11, WHITE)
    pillar(x, -3, 1, 10, STONE)

floor(-8, -4, 8, -2, 11, WHITE)

for x in range(-7, 8):
    if x % 3 == 0:
        put(x, 12, -2, GOLD)

# THRONE HALL FLOOR

for x in range(-13, 14):
    for z in range(-46, -6):
        block = WOOD

        if (x + z) % 2 == 0:
            block = BIRCH

        if abs(x) <= 2:
            block = PINE

        if abs(x) == 3:
            block = GOLD

        put(x, 0, z, block)

# ROYAL COLUMNS

for x in (-9, 9):
    for z in (-40, -32, -24, -16, -9):
        floor(x - 1, z - 1, x + 1, z + 1, 1, STONE)
        pillar(x, z, 2, 12, WHITE)
        floor(x - 1, z - 1, x + 1, z + 1, 12, GOLD)

# THRONE PLATFORM

floor(-6, -45, 6, -39, 1, WHITE)
floor(-5, -45, 5, -40, 2, GOLD)
floor(-4, -45, 4, -41, 3, WHITE)

box(-2, 4, -44, 2, 5, -42, DARK)
box(-2, 6, -44, 2, 9, -44, PINE)

pillar(-2, -44, 4, 10, GOLD)
pillar(2, -44, 4, 10, GOLD)

box(-2, 6, -43, -2, 6, -42, GOLD)
box(2, 6, -43, 2, 6, -42, GOLD)

put(0, 10, -44, GOLD)
put(0, 11, -44, WHITE)

# ROYAL BANNERS

for x in (-12, -6, 6, 12):
    for y in range(5, 12):
        put(x, y, -47, PINE)
        put(x + 1, y, -47, PINE)

    put(x, 8, -47, GOLD)
    put(x + 1, 8, -47, GOLD)

# BANQUET TABLES

for x in (-6, 6):
    table(x, -34, 18)

# CHANDELIERS

for z in (-35, -25, -15):
    pillar(0, z, 9, 12, DARK)

    for x in range(-2, 3):
        put(x, 8, z, GOLD)

    for dz in range(-2, 3):
        put(0, 8, z + dz, GOLD)

    for dx, dz in ((2, 0), (-2, 0), (0, 2), (0, -2)):
        put(dx, 9, z + dz, WHITE)

# LIBRARY

hall(-31, 7, -15, 39, 8)

for x in (-29, -25, -21, -17):
    bookcase(x, 10, 10)
    bookcase(x, 24, 9)

table(-23, 34, 3)

# BARRACKS

hall(15, 7, 31, 39, 8)

for x in (17, 21, 25, 29):
    for z in (10, 17, 24, 31):
        bed(x, z)

for z in (14, 21, 28, 35):
    put(19, 1, z, DARK)
    put(27, 1, z, DARK)

# SIDE GALLERIES

for side in (-1, 1):
    x = side * 22

    for z in range(-45, -3):
        for dx in range(-3, 4):
            put(x + dx, 0, z, STONE)
            put(x + dx, 7, z, DARK)

        if z % 5 == 0:
            pillar(x - 3, z, 1, 7, WHITE)
            pillar(x + 3, z, 1, 7, WHITE)

    for z in range(-43, -6, 7):
        lamp(x, z)

# CENTRAL COURTYARD

fountain(0, 21)

# GARDENS

for side in (-1, 1):
    for z in (5, 13, 30, 38, 48):
        x = side * 10
        tree(x, z)

    for z in range(4, 42):
        if 17 <= z <= 25:
            continue

        put(side * 13, 1, z, GREEN)

        if z % 4 == 0:
            put(side * 13, 2, z, LEAF)

    for z in (7, 16, 28, 40, 50):
        lamp(side * 6, z)

# WALL ACCESS STEPS

for side in (-1, 1):
    for i in range(10):
        for dx in range(3):
            x = side * (30 + dx)

            for y in range(1, i + 2):
                put(x, y, 43 + i, STONE)

    floor(
        30 if side == 1 else -36,
        52,
        36 if side == 1 else -30,
        54,
        9,
        STONE
    )

# ENTRANCE ROAD EXTENSION

for z in range(61, 66):
    for x in range(-5, 6):
        put(x, 0, z, WHITE if abs(x) == 5 else STONE)

# ENCODE BLUEPRINT

patterns = []
pattern_ids = {}

W = 85
D = 131

grid = []

for z in range(-65, 66):
    for x in range(-42, 43):
        raw = bytes(columns.get((x, z), bytearray(34)))
        encoded = raw.hex()

        if encoded not in pattern_ids:
            pattern_ids[encoded] = len(patterns)
            patterns.append(encoded)

        grid.append(pattern_ids[encoded])

script = '''extends RefCounted

const CX = 2
const CZ = -84
const BASE = 13
const HALF_X = 42
const HALF_Z = 65
const WIDTH = 85

static var decoded = []

'''

script += "const PATTERNS = " + json.dumps(patterns) + "\n\n"

script += "const GRID = [\n"

for i in range(0, len(grid), 85):
    script += "    " + ", ".join(
        str(v) for v in grid[i:i + 85]
    ) + ",\n"

script += "]\n\n"

script += '''
static func generate(world, key, data):
    var first_x = key.x * world.SIZE
    var first_z = key.y * world.SIZE

    if first_x > CX + HALF_X + 1:
        return data

    if first_x + world.SIZE < CX - HALF_X:
        return data

    if first_z > CZ + HALF_Z + 1:
        return data

    if first_z + world.SIZE < CZ - HALF_Z:
        return data

    if decoded.is_empty():
        for text in PATTERNS:
            decoded.append(text.hex_decode())

    for lx in range(-1, world.SIZE + 1):
        var wx = first_x + lx
        var rx = wx - CX

        if abs(rx) > HALF_X:
            continue

        for lz in range(-1, world.SIZE + 1):
            var wz = first_z + lz
            var rz = wz - CZ

            if abs(rz) > HALF_Z:
                continue

            var idx = (rz + HALF_Z) * WIDTH + rx + HALF_X
            var column = decoded[GRID[idx]]

            for y in range(1, world.HEIGHT):
                var block = 0

                if y < BASE - 2:
                    block = 3
                elif y < BASE:
                    block = 2
                elif y - BASE < column.size():
                    block = column[y - BASE]

                var pos = Vector3i(wx, y, wz)

                if world.edits.has(pos):
                    block = world.edits[pos]

                data[world.index_at(lx, y, lz)] = block

    return data
'''

Path("Castle.gd").write_text(script, encoding="utf-8")

print("ELDORA CASTLE GENERATED")
print("Blueprint columns:", len(grid))
print("Unique patterns:", len(patterns))
print("Castle location: X 2, Z -84")
