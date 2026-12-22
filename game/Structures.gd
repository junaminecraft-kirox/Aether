extends RefCounted

# Замки-данжи и деревни. Чертёж строится один раз и копируется в чанки.
const DEPTH = 6
const HEIGHT = 38
const KEEP = 255

const DIRT = 2
const GRASS = 1
const PLANKS = 12
const TABLE = 13
const FURNACE = 14
const LOG = 4
const LEAVES = 5
const BRICK = 20
const MOSS = 21
const DARK = 22
const GLASS = 23
const ROOF = 24
const CARPET = 25
const BOOKS = 26
const LANTERN = 27
const BARREL = 28
const CHEST = 29
const BARS = 30
const BED = 31
const BANNER = 32
const HAY = 33
const GOLD = 34
const COBBLE = 35
const CLOTH = 37
const WHEAT = 38

static var cache: Dictionary = {}


static func half_of(type: String) -> int:
    return 24 if type == "castle" else 30


static func blueprint(type: String) -> Dictionary:
    if not cache.has(type):
        var plan = new_plan(half_of(type))

        if type == "castle":
            build_castle(plan)
        else:
            build_village(plan)

        cache[type] = plan

    return cache[type]


static func new_plan(half: int) -> Dictionary:
    var size = half * 2 + 1
    var data = []
    data.resize(size * size * HEIGHT)
    data.fill(0)

    # Ниже пола остаётся природная земля.
    for i in range(size * size * DEPTH):
        data[i] = KEEP

    return {"half": half, "size": size, "data": data, "guards": []}


static func put(plan: Dictionary, x: int, y: int, z: int, id: int):
    var half = plan["half"]
    var size = plan["size"]

    if absi(x) > half or absi(z) > half or y < -DEPTH or y >= HEIGHT - DEPTH:
        return

    plan["data"][x + half + size * (z + half + size * (y + DEPTH))] = id


static func fill(plan: Dictionary, x1: int, y1: int, z1: int, x2: int, y2: int, z2: int, id: int):
    for x in range(x1, x2 + 1):
        for y in range(y1, y2 + 1):
            for z in range(z1, z2 + 1):
                put(plan, x, y, z, id)


# Стены прямоугольника без пола и крыши.
static func walls(plan: Dictionary, x1: int, z1: int, x2: int, z2: int, y1: int, y2: int, id: int):
    fill(plan, x1, y1, z1, x2, y2, z1, id)
    fill(plan, x1, y1, z2, x2, y2, z2, id)
    fill(plan, x1, y1, z1, x1, y2, z2, id)
    fill(plan, x2, y1, z1, x2, y2, z2, id)


static func crenels(plan: Dictionary, x1: int, z1: int, x2: int, z2: int, y: int):
    for x in range(x1, x2 + 1):
        for z in range(z1, z2 + 1):
            if (x == x1 or x == x2 or z == z1 or z == z2) and posmod(x + z, 2) == 0:
                put(plan, x, y, z, BRICK)


# Лестница из пяти ступеней и проём в следующем этаже.
static func stairs(plan: Dictionary, x: int, floor_y: int):
    for k in range(1, 6):
        fill(plan, x, floor_y + 1, -4 + k, x + 1, floor_y + k, -4 + k, BRICK)

        if k < 5:
            fill(plan, x, floor_y + 5, -4 + k, x + 1, floor_y + 5, -4 + k, 0)


static func chest_row(plan: Dictionary, points: Array, y: int):
    for p in points:
        put(plan, p.x, y, p.y, CHEST)


