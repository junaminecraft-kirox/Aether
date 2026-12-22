extends Node

const Controls = preload("res://Controls.gd")

const SAVE_FILE = "user://aether_survival_v2.cfg"

var game
var combat
var modes
var atmosphere

var hp = 20
var hunger = 20.0
var air = 15.0
var bread = 5

var dead = false
var active = false
var protection = 2.0
var peak = 0.0
var falling = false
var regen = 0.0
var drowning = 0.0
var starving = 0.0
var flash = 0.0
var save_timer = 0.0
var reason = ""

var layer
var canvas
var death_screen
var death_label
var respawn_button

func _ready():
    combat = get_parent()
    game = combat.get_parent()

    for child in combat.get_children():
        if child.has_method("is_creative"):
            modes = child
        if child.has_method("get_move_speed"):
            atmosphere = child

    game.set_meta("aether_survival", self)

    load_survival()
    create_interface()

func create_interface():
    layer = CanvasLayer.new()
    layer.layer = 18
    add_child(layer)

    canvas = Control.new()
    layer.add_child(canvas)
    canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
    canvas.draw.connect(draw_hud)

    death_screen = ColorRect.new()
    layer.add_child(death_screen)
    death_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    death_screen.color = Color(0.16, 0.015, 0.025, 0.86)
    death_screen.visible = false

    death_label = Label.new()
    death_screen.add_child(death_label)
    death_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    death_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    death_label.add_theme_font_size_override("font_size", 30)

    respawn_button = Button.new()
    death_screen.add_child(respawn_button)
    respawn_button.text = "ВОЗРОДИТЬСЯ"
    respawn_button.add_theme_font_size_override("font_size", 22)
    respawn_button.pressed.connect(respawn)

func survival_active():
    if not is_instance_valid(modes):
        return false
    return game.playing and not modes.is_creative()

func save_survival():
    var cfg = ConfigFile.new()
    cfg.set_value("player", "hp", hp)
    cfg.set_value("player", "hunger", hunger)
    cfg.set_value("player", "bread", bread)
    cfg.set_value("player", "dead", dead)
    cfg.set_value("player", "reason", reason)
    cfg.save(SAVE_FILE)

func load_survival():
    var cfg = ConfigFile.new()
    if cfg.load(SAVE_FILE) != OK:
        return

    hp = clampi(int(cfg.get_value("player", "hp", 20)), 0, 20)
    hunger = clampf(float(cfg.get_value("player", "hunger", 20.0)), 0.0, 20.0)
    bread = maxi(0, int(cfg.get_value("player", "bread", 5)))
    dead = bool(cfg.get_value("player", "dead", false))
    reason = str(cfg.get_value("player", "reason", ""))

    if hp <= 0:
        dead = true

func draw_heart(pos, amount):
    var pattern = [
        "0110110",
        "1111111",
        "1111111",
        "1111111",
        "0111110",
        "0011100",
        "0001000"
    ]

    for y in range(7):
        for x in range(7):
            if pattern[y][x] == "1":
                var col = Color("47232b")

                if amount >= 2 or (amount == 1 and x < 4):
                    col = Color("f33046")

                    if y == 1 and x == 1:
                        col = Color("ffabb5")

                canvas.draw_rect(
                    Rect2(pos + Vector2(x, y) * 2.5, Vector2(2.6, 2.6)),
                    col
                )

func draw_food(pos, amount):
    var pattern = [
        "0001110",
        "0011111",
        "0111111",
        "0111110",
        "0011100",
        "0110000",
        "1100000"
    ]

    for y in range(7):
        for x in range(7):
            if pattern[y][x] == "1":
                var col = Color("49372d")

                if amount >= 2 or (amount == 1 and x < 4):
                    col = Color("e88c38")

                    if y >= 5:
                        col = Color("fff0cf")

                canvas.draw_rect(
                    Rect2(pos + Vector2(x, y) * 2.5, Vector2(2.6, 2.6)),
                    col
                )

