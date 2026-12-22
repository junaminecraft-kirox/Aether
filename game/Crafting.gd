extends CanvasLayer

# Крафт руками, верстак и печь.
const Items = preload("res://Items.gd")
const SAVE_PATH = "user://aether_furnaces.cfg"
const SMELT_TIME = 5.0
const PER_PAGE = 8

# Что получается: [предмет, количество, {ингредиент: сколько}]
const HAND = [
    [12, 4, {4: 1}],
    [12, 4, {8: 1}],
    [12, 4, {10: 1}],
    [200, 4, {12: 2}],
    [13, 1, {12: 4}]
]

const SMELT = [
    [201, 1, {4: 1}],
    [201, 1, {8: 1}],
    [201, 1, {10: 1}],
    [202, 1, {16: 1}],
    [203, 1, {17: 1}],
    [205, 1, {19: 1}],
    [207, 1, {206: 1}]
]

var game
var combat
var canvas: Control
var opened = false
var mode = "hand"
var page = 0
var furnace_pos = Vector3i.ZERO
var furnaces: Dictionary = {}
var save_timer = 0.0
var looted: Dictionary = {}


func _ready():
    combat = get_parent()
    game = combat.get_parent()
    game.set_meta("aether_crafting", self)
    layer = 23

    canvas = Control.new()
    add_child(canvas)
    canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
    canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    canvas.draw.connect(draw_screen)
    canvas.visible = false

    var cfg = ConfigFile.new()

    if cfg.load(SAVE_PATH) == OK:
        furnaces = cfg.get_value("furnaces", "all", {})
        looted = cfg.get_value("furnaces", "looted", {})


func save_furnaces():
    var cfg = ConfigFile.new()
    cfg.set_value("furnaces", "all", furnaces)
    cfg.set_value("furnaces", "looted", looted)
    cfg.save(SAVE_PATH)


func inventory():
    return game.get_meta("aether_inventory")


func open(new_mode: String, block: Vector3i = Vector3i.ZERO):
    mode = new_mode
    furnace_pos = block
    page = 0
    opened = true
    combat.open_equipment()
    canvas.visible = true
    canvas.queue_redraw()


func close():
    opened = false
    canvas.visible = false
    combat.close_equipment()
    inventory().apply_selected()
    save_furnaces()


func furnace() -> Dictionary:
    if not furnaces.has(furnace_pos):
        furnaces[furnace_pos] = {"queue": [], "ready": {}, "progress": 0.0, "fuel": 0}

    return furnaces[furnace_pos]


func recipes() -> Array:
    if mode == "furnace":
        return SMELT

    var result = HAND.duplicate()

    if mode == "table":
        result.append([14, 1, {3: 8}])
        result.append([20, 4, {3: 4}])
        result.append([35, 4, {3: 2}])
        result.append([22, 4, {12: 4, Items.COAL: 1}])
        result.append([23, 2, {6: 2, Items.COAL: 1}])
        result.append([27, 2, {Items.COAL: 1, Items.STICK: 1}])
        result.append([31, 1, {Items.WOOL: 3, 12: 3}])
        result.append([37, 1, {Items.WOOL: 4}])
        result.append([30, 8, {Items.IRON: 3}])
        var materials = [12, 3, Items.IRON, Items.SILVER, Items.DIAMOND, Items.KOTANIUM]

        for tier in range(6):
            var material = materials[tier]
            result.append([Items.PICKAXE_BASE + tier, 1, {material: 3, Items.STICK: 2}])
            result.append([Items.AXE_BASE + tier, 1, {material: 3, Items.STICK: 2}])
            result.append([Items.SWORD_BASE + tier, 1, {material: 2, Items.STICK: 1}])

    return result


func has_all(needs: Dictionary) -> bool:
    for id in needs:
        if inventory().count_item(id) < needs[id]:
            return false

    return true


# Топливо: уголь даёт 4 плавки, доски или бревно 1.
func take_fuel(needs: Dictionary) -> bool:
    var data = furnace()

    if data["fuel"] > 0:
        data["fuel"] -= 1
        return true

    for option in [[Items.COAL, 4], [12, 1], [4, 1], [8, 1], [10, 1]]:
        var id = option[0]

        if inventory().count_item(id) > int(needs.get(id, 0)):
            inventory().remove_item(id, 1)
            data["fuel"] += option[1] - 1
            return true

    return false


