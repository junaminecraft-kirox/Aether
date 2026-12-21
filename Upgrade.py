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

print("===================================")
print("AETHER 0.4 - NATURE UPDATE II")
print("===================================")

nature_path = Path("Nature.gd")

if not nature_path.exists():
    raise RuntimeError(
        "Nature.gd was not found"
    )

world_path = Path("World.gd")
settings_path = Path("Settings.gd")
water_path = Path("Water.gdshader")

world = world_path.read_text(
    encoding="utf-8"
)

settings = settings_path.read_text(
    encoding="utf-8"
)


def patch_nature_generation(source):
    start = re.search(
        r"(?m)^func[ \t]+build[ \t]*\(",
        source
    )

    if start is None:
        raise RuntimeError(
            "World build function not found"
        )

    tail = source[start.start():]

    next_function = re.search(
        r"(?m)^func[ \t]+",
        tail[1:]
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
    body = source[start.start():end]
    after = source[end:]

    pattern = (
        r"(?m)^([ \t]+)"
        r"var[ \t]+"
        r"([A-Za-z_][A-Za-z0-9_]*)"
        r"[^=\n]*=[ \t]*"
        r"create_data\([ \t]*"
        r"([A-Za-z_][A-Za-z0-9_]*)"
        r"[ \t]*\)[ \t]*$"
    )

    def inject(match):
        indent = match.group(1)
        data_name = match.group(2)
        key_name = match.group(3)

        return (
            match.group(0)
            + "\n"
            + indent
            + 'call_deferred('
            + '"aether_decorate_chunk", '
            + key_name
            + ", "
            + data_name
            + ")"
        )

    body, count = re.subn(
        pattern,
        inject,
        body,
        count=1
    )

    if count != 1:
        print("WORLD BUILD DEBUG:")
        print(body[:2000])

        raise RuntimeError(
            "Cannot locate create_data inside build"
        )

    return before + body + after


world = patch_nature_generation(world)

nature_extension = """

const AetherNature = preload("res://Nature.gd")


func aether_decorate_chunk(
    key: Vector2i,
    data: PackedByteArray
):
    if not is_inside_tree():
        return

    if not chunks.has(key):
        return

    AetherNature.decorate(
        self,
        key,
        data
    )

"""

world += nature_extension

world_path.write_text(
    world,
    encoding="utf-8"
)

print("OK: Plant generation connected")


settings = replace_checked(
    settings,
    '"clouds_enabled": true,',
    '"clouds_enabled": true,\n'
    '    "vegetation_enabled": true,',
    "Vegetation settings default"
)

vegetation_option = '''add_toggle(
        "Трава и цветы",
        "vegetation_enabled"
    )

    '''

settings = replace_checked(
    settings,
    'add_section("УПРАВЛЕНИЕ")',
    vegetation_option
    + 'add_section("УПРАВЛЕНИЕ")',
    "Vegetation switch"
)

vegetation_extension = """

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

"""

settings += vegetation_extension

settings = replace_checked(
    settings,
    "func apply_settings():",
    "func apply_settings():\n"
    "    apply_vegetation_settings()",
    "Vegetation settings application"
)

settings_path.write_text(
    settings,
    encoding="utf-8"
)

print("OK: Vegetation settings installed")


water_shader = """
shader_type spatial;

render_mode blend_mix, cull_disabled,
    diffuse_burley, specular_schlick_ggx;

uniform sampler2D depth_texture :
    hint_depth_texture,
    repeat_disable,
    filter_nearest;

uniform vec3 shallow_color :
    source_color = vec3(0.16, 0.64, 0.69);

uniform vec3 deep_color :
    source_color = vec3(0.025, 0.24, 0.40);

varying vec3 world_position;
varying float wave_height;

void vertex() {
    vec3 world = (
        MODEL_MATRIX * vec4(VERTEX, 1.0)
    ).xyz;

    float wave_a = sin(
        world.x * 0.62 + TIME * 0.92
    ) * 0.044;

    float wave_b = cos(
        world.z * 0.75 + TIME * 0.71
    ) * 0.032;

    float wave_c = sin(
        world.x * 0.34
        + world.z * 0.46
        + TIME * 0.55
    ) * 0.027;

    wave_height = wave_a + wave_b + wave_c;

    VERTEX.y += wave_height;

    world_position = (
        MODEL_MATRIX * vec4(VERTEX, 1.0)
    ).xyz;

    float dx = (
        cos(world.x * 0.62 + TIME * 0.92)
        * 0.027
    );

    float dz = (
        -sin(world.z * 0.75 + TIME * 0.71)
        * 0.024
    );

    NORMAL = normalize(
        vec3(-dx, 1.0, -dz)
    );
}

void fragment() {
    float raw_depth = textureLod(
        depth_texture,
        SCREEN_UV,
        0.0
    ).r;

    vec3 ndc = vec3(
        SCREEN_UV * 2.0 - 1.0,
        raw_depth
    );

    vec4 scene_position = (
        INV_PROJECTION_MATRIX
        * vec4(ndc, 1.0)
    );

    scene_position.xyz /= max(
        scene_position.w,
        0.00001
    );

    float water_depth = max(
        0.0,
        VERTEX.z - scene_position.z
    );

    float depth_factor = 1.0 - exp(
        -water_depth * 0.29
    );

    vec3 water_color = mix(
        shallow_color,
        deep_color,
        depth_factor
    );

    float ripple_a = sin(
        world_position.x * 2.25
        + world_position.z * 1.35
        + TIME * 1.05
    );

    float ripple_b = cos(
        world_position.z * 2.7
        - world_position.x * 0.85
        + TIME * 0.78
    );

    float ripple = (
        ripple_a * ripple_b
    ) * 0.016;

    float fresnel = pow(
        1.0 - clamp(
            abs(dot(
                normalize(NORMAL),
                normalize(VIEW)
            )),
            0.0,
            1.0
        ),
        3.0
    );

    water_color += vec3(
        0.016,
        0.038,
        0.048
    ) * fresnel;

    water_color += vec3(
        0.3,
        0.7,
        1.0
    ) * ripple;

    ALBEDO = max(
        water_color,
        vec3(0.0)
    );

    ROUGHNESS = 0.32;
    SPECULAR = 0.31;

    ALPHA = mix(
        0.48,
        0.88,
        depth_factor
    );
}
"""

water_path.write_text(
    water_shader,
    encoding="utf-8"
)

print("OK: New water shader installed")
print("OK: Water depth coloring installed")
print("OK: Wind animation installed")

print("===================================")
print("NATURE UPDATE II COMPLETE")
print("===================================")

print("===================================")
print("AETHER 0.4 - FOREST UPDATE")
print("===================================")

forest_path = Path("Forest.gd")

if not forest_path.exists():
    raise RuntimeError(
        "Forest.gd was not found"
    )

world_path = Path("World.gd")

world = world_path.read_text(
    encoding="utf-8"
)

world = replace_function_name(
    world,
    "create_data",
    "create_base_terrain"
)

forest_extension = """

const Forest04 = preload("res://Forest.gd")


func create_data(
    key: Vector2i
) -> PackedByteArray:

    var result = create_base_terrain(key)

    return Forest04.generate(
        self,
        key,
        result
    )

"""

world += forest_extension

print("OK: Forest generator connected")


atlas_pattern = (
    r'preload\(\s*"res://NatureAtlas\.png"\s*\)'
)

world, atlas_count = re.subn(
    atlas_pattern,
    "Forest04.atlas()",
    world,
    count=1
)

if atlas_count != 1:
    raise RuntimeError(
        "NatureAtlas material not found"
    )

print("OK: Expanded forest atlas installed")


def patch_forest_faces(source):
    start = re.search(
        r"(?m)^func[ \t]+add_face[ \t]*\(",
        source
    )

    if start is None:
        raise RuntimeError(
            "add_face function not found"
        )

    tail = source[start.start():]

    next_function = re.search(
        r"(?m)^func[ \t]+",
        tail[1:]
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
    body = source[start.start():end]
    after = source[end:]

    header = re.search(
        r"(?s)^func\s+add_face\s*\("
        r"(.*?)\)\s*(?:->\s*\w+\s*)?:",
        body
    )

    if header is None:
        print(body[:2500])

        raise RuntimeError(
            "Unable to parse add_face header"
        )

    arguments = header.group(1).split(",")

    if len(arguments) < 4:
        raise RuntimeError(
            "Unexpected add_face arguments"
        )

    block_name = (
        arguments[3]
        .split(":")[0]
        .strip()
    )

    if not re.fullmatch(
        r"[A-Za-z_][A-Za-z0-9_]*",
        block_name
    ):
        raise RuntimeError(
            "Unexpected block argument"
        )

    remaining = body[header.end():]

    indentation = re.search(
        r"(?m)^([ \t]+)\S",
        remaining
    )

    if indentation is None:
        raise RuntimeError(
            "Cannot determine add_face indentation"
        )

    indent = indentation.group(1)

    inserted = (
        "\n"
        + indent
        + "var forest_block_id = int("
        + block_name
        + ")\n"
        + indent
        + block_name
        + " = Forest04.original_block("
        + block_name
        + ")"
    )

    body = (
        body[:header.end()]
        + inserted
        + body[header.end():]
    )

    uv_pattern = (
        r"(?m)^([ \t]*)"
        r"([A-Za-z_][A-Za-z0-9_]*)"
        r"\.set_uv\((.+)\)[ \t]*$"
    )

    def replace_uv(match):
        indent = match.group(1)
        surface = match.group(2)
        expression = match.group(3)

        return (
            indent
            + surface
            + ".set_uv(Forest04.forest_uv("
            + expression
            + ", forest_block_id))"
        )

    body, uv_count = re.subn(
        uv_pattern,
        replace_uv,
        body
    )

    if uv_count == 0:
        print("ADD FACE DEBUG:")
        print(body[:3500])

        raise RuntimeError(
            "Cannot find UV assignment in add_face"
        )

    print(
        "OK: Forest UV assignments:",
        uv_count
    )

    return before + body + after


world = patch_forest_faces(world)


def protect_color_indices(source):
    pattern = (
        r"\bcolors\["
        r"([A-Za-z_][A-Za-z0-9_]*)"
        r"\]"
    )

    def remap(match):
        variable = match.group(1)

        return (
            "colors[Forest04.original_block("
            + variable
            + ")]"
        )

    result, count = re.subn(
        pattern,
        remap,
        source
    )

    print(
        "OK: Protected block color indices:",
        count
    )

    return result


world = protect_color_indices(world)

world_path.write_text(
    world,
    encoding="utf-8"
)

print("OK: Oak tree generation")
print("OK: Birch tree generation")
print("OK: Spruce tree generation")
print("OK: Forest biome variation")
print("OK: New bark textures")
print("OK: New leaves textures")
print("OK: New log ring textures")

print("===================================")
print("FOREST UPDATE COMPLETE")
print("===================================")

print("===================================")
print("AETHER 0.4 - GAME MODES AND WATER FIX")
print("===================================")

if not Path("GameModes.gd").exists():
    raise RuntimeError(
        "GameModes.gd was not found"
    )

alpha_path = Path("Alpha.gd")
main_path = Path("Main.gd")

alpha = alpha_path.read_text(
    encoding="utf-8"
)

main = main_path.read_text(
    encoding="utf-8"
)


def install_game_modes(source):
    pattern = (
        r"(?m)^([ \t]+)"
        r'call_deferred\("add_child", '
        r'preload\("res://Atmosphere\.gd"\)'
        r'\.new\(\)\)'
    )

    def add_module(match):
        indent = match.group(1)

        return (
            match.group(0)
            + "\n"
            + indent
            + 'call_deferred("add_child", '
            + 'preload("res://GameModes.gd").new())'
        )

    result, count = re.subn(
        pattern,
        add_module,
        source,
        count=1
    )

    if count != 1:
        raise RuntimeError(
            "Cannot attach GameModes.gd"
        )

    return result


alpha = install_game_modes(alpha)

print("OK: Game mode selection installed")


def install_flight_physics(source):
    pattern = (
        r"(?m)^([ \t]+)"
        r"player\.move_and_slide\(\)[ \t]*$"
    )

    def patch_movement(match):
        indent = match.group(1)

        if "\t" in indent:
            inner = indent + "\t"
        else:
            inner = indent + "    "

        return (
            indent
            + 'var modes04 = get_meta('
            + '"aether_game_modes", null)\n'
            + indent
            + "if is_instance_valid(modes04) "
            + "and modes04.is_flying():\n"
            + inner
            + "player.velocity = "
            + "modes04.flight_velocity()\n"
            + indent
            + "player.move_and_slide()"
        )

    result, count = re.subn(
        pattern,
        patch_movement,
        source,
        count=1
    )

    if count != 1:
        print("MOVEMENT DEBUG:")

        for line in source.splitlines():
            if "move_and_slide" in line:
                print(repr(line))

        raise RuntimeError(
            "Cannot locate player movement"
        )

    return result


main = install_flight_physics(main)

alpha_path.write_text(
    alpha,
    encoding="utf-8"
)

main_path.write_text(
    main,
    encoding="utf-8"
)

print("OK: Creative flying physics installed")
print("OK: Mode saving installed")


mobile_water_shader = """
shader_type spatial;

render_mode blend_mix,
    cull_disabled,
    diffuse_lambert,
    specular_disabled;

uniform vec3 water_color :
    source_color = vec3(0.075, 0.43, 0.56);

uniform vec3 light_water_color :
    source_color = vec3(0.12, 0.56, 0.64);

varying vec3 world_position;

void vertex() {
    vec3 world = (
        MODEL_MATRIX * vec4(VERTEX, 1.0)
    ).xyz;

    float wave_a = sin(
        world.x * 0.55
        + TIME * 0.82
    ) * 0.032;

    float wave_b = cos(
        world.z * 0.61
        + TIME * 0.65
    ) * 0.026;

    float wave_c = sin(
        world.x * 0.27
        + world.z * 0.38
        + TIME * 0.48
    ) * 0.019;

    VERTEX.y += (
        wave_a + wave_b + wave_c
    );

    world_position = (
        MODEL_MATRIX * vec4(VERTEX, 1.0)
    ).xyz;

    NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
    float ripple_a = sin(
        world_position.x * 0.72
        + world_position.z * 0.48
        + TIME * 0.65
    );

    float ripple_b = cos(
        world_position.z * 0.81
        - world_position.x * 0.38
        + TIME * 0.52
    );

    float variation = (
        ripple_a * 0.10
        + ripple_b * 0.08
        + 0.38
    );

    vec3 color = mix(
        water_color,
        light_water_color,
        clamp(variation, 0.0, 1.0)
    );

    ALBEDO = color;

    ROUGHNESS = 0.86;
    SPECULAR = 0.0;

    ALPHA = 0.69;
}
"""

Path("Water.gdshader").write_text(
    mobile_water_shader,
    encoding="utf-8"
)

print("OK: Mobile water shader installed")
print("OK: Depth sampling removed")
print("OK: Specular highlights disabled")

print("===================================")
print("GAME MODES UPDATE COMPLETE")
print("===================================")

print("===================================")
print("AETHER 0.4 - SURVIVAL SYSTEM")
print("===================================")

survival_path = Path("Survival.gd")

if not survival_path.exists():
    raise RuntimeError(
        "Survival.gd was not found"
    )

alpha_path = Path("Alpha.gd")

alpha = alpha_path.read_text(
    encoding="utf-8"
)


def install_survival(source):
    pattern = (
        r"(?m)^([ \t]+)"
        r'call_deferred\("add_child", '
        r'preload\("res://GameModes\.gd"\)'
        r'\.new\(\)\)'
    )

    def insert_survival(match):
        indent = match.group(1)

        return (
            match.group(0)
            + "\n"
            + indent
            + 'call_deferred("add_child", '
            + 'preload("res://Survival.gd").new())'
        )

    result, count = re.subn(
        pattern,
        insert_survival,
        source,
        count=1
    )

    if count != 1:
        raise RuntimeError(
            "GameModes connection not found"
        )

    return result


alpha = install_survival(alpha)

print("OK: Survival module connected")


def raise_weapon_name(source):
    lines = source.splitlines(
        keepends=True
    )

    changes = 0

    for i, line in enumerate(lines):
        if "SWORD_NAMES[selected]" not in line:
            continue

        start = max(0, i - 6)
        end = min(len(lines), i + 7)

        for j in range(start, end):
            if ".y" not in lines[j]:
                continue

            pattern = (
                r"(\.y\s*-\s*)"
                r"(?:9[0-9]|10[0-9]|11[0-9])"
                r"(?:\.0)?(?![\d.])"
            )

            updated, count = re.subn(
                pattern,
                r"\g<1>149.0",
                lines[j]
            )

            if count > 0:
                lines[j] = updated
                changes += count

    print(
        "Weapon name position adjustments:",
        changes
    )

    return "".join(lines)


alpha = raise_weapon_name(alpha)

alpha_path.write_text(
    alpha,
    encoding="utf-8"
)

print("OK: Health system connected")
print("OK: Hunger system connected")
print("OK: Oxygen system connected")
print("OK: Fall damage connected")
print("OK: Death and respawn connected")
print("OK: Survival state saving connected")

print("===================================")
print("SURVIVAL SYSTEM UPDATE COMPLETE")
print("===================================")

# ==========================================
# AETHER 0.4 - ELDORA CASTLE
# ==========================================

from pathlib import Path
import subprocess
import sys
import re

print("Installing Eldora Castle...")

castle_generator = Path("../Castle.py")

if not castle_generator.exists():
    raise RuntimeError("Castle.py missing from repository root")

subprocess.run(
    [sys.executable, str(castle_generator)],
    check=True
)

if not Path("Castle.gd").exists():
    raise RuntimeError("Castle blueprint generation failed")

world_path = Path("World.gd")
world = world_path.read_text(encoding="utf-8")

castle_pattern = (
    r"(?m)^([ \t]*)return\s+"
    r"Forest04\.generate\(\s*self\s*,\s*"
    r"([A-Za-z_][A-Za-z0-9_]*)\s*,\s*"
    r"([A-Za-z_][A-Za-z0-9_]*)\s*\)"
)

def install_castle(match):
    indent = match.group(1)
    key = match.group(2)
    data = match.group(3)

    return (
        indent
        + "var castle_data04 = Forest04.generate(self, "
        + key + ", " + data + ")\n"
        + indent
        + 'return preload("res://Castle.gd").generate(self, '
        + key + ", castle_data04)"
    )

world, castle_count = re.subn(
    castle_pattern,
    install_castle,
    world,
    count=1
)

if castle_count != 1:
    raise RuntimeError(
        "Cannot find Forest04.generate in World.gd"
    )

world_path.write_text(world, encoding="utf-8")

print("Eldora terrain integration: OK")

# Detect the exact Survival.gd error if it still exists.

godot_binary = Path.home() / "godot" / "godot"

if godot_binary.exists():
    for script_name in ("Survival.gd", "Castle.gd"):
        print("Checking script:", script_name, flush=True)

        result = subprocess.run(
            [
                str(godot_binary),
                "--headless",
                "--path",
                ".",
                "--check-only",
                "--script",
                "res://" + script_name
            ],
            capture_output=True,
            text=True
        )

        print(result.stdout, flush=True)
        print(result.stderr, flush=True)

        if result.returncode != 0:
            raise RuntimeError(
                "Direct Godot check failed: " + script_name
            )

print("AETHER ELDORA UPDATE INSTALLED")