func draw_hud():
    if not active or dead or combat.equipment_open:
        return

    var size = get_viewport().get_visible_rect().size
    var center = size.x * 0.5

    if flash > 0.0:
        canvas.draw_rect(
            Rect2(Vector2.ZERO, size),
            Color(1.0, 0.0, 0.0, flash * 0.25)
        )

    if game.world.is_water(game.camera.global_position, 0.75):
        canvas.draw_rect(
            Rect2(Vector2.ZERO, size),
            Color(0.02, 0.25, 0.48, 0.23)
        )

    for i in range(10):
        var heart_pos = Vector2(
            center - 238 + i * 21,
            size.y - 106
        )

        var food_pos = Vector2(
            center + 220 - i * 21,
            size.y - 106
        )

        draw_heart(heart_pos, clampi(hp - i * 2, 0, 2))

        draw_food(
            food_pos,
            clampi(ceili(hunger) - i * 2, 0, 2)
        )

    if air < 14.95:
        for i in range(10):
            if air > i * 1.5:
                var bubble = Vector2(
                    center + 228 - i * 21,
                    size.y - 123
                )

                canvas.draw_circle(bubble, 7.0, Color("74c9ef"))
                canvas.draw_circle(bubble, 4.7, Color("29658f"))
                canvas.draw_circle(
                    bubble - Vector2(2, 2),
                    1.8,
                    Color.WHITE
                )

    var p = Controls.pos("fly", size)
    Controls.begin_draw(canvas, "fly", size)

    canvas.draw_circle(p, 38, Color(0.04, 0.06, 0.09, 0.65))
    canvas.draw_arc(p, 38, 0, TAU, 40, Color.WHITE, 1.5)

    canvas.draw_rect(
        Rect2(p - Vector2(18, 10), Vector2(36, 20)),
        Color("bd762d")
    )

    canvas.draw_rect(
        Rect2(p - Vector2(15, 14), Vector2(30, 20)),
        Color("eeb75d")
    )

    for i in range(3):
        canvas.draw_rect(
            Rect2(p + Vector2(-11 + i * 9, -12), Vector2(4, 7)),
            Color("ffe3a0")
        )

    canvas.draw_string(
        ThemeDB.fallback_font,
        p + Vector2(-7, 30),
        str(bread),
        HORIZONTAL_ALIGNMENT_LEFT,
        -1,
        18,
        Color.WHITE
    )
    Controls.end_draw(canvas)

func _input(event):
    if not active or dead or combat.equipment_open:
        return

    if event is InputEventScreenTouch and event.pressed:
        var size = get_viewport().get_visible_rect().size
        if Controls.hit("fly", event.position, size):
            eat_bread()
            get_viewport().set_input_as_handled()

func eat_bread():
    if bread <= 0:
        game.notify("Хлеб закончился")
        return

    if hunger >= 19.95:
        game.notify("Ты уже сыт")
        return

    bread -= 1
    hunger = minf(20.0, hunger + 5.0)
    game.notify("Хлеб: +5 сытости")
    save_survival()

func take_damage(amount, cause = "Ты погиб"):
    if not survival_active() or dead:
        return

    if protection > 0.0 or amount <= 0:
        return

    hp = maxi(0, hp - int(amount))
    flash = 1.0
    regen = 0.0

    if hp <= 0:
        dead = true
        reason = cause
        show_death()

    save_survival()

func heal(amount):
    if not dead:
        hp = mini(20, hp + int(amount))

func set_controls(enabled):
    game.set_process_input(enabled)
    game.set_physics_process(enabled)
    combat.set_process_input(enabled)
    combat.set_physics_process(enabled)

    for child in combat.get_children():
        if child.has_method("select_slot"):
            child.set_process_input(enabled)
        if child.has_method("get_move_speed"):
            child.set_process_input(enabled)

    game.movement = Vector2.ZERO
    game.stick_id = -1
    game.look_id = -1
    game.jump_request = false
    game.mine_request = false
    game.place_request = false

