extends Node

const Controls = preload("res://Controls.gd")

const SAVE_PATH = "user://aether_mode_04.cfg"

var game
var combat
var atmosphere

var creative = true
var flying = false

var ascend = false
var descend = false

var ascend_id = -1
var descend_id = -1
var flight_button_id = -1

var last_jump_time = -1000

var layer: CanvasLayer
var canvas: Control
var mode_button: Button

var font: Font

var normal_color = Color(
    0.04, 0.11, 0.16, 0.62
)

var selected_color = Color(
    0.06, 0.42, 0.38, 0.82
)

var icon_color = Color(
    0.90, 1.0, 1.0, 1.0
)


func _ready():
    combat = get_parent()
    game = combat.get_parent()

    font = ThemeDB.fallback_font

    load_mode()

    game.set_meta(
        "aether_game_modes",
        self
    )

    find_atmosphere()
    create_interface()

    print(
        "AETHER: Game mode module ready"
    )


func find_atmosphere():
    for child in combat.get_children():
        if child.has_method("get_move_speed"):
            atmosphere = child
            return


func save_mode():
    var config = ConfigFile.new()

    config.set_value(
        "game",
        "creative",
        creative
    )

    config.save(SAVE_PATH)


func load_mode():
    var config = ConfigFile.new()

    if config.load(SAVE_PATH) == OK:
        creative = bool(
            config.get_value(
                "game",
                "creative",
                true
            )
        )


func make_style(
    background: Color,
    border: Color
) -> StyleBoxFlat:

    var style = StyleBoxFlat.new()

    style.bg_color = background
    style.border_color = border

    style.set_border_width_all(2)
    style.set_corner_radius_all(14)

    style.content_margin_left = 13
    style.content_margin_right = 13
    style.content_margin_top = 9
    style.content_margin_bottom = 9

    return style


func create_interface():
    layer = CanvasLayer.new()
    layer.layer = 15

    add_child(layer)

    canvas = Control.new()

    layer.add_child(canvas)

    canvas.set_anchors_and_offsets_preset(
        Control.PRESET_FULL_RECT
    )

    canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE

    canvas.draw.connect(draw_flight_interface)

    mode_button = Button.new()

    layer.add_child(mode_button)

    mode_button.custom_minimum_size = Vector2(
        275,
        57
    )

    mode_button.add_theme_font_size_override(
        "font_size",
        18
    )

    mode_button.add_theme_color_override(
        "font_color",
        Color("efffff")
    )

    mode_button.pressed.connect(
        switch_mode
    )

    update_mode_button()
    update_layout()

    get_viewport().size_changed.connect(
        update_layout
    )


func update_layout():
    var s = get_viewport().get_visible_rect().size

    mode_button.position = Vector2(
        22,
        s.y - 82
    )

    mode_button.size = Vector2(
        275,
        57
    )


func update_mode_button():
    var background = Color("194c45")
    var border = Color("66d8b4")

    if creative:
        mode_button.text = (
            "РЕЖИМ: ТВОРЧЕСКИЙ"
        )

    else:
        mode_button.text = (
            "РЕЖИМ: ВЫЖИВАНИЕ"
        )

        background = Color("59372c")
        border = Color("efaa77")

    mode_button.add_theme_stylebox_override(
        "normal",
        make_style(background, border)
    )

    mode_button.add_theme_stylebox_override(
        "hover",
        make_style(
            background.lightened(0.12),
            border
        )
    )

    mode_button.add_theme_stylebox_override(
        "pressed",
        make_style(
            background.lightened(0.22),
            Color.WHITE
        )
    )


func switch_mode():
    if game.playing:
        return

    creative = not creative

    stop_flying()

    update_mode_button()
    save_mode()


func is_creative() -> bool:
    return creative


func is_survival() -> bool:
    return not creative


func is_flying() -> bool:
    return creative and flying


func flight_position() -> Vector2:
    var s = get_viewport().get_visible_rect().size

    return Controls.pos("fly", s)


func down_position() -> Vector2:
    var s = get_viewport().get_visible_rect().size

    return Controls.pos("down", s)


func jump_position() -> Vector2:
    var s = get_viewport().get_visible_rect().size

    return Controls.pos("jump", s)


func draw_button(
    center: Vector2,
    selected: bool
):
    var background = normal_color

    var border = Color(
        0.74, 0.93, 1.0, 0.7
    )

    if selected:
        background = selected_color
        border = Color("7affe3")

    canvas.draw_circle(
        center + Vector2(0, 3),
        35.0,
        Color(0, 0, 0, 0.13)
    )

    canvas.draw_circle(
        center,
        34.0,
        background
    )

    canvas.draw_arc(
        center,
        34.0,
        0.0,
        TAU,
        48,
        border,
        2.0,
        true
    )


func draw_line_icon(
    a: Vector2,
    b: Vector2,
    width: float = 3.0
):
    canvas.draw_line(
        a,
        b,
        icon_color,
        width,
        true
    )


