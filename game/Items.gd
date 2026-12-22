extends RefCounted

# Список всех блоков и предметов.
# Блоки: 1-99 (номер совпадает с номером в мире), мечи: 100-106,
# кирки: 110-115, топоры: 120-125, материалы: 200+.
const Forest = preload("res://Forest.gd")

const SWORD_BASE = 100
const MAX_STACK = 64
const ROWS = 8

# Свои текстуры: положи PNG с таким именем в папку game.
const TEXTURES = {
    110: "wood_pickaxe.png",
    111: "stone_pickaxe.png",
    112: "iron_pickaxe.png",
    113: "silver_pickaxe.png",
    114: "diamond_pickaxe.png",
    115: "kotanium_pickaxe.png",
    120: "wood_axe.png",
    121: "stone_axe.png",
    122: "iron_axe.png",
    123: "silver_axe.png",
    124: "diamond_axe.png",
    125: "kotanium_axe.png",
    200: "stick.png",
    201: "coal.png",
    202: "iron_ingot.png",
    203: "silver_ingot.png",
    204: "diamond.png",
    205: "kotanium_ingot.png",
    206: "raw_meat.png",
    207: "cooked_meat.png",
    208: "wool.png"
}
const PICKAXE_BASE = 110
const AXE_BASE = 120

const PLANKS = 12
const TABLE = 13
const FURNACE = 14
const STICK = 200
const COAL = 201
const IRON = 202
const SILVER = 203
const DIAMOND = 204
const KOTANIUM = 205
const RAW_MEAT = 206
const COOKED_MEAT = 207
const WOOL = 208

const MATERIALS = {
    200: "Палка",
    201: "Уголь",
    202: "Железный слиток",
    203: "Серебряный слиток",
    204: "Алмаз",
    205: "Котаниумовый слиток",
    206: "Сырое мясо",
    207: "Жареное мясо",
    208: "Шерсть"
}

const TIERS = ["Деревянн", "Каменн", "Железн", "Серебрян", "Алмазн", "Котаниумов"]
const SPEEDS = [2.0, 3.5, 5.0, 6.5, 8.0, 11.0]
const TIER_COLORS = ["a57a45", "8d9296", "d9dde0", "bfe3f5", "55e6d8", "a44cff"]

static var extended_atlas: Texture2D
static var icons: Dictionary = {}

const BLOCKS = {
    1: {"name": "Дёрн", "time": 0.9, "drop": 2},
    2: {"name": "Земля", "time": 0.8, "drop": 2},
    3: {"name": "Камень", "time": 4.0, "drop": 3},
    4: {"name": "Дубовое бревно", "time": 2.0, "drop": 4},
    5: {"name": "Дубовая листва", "time": 0.35, "drop": 0},
    6: {"name": "Песок", "time": 0.8, "drop": 6},
    7: {"name": "Снег", "time": 0.5, "drop": 7},
    8: {"name": "Берёзовое бревно", "time": 2.0, "drop": 8},
    9: {"name": "Берёзовая листва", "time": 0.35, "drop": 0},
    10: {"name": "Еловое бревно", "time": 2.0, "drop": 10},
    11: {"name": "Еловая хвоя", "time": 0.35, "drop": 0},
    12: {"name": "Доски", "time": 1.6, "drop": 12},
    13: {"name": "Верстак", "time": 2.0, "drop": 13},
    14: {"name": "Печь", "time": 4.5, "drop": 14},
    15: {"name": "Угольная руда", "time": 4.5, "drop": 201, "tier": 0},
    16: {"name": "Железная руда", "time": 5.0, "drop": 16, "tier": 1},
    17: {"name": "Серебряная руда", "time": 5.5, "drop": 17, "tier": 2},
    18: {"name": "Алмазная руда", "time": 6.0, "drop": 204, "tier": 2},
    19: {"name": "Котаниумовая руда", "time": 8.0, "drop": 19, "tier": 4},
    20: {"name": "Каменный кирпич", "time": 4.5, "drop": 20},
    21: {"name": "Замшелый кирпич", "time": 4.5, "drop": 21},
    22: {"name": "Тёмные доски", "time": 1.8, "drop": 22},
    23: {"name": "Стекло", "time": 0.5, "drop": 23},
    24: {"name": "Черепица", "time": 2.0, "drop": 24},
    25: {"name": "Красный ковёр", "time": 0.6, "drop": 25},
    26: {"name": "Книжная полка", "time": 1.8, "drop": 26},
    27: {"name": "Фонарь", "time": 0.8, "drop": 27},
    28: {"name": "Бочка", "time": 1.8, "drop": 28},
    29: {"name": "Сундук", "time": 1.8, "drop": 29},
    30: {"name": "Железная решётка", "time": 5.0, "drop": 30},
    31: {"name": "Кровать", "time": 1.0, "drop": 31},
    32: {"name": "Знамя", "time": 0.6, "drop": 32},
    33: {"name": "Сено", "time": 0.8, "drop": 33},
    34: {"name": "Золотой блок", "time": 4.0, "drop": 34},
    35: {"name": "Булыжник", "time": 4.0, "drop": 35},
    36: {"name": "Мрамор", "time": 4.5, "drop": 36},
    37: {"name": "Белая ткань", "time": 0.8, "drop": 37},
    38: {"name": "Пшеница", "time": 0.3, "drop": 38}
}

