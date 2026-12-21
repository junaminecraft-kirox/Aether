extends Node

const SAVE_PATH = "user://aether_survival_04.cfg"

const MAX_HP = 20
const MAX_HUNGER = 20.0
const MAX_AIR = 15.0

var game
var combat
var modes
var atmosphere

var hp = MAX_HP
var hunger = MAX_HUNGER
var air = MAX_AIR

var bread = 5

var dead = false
var death_reason = ""

var damage_flash = 0.0
var grace_timer = 0.0

var regen_timer = 0.0
var drown_timer = 0.0
var starvation_timer = 0.0
var save_timer = 0.0

var fall_peak = 0.0
var tracking_fall = false

var was_playing = false
var was_survival = false

var elapsed = 0.0

var layer: CanvasLayer
var canvas: Control
var death_panel: ColorRect
var death_title: Label
var death_description: Label
var respawn_button: Button

var font: Font

var food_touch = -1

const HEART = [
    "01100110",
    "12211221",
    "12322221",
    "12222221",
    "01222210",
    "00122100",
    "00011000"
]

const FOOD = [
    "00011110",
    "00123321",
    "01222221",
    "01222210",
    "00122100",
    "01111000",
    "13410000",
    "01100000"
]

const BREAD = [
    "0001111000",
    "0013333100",
    "0123323310",
    "1233223321",
    "1232233321",
    "1222222221",
    "0111111110"
]


func _ready():
    combat = get_parent()
    game = combat.get_parent()

    font = ThemeDB.fallback_font

    find_modules()

    load_survival()
    build_interface()

    game.set_meta(
        "aether_survival",
        self
    )

    print(
        "AETHER: Survival system ready"
    )


func find_modules():
    for child in combat.get_children():
        if child.has_method("is_creative"):
            modes = child

        if child.has_method("get_move_speed"):
            atmosphere = child


func survival_active() -> bool:
    if not is_instance_valid(modes):
        return false

    return (
        game.playing
        and not modes.creative
    )


func save_survival():
    var cfg = ConfigFile.new()

    cfg.set_value(
        "player",
        "health",
        hp
    )

    cfg.set_value(
        "player",
        "hunger",
        hunger
    )

    cfg.set_value(
        "player",
        "bread",
        bread
    )

    cfg.set_value(
        "player",
        "dead",
        dead
    )

    cfg.set_value(
        "player",
        "death_reason",
        death_reason
    )

    cfg.save(SAVE_PATH)

    save_timer = 0.0


func load_survival():
    var cfg = ConfigFile.new()

    if cfg.load(SAVE_PATH) != OK:
        return

    hp = clampi(
        int(
            cfg.get_value(
                "player",
                "health",
                MAX_HP
            )
        ),
        0,
        MAX_HP
    )

    hunger = clampf(
        float(
            cfg.get_value(
                "player",
                "hunger",
                MAX_HUNGER
            )
        ),
        0.0,
        MAX_HUNGER
    )

    bread = maxi(
        0,
        int(
            cfg.get_value(
                "player",
                "bread",
                5
            )
        )
    )

    dead = bool(
        cfg.get_value(
            "player",
            "dead",
            false
        )
    )

    death_reason = str(
        cfg.get_value(
            "player",
            "death_reason",
            ""
        )
    )

    if hp <= 0:
        dead = true


