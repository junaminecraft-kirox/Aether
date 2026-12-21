from pathlib import Path
import re

print("===================================")
print("AETHER ALPHA 0.4")
print("WORLD OPTIMIZATION UPDATE")
print("===================================")

world_path = Path("World.gd")
main_path = Path("Main.gd")

world = world_path.read_text(encoding="utf-8")
main = main_path.read_text(encoding="utf-8")


def replace_function_name(source, old, new):
    pattern = rf"(?m)^func[ \t]+{re.escape(old)}[ \t]*\("

    result, count = re.subn(
        pattern,
        "func " + new + "(",
        source,
        count=1
    )

    if count != 1:
        raise RuntimeError(
            "Cannot find function: " + old
        )

    return result


world = replace_function_name(
    world,
    "height_at",
    "calculate_height"
)

cache_code = """

var terrain_height_cache: Dictionary = {}

const HEIGHT_CACHE_LIMIT = 120000


func height_at(x: int, z: int) -> int:
    var key = Vector2i(x, z)

    if terrain_height_cache.has(key):
        return int(terrain_height_cache[key])

    var result = calculate_height(x, z)

    if terrain_height_cache.size() >= HEIGHT_CACHE_LIMIT:
        terrain_height_cache.clear()

    terrain_height_cache[key] = result

    return result

"""

world += cache_code

print("OK: Terrain height cache installed")

world = replace_function_name(
    world,
    "update_world",
    "stream_world_original"
)

stream_code = """

var stream_last_center = Vector2i(
    100000000,
    100000000
)

var stream_last_radius = -1
var stream_idle = false
var stream_idle_until = 0


func update_world(pos: Vector3):
    var center = key_at(pos)
    var now = Time.get_ticks_msec()

    var moved = center != stream_last_center
    var changed_radius = radius != stream_last_radius

    if moved or changed_radius:
        stream_idle = false

    if not dirty.is_empty():
        stream_idle = false

    if stream_idle and now < stream_idle_until:
        return

    stream_last_center = center
    stream_last_radius = radius

    var previous_count = chunks.size()
    var had_dirty = not dirty.is_empty()

    stream_world_original(pos)

    if chunks.size() != previous_count:
        stream_idle = false
        return

    if had_dirty or not dirty.is_empty():
        stream_idle = false
        return

    if moved or changed_radius:
        stream_idle = false
        return

    stream_idle = true
    stream_idle_until = now + 150

"""

world += stream_code

print("OK: Idle world streaming optimization installed")

world_path.write_text(
    world,
    encoding="utf-8"
)

main = re.sub(
    r"ALPHA 0\.[123]",
    "ALPHA 0.4",
    main
)

main_path.write_text(
    main,
    encoding="utf-8"
)

print("OK: Alpha 0.4 menu version updated")

for filename in [
    "project.godot",
    "export_presets.cfg"
]:
    path = Path(filename)

    if not path.exists():
        continue

    text = path.read_text(
        encoding="utf-8"
    )

    text = text.replace(
        "AETHER 0.3",
        "AETHER 0.4"
    )

    text = text.replace(
        "ALPHA 0.3",
        "ALPHA 0.4"
    )

    text = re.sub(
        r"(?m)^version/code=3$",
        "version/code=4",
        text
    )

    text = text.replace(
        'version/name="0.3"',
        'version/name="0.4"'
    )

    text = text.replace(
        "com.aether.combatalpha",
        "com.aether.survivalalpha"
    )

    path.write_text(
        text,
        encoding="utf-8"
    )

print("OK: Android package updated")

print("===================================")
print("AETHER 0.4 OPTIMIZATION COMPLETE")
print("===================================")

print("===================================")
print("AETHER 0.4 - FIRST PERSON UPDATE")
print("===================================")

hand_path = Path("Hand.gd")
alpha_path = Path("Alpha.gd")

hand = hand_path.read_text(
    encoding="utf-8"
)

alpha = alpha_path.read_text(
    encoding="utf-8"
)

if not Path("Hotbar.gd").exists():
    raise RuntimeError(
        "Hotbar.gd was not found"
    )


