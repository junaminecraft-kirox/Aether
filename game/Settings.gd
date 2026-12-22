extends Node

const Controls = preload("res://Controls.gd")

const SAVE_PATH = "user://aether_settings_04.cfg"

var game
var combat
var environment: Environment

var layer: CanvasLayer
var settings_button: Button
var background: ColorRect
var panel: PanelContainer
var content: VBoxContainer
var fps_label: Label

var opened = false
var fps_timer = 0.0
var save_delay = -1.0

var defaults = {
    "weapon_size": 100,
    "weapon_angle": 10,
    "weapon_x": 0,
    "weapon_y": 0,
    "weapon_depth": 0,
    "show_hand": true,
    "clouds_enabled": true,
    "vegetation_enabled": true,
    "distance": 5,
    "resolution": 85,
    "fps": 60,
    "show_fps": true,
    "fov": 78,
    "brightness": 90,
    "saturation": 105,
    "fog": 45,
    "shadows": true,
    "shadow_distance": 64,
    "msaa": 1,
    "sensitivity": 100,
    "vertical": 100,
    "invert": false
}

var values = {}


func _ready():
    combat = get_parent()
    game = combat.get_parent()

    values = defaults.duplicate(true)

    load_settings()
    find_environment()
    build_interface()
    apply_settings()


func find_environment():
    for node in game.get_children():
        if node is WorldEnvironment:
            environment = node.environment
            return


func load_settings():
    var cfg = ConfigFile.new()

    if cfg.load(SAVE_PATH) != OK:
        return

    for key in defaults:
        values[key] = cfg.get_value(
            "settings",
            key,
            defaults[key]
        )


func save_settings():
    var cfg = ConfigFile.new()

    for key in values:
        cfg.set_value(
            "settings",
            key,
            values[key]
        )

    cfg.save(SAVE_PATH)
    save_delay = -1.0


func apply_settings():
    apply_vegetation_settings()
    apply_custom_settings()
    Engine.max_fps = int(values["fps"])

    if is_instance_valid(game.world):
        game.world.radius = int(
            values["distance"]
        )

    if is_instance_valid(game.camera):
        game.camera.fov = float(
            values["fov"]
        )

        game.camera.far = maxf(
            180.0,
            float(values["distance"]) * 19.0
        )

    var viewport = get_viewport()

    viewport.scaling_3d_scale = (
        float(values["resolution"]) / 100.0
    )

    match int(values["msaa"]):
        0:
            viewport.msaa_3d = Viewport.MSAA_DISABLED
        1:
            viewport.msaa_3d = Viewport.MSAA_2X
        2:
            viewport.msaa_3d = Viewport.MSAA_4X
        3:
            viewport.msaa_3d = Viewport.MSAA_8X

    if is_instance_valid(game.sun):
        game.sun.shadow_enabled = bool(
            values["shadows"]
        )

        game.sun.directional_shadow_max_distance = float(
            values["shadow_distance"]
        )

        game.sun.light_energy = 0.95

    if environment != null:
        environment.tonemap_exposure = (
            float(values["brightness"]) / 100.0
        )

        environment.adjustment_enabled = true

        environment.adjustment_saturation = (
            float(values["saturation"]) / 100.0
        )

        environment.fog_enabled = (
            int(values["fog"]) > 0
        )

        environment.fog_density = (
            float(values["fog"]) * 0.0001
        )

        environment.ambient_light_energy = 0.68


func make_style(
    color: Color,
    border: Color,
    radius: int = 15
) -> StyleBoxFlat:

    var style = StyleBoxFlat.new()

    style.bg_color = color
    style.border_color = border

    style.set_border_width_all(2)
    style.set_corner_radius_all(radius)

    style.content_margin_left = 16
    style.content_margin_right = 16
    style.content_margin_top = 10
    style.content_margin_bottom = 10

    return style


func make_button(text_value: String) -> Button:
    var button = Button.new()

    button.text = text_value
    button.custom_minimum_size = Vector2(150, 52)

    button.add_theme_font_size_override(
        "font_size",
        19
    )

    button.add_theme_color_override(
        "font_color",
        Color("e4f6ff")
    )

    button.add_theme_stylebox_override(
        "normal",
        make_style(
            Color("20394b"),
            Color("52798c")
        )
    )

    button.add_theme_stylebox_override(
        "hover",
        make_style(
            Color("2b4d60"),
            Color("83c1d4")
        )
    )

    button.add_theme_stylebox_override(
        "pressed",
        make_style(
            Color("24675e"),
            Color("80edcf")
        )
    )

    return button