const SWORDS = [
    ["Деревянный меч", "wood_sword.png"],
    ["Каменный меч", "stone_sword.png"],
    ["Железный меч", "iron_sword.png"],
    ["Серебряный меч", "silver_sword.png"],
    ["Алмазный меч", "diamond_sword.png"],
    ["Котаниумовый меч", "kotanium_sword.png"],
    ["Блудфэнг", "bloodfang.png"]
]


static func is_block(id: int) -> bool:
    return BLOCKS.has(id)


static func is_sword(id: int) -> bool:
    return id >= SWORD_BASE and id < SWORD_BASE + SWORDS.size()


static func is_pickaxe(id: int) -> bool:
    return id >= PICKAXE_BASE and id < PICKAXE_BASE + 6


static func is_axe(id: int) -> bool:
    return id >= AXE_BASE and id < AXE_BASE + 6


static func exists(id: int) -> bool:
    return (
        is_block(id) or is_sword(id) or is_pickaxe(id)
        or is_axe(id) or MATERIALS.has(id)
    )


static func needs_pickaxe(block: int) -> bool:
    return block in [3, FURNACE, 20, 21, 30, 34, 35, 36] or is_ore(block)


static func is_clear(block: int) -> bool:
    return block in [23, 30, 38]


static func is_ore(block: int) -> bool:
    return block >= 15 and block <= 19


# Можно ли добыть руду тем, что в руке.
static func can_harvest(block: int, held: int) -> bool:
    if not is_ore(block):
        return true

    return is_pickaxe(held) and held - PICKAXE_BASE >= int(BLOCKS[block]["tier"])


# Время добычи блока с учётом инструмента в руке.
static func mine_time(block: int, held: int) -> float:
    var time = float(BLOCKS[block]["time"])

    if needs_pickaxe(block) and is_pickaxe(held):
        return time / SPEEDS[held - PICKAXE_BASE]

    if block in [4, 8, 10, PLANKS, TABLE, 22, 26, 28, 29] and is_axe(held):
        return time / SPEEDS[held - AXE_BASE]

    return time


static func drop_for(block: int, held: int) -> int:
    # Камень и печь без кирки разбиваются впустую.
    if needs_pickaxe(block) and not is_pickaxe(held):
        return 0

    return int(BLOCKS[block]["drop"])


static func max_stack(id: int) -> int:
    return 1 if (is_sword(id) or is_pickaxe(id) or is_axe(id)) else MAX_STACK


static func title(id: int) -> String:
    if is_block(id):
        return BLOCKS[id]["name"]

    if is_sword(id):
        return SWORDS[id - SWORD_BASE][0]

    if is_pickaxe(id):
        return TIERS[id - PICKAXE_BASE] + "ая кирка"

    if is_axe(id):
        return TIERS[id - AXE_BASE] + "ый топор"

    return MATERIALS.get(id, "")


static func all_ids() -> Array:
    var result = BLOCKS.keys()

    for i in range(SWORDS.size()):
        result.append(SWORD_BASE + i)

    for i in range(6):
        result.append(PICKAXE_BASE + i)

    for i in range(6):
        result.append(AXE_BASE + i)

    result.append_array(MATERIALS.keys())
    return result