static func build_castle(plan: Dictionary):
    # Двор
    fill(plan, -24, -1, -24, 24, -1, 24, DIRT)
    fill(plan, -24, 0, -24, 24, 0, 24, GRASS)
    fill(plan, -2, 0, 10, 2, 0, 24, COBBLE)
    fill(plan, -15, 0, 12, 15, 0, 14, COBBLE)

    # Крепостные стены с ходом по верху
    for side in [-1, 1]:
        fill(plan, -23, 1, mini(side * 22, side * 23), 23, 6, maxi(side * 22, side * 23), BRICK)
        fill(plan, mini(side * 22, side * 23), 1, -23, maxi(side * 22, side * 23), 6, 23, BRICK)

    crenels(plan, -23, -23, 23, 23, 7)

    for i in range(-20, 21, 3):
        put(plan, i, 2, -22, MOSS)
        put(plan, -22, 3, i, MOSS)
        put(plan, 22, 1, i, MOSS)

    # Четыре угловые башни
    for cx in [-20, 20]:
        for cz in [-20, 20]:
            fill(plan, cx - 3, 1, cz - 3, cx + 3, 18, cz + 3, 0)
            walls(plan, cx - 4, cz - 4, cx + 4, cz + 4, 1, 18, BRICK)

            for floor_y in [0, 6, 12]:
                fill(plan, cx - 3, floor_y, cz - 3, cx + 3, floor_y, cz + 3, DARK)

                for y in [floor_y + 2, floor_y + 3]:
                    put(plan, cx - 4, y, cz, GLASS)
                    put(plan, cx + 4, y, cz, GLASS)
                    put(plan, cx, y, cz - 4, GLASS)
                    put(plan, cx, y, cz + 4, GLASS)

                put(plan, cx - 3, floor_y + 1, cz - 3, LANTERN)
                put(plan, cx + 3, floor_y + 1, cz - 3, BARREL)

            # Дверь во двор и лестницы по три ступени с площадками
            var door_z = cz - 4 if cz > 0 else cz + 4
            fill(plan, cx - 1, 1, door_z, cx + 1, 3, door_z, 0)

            for floor_y in [0, 6]:
                for k in range(1, 7):
                    var sx = cx - 3 + k - 1
                    var away = 1 if cz > 0 else -1
                    var sz = cz + away * (3 if floor_y == 0 else 2)
                    fill(plan, sx, floor_y + 1, sz, sx, floor_y + k, sz, COBBLE)

                    if k < 6:
                        put(plan, sx, floor_y + 6, sz, 0)

            var sx_out = 1 if cx > 0 else -1
            var sz_out = 1 if cz > 0 else -1

            fill(plan, cx - sx_out * 4, 7, mini(sz_out * 22, sz_out * 23), cx - sx_out * 4, 8, maxi(sz_out * 22, sz_out * 23), 0)
            fill(plan, mini(sx_out * 22, sx_out * 23), 7, cz - sz_out * 4, maxi(sx_out * 22, sx_out * 23), 8, cz - sz_out * 4, 0)

            chest_row(plan, [Vector2i(cx + 3, cz)], 13)
            fill(plan, cx - 4, 18, cz - 4, cx + 4, 18, cz + 4, DARK)

            for r in range(5, -1, -1):
                fill(plan, cx - r, 19 + (5 - r), cz - r, cx + r, 19 + (5 - r), cz + r, ROOF)

            put(plan, cx, 25, cz, GOLD)

    # Ворота с надвратной башней и поднятой решёткой
    fill(plan, -6, 1, 20, 6, 10, 24, BRICK)
    fill(plan, -2, 1, 20, 2, 4, 24, 0)
    fill(plan, -2, 4, 23, 2, 4, 23, BARS)
    crenels(plan, -6, 20, 6, 24, 11)

    for x in [-4, 4]:
        fill(plan, x, 5, 24, x, 7, 24, BANNER)
        put(plan, x - 1 if x < 0 else x + 1, 3, 24, LANTERN)

    # Конюшня: стойла, сено, бочки
    fill(plan, -19, 4, -8, -13, 4, 6, DARK)

    for z in [-8, -1, 6]:
        fill(plan, -19, 1, z, -19, 3, z, LOG)
        fill(plan, -13, 1, z, -13, 3, z, LOG)

    for z in [-6, -4, 2, 4]:
        put(plan, -18, 1, z, HAY)

    put(plan, -18, 2, -5, HAY)
    fill(plan, -18, 1, -1, -14, 1, -1, PLANKS)

    # Кузница
    walls(plan, 13, -9, 20, -1, 1, 4, COBBLE)
    fill(plan, 13, 5, -9, 20, 5, -1, DARK)
    fill(plan, 13, 0, -9, 20, 0, -1, COBBLE)
    fill(plan, 13, 1, -6, 13, 3, -4, 0)
    put(plan, 19, 1, -8, FURNACE)
    put(plan, 18, 1, -8, FURNACE)
    put(plan, 19, 1, -5, TABLE)
    put(plan, 19, 1, -2, BARREL)
    put(plan, 14, 1, -8, LANTERN)
    chest_row(plan, [Vector2i(18, -2)], 1)

    # Колодец и сад
    walls(plan, 13, 6, 17, 10, 1, 1, COBBLE)
    for p in [Vector2i(13, 6), Vector2i(17, 6), Vector2i(13, 10), Vector2i(17, 10)]:
        fill(plan, p.x, 2, p.y, p.x, 3, p.y, LOG)
    fill(plan, 13, 4, 6, 17, 4, 10, ROOF)

    for x in range(-16, 17, 4):
        put(plan, x, 1, -18, LEAVES)
        put(plan, x + 2, 1, -18, WHEAT)

    build_keep(plan)

    plan["guards"] = [
        Vector3(0, 1, 17), Vector3(-9, 1, 16), Vector3(9, 1, -16),
        Vector3(-2, 1, -2), Vector3(4, 7, -4), Vector3(0, 13, -2),
        Vector3(-3, -4, -3), Vector3(1, -4, -7)
    ]