func build_interface():
    layer = CanvasLayer.new()
    layer.layer = 18

    add_child(layer)

    canvas = Control.new()

    layer.add_child(canvas)

    canvas.set_anchors_and_offsets_preset(
        Control.PRESET_FULL_RECT
    )

    canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE

    canvas.draw.connect(
        draw_survival
    )

    canvas.visible = false

    death_panel = ColorRect.new()

    death_panel.color = Color(
        0.16,
        0.015,
        0.025,
        0.79
    )

    layer.add_child(death_panel)

    death_panel.set_anchors_and_offsets_preset(
        Control.PRESET_FULL_RECT
    )

    death_panel.mouse_filter = Control.MOUSE_FILTER_STOP

    death_panel.visible = false

    death_title = Label.new()

    death_title.text = "ВЫ ПОГИБЛИ"

    death_title.horizontal_alignment = (
        HORIZONTAL_ALIGNMENT_CENTER
    )

    death_title.add_theme_font_size_override(
        "font_size",
        48
    )

    death_title.add_theme_color_override(
        "font_color",
        Color("ffb5ac")
    )

    death_title.add_theme_color_override(
        "font_outline_color",
        Color("361318")
    )

    death_title.add_theme_constant_override(
        "outline_size",
        8
    )

    death_panel.add_child(death_title)

    death_description = Label.new()

    death_description.horizontal_alignment = (
        HORIZONTAL_ALIGNMENT_CENTER
    )

    death_description.add_theme_font_size_override(
        "font_size",
        21
    )

    death_description.add_theme_color_override(
        "font_color",
        Color("ffe3df")
    )

    death_panel.add_child(death_description)

    respawn_button = Button.new()

    respawn_button.text = "ВОЗРОДИТЬСЯ"

    respawn_button.add_theme_font_size_override(
        "font_size",
        23
    )

    var style = StyleBoxFlat.new()

    style.bg_color = Color("214b48")
    style.border_color = Color("91efd4")

    style.set_border_width_all(2)
    style.set_corner_radius_all(16)

    respawn_button.add_theme_stylebox_override(
        "normal",
        style
    )

    var pressed = style.duplicate()

    pressed.bg_color = Color("337b6b")

    respawn_button.add_theme_stylebox_override(
        "pressed",
        pressed
    )

    respawn_button.add_theme_stylebox_override(
        "hover",
        pressed
    )

    death_panel.add_child(
        respawn_button
    )

    respawn_button.pressed.connect(
        respawn
    )

    update_layout()

    get_viewport().size_changed.connect(
        update_layout
    )


func update_layout():
    var s = screen_size()

    death_title.position = Vector2(
        0,
        s.y * 0.5 - 122
    )

    death_title.size = Vector2(
        s.x,
        70
    )

    death_description.position = Vector2(
        0,
        s.y * 0.5 - 33
    )

    death_description.size = Vector2(
        s.x,
        45
    )

    respawn_button.position = Vector2(
        s.x * 0.5 - 165,
        s.y * 0.5 + 43
    )

    respawn_button.size = Vector2(
        330,
        68
    )


func screen_size() -> Vector2:
    return get_viewport().get_visible_rect().size


func food_position() -> Vector2:
    var s = screen_size()

    return Vector2(
        70,
        s.y - 349
    )


func draw_heart(
    position: Vector2,
    amount: int
):
    var pixel = 2.25

    for y in range(HEART.size()):
        var row = HEART[y]

        for x in range(row.length()):
            var value = row.substr(x, 1)

            if value == "0":
                continue

            var color = Color("28151b")

            if value != "1":
                var filled = (
                    amount == 2
                    or (amount == 1 and x < 4)
                )

                if filled:
                    color = Color("ed3448")

                    if value == "3":
                        color = Color("ffac9f")

                    if y >= 4:
                        color = Color("cb233c")

                else:
                    color = Color("59383f")

            canvas.draw_rect(
                Rect2(
                    position.x + x * pixel,
                    position.y + y * pixel,
                    pixel + 0.1,
                    pixel + 0.1
                ),
                color
            )


func draw_food_icon(
    position: Vector2,
    amount: int
):
    var pixel = 2.15

    for y in range(FOOD.size()):
        var row = FOOD[y]

        for x in range(row.length()):
            var value = row.substr(x, 1)

            if value == "0":
                continue

            var color = Color("301d18")

            var filled = (
                amount == 2
                or (amount == 1 and x < 4)
            )

            if value != "1":
                if filled:
                    color = Color("be652e")

                    if value == "3":
                        color = Color("f3a351")

                    if value == "4":
                        color = Color("f3dfbd")

                    if y >= 6:
                        color = Color("e7d8bb")

                else:
                    color = Color("59443c")

            canvas.draw_rect(
                Rect2(
                    position.x + x * pixel,
                    position.y + y * pixel,
                    pixel + 0.1,
                    pixel + 0.1
                ),
                color
            )