# Клетка атласа (столбец, ряд) для грани: face = 1 верх, 0 бок, -1 низ.
static func tile(id: int, face: int) -> Vector2i:
    if is_ore(id):
        return Vector2i(id - 15, 4)

    if id >= 20:
        if id == 26 and face != 0:
            return Vector2i(0, 3)

        if id == 28 and face != 0:
            return Vector2i(2, 5)

        if id == 31 and face <= 0:
            return Vector2i(2, 5)

        return Vector2i((id - 20) % 9, 5 + int((id - 20) / 9))

    if id == PLANKS:
        return Vector2i(0, 3)

    if id == TABLE:
        if face > 0:
            return Vector2i(1, 3)

        return Vector2i(2, 3) if face == 0 else Vector2i(0, 3)

    if id == FURNACE:
        return Vector2i(3, 3) if face == 0 else Vector2i(4, 3)

    var base = Forest.original_block(id)
    var column = base - 1

    if base == 1:
        if face > 0:
            column = 0
        elif face < 0:
            column = 1
        else:
            column = 7

    if base == 4 and face != 0:
        column = 8

    var row = 0

    if id == 8 or id == 9:
        row = 1

    if id == 10 or id == 11:
        row = 2

    return Vector2i(column, row)


# Атлас леса (3 ряда) плюс ряд рукодельных блоков.
static func atlas() -> Texture2D:
    if extended_atlas != null:
        return extended_atlas

    var source = Forest.atlas().get_image()
    source.convert(Image.FORMAT_RGBA8)

    var image = Image.create(144, ROWS * 16, false, Image.FORMAT_RGBA8)
    image.blit_rect(source, Rect2i(0, 0, 144, 48), Vector2i.ZERO)

    var random = RandomNumberGenerator.new()
    random.seed = 55121

    for column in range(5):
        for x in range(16):
            for y in range(16):
                var stone = column >= 3
                var color = Color("7d8287") if stone else Color("a87b46")
                color = color.darkened(random.randf() * 0.14)

                if not stone and y % 4 == 3:
                    color = color.darkened(0.3)

                # Сетка на крышке верстака
                if column == 1 and (x == 0 or x == 15 or y == 0 or y == 15 or x == 7 or y == 7):
                    color = Color("4f351f")

                # Инструменты на боку верстака
                if column == 2 and y >= 4 and y <= 11 and (x == 4 or x == 11):
                    color = Color("3b2c22")

                # Топка печи
                if column == 3 and x >= 4 and x <= 11 and y >= 7 and y <= 13:
                    color = Color("e98a2e") if y >= 11 else Color("232323")

                if column == 4 and (x < 2 or x > 13 or y < 2 or y > 13):
                    color = color.darkened(0.25)

                image.set_pixel(column * 16 + x, 48 + y, color)

    # Ряд руд: камень с цветными вкраплениями.
    var ore_colors = ["202024", "e0a47a", "f2f8ff", "55e6d8", "a44cff"]
    var spots = [Vector2i(2, 2), Vector2i(10, 1), Vector2i(6, 6), Vector2i(12, 8), Vector2i(2, 10), Vector2i(8, 12)]

    for column in range(5):
        for x in range(16):
            for y in range(16):
                var color = Color("7d8287").darkened(random.randf() * 0.14)
                image.set_pixel(column * 16 + x, 64 + y, color)

        for spot in spots:
            var ore = Color(ore_colors[column])
            var origin = Vector2i(column * 16, 64) + spot
            image.fill_rect(Rect2i(origin, Vector2i(3, 2)), ore)
            image.fill_rect(Rect2i(origin + Vector2i(1, 1), Vector2i(2, 2)), ore.darkened(0.2))

    for id in range(20, 39):
        paint_block(image, id, random)

    extended_atlas = ImageTexture.create_from_image(image)
    return extended_atlas