func draw_flight_icon():
    var c = flight_position()

    draw_button(c, flying)

    var left_wing = PackedVector2Array([
        c + Vector2(-2, 4),
        c + Vector2(-19, -13),
        c + Vector2(-22, -5),
        c + Vector2(-15, 4),
        c + Vector2(-9, 6),
        c + Vector2(-5, 12)
    ])

    var right_wing = PackedVector2Array([
        c + Vector2(2, 4),
        c + Vector2(19, -13),
        c + Vector2(22, -5),
        c + Vector2(15, 4),
        c + Vector2(9, 6),
        c + Vector2(5, 12)
    ])

    canvas.draw_colored_polygon(
        left_wing,
        icon_color
    )

    canvas.draw_colored_polygon(
        right_wing,
        icon_color
    )

    draw_line_icon(
        c + Vector2(0, -5),
        c + Vector2(0, 15),
        3.5
    )

    canvas.draw_circle(
        c + Vector2(0, -10),
        3.5,
        icon_color
    )


func draw_down_icon():
    var c = down_position()

    draw_button(c, descend)

    draw_line_icon(
        c + Vector2(0, -16),
        c + Vector2(0, 15),
        4.5
    )

    draw_line_icon(
        c + Vector2(-13, 2),
        c + Vector2(0, 15),
        4.5
    )

    draw_line_icon(
        c + Vector2(13, 2),
        c + Vector2(0, 15),
        4.5
    )


func draw_flight_interface():
    if not game.playing:
        return

    if combat.equipment_open:
        return

    if not creative:
        return

    var s = get_viewport().get_visible_rect().size

    Controls.begin_draw(canvas, "fly", s)
    draw_flight_icon()
    Controls.end_draw(canvas)

    if flying:
        Controls.begin_draw(canvas, "down", s)
        draw_down_icon()
        Controls.end_draw(canvas)


func clear_flight_input():
    ascend = false
    descend = false

    ascend_id = -1
    descend_id = -1
    flight_button_id = -1


func stop_flying():
    var was_flying = flying

    flying = false

    clear_flight_input()

    last_jump_time = -1000

    if was_flying:
        if is_instance_valid(game.player):
            game.player.velocity = Vector3.ZERO


func toggle_flight():
    if not creative:
        return

    flying = not flying

    ascend = false
    descend = false

    ascend_id = -1
    descend_id = -1

    game.jump_request = false
    game.player.velocity = Vector3.ZERO

    if not is_instance_valid(atmosphere):
        find_atmosphere()

    if is_instance_valid(atmosphere):
        atmosphere.crouching = false

    if flying:
        game.notify(
            "Полёт включён",
            1.4
        )
    else:
        game.notify(
            "Полёт выключен",
            1.4
        )


func flight_velocity() -> Vector3:
    var movement: Vector2 = game.movement

    var direction = Vector3(
        movement.x,
        0.0,
        movement.y
    )

    direction = direction.rotated(
        Vector3.UP,
        game.yaw
    )

    var speed = 10.5

    if is_instance_valid(atmosphere):
        if atmosphere.running:
            speed = 17.0

    var velocity = direction * speed

    if ascend:
        velocity.y += 8.5

    if descend:
        velocity.y -= 8.5

    if game.player.global_position.y >= 125.0:
        velocity.y = minf(
            velocity.y,
            0.0
        )

    return velocity


func _input(event):
    if not game.playing:
        return

    if combat.equipment_open:
        return

    if not creative:
        return

    if event is InputEventScreenDrag:
        if (
            event.index == ascend_id
            or event.index == descend_id
            or event.index == flight_button_id
        ):
            get_viewport().set_input_as_handled()

        return

    if not event is InputEventScreenTouch:
        return

    if not event.pressed:
        if event.index == ascend_id:
            ascend = false
            ascend_id = -1

            get_viewport().set_input_as_handled()

        elif event.index == descend_id:
            descend = false
            descend_id = -1

            get_viewport().set_input_as_handled()

        elif event.index == flight_button_id:
            flight_button_id = -1

            get_viewport().set_input_as_handled()

        return

    var point = event.position

    if Controls.hit(
        "fly", point, get_viewport().get_visible_rect().size
    ):
        toggle_flight()

        flight_button_id = event.index

        get_viewport().set_input_as_handled()

        return

    if flying:
        if Controls.hit(
            "down", point, get_viewport().get_visible_rect().size
        ):
            descend = true
            descend_id = event.index

            get_viewport().set_input_as_handled()

            return

    if Controls.hit(
        "jump", point, get_viewport().get_visible_rect().size
    ):

        var now = Time.get_ticks_msec()

        if now - last_jump_time < 320:
            last_jump_time = -1000

            toggle_flight()

            if flying:
                ascend = true
                ascend_id = event.index

            get_viewport().set_input_as_handled()

            return

        last_jump_time = now

        if flying:
            ascend = true
            ascend_id = event.index

            get_viewport().set_input_as_handled()


func _process(_delta):
    mode_button.visible = (
        not game.playing
        and game.menu.visible
    )

    canvas.visible = (
        game.playing
        and creative
        and not combat.equipment_open
    )

    if not game.playing:
        if flying:
            stop_flying()

        clear_flight_input()

    if combat.equipment_open:
        clear_flight_input()

    canvas.self_modulate.a = Controls.opacity

    if canvas.visible:
        canvas.queue_redraw()
