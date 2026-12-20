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