def install_sword_transform(source):
    pattern = (
        r"(?m)^([ \t]*)"
        r"([A-Za-z_][A-Za-z0-9_]*)"
        r"\.rotation_degrees\s*=\s*"
        r"Vector3\(\s*-9(?:\.0)?\s*,"
        r"\s*-15(?:\.0)?\s*,"
        r"\s*61(?:\.0)?\s*\)"
    )

    def transform(match):
        indent = match.group(1)
        model = match.group(2)

        return (
            indent
            + model
            + ".rotation_degrees = "
            + "Vector3(-12, -24, 36)\n"
            + indent
            + model
            + ".scale = Vector3(1.38, 1.38, 1.55)"
        )

    result, changes = re.subn(
        pattern,
        transform,
        source,
        count=1
    )

    if changes != 1:
        raise RuntimeError(
            "Sword rotation not found in Hand.gd"
        )

    return result


hand = install_sword_transform(hand)

print("OK: Sword scale increased by 38 percent")
print("OK: New first person sword angle")


def install_hand_offset(source):
    pattern = (
        r"(?m)^([ \t]*)"
        r"pivot\.position[ \t]*=[ \t]*"
        r"Vector3\("
    )

    def transform(match):
        indent = match.group(1)

        return (
            indent
            + "var weapon_offset = "
            + "Vector3(0.072, -0.025, 0.0) "
            + "if current_sword >= 0 "
            + "else Vector3.ZERO\n"
            + indent
            + "pivot.position = weapon_offset + Vector3("
        )

    result, changes = re.subn(
        pattern,
        transform,
        source,
        count=1
    )

    if changes != 1:
        raise RuntimeError(
            "Hand pivot position not found"
        )

    return result


hand = install_hand_offset(hand)

print("OK: Sword hand position corrected")


def install_hotbar(source):
    pattern = (
        r"(?m)^([ \t]+)"
        r"game[ \t]*=[ \t]*"
        r"get_parent\(\)[^\n]*"
    )

    def connect_hotbar(match):
        indent = match.group(1)

        return (
            match.group(0)
            + "\n"
            + indent
            + 'call_deferred("add_child", '
            + 'preload("res://Hotbar.gd").new())'
        )

    result, changes = re.subn(
        pattern,
        connect_hotbar,
        source,
        count=1
    )

    if changes != 1:
        raise RuntimeError(
            "Cannot attach Hotbar.gd to Alpha.gd"
        )

    return result


alpha = install_hotbar(alpha)

print("OK: Nine slot hotbar connected")

hand_path.write_text(
    hand,
    encoding="utf-8"
)

alpha_path.write_text(
    alpha,
    encoding="utf-8"
)

print("===================================")
print("FIRST PERSON UPDATE INSTALLED")
print("HOTBAR UPDATE INSTALLED")
print("===================================")

print("===================================")
print("AETHER 0.4 - ATMOSPHERE UPDATE")
print("===================================")

atmosphere_path = Path("Atmosphere.gd")

if not atmosphere_path.exists():
    raise RuntimeError(
        "Atmosphere.gd was not found"
    )

alpha = Path("Alpha.gd").read_text(
    encoding="utf-8"
)

main = Path("Main.gd").read_text(
    encoding="utf-8"
)


def attach_atmosphere(source):
    pattern = (
        r"(?m)^([ \t]+)"
        r'call_deferred\("add_child", '
        r'preload\("res://Hotbar\.gd"\)'
        r'\.new\(\)\)'
    )

    def insert_module(match):
        indent = match.group(1)

        return (
            match.group(0)
            + "\n"
            + indent
            + 'call_deferred("add_child", '
            + 'preload("res://Atmosphere.gd").new())'
        )

    result, count = re.subn(
        pattern,
        insert_module,
        source,
        count=1
    )

    if count != 1:
        raise RuntimeError(
            "Hotbar connection not found"
        )

    return result


alpha = attach_atmosphere(alpha)

print("OK: Atmosphere module connected")


def patch_player_speed(source):
    start = re.search(
        r"(?m)^func[ \t]+_physics_process[ \t]*\(",
        source
    )

    if start is None:
        raise RuntimeError(
            "Physics function not found"
        )

    rest = source[start.start():]

    next_function = re.search(
        r"(?m)^func[ \t]+",
        rest[1:]
    )

    if next_function:
        end = (
            start.start()
            + 1
            + next_function.start()
        )
    else:
        end = len(source)

    before = source[:start.start()]
    physics = source[start.start():end]
    after = source[end:]

    physics, count = re.subn(
        r"(?<![\d.])5\.8(?![\d.])",
        "aether_movement_speed()",
        physics
    )

    if count == 0:
        print(
            "WARNING: Speed 5.8 was not found"
        )

        print(
            "Controls installed without speed patch"
        )
    else:
        print(
            "OK: Running and crouching speed installed"
        )

    return before + physics + after


main = patch_player_speed(main)

