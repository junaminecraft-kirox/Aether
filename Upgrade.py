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