func make_label(
    text_value: String,
    font_size: int = 18
) -> Label:

    var label = Label.new()

    label.text = text_value

    label.add_theme_font_size_override(
        "font_size",
        font_size
    )

    label.add_theme_color_override(
        "font_color",
        Color("e1eff5")
    )

    return label


func build_interface():
    layer = CanvasLayer.new()
    layer.layer = 25

    add_child(layer)

    settings_button = make_button(
        "НАСТРОЙКИ"
    )

    layer.add_child(settings_button)

    settings_button.pressed.connect(
        open_settings
    )

    fps_label = make_label(
        "FPS: --",
        17
    )

    fps_label.add_theme_color_override(
        "font_color",
        Color("8bffad")
    )

    fps_label.add_theme_color_override(
        "font_outline_color",
        Color.BLACK
    )

    fps_label.add_theme_constant_override(
        "outline_size",
        5
    )

    fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE

    layer.add_child(fps_label)

    background = ColorRect.new()
    background.color = Color(
        0.015,
        0.035,
        0.055,
        0.86
    )

    layer.add_child(background)

    background.set_anchors_and_offsets_preset(
        Control.PRESET_FULL_RECT
    )

    background.visible = false

    panel = PanelContainer.new()

    panel.add_theme_stylebox_override(
        "panel",
        make_style(
            Color("102433"),
            Color("60909e"),
            22
        )
    )

    background.add_child(panel)

    var main_box = VBoxContainer.new()

    main_box.add_theme_constant_override(
        "separation",
        9
    )

    panel.add_child(main_box)

    var header = HBoxContainer.new()
    main_box.add_child(header)

    var title = make_label(
        "Н А С Т Р О Й К И",
        25
    )

    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL

    title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

    title.add_theme_color_override(
        "font_color",
        Color("b6f5eb")
    )

    header.add_child(title)

    var reset_button = make_button(
        "СБРОСИТЬ"
    )

    reset_button.pressed.connect(
        reset_settings
    )

    header.add_child(reset_button)

    var close_button = make_button(
        "ГОТОВО"
    )

    close_button.pressed.connect(
        close_settings
    )

    header.add_child(close_button)

    var scroll = ScrollContainer.new()

    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL

    scroll.horizontal_scroll_mode = (
        ScrollContainer.SCROLL_MODE_DISABLED
    )

    scroll.scroll_deadzone = 12

    main_box.add_child(scroll)

    content = VBoxContainer.new()

    content.size_flags_horizontal = Control.SIZE_EXPAND_FILL

    content.add_theme_constant_override(
        "separation",
        12
    )

    scroll.add_child(content)

    build_options()
    update_layout()

    get_viewport().size_changed.connect(
        update_layout
    )


func update_layout():
    var screen = get_viewport().get_visible_rect().size

    settings_button.position = Vector2(
        screen.x - 200,
        22
    )

    settings_button.size = Vector2(
        180,
        55
    )

    fps_label.position = Vector2(
        screen.x * 0.5 - 38,
        8
    )

    panel.size = Vector2(
        minf(screen.x - 50, 920),
        screen.y - 36
    )

    panel.position = (
        screen - panel.size
    ) * 0.5


func add_section(text_value: String):
    var label = make_label(
        text_value,
        22
    )

    label.add_theme_color_override(
        "font_color",
        Color("67e4c2")
    )

    label.custom_minimum_size.y = 40

    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

    content.add_child(label)

    var line = HSeparator.new()

    content.add_child(line)


func add_slider(
    title: String,
    key: String,
    minimum: float,
    maximum: float,
    increment: float,
    suffix: String
):
    var row = HBoxContainer.new()

    row.custom_minimum_size.y = 56

    content.add_child(row)

    var label = make_label(title)

    label.custom_minimum_size.x = 300
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

    row.add_child(label)

    var slider = HSlider.new()

    slider.min_value = minimum
    slider.max_value = maximum
    slider.step = increment
    slider.value = float(values[key])

    slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL

    slider.custom_minimum_size = Vector2(
        130,
        48
    )

    row.add_child(slider)

    var number = make_label(
        str(int(slider.value)) + suffix,
        18
    )

    number.custom_minimum_size.x = 105

    number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

    number.add_theme_color_override(
        "font_color",
        Color("8ee7ff")
    )

    row.add_child(number)

    slider.value_changed.connect(
        func(new_value: float):
            values[key] = int(new_value)
            number.text = str(int(new_value)) + suffix
            save_delay = 0.7
    )

    slider.drag_ended.connect(
        func(_changed: bool):
            apply_settings()
    )