func craft(recipe: Array):
    var needs: Dictionary = recipe[2]

    if not has_all(needs):
        game.notify("Не хватает материалов", 1.5)
        return

    if mode == "furnace":
        if not take_fuel(needs):
            game.notify("Нет топлива: уголь, доски или бревно", 2.0)
            return

        for id in needs:
            inventory().remove_item(id, needs[id])

        furnace()["queue"].append([recipe[0], needs.keys()[0]])
        save_furnaces()
        return

    if not inventory().can_add(recipe[0], recipe[1]):
        game.notify("Инвентарь полон", 1.5)
        return

    for id in needs:
        inventory().remove_item(id, needs[id])

    inventory().add_item(recipe[0], recipe[1])


func collect():
    var ready: Dictionary = furnace()["ready"]

    for id in ready.keys():
        var left = inventory().add_item(id, ready[id])

        if left > 0:
            ready[id] = left
        else:
            ready.erase(id)

    save_furnaces()


# Сломанная печь возвращает всё, что в ней лежало.
func break_furnace(block: Vector3i):
    if not furnaces.has(block):
        return

    var data = furnaces[block]

    for entry in data["queue"]:
        inventory().add_item(entry[1], 1)

    for id in data["ready"]:
        inventory().add_item(id, data["ready"][id])

    furnaces.erase(block)
    save_furnaces()


# Сундук постройки отдаёт добычу один раз.
func open_chest(block: Vector3i):
    # Сундуки, поставленные игроком, пустые.
    if looted.has(block) or game.world.edits.has(block):
        game.notify("Сундук пуст", 1.5)
        return

    var site = game.world.site_at(block.x, block.z, 0)

    if site.is_empty():
        game.notify("Сундук пуст", 1.5)
        return

    looted[block] = true
    var table = [[Items.COOKED_MEAT, 1, 3], [Items.COAL, 1, 4], [12, 3, 8], [Items.STICK, 2, 6]]

    if site["type"] == "castle":
        table = [[Items.IRON, 1, 4], [Items.SILVER, 0, 3], [Items.DIAMOND, 0, 2], [Items.COOKED_MEAT, 1, 3], [Items.KOTANIUM, -3, 1]]

    var found = []

    for entry in table:
        var count = randi_range(entry[1], entry[2])

        if count > 0:
            var left = inventory().add_item(entry[0], count)

            if left < count:
                found.append("%s x%d" % [Items.title(entry[0]), count - left])

    game.notify("Найдено: " + ", ".join(found) if not found.is_empty() else "Инвентарь полон", 4.0)
    save_furnaces()


func screen_size() -> Vector2:
    return get_viewport().get_visible_rect().size


func card_rect(index: int) -> Rect2:
    var s = screen_size()
    var width = minf(470.0, (s.x - 50.0) / 2.0)
    var height = minf(92.0, (s.y - 200.0) / 4.0)

    return Rect2(
        s.x * 0.5 - width - 5.0 + (index % 2) * (width + 10.0),
        92.0 + int(index / 2) * (height + 6.0),
        width,
        height
    )


func button_rect(index: int) -> Rect2:
    var s = screen_size()
    return Rect2(s.x * 0.5 - 340.0 + index * 172.0, s.y - 72.0, 164.0, 54.0)


func pages() -> int:
    return maxi(1, ceili(recipes().size() / float(PER_PAGE)))


func draw_button(index: int, title: String):
    var rect = button_rect(index)
    canvas.draw_rect(rect, Color("20394b"))
    canvas.draw_rect(rect, Color("80edcf"), false, 2.0)
    canvas.draw_string(
        ThemeDB.fallback_font, rect.position + Vector2(0, 34), title,
        HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 17, Color.WHITE
    )