static func build_keep(plan: Dictionary):
    # Подземелье и пять этажей по 5 блоков.
    fill(plan, -10, -6, -10, 10, -1, 10, BRICK)
    fill(plan, -9, -4, -9, 9, -1, 9, 0)
    fill(plan, -9, -5, -9, 9, -5, 9, COBBLE)
    fill(plan, -10, 1, -10, 10, 25, 10, 0)
    walls(plan, -10, -10, 10, 10, 1, 25, BRICK)

    for level in range(6):
        fill(plan, -9, level * 5, -9, 9, level * 5, 9, DARK if level > 0 else COBBLE)

    for level in range(5):
        var y = level * 5

        # Угловые пилястры и окна
        for x in [-10, 10]:
            for z in [-10, 10]:
                fill(plan, x, y + 1, z, x, y + 5, z, MOSS)

        for i in [-6, 0, 6]:
            fill(plan, i, y + 2, -10, i, y + 3, -10, GLASS)
            fill(plan, -10, y + 2, i, -10, y + 3, i, GLASS)
            fill(plan, 10, y + 2, i, 10, y + 3, i, GLASS)

            if level > 0:
                fill(plan, i, y + 2, 10, i, y + 3, 10, GLASS)

        # Стена между северным залом и южной комнатой
        fill(plan, -9, y + 1, 4, 9, y + 4, 4, BRICK)
        fill(plan, -1, y + 1, 4, 1, y + 3, 4, 0)

        for p in [Vector2i(-7, -9), Vector2i(7, -9), Vector2i(-9, 9), Vector2i(9, 9), Vector2i(-2, 3), Vector2i(2, 3)]:
            put(plan, p.x, y + 4, p.y, LANTERN)

    # Главный вход
    fill(plan, -1, 1, 10, 1, 3, 10, 0)
    fill(plan, -3, 2, 11, -3, 4, 11, BANNER)
    fill(plan, 3, 2, 11, 3, 4, 11, BANNER)

    # 1 этаж: тронный зал и прихожая
    fill(plan, -1, 0, -6, 1, 0, 9, CARPET)
    fill(plan, -3, 1, -9, 3, 1, -8, BRICK)
    fill(plan, -1, 2, -9, 1, 2, -9, CARPET)
    put(plan, -1, 2, -8, GOLD)
    put(plan, 1, 2, -8, GOLD)
    fill(plan, -1, 2, -9, 1, 4, -9, GOLD)

    for x in [-4, 4]:
        fill(plan, x, 1, -5, x, 1, 1, PLANKS)
        put(plan, x, 2, -4, LANTERN)
        put(plan, x, 2, 0, LANTERN)

    for x in [-5, 5]:
        for z in [-7, -2, 2]:
            fill(plan, x, 1, z, x, 4, z, BRICK)
            put(plan, x, 3, z + 1, BANNER)

    for x in [-7, 7]:
        put(plan, x, 1, 8, BARREL)
        put(plan, x, 1, 6, TABLE)

    # 2 этаж: библиотека и кабинет
    for x in range(-6, 7, 3):
        fill(plan, x, 6, -9, x + 1, 8, -9, BOOKS)

    for x in [3, 7]:
        fill(plan, x, 6, -6, x, 8, 0, BOOKS)

    fill(plan, -3, 6, -5, -1, 6, -1, PLANKS)
    put(plan, -2, 7, -3, LANTERN)
    fill(plan, -5, 5, -7, 1, 5, 1, CARPET)
    fill(plan, -2, 6, 7, 2, 6, 7, DARK)
    put(plan, -2, 7, 7, LANTERN)
    fill(plan, -8, 6, 9, -5, 8, 9, BOOKS)
    chest_row(plan, [Vector2i(7, 8)], 6)

    # 3 этаж: оружейная и казарма
    for x in range(-6, 7, 3):
        fill(plan, x, 11, -9, x, 12, -9, BARS)

    put(plan, -3, 11, -4, FURNACE)
    put(plan, -1, 11, -4, TABLE)

    for z in [-6, -2, 2]:
        put(plan, 4, 11, z, BARREL)
        put(plan, 5, 11, z, BARREL)

    chest_row(plan, [Vector2i(8, -8), Vector2i(8, -7)], 11)

    for x in [-8, -5, 5, 8]:
        fill(plan, x, 11, 7, x, 11, 9, BED)

    # 4 этаж: часовня и трапезная
    fill(plan, -1, 15, -7, 1, 15, 3, CARPET)
    fill(plan, -2, 16, -8, 2, 16, -8, BRICK)
    put(plan, 0, 17, -8, GOLD)
    put(plan, -2, 17, -8, LANTERN)
    put(plan, 2, 17, -8, LANTERN)

    for y in [17, 18, 19]:
        put(plan, -1, y, -10, GLASS)
        put(plan, 1, y, -10, GLASS)

    for z in [-4, -2, 0, 2]:
        fill(plan, -5, 16, z, -2, 16, z, PLANKS)
        fill(plan, 2, 16, z, 5, 16, z, PLANKS)

    fill(plan, -5, 16, 7, 5, 16, 7, PLANKS)
    fill(plan, -4, 16, 8, 4, 16, 8, DARK)
    put(plan, 0, 17, 7, LANTERN)
    put(plan, -8, 16, 8, BARREL)

    # 5 этаж: покои лорда и сокровищница
    fill(plan, -6, 20, -8, 3, 20, 1, CARPET)
    fill(plan, -2, 21, -9, 1, 21, -7, BED)
    fill(plan, -3, 21, -9, -3, 23, -9, DARK)
    fill(plan, 2, 21, -9, 2, 23, -9, DARK)
    put(plan, -4, 21, -9, LANTERN)
    put(plan, 3, 21, -9, LANTERN)
    walls(plan, 4, -9, 7, -8, 21, 22, COBBLE)
    put(plan, -6, 21, -3, TABLE)
    chest_row(plan, [Vector2i(-5, -9), Vector2i(-6, -9)], 21)

    for x in [-8, -6, 6, 8]:
        put(plan, x, 21, 9, GOLD)

    chest_row(plan, [Vector2i(-3, 9), Vector2i(0, 9), Vector2i(3, 9)], 21)

    # Крыша
    crenels(plan, -10, -10, 10, 10, 26)

    for x in [-9, 9]:
        for z in [-9, 9]:
            fill(plan, x, 26, z, x, 28, z, BRICK)
            put(plan, x, 29, z, LANTERN)

    # Подземелье: камеры на севере, кухня на юге
    for x in [-9, -5, -1, 3]:
        fill(plan, x, -4, -9, x, -1, -5, BRICK)

    fill(plan, -9, -4, -5, 6, -1, -5, BARS)

    for x in [-7, -3, 1, 5]:
        fill(plan, x, -4, -5, x, -3, -5, 0)
        put(plan, x, -4, -8, HAY)

    put(plan, -2, -2, 2, LANTERN)
    put(plan, 4, -2, -2, LANTERN)
    fill(plan, -9, -4, 4, 9, -1, 4, BRICK)
    fill(plan, -1, -4, 4, 1, -2, 4, 0)

    for x in [-8, -7, -6]:
        put(plan, x, -4, 9, FURNACE)

    for x in [5, 6, 7, 8]:
        put(plan, x, -4, 9, BARREL)

    fill(plan, -3, -4, 7, 2, -4, 7, PLANKS)
    put(plan, -1, -1, 7, LANTERN)
    chest_row(plan, [Vector2i(8, -8), Vector2i(-8, 6)], -4)

    # Лестницы ставятся последними, чтобы мебель их не перекрыла.
    stairs(plan, 8, -5)

    for level in range(5):
        stairs(plan, -9 if level % 2 == 0 else 8, level * 5)