func add_toggle(
    title: String,
    key: String
):
    var row = HBoxContainer.new()

    row.custom_minimum_size.y = 53

    content.add_child(row)

    var label = make_label(title)

    label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

    row.add_child(label)

    var button = make_button("")

    button.text = "ВКЛ" if values[key] else "ВЫКЛ"

    row.add_child(button)

    button.pressed.connect(
        func():
            values[key] = not values[key]
            button.text = "ВКЛ" if values[key] else "ВЫКЛ"
            save_delay = 0.5
            apply_settings()
    )


func add_choice(
    title: String,
    key: String,
    options: Array,
    names: Array
):
    var row = HBoxContainer.new()

    row.custom_minimum_size.y = 54

    content.add_child(row)

    var label = make_label(title)

    label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

    row.add_child(label)

    var index = options.find(values[key])

    if index < 0:
        index = 0

    var button = make_button(
        str(names[index])
    )

    button.custom_minimum_size.x = 215

    row.add_child(button)

    button.pressed.connect(
        func():
            var current = options.find(values[key])
            var next = (current + 1) % options.size()

            values[key] = options[next]
            button.text = str(names[next])

            save_delay = 0.5
            apply_settings()
    )


func build_options():
    for child in content.get_children():
        content.remove_child(child)
        child.queue_free()

    add_section("ГРАФИКА И ПРОИЗВОДИТЕЛЬНОСТЬ")

    add_slider(
        "Дальность прорисовки",
        "distance",
        3, 10, 1,
        " ч."
    )

    add_slider(
        "Разрешение рендера",
        "resolution",
        50, 100, 5,
        "%"
    )

    add_choice(
        "Ограничение FPS",
        "fps",
        [30, 45, 60, 90, 120, 0],
        ["30 FPS", "45 FPS", "60 FPS",
        "90 FPS", "120 FPS", "Без лимита"]
    )

    add_toggle(
        "Показывать FPS",
        "show_fps"
    )

    add_choice(
        "Сглаживание",
        "msaa",
        [0, 1, 2, 3],
        ["ВЫКЛ", "MSAA 2x",
        "MSAA 4x", "MSAA 8x"]
    )

    add_slider(
        "Поле зрения",
        "fov",
        60, 110, 1,
        "°"
    )

    add_section("ОСВЕЩЕНИЕ И АТМОСФЕРА")

    add_slider(
        "Яркость",
        "brightness",
        50, 150, 5,
        "%"
    )

    add_slider(
        "Насыщенность",
        "saturation",
        0, 150, 5,
        "%"
    )

    add_slider(
        "Плотность тумана",
        "fog",
        0, 100, 5,
        "%"
    )

    add_toggle(
        "Динамические тени",
        "shadows"
    )

    add_slider(
        "Дальность теней",
        "shadow_distance",
        16, 128, 8,
        " м"
    )

    add_section("РУКА И ОРУЖИЕ")

    add_toggle(
        "Показывать руку и предмет",
        "show_hand"
    )

    add_slider(
        "Размер меча",
        "weapon_size",
        60, 160, 5,
        "%"
    )

    add_slider(
        "Наклон меча",
        "weapon_angle",
        -30, 70, 1,
        "°"
    )

    add_slider(
        "Положение по горизонтали",
        "weapon_x",
        -100, 100, 2,
        ""
    )

    add_slider(
        "Положение по вертикали",
        "weapon_y",
        -100, 100, 2,
        ""
    )

    add_slider(
        "Отдаление оружия",
        "weapon_depth",
        -50, 50, 2,
        ""
    )

    add_section("ОКРУЖАЮЩИЙ МИР")

    add_toggle(
        "Объёмные облака",
        "clouds_enabled"
    )

    add_toggle(
        "Трава и цветы",
        "vegetation_enabled"
    )

    add_section("УПРАВЛЕНИЕ")

    var edit_button = make_button("ИЗМЕНИТЬ КНОПКИ")
    edit_button.pressed.connect(open_control_editor)
    content.add_child(edit_button)

    add_slider(
        "Чувствительность",
        "sensitivity",
        20, 250, 5,
        "%"
    )

    add_slider(
        "Вертикальная чувствительность",
        "vertical",
        20, 250, 5,
        "%"
    )

    add_toggle(
        "Инверсия по вертикали",
        "invert"
    )

    add_section("AETHER  •  ALPHA 0.10")

    var info = make_label(
        "Настройки сохраняются автоматически.",
        16
    )

    info.add_theme_color_override(
        "font_color",
        Color("849fae")
    )

    content.add_child(info)