func draw_health_bar():
    var s = screen_size()

    var start_x = s.x * 0.5 - 238.0
    var y = s.y - 106.0

    for i in range(10):
        var amount = clampi(
            hp - i * 2,
            0,
            2
        )

        var offset = 0.0

        if hp <= 6 and hp > 0:
            offset = sin(
                elapsed * 13.0
                + float(i) * 2.1
            ) * 1.5

        draw_heart(
            Vector2(
                start_x + i * 21.0,
                y + offset
            ),
            amount
        )


func draw_hunger_bar():
    var s = screen_size()

    var start_x = s.x * 0.5 + 220.0
    var y = s.y - 107.0

    var displayed = ceili(hunger)

    for i in range(10):
        var amount = clampi(
            displayed - i * 2,
            0,
            2
        )

        draw_food_icon(
            Vector2(
                start_x - i * 21.0,
                y
            ),
            amount
        )


func draw_air_bar():
    if air >= MAX_AIR:
        return

    var s = screen_size()

    var start_x = s.x * 0.5 + 228.0

    var count = ceili(
        air / MAX_AIR * 10.0
    )

    for i in range(10):
        var center = Vector2(
            start_x - float(i) * 20.0,
            s.y - 124.0
        )

        var color = Color(
            0.15,
            0.31,
            0.43,
            0.79
        )

        if i < count:
            color = Color(
                0.21,
                0.73,
                0.96,
                0.88
            )

        canvas.draw_circle(
            center,
            6.0,
            color
        )

        canvas.draw_arc(
            center,
            6.1,
            0.0,
            TAU,
            16,
            Color("a8eaff"),
            1.4,
            true
        )

        if i < count:
            canvas.draw_circle(
                center + Vector2(-2, -2),
                1.6,
                Color.WHITE
            )


func draw_bread_button():
    var c = food_position()

    var background = Color(
        0.08,
        0.12,
        0.16,
        0.68
    )

    canvas.draw_circle(
        c,
        34,
        background
    )

    canvas.draw_arc(
        c,
        34,
        0.0,
        TAU,
        40,
        Color("e8ca91"),
        2.0,
        true
    )

    var pixel = 3.4

    var origin = c + Vector2(
        -17,
        -15
    )

    for y in range(BREAD.size()):
        var row = BREAD[y]

        for x in range(row.length()):
            var value = row.substr(x, 1)

            if value == "0":
                continue

            var color = Color("684025")

            if value == "2":
                color = Color("ca7b32")

            if value == "3":
                color = Color("f2bd64")

            if bread <= 0:
                color = Color("786b61")

            canvas.draw_rect(
                Rect2(
                    origin.x + x * pixel,
                    origin.y + y * pixel,
                    pixel + 0.1,
                    pixel + 0.1
                ),
                color
            )

    canvas.draw_string_outline(
        font,
        c + Vector2(7, 24),
        str(bread),
        HORIZONTAL_ALIGNMENT_LEFT,
        -1,
        16,
        4,
        Color.BLACK
    )

    canvas.draw_string(
        font,
        c + Vector2(7, 24),
        str(bread),
        HORIZONTAL_ALIGNMENT_LEFT,
        -1,
        16,
        Color.WHITE
    )


func draw_survival():
    if not survival_active():
        return

    if dead:
        return

    if combat.equipment_open:
        return

    var s = screen_size()

    if damage_flash > 0.0:
        canvas.draw_rect(
            Rect2(
                Vector2.ZERO,
                s
            ),
            Color(
                0.95,
                0.04,
                0.04,
                damage_flash * 0.24
            )
        )

    if game.camera.global_position.y < 8.75:
        canvas.draw_rect(
            Rect2(
                Vector2.ZERO,
                s
            ),
            Color(
                0.02,
                0.24,
                0.36,
                0.19
            )
        )

    draw_health_bar()
    draw_hunger_bar()
    draw_air_bar()
    draw_bread_button()