static func house(plan: Dictionary, cx: int, cz: int, door: int, variant: int):
    var wall = PLANKS if variant != 2 else COBBLE
    var roof = [ROOF, DARK, ROOF][variant]

    fill(plan, cx - 4, 0, cz - 4, cx + 4, 0, cz + 4, DARK)
    walls(plan, cx - 4, cz - 4, cx + 4, cz + 4, 1, 4, wall)

    for x in [cx - 4, cx + 4]:
        for z in [cz - 4, cz + 4]:
            fill(plan, x, 1, z, x, 4, z, LOG)

    for i in [-2, 2]:
        fill(plan, cx - 4, 2, cz + i, cx - 4, 3, cz + i, GLASS)
        fill(plan, cx + 4, 2, cz + i, cx + 4, 3, cz + i, GLASS)
        fill(plan, cx + i, 2, cz - 4, cx + i, 3, cz - 4, GLASS)
        fill(plan, cx + i, 2, cz + 4, cx + i, 3, cz + 4, GLASS)

    # Дверь: door = 1 на юг, -1 на север
    fill(plan, cx, 1, cz + door * 4, cx, 3, cz + door * 4, 0)
    put(plan, cx + 1, 3, cz + door * 5, LANTERN)

    # Двускатная крыша с фронтонами
    for step in range(6):
        var y = 5 + step
        fill(plan, cx - 5 + step, y, cz - 5, cx - 5 + step, y, cz + 5, roof)
        fill(plan, cx + 5 - step, y, cz - 5, cx + 5 - step, y, cz + 5, roof)

        if step > 0:
            fill(plan, cx - 5 + step + 1, y, cz - 4, cx + 5 - step - 1, y, cz - 4, wall)
            fill(plan, cx - 5 + step + 1, y, cz + 4, cx + 5 - step - 1, y, cz + 4, wall)

    var back = cz - door * 3

    fill(plan, cx - 3, 1, back, cx - 3, 1, back + door, BED)
    put(plan, cx + 3, 1, back, CHEST if variant == 0 else BOOKS)
    put(plan, cx + 2, 1, back, TABLE if variant == 1 else BARREL)
    put(plan, cx + 3, 1, back + door, FURNACE)
    fill(plan, cx - 1, 0, cz - 1, cx + 1, 0, cz + 1, CARPET)
    put(plan, cx - 3, 1, cz, PLANKS)
    put(plan, cx - 3, 2, cz, LANTERN)


