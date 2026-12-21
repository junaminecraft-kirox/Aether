extends Node

const Controls = preload("res://Controls.gd")

var game
var combat

var layer: CanvasLayer
var canvas: Control

var running = false
var crouching = false

var camera_height = 1.62

var cloud_root: Node3D
var clouds: MultiMeshInstance3D
var cloud_parts = []

var cloud_time = 0.0
var cloud_timer = 0.0

var active_touches = {}

var normal_color = Color(0.055, 0.12, 0.17, 0.53)
var active_color = Color(0.08, 0.42, 0.38, 0.76)
var border_color = Color(0.76, 0.93, 0.98, 0.68)
var icon_color = Color(0.94, 0.99, 1.0, 0.96)

var font: Font


func _ready():
    combat = get_parent()
    game = combat.get_parent()

    font = ThemeDB.fallback_font

    create_interface()
    create_clouds()

    camera_height = game.camera.position.y

    call_deferred("replace_old_controls")


func replace_old_controls():
    var old_draw = Callable(
        game,
        "draw_controls"
    )

    if game.hud.draw.is_connected(old_draw):
        game.hud.draw.disconnect(old_draw)
        game.hud.queue_redraw()

    if is_instance_valid(game.quest):
        game.quest.visible = false

    print("AETHER: New controls installed")


func create_interface():
    layer = CanvasLayer.new()
    layer.layer = 10

    add_child(layer)

    canvas = Control.new()

    layer.add_child(canvas)

    canvas.set_anchors_and_offsets_preset(
        Control.PRESET_FULL_RECT
    )

    canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE

    canvas.draw.connect(draw_interface)

    canvas.visible = false


func screen_size() -> Vector2:
    return get_viewport().get_visible_rect().size


func run_position() -> Vector2:
    var s = screen_size()

    return Controls.pos("run", s)


func crouch_position() -> Vector2:
    var s = screen_size()

    return Controls.pos("crouch", s)


func circle_button(
    center: Vector2,
    radius: float,
    active: bool = false
):
    var background = normal_color

    if active:
        background = active_color

    canvas.draw_circle(
        center + Vector2(0, 3),
        radius + 2.0,
        Color(0, 0, 0, 0.13)
    )

    canvas.draw_circle(
        center,
        radius,
        background
    )

    var edge = border_color

    if active:
        edge = Color("82ffe0")

    canvas.draw_arc(
        center,
        radius,
        0.0,
        TAU,
        48,
        edge,
        2.0,
        true
    )