static func paint_block(image: Image, id: int, random: RandomNumberGenerator):
    var origin = Vector2i((id - 20) % 9, 5 + int((id - 20) / 9)) * 16
    var bases = {
        20: "8c9096", 21: "7f877c", 22: "5a3c25", 23: "bfe8ff", 24: "a33f32",
        25: "a82f35", 26: "7a5433", 27: "ffd56a", 28: "8b5d32", 29: "9a6a2f",
        30: "55595f", 31: "b5343c", 32: "8e1f2f", 33: "d6b440", 34: "f2c438",
        35: "777a7e", 36: "e6e4dd", 37: "ece9e2", 38: "d9b84a"
    }

    for x in range(16):
        for y in range(16):
            var color = Color(bases[id]).darkened(random.randf() * 0.1)

            match id:
                20, 21:
                    var shift = 4 if int(y / 4) % 2 == 0 else 12
                    if y % 4 == 3 or x % 16 == shift:
                        color = color.darkened(0.32)
                    if id == 21 and random.randf() < 0.3:
                        color = Color("56803a").darkened(random.randf() * 0.2)
                22:
                    if y % 4 == 3:
                        color = color.darkened(0.35)
                23:
                    var edge = x == 0 or y == 0 or x == 15 or y == 15
                    if edge or x == 8 or y == 8:
                        color = Color("6b5a3c")
                    elif x + y != 6 and x + y != 7:
                        color = Color(0, 0, 0, 0)
                24:
                    if y % 4 == 3 or (x + int(y / 4) * 2) % 4 == 0:
                        color = color.darkened(0.28)
                25:
                    if x == 1 or x == 14 or y == 1 or y == 14:
                        color = Color("d9a83c")
                26:
                    if y % 8 >= 1 and y % 8 <= 6 and x > 0 and x < 15:
                        var books = ["b5343c", "3d6fa8", "4f8a4a", "d9a83c", "7b4a92"]
                        color = Color(books[(x * 3 + int(y / 8)) % 5]).darkened(0.25 if x % 2 == 0 else 0.0)
                27:
                    if x < 3 or x > 12 or y < 3 or y > 12 or x == 8:
                        color = Color("4a3a28")
                28:
                    if y == 2 or y == 13:
                        color = Color("4b4f55")
                    elif x % 4 == 3:
                        color = color.darkened(0.3)
                29:
                    if x == 0 or x == 15 or y == 0 or y == 5 or y == 15:
                        color = Color("3d2a17")
                    if x >= 7 and x <= 8 and y >= 4 and y <= 8:
                        color = Color("f2d25a")
                30:
                    if x % 5 != 1 and y != 1 and y != 14:
                        color = Color(0, 0, 0, 0)
                31:
                    if y < 4:
                        color = Color("f1eee6")
                32:
                    var emblem = absi(x - 8) + absi(y - 7) <= 4
                    if emblem or x == 1 or x == 14:
                        color = Color("e3b640")
                33:
                    if y == 4 or y == 11:
                        color = Color("8a5a30")
                    elif x % 3 == 0:
                        color = color.darkened(0.18)
                34:
                    if x == 0 or y == 0 or x == 15 or y == 15:
                        color = color.darkened(0.25)
                    elif x + y < 9:
                        color = color.lightened(0.25)
                35:
                    if int((x + 2) / 5 + (y + 1) / 5 * 3) % 3 == 0:
                        color = color.darkened(0.18)
                    if x % 5 == 0 or y % 5 == 0:
                        color = color.darkened(0.2)
                36:
                    if (x + y * 2) % 13 == 0:
                        color = color.darkened(0.15)
                38:
                    var stalk = x % 4 == 1 or x % 4 == 2
                    if not stalk or (y < 6 and x % 4 == 2):
                        color = Color(0, 0, 0, 0)
                    elif y > 7:
                        color = Color("7d9a3a")

            image.set_pixel(origin.x + x, origin.y + y, color)




# Нарисованные кодом значки инструментов и материалов.
static func custom_image(id: int) -> Image:
    if not TEXTURES.has(id):
        return null

    var path = "res://" + TEXTURES[id]

    if not ResourceLoader.exists(path):
        return null

    var texture = load(path)

    if not texture is Texture2D:
        return null

    var image = texture.get_image()

    if image == null or image.is_empty():
        return null

    if image.is_compressed() and image.decompress() != OK:
        return null

    image.convert(Image.FORMAT_RGBA8)
    var longest = maxi(image.get_width(), image.get_height())

    if longest > 32:
        image.resize(
            maxi(1, int(image.get_width() * 32.0 / longest)),
            maxi(1, int(image.get_height() * 32.0 / longest)),
            Image.INTERPOLATE_NEAREST
        )

    # У картинки с чёрным фоном без прозрачности убираем фон.
    if image.detect_alpha() == Image.ALPHA_NONE:
        for y in range(image.get_height()):
            for x in range(image.get_width()):
                var color = image.get_pixel(x, y)

                if color.r < 0.035 and color.g < 0.035 and color.b < 0.035:
                    image.set_pixel(x, y, Color(0, 0, 0, 0))

    return image