static func build_village(plan: Dictionary):
    fill(plan, -30, -1, -30, 30, -1, 30, DIRT)
    fill(plan, -30, 0, -30, 30, 0, 30, GRASS)

    # Дороги и площадь
    fill(plan, -1, 0, -28, 1, 0, 28, COBBLE)
    fill(plan, -28, 0, -1, 28, 0, 1, COBBLE)
    fill(plan, -6, 0, -6, 6, 0, 6, COBBLE)

    # Колодец под крышей
    walls(plan, -2, -2, 2, 2, 1, 1, BRICK)

    for x in [-2, 2]:
        for z in [-2, 2]:
            fill(plan, x, 2, z, x, 4, z, LOG)

    fill(plan, -3, 5, -3, 3, 5, 3, ROOF)
    fill(plan, -1, 6, -1, 1, 6, 1, ROOF)
    put(plan, 0, 4, 0, LANTERN)

    var spots = [[-17, -10, 1, 0], [-6, -18, 1, 1], [17, -10, 1, 2], [-17, 11, -1, 1], [-6, 19, -1, 2], [17, 11, -1, 0], [10, -22, 1, 0]]

    for spot in spots:
        house(plan, spot[0], spot[1], spot[2], spot[3])
        var path_end = spot[1] + spot[2] * 5
        fill(plan, spot[0], 0, mini(path_end, 0), spot[0], 0, maxi(path_end, 0), COBBLE)

    # Грядки с пшеницей и сено
    for x in range(8, 25):
        for z in range(20, 27):
            if z % 3 != 1:
                put(plan, x, 0, z, DIRT)
                put(plan, x, 1, z, WHEAT)

    for p in [Vector2i(26, 21), Vector2i(26, 22), Vector2i(27, 21), Vector2i(-24, 24), Vector2i(-23, 24)]:
        put(plan, p.x, 1, p.y, HAY)

    put(plan, 26, 2, 21, HAY)

    # Торговые прилавки с навесами
    for x in [-9, 5]:
        fill(plan, x, 1, -5, x + 3, 1, -5, PLANKS)
        fill(plan, x, 2, -7, x, 3, -7, LOG)
        fill(plan, x + 3, 2, -7, x + 3, 3, -7, LOG)

        for i in range(4):
            fill(plan, x + i, 4, -7, x + i, 4, -5, CARPET if i % 2 == 0 else CLOTH)

        put(plan, x + 1, 2, -5, BARREL)

    # Фонари вдоль дорог
    for p in [Vector2i(3, -24), Vector2i(3, -13), Vector2i(3, 13), Vector2i(3, 25), Vector2i(-25, 3), Vector2i(-12, 3), Vector2i(12, 3), Vector2i(25, 3)]:
        fill(plan, p.x, 1, p.y, p.x, 3, p.y, LOG)
        put(plan, p.x, 4, p.y, LANTERN)

    plan["guards"] = [
        Vector3(4, 1, 4), Vector3(-4, 1, 4), Vector3(0, 1, -10),
        Vector3(-12, 1, 0), Vector3(12, 1, 0), Vector3(0, 1, 14)
    ]