func draw_screen():
    if not opened:
        return

    var s = screen_size()
    var font = ThemeDB.fallback_font
    var list = recipes()

    canvas.draw_rect(Rect2(Vector2.ZERO, s), Color(0.02, 0.05, 0.08, 0.96))

    var header = {"hand": "КРАФТ", "table": "ВЕРСТАК", "furnace": "ПЕЧЬ"}[mode]

    if mode != "furnace":
        header += "  %d/%d" % [page + 1, pages()]

    canvas.draw_string(font, Vector2(0, 36), header, HORIZONTAL_ALIGNMENT_CENTER, s.x, 24, Color("d7f7ee"))

    if mode == "furnace":
        var data = furnace()
        var parts = []

        for id in data["ready"]:
            parts.append("%s x%d" % [Items.title(id), data["ready"][id]])

        var status = "В очереди: %d  (%d%%)   Готово: %s" % [
            data["queue"].size(),
            int(data["progress"] / SMELT_TIME * 100.0),
            ", ".join(parts) if not parts.is_empty() else "нет"
        ]
        canvas.draw_string(font, Vector2(0, 70), status, HORIZONTAL_ALIGNMENT_CENTER, s.x, 18, Color("ffd59a"))

    for i in range(PER_PAGE):
        var index = page * PER_PAGE + i

        if index >= list.size():
            break

        var recipe = list[index]
        var rect = card_rect(i)
        var possible = has_all(recipe[2])
        var lines = []

        for id in recipe[2]:
            lines.append("%s %d/%d" % [Items.title(id), inventory().count_item(id), recipe[2][id]])

        canvas.draw_rect(rect, Color("263b48") if possible else Color("1b252d"))
        canvas.draw_rect(rect, Color("87ffe3") if possible else Color("3c4b55"), false, 2.0)

        var icon = Rect2(rect.position, Vector2(rect.size.y, rect.size.y))
        Items.draw_icon(canvas, icon, recipe[0])
        Items.draw_count(canvas, icon, recipe[1])

        var x = rect.position.x + rect.size.y + 4.0
        var width = rect.size.x - rect.size.y - 8.0

        canvas.draw_string(
            font, Vector2(x, rect.position.y + rect.size.y * 0.42), Items.title(recipe[0]),
            HORIZONTAL_ALIGNMENT_LEFT, width, 17, Color.WHITE if possible else Color("8a969d")
        )
        canvas.draw_string(
            font, Vector2(x, rect.position.y + rect.size.y * 0.76), ", ".join(lines),
            HORIZONTAL_ALIGNMENT_LEFT, width, 13, Color("a9d8cc") if possible else Color("c98a80")
        )

    if mode == "furnace":
        draw_button(1, "ЗАБРАТЬ")
    else:
        draw_button(0, "НАЗАД")
        draw_button(1, "ДАЛЬШЕ")

    draw_button(3, "ЗАКРЫТЬ")


func _input(event):
    if not opened:
        return

    get_viewport().set_input_as_handled()

    if not event is InputEventScreenTouch or not event.pressed:
        return

    var point = event.position

    if button_rect(3).has_point(point):
        close()
        return

    if mode == "furnace":
        if button_rect(1).has_point(point):
            collect()
    elif button_rect(0).has_point(point):
        page = posmod(page - 1, pages())
    elif button_rect(1).has_point(point):
        page = posmod(page + 1, pages())

    var list = recipes()

    for i in range(PER_PAGE):
        var index = page * PER_PAGE + i

        if index < list.size() and card_rect(i).has_point(point):
            craft(list[index])
            break

    canvas.queue_redraw()


func smelt(delta: float):
    for pos in furnaces:
        var data = furnaces[pos]

        if data["queue"].is_empty():
            data["progress"] = 0.0
            continue

        data["progress"] += delta

        if data["progress"] >= SMELT_TIME:
            var entry = data["queue"].pop_front()
            var id = entry[0]
            data["ready"][id] = int(data["ready"].get(id, 0)) + 1
            data["progress"] = 0.0


func _process(delta):
    if opened and not combat.equipment_open:
        opened = false
        canvas.visible = false

    if game.playing or opened:
        smelt(delta)

        save_timer += delta

        if save_timer > 10.0:
            save_timer = 0.0
            save_furnaces()

    if opened:
        canvas.queue_redraw()