func eat_bread():
    if dead:
        return

    if bread <= 0:
        game.notify(
            "Хлеб закончился",
            1.5
        )

        return

    if hunger >= MAX_HUNGER - 0.01:
        game.notify(
            "Ты уже сыт",
            1.3
        )

        return

    bread -= 1

    hunger = minf(
        MAX_HUNGER,
        hunger + 5.0
    )

    starvation_timer = 0.0

    game.notify(
        "Хлеб: +5 сытости",
        1.5
    )

    save_survival()


func take_damage(
    amount: int,
    reason: String = "Получен смертельный урон"
):
    if not survival_active():
        return

    if dead:
        return

    if grace_timer > 0.0:
        return

    if amount <= 0:
        return

    hp = maxi(
        0,
        hp - amount
    )

    damage_flash = 1.0
    regen_timer = 0.0

    if hp <= 0:
        die(reason)

    else:
        save_survival()


func heal(amount: int):
    if dead:
        return

    hp = mini(
        MAX_HP,
        hp + amount
    )


func update_hunger(delta: float):
    var movement = game.movement.length()

    var consumption = 0.0015

    if movement > 0.1:
        consumption = 0.008

        if is_instance_valid(atmosphere):
            if atmosphere.running:
                consumption = 0.038

            if atmosphere.crouching:
                consumption = 0.004

    if game.player.global_position.y < 8.35:
        consumption += 0.012

    hunger = maxf(
        0.0,
        hunger - consumption * delta
    )

    if hunger <= 6.0:
        if is_instance_valid(atmosphere):
            atmosphere.running = false

    if hunger <= 0.0:
        starvation_timer += delta

        if starvation_timer >= 4.0:
            starvation_timer -= 4.0

            take_damage(
                1,
                "Ты погиб от голода"
            )

    else:
        starvation_timer = 0.0


func update_regeneration(delta: float):
    if hp >= MAX_HP:
        regen_timer = 0.0
        return

    if hunger < 18.0:
        regen_timer = 0.0
        return

    regen_timer += delta

    if regen_timer >= 4.0:
        regen_timer -= 4.0

        heal(1)

        hunger = maxf(
            0.0,
            hunger - 0.35
        )


func update_oxygen(delta: float):
    var underwater = (
        game.camera.global_position.y < 8.75
    )

    if underwater:
        air = maxf(
            0.0,
            air - delta
        )

        if air <= 0.0:
            drown_timer += delta

            if drown_timer >= 1.0:
                drown_timer -= 1.0

                take_damage(
                    2,
                    "Ты утонул"
                )

    else:
        air = minf(
            MAX_AIR,
            air + delta * 5.0
        )

        drown_timer = 0.0


func update_falling():
    var player = game.player

    var y = player.global_position.y

    if grace_timer > 0.0:
        tracking_fall = false
        fall_peak = y
        return

    if y < 8.70:
        tracking_fall = false
        fall_peak = y
        return

    if player.is_on_floor():
        if tracking_fall:
            var distance = maxf(
                0.0,
                fall_peak - y
            )

            var damage = maxi(
                0,
                floori(distance + 0.05) - 3
            )

            if damage > 0:
                take_damage(
                    damage,
                    "Ты разбился при падении"
                )

        tracking_fall = false
        fall_peak = y

    else:
        if not tracking_fall:
            tracking_fall = true
            fall_peak = y

        fall_peak = maxf(
            fall_peak,
            y
        )


func die(reason: String):
    if dead:
        return

    dead = true
    hp = 0

    death_reason = reason

    save_survival()

    show_death_screen()