func show_death():
    set_controls(false)

    game.player.velocity = Vector3.ZERO

    var size = get_viewport().get_visible_rect().size

    death_screen.visible = true
    death_label.text = "ВЫ ПОГИБЛИ\n" + reason

    death_label.position = Vector2(0, size.y * 0.5 - 135)
    death_label.size = Vector2(size.x, 125)

    respawn_button.size = Vector2(330, 68)
    respawn_button.position = Vector2(
        size.x * 0.5 - 165,
        size.y * 0.5 + 25
    )

func respawn():
    dead = false
    death_screen.visible = false

    hp = 20
    hunger = 20.0
    air = 15.0
    bread = 5

    protection = 4.0
    falling = false
    regen = 0.0
    drowning = 0.0
    starving = 0.0
    flash = 0.0

    var ground = game.world.height_at(2, 2)

    game.player.global_position = Vector3(
        2.5,
        ground + 1.3,
        2.5
    )

    game.player.velocity = Vector3.ZERO

    game.world.update_world(game.player.global_position)

    set_controls(true)
    save_survival()
    game.notify("Ты возродился")

    if game.has_method("save_game"):
        game.save_game()

func _physics_process(delta):
    if not active or dead or combat.equipment_open:
        return

    protection = maxf(0.0, protection - delta)

    var height = game.player.global_position.y

    if game.world.is_water(game.player.global_position, 0.7) or protection > 0.0:
        falling = false

    elif game.player.is_on_floor():
        if falling:
            var distance = peak - height
            var damage = maxi(0, floori(distance + 0.05) - 3)

            if damage > 0:
                take_damage(damage, "Падение с высоты")

        falling = false

    else:
        if not falling:
            peak = height
            falling = true

        peak = maxf(peak, height)

    if dead:
        return

    if game.world.is_water(game.camera.global_position, 0.75):
        air = maxf(0.0, air - delta)

        if air <= 0.0:
            drowning += delta

            if drowning >= 1.0:
                drowning = 0.0
                take_damage(2, "Ты утонул")
    else:
        air = minf(15.0, air + delta * 5.0)
        drowning = 0.0

    if dead:
        return

    var consumption = 0.0015

    if game.movement.length() > 0.1:
        consumption = 0.009

        if is_instance_valid(atmosphere):
            if atmosphere.running:
                consumption = 0.038

            if atmosphere.crouching:
                consumption = 0.004

    if game.world.is_water(game.player.global_position, 0.35):
        consumption += 0.012

    hunger = maxf(0.0, hunger - consumption * delta)

    if hunger <= 6.0 and is_instance_valid(atmosphere):
        atmosphere.running = false

    if hunger <= 0.0:
        starving += delta

        if starving >= 4.0:
            starving = 0.0
            take_damage(1, "Ты умер от голода")
    else:
        starving = 0.0

    if dead:
        return

    if hunger >= 18.0 and hp < 20:
        regen += delta

        if regen >= 4.0:
            regen = 0.0
            heal(1)
            hunger = maxf(0.0, hunger - 0.35)
    else:
        regen = 0.0

func _process(delta):
    var current = survival_active()

    if current != active:
        active = current
        falling = false
        protection = 2.0
        air = 15.0

        if active and dead:
            show_death()

        if not active:
            if death_screen.visible:
                death_screen.visible = false
                set_controls(true)

            save_survival()

    flash = maxf(0.0, flash - delta * 3.5)

    canvas.visible = active and not dead

    if active:
        canvas.queue_redraw()

        save_timer += delta

        if save_timer >= 10.0:
            save_timer = 0.0
            save_survival()

func _notification(what):
    if what == NOTIFICATION_APPLICATION_PAUSED:
        save_survival()
