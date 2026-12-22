extends CanvasLayer

# Инвентарь: в выживании 36 слотов, в творческом все предметы бесконечны.
const Items = preload("res://Items.gd")
const SAVE_PATH = "user://aether_inventory.cfg"

var game
var combat
var canvas: Control

var survival_slots = []
var creative_slots = []
var active = 0
var opened = false
var picked = -1
var last_creative = true


func _ready():
    combat = get_parent()
    game = combat.get_parent()
    combat.inventory = self
    game.set_meta("aether_inventory", self)

    layer = 22

    canvas = Control.new()
    add_child(canvas)
    canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
    canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    canvas.draw.connect(draw_screen)
    canvas.visible = false

    load_inventory()
    last_creative = is_creative()
    call_deferred("apply_selected")


func is_creative() -> bool:
    var modes = game.get_meta("aether_game_modes", null)

    if is_instance_valid(modes):
        return modes.is_creative()

    return true


func empty_slot() -> Dictionary:
    return {"id": 0, "count": 0}


func slots() -> Array:
    return creative_slots if is_creative() else survival_slots


func load_inventory():
    survival_slots.clear()
    creative_slots.clear()

    for i in range(36):
        survival_slots.append(empty_slot())

    var start = [1, 2, 3, 4, 8, 10, 104, 105, 106]

    for id in start:
        creative_slots.append({"id": id, "count": 1})

    var cfg = ConfigFile.new()

    if cfg.load(SAVE_PATH) != OK:
        return

    read_slots(survival_slots, cfg.get_value("inventory", "survival", []))
    read_slots(creative_slots, cfg.get_value("inventory", "creative", []))
    active = clampi(int(cfg.get_value("inventory", "active", 0)), 0, 8)


func read_slots(target: Array, source):
    if not source is Array:
        return

    for i in range(mini(target.size(), source.size())):
        var id = int(source[i].get("id", 0))
        var count = int(source[i].get("count", 0))

        if Items.exists(id) and count > 0:
            target[i] = {"id": id, "count": count}
        else:
            target[i] = empty_slot()


func save_inventory():
    var cfg = ConfigFile.new()
    cfg.set_value("inventory", "survival", survival_slots)
    cfg.set_value("inventory", "creative", creative_slots)
    cfg.set_value("inventory", "active", active)
    cfg.save(SAVE_PATH)


func held_id() -> int:
    return int(slots()[active]["id"])


func held_block() -> int:
    var id = held_id()
    return id if Items.is_block(id) else 0


func apply_selected():
    if not is_instance_valid(combat.hand):
        return

    var id = held_id()

    if Items.is_sword(id):
        combat.selected = id - Items.SWORD_BASE
        combat.hand.equip_sword(combat.selected)
    else:
        combat.selected = -1
        game.selected = id if Items.is_block(id) else 0
        combat.hand.equip_block()


func select_hotbar(index: int):
    active = clampi(index, 0, 8)
    apply_selected()

    if held_id() > 0:
        game.notify(Items.title(held_id()), 1.2)

    save_inventory()


func consume_held():
    if is_creative():
        return

    var slot = survival_slots[active]
    slot["count"] -= 1

    if slot["count"] <= 0:
        survival_slots[active] = empty_slot()

    apply_selected()
    save_inventory()


# Возвращает то, что не поместилось.
func add_item(id: int, count: int) -> int:
    for slot in survival_slots:
        if count > 0 and slot["id"] == id:
            var space = Items.max_stack(id) - int(slot["count"])
            var moved = mini(space, count)
            slot["count"] += moved
            count -= moved

    for i in range(survival_slots.size()):
        if count > 0 and survival_slots[i]["id"] == 0:
            var moved = mini(Items.max_stack(id), count)
            survival_slots[i] = {"id": id, "count": moved}
            count -= moved

    apply_selected()
    save_inventory()
    return count


func open():
    opened = true
    picked = -1
    combat.open_equipment()
    canvas.visible = true
    canvas.queue_redraw()


func close():
    opened = false
    canvas.visible = false
    combat.close_equipment()
    apply_selected()
    save_inventory()


func screen_size() -> Vector2:
    return get_viewport().get_visible_rect().size


func cell() -> float:
    var s = screen_size()
    return minf(82.0, minf((s.x - 60.0) / 9.0, (s.y - 170.0) / 4.0))


# index 0-8 это панель быстрого доступа (нижний ряд).
func slot_rect(index: int) -> Rect2:
    var s = screen_size()
    var c = cell()
    var column = index % 9
    var row = 3

    if index >= 9:
        row = int(index / 9) - 1

    var origin = Vector2(s.x * 0.5 - c * 4.5, 62.0)
    var extra = 10.0 if row == 3 else 0.0

    return Rect2(
        origin + Vector2(column * c + 2.0, row * c + 2.0 + extra),
        Vector2(c - 4.0, c - 4.0)
    )


