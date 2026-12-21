extends CanvasLayer

var game
var combat

var canvas: Control
var atlas: Texture2D

var sword_slots = [4, 5, 6]

var active_slot = 0

var pulse = 0.0

var normal_style: StyleBoxFlat
var selected_style: StyleBoxFlat
var background_style: StyleBoxFlat

var sword_textures = []


func _ready():
    combat = get_parent()
    game = combat.get_parent()

    layer = 12

    atlas = load("res://NatureAtlas.png")

    sword_textures = [
        load("res://diamond_sword.png"),
        load("res://kotanium_sword.png"),
        load("res://bloodfang.png")
    ]

    canvas = Control.new()

    add_child(canvas)

    canvas.set_anchors_and_offsets_preset(
        Control.PRESET_FULL_RECT
    )

    canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE

    canvas.texture_filter = (
        CanvasItem.TEXTURE_FILTER_NEAREST
    )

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


func draw_block(rect: Rect2, id: int):
    if atlas == null:
        return

    var tile = id - 1

    var side_tile = tile
    var top_tile = tile

    if id == 1:
        side_tile = 7
        top_tile = 0

    if id == 4:
        side_tile = 3
        top_tile = 8

    var size = minf(
        rect.size.x - 13.0,
        35.0
    )

    var center = rect.get_center()

    var face = Rect2(
        center.x - size * 0.5,
        center.y - size * 0.5 + 3.0,
        size,
        size - 5.0
    )

    var top = Rect2(
        face.position.x,
        face.position.y - 5.0,
        size,
        6.0
    )

    var source = Rect2(
        float(side_tile * 16),
        0.0,
        16.0,
        16.0
    )

    var top_source = Rect2(
        float(top_tile * 16),
        0.0,
        16.0,
        16.0
    )

    canvas.draw_rect(
        face.grow(1.0),
        Color(0.0, 0.0, 0.0, 0.7)
    )

    canvas.draw_texture_rect_region(
        atlas,
        face,
        source,
        Color.WHITE
    )

    canvas.draw_texture_rect_region(
        atlas,
        top,
        top_source,
        Color(1.12, 1.12, 1.12)
    )

    canvas.draw_rect(
        Rect2(
            face.end.x - 3.0,
            face.position.y,
            3.0,
            face.size.y
        ),
        Color(0.0, 0.0, 0.0, 0.23)
    )

    canvas.draw_rect(
        Rect2(
            face.position.x,
            face.end.y - 3.0,
            face.size.x,
            3.0
        ),
        Color(0.0, 0.0, 0.0, 0.17)
    )


func draw_sword(rect: Rect2, index: int):
    if index < 0:
        return

    if index >= sword_textures.size():
        return

    var texture = sword_textures[index]

    if texture == null:
        return

    var side = minf(
        rect.size.x - 7.0,
        44.0
    )

    var icon = Rect2(
        rect.get_center() - Vector2.ONE * side * 0.5,
        Vector2.ONE * side
    )

    canvas.draw_texture_rect(
        texture,
        icon,
        false
    )


func draw_hotbar():
    if not game.playing:
        return

    if combat.equipment_open:
        return

    var background = panel_rect()

    canvas.draw_style_box(
        background_style,
        background
    )

    for index in range(9):
        var rect = slot_rect(index)

        var selected = index == active_slot

        if selected:
            canvas.draw_style_box(
                selected_style,
                rect
            )
        else:
            canvas.draw_style_box(
                normal_style,
                rect
            )

        if index < 6:
            draw_block(
                rect,
                index + 1
            )
        else:
            draw_sword(
                rect,
                index - 6
            )

        if selected:
            var glow = (
                0.43 + sin(pulse * 3.2) * 0.12
            )

            canvas.draw_rect(
                Rect2(
                    rect.position.x + 8.0,
                    rect.end.y - 5.0,
                    rect.size.x - 16.0,
                    2.0
                ),
                Color(
                    0.38,
                    1.0,
                    0.86,
                    glow
                )
            )


func select_slot(index: int):
    if index < 0 or index >= 9:
        return

    active_slot = index

    if index < 6:
        game.selected = index + 1

        combat.selected = -1

        combat.hand.equip_block()

    else:
        var sword_id = sword_slots[index - 6]

        combat.equip(sword_id)

    canvas.queue_redraw()


func synchronize_slot():
    if combat.selected >= 0:
        var index = sword_slots.find(
            combat.selected
        )

        if index >= 0:
            active_slot = index + 6
        else:
            active_slot = -1

    else:
        active_slot = int(game.selected) - 1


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

    synchronize_slot()

    canvas.queue_redraw()