func line_icon(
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


func draw_crosshair():
    var c = screen_size() * 0.5

    var directions = [
        Vector2.LEFT,
        Vector2.RIGHT,
        Vector2.UP,
        Vector2.DOWN
    ]

    for direction in directions:
        var a = c + direction * 3.0
        var b = c + direction * 10.0

        canvas.draw_line(
            a,
            b,
            Color(0, 0, 0, 0.7),
            3.5,
            true
        )

        canvas.draw_line(
            a,
            b,
            Color.WHITE,
            1.8,
            true
        )

    canvas.draw_circle(
        c,
        1.1,
        Color.WHITE
    )


func draw_joystick():
    var center = game.stick_center()

    canvas.draw_circle(
        center,
        78.0,
        Color(0.035, 0.08, 0.12, 0.32)
    )

    canvas.draw_arc(
        center,
        78.0,
        0.0,
        TAU,
        64,
        Color(0.8, 0.96, 1.0, 0.43),
        2.0,
        true
    )

    canvas.draw_arc(
        center,
        61.0,
        0.0,
        TAU,
        64,
        Color(0.7, 0.9, 1.0, 0.16),
        1.5,
        true
    )

    var knob = (
        center + game.movement * 49.0
    )

    var knob_color = Color(
        0.68,
        0.89,
        0.94,
        0.67
    )

    if running:
        knob_color = Color(
            0.35,
            1.0,
            0.80,
            0.84
        )

    if crouching:
        knob_color = Color(
            1.0,
            0.79,
            0.4,
            0.82
        )

    canvas.draw_circle(
        knob,
        29.0,
        knob_color
    )

    canvas.draw_arc(
        knob,
        29.0,
        0.0,
        TAU,
        32,
        Color(1, 1, 1, 0.46),
        1.7,
        true
    )


func draw_jump():
    var s = screen_size()

    var c = Controls.pos("jump", s)

    circle_button(c, 43.0)

    line_icon(
        c + Vector2(0, 18),
        c + Vector2(0, -18),
        5.0
    )

    line_icon(
        c + Vector2(-15, -3),
        c + Vector2(0, -18),
        5.0
    )

    line_icon(
        c + Vector2(15, -3),
        c + Vector2(0, -18),
        5.0
    )


func draw_attack():
    var s = screen_size()

    var c = Controls.pos("attack", s)

    circle_button(
        c,
        43.0,
        combat.attack_timer > 0.0
    )

    line_icon(
        c + Vector2(-17, 17),
        c + Vector2(-6, 6),
        5.0
    )

    line_icon(
        c + Vector2(-16, -3),
        c + Vector2(3, 16),
        4.0
    )

    var blade = PackedVector2Array([
        c + Vector2(-10, 3),
        c + Vector2(11, -18),
        c + Vector2(20, -20),
        c + Vector2(18, -11),
        c + Vector2(-3, 10)
    ])

    canvas.draw_colored_polygon(
        blade,
        icon_color
    )

    canvas.draw_line(
        c + Vector2(-4, 4),
        c + Vector2(15, -15),
        Color("78b8ce"),
        2.0,
        true
    )


func draw_build():
    var s = screen_size()

    var c = Controls.pos("build", s)

    circle_button(c, 43.0)

    var top = c + Vector2(0, -20)
    var left = c + Vector2(-18, -10)
    var right = c + Vector2(18, -10)
    var middle = c

    var bottom = c + Vector2(0, 21)
    var lower_left = c + Vector2(-18, 11)
    var lower_right = c + Vector2(18, 11)

    line_icon(top, left)
    line_icon(top, right)

    line_icon(left, middle)
    line_icon(right, middle)

    line_icon(left, lower_left)
    line_icon(right, lower_right)

    line_icon(lower_left, bottom)
    line_icon(lower_right, bottom)

    line_icon(middle, bottom)


func draw_pause():
    var s = screen_size()

    var c = Controls.pos("pause", s)

    circle_button(c, 29.0)

    canvas.draw_rect(
        Rect2(
            c.x - 8.0,
            c.y - 11.0,
            5.0,
            22.0
        ),
        icon_color
    )

    canvas.draw_rect(
        Rect2(
            c.x + 3.0,
            c.y - 11.0,
            5.0,
            22.0
        ),
        icon_color
    )


func draw_run():
    var c = run_position()

    circle_button(c, 34.0, running)

    canvas.draw_circle(
        c + Vector2(6, -15),
        5.0,
        icon_color
    )

    line_icon(
        c + Vector2(3, -8),
        c + Vector2(-4, 4),
        4.0
    )

    line_icon(
        c + Vector2(2, -6),
        c + Vector2(-9, -8)
    )

    line_icon(
        c + Vector2(-9, -8),
        c + Vector2(-16, 0)
    )

    line_icon(
        c + Vector2(1, -7),
        c + Vector2(9, 0)
    )

    line_icon(
        c + Vector2(9, 0),
        c + Vector2(16, -4)
    )

    line_icon(
        c + Vector2(-4, 4),
        c + Vector2(-12, 15),
        4.0
    )

    line_icon(
        c + Vector2(-12, 15),
        c + Vector2(-19, 13)
    )

    line_icon(
        c + Vector2(-4, 4),
        c + Vector2(7, 7),
        4.0
    )

    line_icon(
        c + Vector2(7, 7),
        c + Vector2(12, 18),
        4.0
    )


func draw_crouch():
    var c = crouch_position()

    circle_button(c, 34.0, crouching)

    canvas.draw_circle(
        c + Vector2(7, -12),
        5.0,
        icon_color
    )

    line_icon(
        c + Vector2(3, -5),
        c + Vector2(-11, 3),
        4.0
    )

    line_icon(
        c + Vector2(-11, 3),
        c + Vector2(7, 6),
        4.0
    )

    line_icon(
        c + Vector2(7, 6),
        c + Vector2(-3, 15),
        4.0
    )

    line_icon(
        c + Vector2(-3, 15),
        c + Vector2(10, 15),
        4.0
    )

    line_icon(
        c + Vector2(3, -5),
        c + Vector2(13, 1)
    )

    line_icon(
        c + Vector2(13, 1),
        c + Vector2(18, 7)
    )


func draw_text(
    point: Vector2,
    text_value: String,
    size: int,
    color: Color
):
    canvas.draw_string_outline(
        font,
        point,
        text_value,
        HORIZONTAL_ALIGNMENT_LEFT,
        -1,
        size,
        4,
        Color(0, 0, 0, 0.72)
    )

    canvas.draw_string(
        font,
        point,
        text_value,
        HORIZONTAL_ALIGNMENT_LEFT,
        -1,
        size,
        color
    )


func draw_information():
    var p = game.player.global_position

    var coordinates = (
        "X: " + str(floori(p.x))
        + "   Y: " + str(floori(p.y))
        + "   Z: " + str(floori(p.z))
    )

    draw_text(
        Vector2(20, 30),
        coordinates,
        16,
        Color("e8f6ff")
    )

    var collected_count = 0
    var nearest = INF

    for i in range(game.collected.size()):
        if game.collected[i]:
            collected_count += 1
            continue

        var target = game.targets[i]

        var distance = Vector2(
            p.x,
            p.z
        ).distance_to(
            Vector2(target.x, target.y)
        )

        nearest = minf(nearest, distance)

    var quest_text = (
        "Кристаллы: "
        + str(collected_count)
        + " / "
        + str(game.collected.size())
    )

    if nearest != INF:
        quest_text += (
            "   •   "
            + str(roundi(nearest))
            + " м"
        )

    draw_text(
        Vector2(20, 55),
        quest_text,
        16,
        Color("a8f1ff")
    )


func draw_interface():
    if not game.playing:
        return

    if combat.equipment_open:
        return

    draw_crosshair()
    draw_scaled("stick", draw_joystick)
    draw_scaled("jump", draw_jump)
    draw_scaled("attack", draw_attack)
    draw_scaled("build", draw_build)
    draw_scaled("pause", draw_pause)
    draw_scaled("run", draw_run)
    draw_scaled("crouch", draw_crouch)
    draw_information()


func _input(event):
    if event is InputEventScreenTouch:
        if not event.pressed:
            if active_touches.has(event.index):
                active_touches.erase(event.index)
                get_viewport().set_input_as_handled()
            return

    if not game.playing:
        return

    if combat.equipment_open:
        return

    if event is InputEventScreenDrag:
        if active_touches.has(event.index):
            get_viewport().set_input_as_handled()
        return

    if not event is InputEventScreenTouch:
        return

    if not event.pressed:
        return

    var point = event.position

    if Controls.hit("run", point, screen_size()):
        running = not running

        if running:
            crouching = false

        active_touches[event.index] = true

        get_viewport().set_input_as_handled()

        return

    if Controls.hit("crouch", point, screen_size()):
        crouching = not crouching

        if crouching:
            running = false

        active_touches[event.index] = true

        get_viewport().set_input_as_handled()

        return


func draw_scaled(id: String, painter: Callable):
    Controls.begin_draw(canvas, id, screen_size())
    painter.call()
    Controls.end_draw(canvas)


func get_move_speed() -> float:
    if crouching:
        return 2.3

    if running:
        return 8.7

    return 5.8


func create_clouds():
    cloud_root = Node3D.new()

    game.add_child(cloud_root)

    clouds = MultiMeshInstance3D.new()

    cloud_root.add_child(clouds)

    clouds.cast_shadow = (
        GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    )

    var material = StandardMaterial3D.new()

    material.albedo_color = Color("e8f1f7")
    material.roughness = 1.0
    material.metallic = 0.0

    var cube = BoxMesh.new()

    cube.size = Vector3.ONE
    cube.material = material

    var mesh = MultiMesh.new()

    mesh.transform_format = MultiMesh.TRANSFORM_3D
    mesh.mesh = cube

    var random = RandomNumberGenerator.new()

    random.seed = 426715

    for i in range(30):
        var x = random.randf_range(
            -145.0,
            145.0
        )

        var z = random.randf_range(
            -145.0,
            145.0
        )

        var y = random.randf_range(
            52.0 + float(game.world.LIFT),
            64.0 + float(game.world.LIFT)
        )

        var pieces = random.randi_range(
            3,
            6
        )

        for j in range(pieces):
            var offset = Vector3(
                random.randf_range(-7.0, 7.0),
                random.randf_range(-0.8, 0.8),
                random.randf_range(-5.0, 5.0)
            )

            var dimensions = Vector3(
                random.randf_range(7.0, 17.0),
                random.randf_range(1.2, 3.1),
                random.randf_range(5.0, 13.0)
            )

            cloud_parts.append({
                "origin": Vector3(x, y, z),
                "offset": offset,
                "size": dimensions
            })

    mesh.instance_count = cloud_parts.size()

    clouds.multimesh = mesh

    update_clouds()


func update_clouds():
    if not is_instance_valid(clouds):
        return

    var p = game.player.global_position

    var mesh = clouds.multimesh

    var wind = cloud_time * 0.65

    for i in range(cloud_parts.size()):
        var data = cloud_parts[i]

        var origin: Vector3 = data["origin"]

        var x = (
            fposmod(
                origin.x + wind - p.x + 145.0,
                290.0
            ) - 145.0 + p.x
        )

        var z = (
            fposmod(
                origin.z - p.z + 145.0,
                290.0
            ) - 145.0 + p.z
        )

        var position = (
            Vector3(x, origin.y, z)
            + data["offset"]
        )

        var dimensions: Vector3 = data["size"]

        var transform = Transform3D(
            Basis.IDENTITY.scaled(dimensions),
            position
        )

        mesh.set_instance_transform(
            i,
            transform
        )


func _process(delta):
    cloud_time += delta
    cloud_timer += delta

    if cloud_timer >= 0.15:
        cloud_timer = 0.0
        update_clouds()

    var playing = (
        game.playing
        and not combat.equipment_open
    )

    canvas.visible = playing
    canvas.self_modulate.a = Controls.opacity

    if not game.playing:
        running = false
        crouching = false
        active_touches.clear()

    var target_height = camera_height

    if crouching:
        target_height = camera_height - 0.39

    game.camera.position.y = lerpf(
        game.camera.position.y,
        target_height,
        1.0 - exp(-12.0 * delta)
    )

    if not playing:
        return

    if is_instance_valid(game.quest):
        game.quest.visible = false

    canvas.queue_redraw()
