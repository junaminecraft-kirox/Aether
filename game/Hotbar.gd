extends CanvasLayer

const Items = preload("res://Items.gd")

var game
var combat

var canvas: Control
var pulse = 0.0

var normal_style: StyleBoxFlat
var selected_style: StyleBoxFlat
var background_style: StyleBoxFlat


func _ready():
    combat = get_parent()
    game = combat.get_parent()
    layer = 12

    canvas = Control.new()
    add_child(canvas)
    canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
    canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    canvas.draw.connect(draw_hotbar)

    create_styles()
    canvas.visible = false


func make_style(
    fill: Color,
    border: Color,
    border_size: int,
    corners: int
) -> StyleBoxFlat:

    var style = StyleBoxFlat.new()

    style.bg_color = fill
    style.border_color = border

    style.set_border_width_all(border_size)
    style.set_corner_radius_all(corners)

    return style


func create_styles():
    background_style = make_style(
        Color("10202b"),
        Color("496172"),
        2,
        12
    )

    normal_style = make_style(
        Color("263b48"),
        Color("536c79"),
        1,
        7
    )

    selected_style = make_style(
        Color("294f53"),
        Color("87ffe3"),
        3,
        8
    )


func screen_size() -> Vector2:
    return get_viewport().get_visible_rect().size


func slot_size() -> float:
    var screen = screen_size()

    return minf(
        54.0,
        (screen.x - 480.0) / 9.0
    )


func slot_rect(index: int) -> Rect2:
    var screen = screen_size()

    var step = slot_size()

    var start_x = screen.x * 0.5 - step * 4.5

    return Rect2(
        start_x + float(index) * step + 2.0,
        screen.y - 74.0,
        step - 4.0,
        52.0
    )


func panel_rect() -> Rect2:
    var screen = screen_size()

    var width = maxf(
        slot_size() * 9.0 + 12.0,
        350.0
    )

    return Rect2(
        screen.x * 0.5 - width * 0.5,
        screen.y - 81.0,
        width,
        67.0
    )


func draw_hotbar():
    var inventory = combat.inventory

    if not game.playing or combat.equipment_open or not is_instance_valid(inventory):
        return

    canvas.draw_style_box(background_style, panel_rect())
    var slots = inventory.slots()

    for index in range(9):
        var rect = slot_rect(index)
        var selected = index == inventory.active

        canvas.draw_style_box(selected_style if selected else normal_style, rect)

        if slots[index]["id"] > 0:
            Items.draw_icon(canvas, rect, slots[index]["id"])

            if not inventory.is_creative():
                Items.draw_count(canvas, rect, slots[index]["count"])

        if selected:
            var glow = 0.43 + sin(pulse * 3.2) * 0.12
            canvas.draw_rect(
                Rect2(rect.position.x + 8.0, rect.end.y - 5.0, rect.size.x - 16.0, 2.0),
                Color(0.38, 1.0, 0.86, glow)
            )


func select_slot(index: int):
    if is_instance_valid(combat.inventory):
        combat.inventory.select_hotbar(index)
        canvas.queue_redraw()


func _input(event):
    if not game.playing:
        return

    if combat.equipment_open:
        return

    if not event is InputEventScreenTouch:
        return

    if not event.pressed:
        return

    var point = event.position

    if not panel_rect().has_point(point):
        return

    get_viewport().set_input_as_handled()

    for index in range(9):
        if slot_rect(index).grow(2.0).has_point(point):
            select_slot(index)
            return


func _process(delta):
    var should_show = (
        game.playing
        and not combat.equipment_open
    )

    canvas.visible = should_show

    if not should_show:
        return

    pulse += delta

    canvas.queue_redraw()
