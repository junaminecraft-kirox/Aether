extends RefCounted

# Список всех блоков и предметов.
# Блоки: 1-99 (номер совпадает с номером в мире), мечи: 100-106.
const Forest = preload("res://Forest.gd")

const SWORD_BASE = 100
const MAX_STACK = 64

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
    11: {"name": "Еловая хвоя", "time": 0.35, "drop": 0}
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


static func exists(id: int) -> bool:
    return is_block(id) or is_sword(id)


static func max_stack(id: int) -> int:
    return 1 if is_sword(id) else MAX_STACK


static func title(id: int) -> String:
    if is_block(id):
        return BLOCKS[id]["name"]

    if is_sword(id):
        return SWORDS[id - SWORD_BASE][0]

    return ""


static func all_ids() -> Array:
    var result = BLOCKS.keys()

    for i in range(SWORDS.size()):
        result.append(SWORD_BASE + i)

    return result


# Клетка атласа (столбец, ряд) для грани: face = 1 верх, 0 бок, -1 низ.
static func tile(id: int, face: int) -> Vector2i:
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


static func draw_icon(canvas: CanvasItem, rect: Rect2, id: int):
    var side = minf(rect.size.x, rect.size.y) * 0.64
    var icon = Rect2(rect.get_center() - Vector2.ONE * side * 0.5, Vector2.ONE * side)

    if is_block(id):
        var atlas = Forest.atlas()
        var front = tile(id, 0)
        var top = tile(id, 1)

        canvas.draw_texture_rect_region(
            atlas,
            Rect2(icon.position + Vector2(0, side * 0.25), Vector2(side, side * 0.75)),
            Rect2(front.x * 16, front.y * 16, 16, 16)
        )
        canvas.draw_texture_rect_region(
            atlas,
            Rect2(icon.position, Vector2(side, side * 0.25)),
            Rect2(top.x * 16, top.y * 16, 16, 16),
            Color(1.15, 1.15, 1.15)
        )

    elif is_sword(id):
        var texture = load("res://" + SWORDS[id - SWORD_BASE][1])

        if texture != null:
            canvas.draw_texture_rect(texture, icon.grow(side * 0.15), false)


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