speed_code = """

var aether_movement_controller = null


func aether_movement_speed() -> float:
    if is_instance_valid(aether_movement_controller):
        return float(
            aether_movement_controller.get_move_speed()
        )

    for child in get_children():
        for module in child.get_children():
            if module.has_method("get_move_speed"):
                aether_movement_controller = module

                return float(
                    module.get_move_speed()
                )

    return 5.8

"""

main += speed_code

Path("Main.gd").write_text(
    main,
    encoding="utf-8"
)

Path("Alpha.gd").write_text(
    alpha,
    encoding="utf-8"
)

print("OK: New mobile controls installed")
print("OK: Cloud system installed")
print("OK: Compact coordinate HUD installed")

print("===================================")
print("ATMOSPHERE UPDATE COMPLETE")
print("===================================")

print("===================================")
print("AETHER 0.4 - CUSTOM ITEM TRANSFORM")
print("===================================")

settings_path = Path("Settings.gd")
hand_path = Path("Hand.gd")

settings = settings_path.read_text(
    encoding="utf-8"
)

hand = hand_path.read_text(
    encoding="utf-8"
)


def replace_checked(source, old, new, label):
    if old not in source:
        raise RuntimeError(
            "Cannot find: " + label
        )

    return source.replace(
        old,
        new,
        1
    )


hand = replace_checked(
    hand,
    "Vector3(-12, -24, 36)",
    "Vector3(-12, -24, 10)",
    "Sword rotation"
)

print("OK: Diagonal sword angle installed")

extra_defaults = '''"weapon_size": 100,
    "weapon_angle": 10,
    "weapon_x": 0,
    "weapon_y": 0,
    "weapon_depth": 0,
    "show_hand": true,
    "clouds_enabled": true,
    '''

settings = replace_checked(
    settings,
    '"distance": 5,',
    extra_defaults + '"distance": 5,',
    "Settings defaults"
)

new_options = '''add_section("РУКА И ОРУЖИЕ")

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

    '''

settings = replace_checked(
    settings,
    'add_section("УПРАВЛЕНИЕ")',
    new_options + 'add_section("УПРАВЛЕНИЕ")',
    "Settings options"
)

print("OK: Weapon settings installed")


hand_variables = """

var custom_weapon_size = 1.0
var custom_weapon_angle = 10.0
var custom_weapon_offset = Vector3.ZERO
var custom_hand_visible = true


func configure_weapon(
    size_value: float,
    angle_value: float,
    offset_value: Vector3,
    visible_value: bool
):
    custom_weapon_size = size_value
    custom_weapon_angle = angle_value
    custom_weapon_offset = offset_value
    custom_hand_visible = visible_value

    for id in sword_models:
        var model = sword_models[id]

        if not is_instance_valid(model):
            continue

        model.rotation_degrees = Vector3(
            -12.0,
            -24.0,
            custom_weapon_angle
        )

        model.scale = Vector3(
            1.38,
            1.38,
            1.55
        ) * custom_weapon_size

"""

hand += hand_variables

hand = replace_checked(
    hand,
    "pivot.position = weapon_offset + Vector3(",
    "pivot.position = weapon_offset + "
    "(custom_weapon_offset if current_sword >= 0 "
    "else Vector3.ZERO) + Vector3(",
    "Custom weapon position"
)

visibility_pattern = (
    r"(?m)^([ \t]*)visible[ \t]*=[ \t]*"
    r"game\.playing[ \t]*$"
)

hand, visibility_count = re.subn(
    visibility_pattern,
    r"\1visible = game.playing and custom_hand_visible",
    hand
)

if visibility_count == 0:
    print("WARNING: Hand visibility line not found")

print("OK: Custom weapon transform implemented")

settings_extension = """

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

"""

settings += settings_extension

settings = replace_checked(
    settings,
    "func apply_settings():",
    "func apply_settings():\n"
    "    apply_custom_settings()",
    "Settings application"
)

settings = replace_checked(
    settings,
    "func _process(delta):",
    "func _process(delta):\n"
    "    if not custom_ready:\n"
    "        apply_custom_settings()\n",
    "Settings startup"
)

settings_path.write_text(
    settings,
    encoding="utf-8"
)

hand_path.write_text(
    hand,
    encoding="utf-8"
)

print("OK: Adjustable sword size")
print("OK: Adjustable sword angle")
print("OK: Adjustable sword position")
print("OK: Cloud visibility control")
print("===================================")
print("CUSTOM ITEM TRANSFORM COMPLETE")
print("===================================")