func open_settings():
    if game.playing:
        return

    opened = true

    settings_button.visible = false
    background.visible = true

    game.menu.visible = false
    game.set_process_input(false)

    update_layout()


func open_control_editor():
    var editor = preload("res://ControlEditor.gd").new()
    background.visible = false
    editor.closed.connect(
        func():
            background.visible = true
    )
    add_child(editor)


func close_settings():
    opened = false

    background.visible = false
    settings_button.visible = true

    game.menu.visible = true
    game.set_process_input(true)

    apply_settings()
    save_settings()


func reset_settings():
    values = defaults.duplicate(true)

    build_options()
    apply_settings()
    save_settings()


func _input(event):
    if opened:
        return

    if not game.playing:
        return

    if combat.equipment_open:
        return

    if event is InputEventScreenDrag:
        if event.index != game.look_id:
            return

        var dx = event.relative.x
        var dy = event.relative.y

        var horizontal = (
            float(values["sensitivity"]) / 100.0
        )

        var vertical = (
            float(values["vertical"]) / 100.0
        )

        if values["invert"]:
            vertical *= -1.0

        game.yaw -= dx * 0.004 * horizontal

        game.pitch = clampf(
            game.pitch - dy * 0.004 * vertical,
            -1.46,
            1.46
        )

        game.previous_touch = event.position

        get_viewport().set_input_as_handled()


func _process(delta):
    if not custom_ready:
        apply_custom_settings()

    settings_button.visible = (
        not game.playing and not opened
    )

    fps_label.visible = (
        bool(values["show_fps"])
        and game.playing
        and not combat.equipment_open
    )

    fps_timer += delta

    if fps_timer >= 0.35:
        fps_timer = 0.0

        var current_fps = Engine.get_frames_per_second()

        fps_label.text = (
            "FPS: " + str(current_fps)
        )

        var color = Color("83ffa4")

        if current_fps < 50:
            color = Color("ffd272")

        if current_fps < 30:
            color = Color("ff6868")

        fps_label.add_theme_color_override(
            "font_color",
            color
        )

    if save_delay >= 0.0:
        save_delay -= delta

        if save_delay <= 0.0:
            apply_settings()
            save_settings()


func _notification(what):
    if what == NOTIFICATION_APPLICATION_PAUSED:
        if not values.is_empty():
            save_settings()


var custom_atmosphere = null
var custom_ready = false


func apply_custom_settings():
    if not is_instance_valid(combat):
        return

    if not is_instance_valid(combat.hand):
        return

    var size_value = (
        float(values.get("weapon_size", 100)) / 100.0
    )

    var angle_value = float(
        values.get("weapon_angle", 10)
    )

    var offset = Vector3(
        float(values.get("weapon_x", 0)) * 0.001,
        float(values.get("weapon_y", 0)) * 0.001,
        -float(values.get("weapon_depth", 0)) * 0.001
    )

    combat.hand.configure_weapon(
        size_value,
        angle_value,
        offset,
        bool(values.get("show_hand", true))
    )

    if not is_instance_valid(custom_atmosphere):
        for child in combat.get_children():
            if child.has_method("update_clouds"):
                custom_atmosphere = child
                break

    if is_instance_valid(custom_atmosphere):
        if is_instance_valid(custom_atmosphere.cloud_root):
            custom_atmosphere.cloud_root.visible = bool(
                values.get("clouds_enabled", true)
            )

            custom_ready = true



func apply_vegetation_settings():
    if not is_instance_valid(game):
        return

    if not is_instance_valid(game.world):
        return

    var enabled = bool(
        values.get("vegetation_enabled", true)
    )

    game.world.set_meta(
        "vegetation_enabled",
        enabled
    )

    for plant in get_tree().get_nodes_in_group(
        "aether_vegetation"
    ):
        if is_instance_valid(plant):
            plant.visible = enabled