func show_death_screen():
    death_description.text = death_reason

    if death_description.text.is_empty():
        death_description.text = (
            "Твоё путешествие завершилось"
        )

    death_panel.visible = true

    canvas.visible = false

    game.player.velocity = Vector3.ZERO
    game.movement = Vector2.ZERO

    game.stick_id = -1
    game.look_id = -1

    game.jump_request = false
    game.mine_request = false
    game.place_request = false

    game.set_physics_process(false)
    game.set_process_input(false)

    combat.set_process_input(false)
    combat.set_physics_process(false)

    if is_instance_valid(atmosphere):
        atmosphere.running = false
        atmosphere.crouching = false

    for child in combat.get_children():
        if child == self:
            continue

        if child.has_method("select_slot"):
            child.set_process_input(false)

        if child.has_method("get_move_speed"):
            child.set_process_input(false)


func restore_player_controls():
    game.set_physics_process(true)
    game.set_process_input(true)

    combat.set_process_input(true)
    combat.set_physics_process(true)

    for child in combat.get_children():
        if child == self:
            continue

        if child.has_method("select_slot"):
            child.set_process_input(true)

        if child.has_method("get_move_speed"):
            child.set_process_input(true)


func respawn():
    if not dead:
        return

    var spawn_x = 2
    var spawn_z = 2

    var ground = game.world.height_at(
        spawn_x,
        spawn_z
    )

    game.player.global_position = Vector3(
        float(spawn_x) + 0.5,
        float(ground) + 1.3,
        float(spawn_z) + 0.5
    )

    game.player.velocity = Vector3.ZERO
    game.movement = Vector2.ZERO

    game.stick_id = -1
    game.look_id = -1

    game.pitch = -0.12
    game.yaw = 0.0

    hp = MAX_HP
    hunger = MAX_HUNGER
    air = MAX_AIR

    bread = 5

    dead = false

    death_reason = ""

    damage_flash = 0.0

    grace_timer = 3.0

    regen_timer = 0.0
    drown_timer = 0.0
    starvation_timer = 0.0

    tracking_fall = false

    fall_peak = game.player.global_position.y

    food_touch = -1

    death_panel.visible = false

    restore_player_controls()

    game.world.update_world(
        game.player.global_position
    )

    game.notify(
        "Ты возродился",
        2.0
    )

    save_survival()

    if game.has_method("save_game"):
        game.save_game()


func _input(event):
    if dead:
        return

    if not survival_active():
        return

    if combat.equipment_open:
        return

    if event is InputEventScreenDrag:
        if event.index == food_touch:
            get_viewport().set_input_as_handled()

        return

    if not event is InputEventScreenTouch:
        return

    if not event.pressed:
        if event.index == food_touch:
            food_touch = -1

            get_viewport().set_input_as_handled()

        return

    if event.position.distance_to(
        food_position()
    ) <= 39.0:
        food_touch = event.index

        eat_bread()

        get_viewport().set_in

func _physics_process(delta):
    if not survival_active():
        return

    if dead:
        return

    if combat.equipment_open:
        return

    if grace_timer > 0.0:
        grace_timer = maxf(
            0.0,
            grace_timer - delta
        )

    update_falling()

    if dead:
        return

    update_oxygen(delta)

    if dead:
        return

    update_hunger(delta)

    if dead:
        return

    update_regeneration(delta)


func _process(delta):
    elapsed += delta

    if not is_instance_valid(modes):
        find_modules()

    var active = survival_active()

    if game.playing and not was_playing:
        tracking_fall = false

        fall_peak = (
            game.player.global_position.y
        )

        grace_timer = 2.0

    if active and not was_survival:
        if dead:
            show_death_screen()

        tracking_fall = false

        air = MAX_AIR

    if not active and was_survival:
        save_survival()

        if death_panel.visible:
            death_panel.visible = false
            restore_player_controls()

    was_survival = active
    was_playing = game.playing

    canvas.visible = (
        active
        and not dead
        and not combat.equipment_open
    )

    if not active:
        return

    damage_flash = maxf(
        0.0,
        damage_flash - delta * 3.4
    )

    save_timer += delta * 3.4
    )

    save_timer += delta

    if save_timer >= 10.0:
        save_survival()

    if canvas.visible:
        canvas.queue_redraw()


func _notification(what):
    if what == NOTIFICATION_APPLICATION_PAUSED:
        if is_instance_valid(game):
            save_survival()