static func item_image(id: int) -> Image:
    var custom = custom_image(id)

    if custom != null:
        return custom

    var image = Image.create(16, 16, false, Image.FORMAT_RGBA8)
    var wood = Color("8a5a30")

    if is_pickaxe(id) or is_axe(id):
        var tier = id - PICKAXE_BASE if is_pickaxe(id) else id - AXE_BASE
        var head = Color(TIER_COLORS[tier])

        for i in range(2, 13):
            image.fill_rect(Rect2i(i, 15 - i, 2, 2), wood)

        if is_pickaxe(id):
            for part in [Rect2i(4, 1, 7, 2), Rect2i(10, 2, 3, 2), Rect2i(12, 3, 3, 3), Rect2i(13, 5, 2, 7)]:
                image.fill_rect(part, head)
        else:
            for part in [Rect2i(8, 1, 4, 3), Rect2i(7, 2, 7, 4), Rect2i(10, 6, 5, 3), Rect2i(12, 9, 3, 2)]:
                image.fill_rect(part, head)

    elif id == STICK:
        for i in range(3, 12):
            image.fill_rect(Rect2i(i, 14 - i, 2, 2), wood)

    elif id == RAW_MEAT or id == COOKED_MEAT:
        var meat = Color("d9606a") if id == RAW_MEAT else Color("8a4a24")

        for y in range(3, 13):
            var half = 7 - int(absf(y - 7.5) * 0.8)
            image.fill_rect(Rect2i(8 - half, y, half * 2, 1), meat)

        image.fill_rect(Rect2i(4, 6, 4, 2), meat.lightened(0.35))

    elif id == WOOL:
        for part in [Rect2i(3, 4, 10, 8), Rect2i(2, 6, 12, 4), Rect2i(5, 2, 6, 12)]:
            image.fill_rect(part, Color("eeeae0"))

        for part in [Rect2i(5, 5, 2, 2), Rect2i(9, 8, 2, 2), Rect2i(6, 10, 2, 1)]:
            image.fill_rect(part, Color("c9c4b8"))

    elif id == COAL or id == DIAMOND:
        var color = Color("2b2b30") if id == COAL else Color(TIER_COLORS[4])

        for y in range(3, 13):
            var half = 6 - int(absf(y - 7.5))
            image.fill_rect(Rect2i(8 - half, y, half * 2, 1), color.lightened((12 - y) * 0.03))

    else:
        var color = Color(TIER_COLORS[2])

        if id == SILVER:
            color = Color(TIER_COLORS[3])

        if id == KOTANIUM:
            color = Color(TIER_COLORS[5])

        image.fill_rect(Rect2i(3, 6, 10, 3), color.lightened(0.25))
        image.fill_rect(Rect2i(1, 9, 14, 4), color)

    return image


static func item_icon(id: int) -> Texture2D:
    if not icons.has(id):
        icons[id] = ImageTexture.create_from_image(item_image(id))

    return icons[id]


static func draw_icon(canvas: CanvasItem, rect: Rect2, id: int):
    var side = minf(rect.size.x, rect.size.y) * 0.64
    var icon = Rect2(rect.get_center() - Vector2.ONE * side * 0.5, Vector2.ONE * side)

    if is_block(id):
        var texture_atlas = atlas()
        var front = tile(id, 0)
        var top = tile(id, 1)

        canvas.draw_texture_rect_region(
            texture_atlas,
            Rect2(icon.position + Vector2(0, side * 0.25), Vector2(side, side * 0.75)),
            Rect2(front.x * 16, front.y * 16, 16, 16)
        )
        canvas.draw_texture_rect_region(
            texture_atlas,
            Rect2(icon.position, Vector2(side, side * 0.25)),
            Rect2(top.x * 16, top.y * 16, 16, 16),
            Color(1.15, 1.15, 1.15)
        )

    elif is_sword(id):
        var texture = load("res://" + SWORDS[id - SWORD_BASE][1])

        if texture != null:
            canvas.draw_texture_rect(texture, icon.grow(side * 0.15), false)

    elif exists(id):
        canvas.draw_texture_rect(item_icon(id), icon.grow(side * 0.1), false)


static func draw_count(canvas: CanvasItem, rect: Rect2, count: int):
    if count <= 1:
        return

    var point = Vector2(rect.position.x, rect.end.y - 5.0)

    canvas.draw_string_outline(
        ThemeDB.fallback_font, point, str(count),
        HORIZONTAL_ALIGNMENT_RIGHT, rect.size.x - 5.0, 16, 5, Color.BLACK
    )
    canvas.draw_string(
        ThemeDB.fallback_font, point, str(count),
        HORIZONTAL_ALIGNMENT_RIGHT, rect.size.x - 5.0, 16, Color.WHITE
    )