func palette_rect(index: int) -> Rect2:
    var s = screen_size()
    var c = cell()
    var origin = Vector2(s.x * 0.5 - c * 4.5, 62.0)

    return Rect2(
        origin + Vector2((index % 9) * c + 2.0, int(index / 9) * c + 2.0),
        Vector2(c - 4.0, c - 4.0)
    )


func button_rect(index: int) -> Rect2:
    var s = screen_size()
    return Rect2(s.x * 0.5 - 330.0 + index * 225.0, s.y - 72.0, 210.0, 54.0)


func button_names() -> Array:
    if is_creative():
        return ["МИШЕНЬ", "ОЧИСТИТЬ СЛОТ", "ЗАКРЫТЬ"]

    return ["РАЗДЕЛИТЬ", "ВЫБРОСИТЬ", "ЗАКРЫТЬ"]


func draw_slot(rect: Rect2, slot: Dictionary, highlight: bool):
    canvas.draw_rect(rect, Color("263b48"))
    canvas.draw_rect(
        rect,
        Color("87ffe3") if highlight else Color("536c79"),
        false,
        3.0 if highlight else 1.0
    )

    if slot["id"] > 0:
        Items.draw_icon(canvas, rect, slot["id"])
        Items.draw_count(canvas, rect, slot["count"])


func draw_screen():
    if not opened:
        return

    var s = screen_size()
    var font = ThemeDB.fallback_font
    var chosen = picked

    canvas.draw_rect(Rect2(Vector2.ZERO, s), Color(0.02, 0.05, 0.08, 0.94))

    if is_creative():
        var ids = Items.all_ids()
        chosen = active

        for i in range(ids.size()):
            draw_slot(palette_rect(i), {"id": ids[i], "count": 1}, false)

        for i in range(9):
            draw_slot(slot_rect(i), creative_slots[i], i == active)
    else:
        for i in range(36):
            draw_slot(slot_rect(i), survival_slots[i], i == picked)

    var header = "ИНВЕНТАРЬ"

    if chosen >= 0 and slots()[chosen]["id"] > 0:
        header = Items.title(slots()[chosen]["id"])

    canvas.draw_string(
        font, Vector2(0, 38), header,
        HORIZONTAL_ALIGNMENT_CENTER, s.x, 24, Color("d7f7ee")
    )

    var names = button_names()

    for i in range(3):
        var rect = button_rect(i)
        canvas.draw_rect(rect, Color("20394b"))
        canvas.draw_rect(rect, Color("80edcf"), false, 2.0)
        canvas.draw_string(
            font, rect.position + Vector2(0, 34), names[i],
            HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 17, Color.WHITE
        )


func press_button(index: int):
    if index == 2:
        close()
        return

    if is_creative():
        if index == 0:
            combat.spawn_request = true
            close()
        else:
            creative_slots[active] = empty_slot()
        return

    if picked < 0 or survival_slots[picked]["id"] == 0:
        return

    if index == 1:
        survival_slots[picked] = empty_slot()
        picked = -1
        return

    var half = int(survival_slots[picked]["count"] / 2)

    for i in range(36):
        if half > 0 and survival_slots[i]["id"] == 0:
            survival_slots[i] = {"id": survival_slots[picked]["id"], "count": half}
            survival_slots[picked]["count"] -= half
            return


func tap_survival(index: int):
    if picked < 0:
        if survival_slots[index]["id"] > 0:
            picked = index

            if index < 9:
                active = index
        return

    if picked == index:
        picked = -1
        return

    var from = survival_slots[picked]
    var to = survival_slots[index]

    if from["id"] == to["id"]:
        var space = Items.max_stack(to["id"]) - int(to["count"])
        var moved = mini(space, int(from["count"]))
        to["count"] += moved
        from["count"] -= moved

        if from["count"] <= 0:
            survival_slots[picked] = empty_slot()
    else:
        survival_slots[picked] = to
        survival_slots[index] = from

    picked = -1


func _input(event):
    if not opened:
        return

    get_viewport().set_input_as_handled()

    if not event is InputEventScreenTouch or not event.pressed:
        return

    var point = event.position

    for i in range(3):
        if button_rect(i).has_point(point):
            press_button(i)
            canvas.queue_redraw()
            return

    if is_creative():
        var ids = Items.all_ids()

        for i in range(ids.size()):
            if palette_rect(i).has_point(point):
                creative_slots[active] = {"id": ids[i], "count": 1}

        for i in range(9):
            if slot_rect(i).has_point(point):
                active = i
    else:
        for i in range(36):
            if slot_rect(i).has_point(point):
                tap_survival(i)
                break

    canvas.queue_redraw()


func _process(_delta):
    if opened and not combat.equipment_open:
        opened = false
        canvas.visible = false
        save_inventory()

    var creative = is_creative()

    if creative != last_creative:
        last_creative = creative
        apply_selected()
