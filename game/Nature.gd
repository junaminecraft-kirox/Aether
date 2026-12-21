extends RefCounted

static var plant_material: ShaderMaterial
static var plant_atlas: ImageTexture

const TILE = 16
const TYPES = 8


static func paint_pixel(
    image: Image,
    tile: int,
    x: int,
    y: int,
    color: Color
):
    if x < 0 or x >= TILE:
        return

    if y < 0 or y >= TILE:
        return

    image.set_pixel(
        tile * TILE + x,
        y,
        color
    )


static func paint_grass(
    image: Image,
    tile: int,
    random: RandomNumberGenerator,
    tall: bool
):
    var colors = [
        Color("467c30"),
        Color("55983a"),
        Color("68a943"),
        Color("7aba4a"),
        Color("89bc50")
    ]

    if tile == 1:
        colors = [
            Color("39722e"),
            Color("438738"),
            Color("55963d"),
            Color("6ba947"),
            Color("83b64b")
        ]

    if tile == 3:
        colors = [
            Color("507c2a"),
            Color("629334"),
            Color("78a342"),
            Color("87b34b"),
            Color("94bf54")
        ]

    var count = random.randi_range(8, 13)

    for i in range(count):
        var x = random.randi_range(2, 13)

        var height = random.randi_range(4, 10)

        if tall:
            height = random.randi_range(8, 15)

        var bend = random.randi_range(-4, 4)

        var shade = random.randi_range(0, 2)

        for j in range(height):
            var progress = float(j) / float(height)

            var px = x + roundi(
                float(bend) * progress * progress
            )

            var py = 15 - j

            var color_index = clampi(
                shade + int(progress * 3.0),
                0,
                4
            )

            paint_pixel(
                image,
                tile,
                px,
                py,
                colors[color_index]
            )

            if j < height * 0.5:
                paint_pixel(
                    image,
                    tile,
                    px + 1,
                    py,
                    colors[maxi(0, color_index - 1)]
                )


static func paint_flower(
    image: Image,
    tile: int,
    petal: Color,
    highlight: Color,
    center_color: Color
):
    var stem = Color("468936")
    var leaf = Color("68a940")
    var bright_leaf = Color("8cc653")

    for y in range(5, 16):
        paint_pixel(
            image,
            tile,
            7,
            y,
            stem
        )

        if y >= 9:
            paint_pixel(
                image,
                tile,
                8,
                y,
                leaf
            )

    for i in range(4):
        paint_pixel(
            image,
            tile,
            7 - i,
            12 - i,
            leaf
        )

        paint_pixel(
            image,
            tile,
            8 + i,
            13 - i,
            bright_leaf
        )

        if i > 0:
            paint_pixel(
                image,
                tile,
                7 - i,
                11 - i,
                bright_leaf
            )

    var petals = [
        Vector2i(-2, 0),
        Vector2i(2, 0),
        Vector2i(0, -2),
        Vector2i(0, 2),
        Vector2i(-1, -1),
        Vector2i(1, -1),
        Vector2i(-1, 1),
        Vector2i(1, 1)
    ]

    for p in petals:
        var x = 7 + p.x
        var y = 4 + p.y

        paint_pixel(
            image,
            tile,
            x,
            y,
            petal
        )

        paint_pixel(
            image,
            tile,
            x + 1,
            y,
            highlight
        )

        paint_pixel(
            image,
            tile,
            x,
            y + 1,
            petal
        )

    for x in range(7, 9):
        for y in range(4, 6):
            paint_pixel(
                image,
                tile,
                x,
                y,
                center_color
            )


static func create_atlas():
    if plant_atlas != null:
        return

    var image = Image.create(
        TILE * TYPES,
        TILE,
        false,
        Image.FORMAT_RGBA8
    )

    image.fill(Color(0, 0, 0, 0))

    var random = RandomNumberGenerator.new()

    random.seed = 746321

    paint_grass(image, 0, random, false)
    paint_grass(image, 1, random, false)
    paint_grass(image, 2, random, true)
    paint_grass(image, 3, random, true)

    paint_flower(
        image,
        4,
        Color("bb202b"),
        Color("f0443d"),
        Color("572129")
    )

    paint_flower(
        image,
        5,
        Color("e6ecdf"),
        Color("ffffff"),
        Color("f4bf32")
    )

    paint_flower(
        image,
        6,
        Color("e3a320"),
        Color("ffdd43"),
        Color("945b18")
    )

    paint_flower(
        image,
        7,
        Color("8644bf"),
        Color("c882ff"),
        Color("91efff")
    )

    plant_atlas = ImageTexture.create_from_image(
        image
    )


static func create_material():
    if plant_material != null:
        return

    create_atlas()

    var shader = Shader.new()

    shader.code = """
shader_type spatial;

render_mode cull_disabled, diffuse_lambert;

uniform sampler2D plant_texture :
    source_color, filter_nearest, repeat_disable;

void vertex() {
    vec3 world_position = (
        MODEL_MATRIX * vec4(VERTEX, 1.0)
    ).xyz;

    float movement = sin(
        TIME * 1.35
        + world_position.x * 0.28
        + world_position.z * 0.19
    );

    float movement2 = sin(
        TIME * 2.1
        + world_position.z * 0.32
    );

    float strength = pow(
        1.0 - UV.y,
        2.0
    );

    VERTEX.x += (
        movement * 0.035
        + movement2 * 0.014
    ) * strength;

    VERTEX.z += movement * 0.016 * strength;
}

void fragment() {
    vec4 tex = texture(
        plant_texture,
        UV
    );

    if (tex.a < 0.5) {
        discard;
    }

    ALBEDO = tex.rgb * COLOR.rgb;

    ROUGHNESS = 1.0;
    SPECULAR = 0.08;
}
"""

    plant_material = ShaderMaterial.new()

    plant_material.shader = shader

    plant_material.set_shader_parameter(
        "plant_texture",
        plant_atlas
    )


static func add_vertex(
    surface: SurfaceTool,
    position: Vector3,
    uv: Vector2,
    color: Color
):
    surface.set_normal(
        Vector3(0.0, 1.0, 0.0)
    )

    surface.set_color(color)
    surface.set_uv(uv)
    surface.add_vertex(position)


static func add_plane(
    surface: SurfaceTool,
    center: Vector3,
    direction: Vector3,
    height: float,
    tile: int,
    color: Color
):
    var a = center - direction
    var b = center + direction

    var c = b + Vector3.UP * height
    var d = a + Vector3.UP * height

    var u0 = (
        float(tile) + 0.02
    ) / float(TYPES)

    var u1 = (
        float(tile) + 0.98
    ) / float(TYPES)

    add_vertex(
        surface, a,
        Vector2(u0, 0.999),
        color
    )

    add_vertex(
        surface, b,
        Vector2(u1, 0.999),
        color
    )

    add_vertex(
        surface, c,
        Vector2(u1, 0.001),
        color
    )

    add_vertex(
        surface, a,
        Vector2(u0, 0.999),
        color
    )

    add_vertex(
        surface, c,
        Vector2(u1, 0.001),
        color
    )

    add_vertex(
        surface, d,
        Vector2(u0, 0.001),
        color
    )


static func add_plant(
    surface: SurfaceTool,
    position: Vector3,
    height: float,
    width: float,
    tile: int,
    color: Color
):
    add_plane(
        surface,
        position,
        Vector3(width, 0.0, width),
        height,
        tile,
        color
    )

    add_plane(
        surface,
        position,
        Vector3(-width, 0.0, width),
        height,
        tile,
        color
    )


static func decorate(
    world,
    key: Vector2i,
    data: PackedByteArray
):
    if not is_instance_valid(world):
        return

    if not world.chunks.has(key):
        return

    var chunk = world.chunks[key]

    if not is_instance_valid(chunk):
        return

    if not chunk is Node3D:
        return

    create_material()

    var old = chunk.get_node_or_null(
        "AetherPlants"
    )

    if old != null:
        chunk.remove_child(old)
        old.queue_free()

    var surface = SurfaceTool.new()

    surface.begin(
        Mesh.PRIMITIVE_TRIANGLES
    )

    var count = 0

    var size = int(world.SIZE)
    var maximum = int(world.HEIGHT)

    for x in range(size):
        for z in range(size):
            var wx = key.x * size + x
            var wz = key.y * size + z

            var random = RandomNumberGenerator.new()

            random.seed = (
                wx * 73856093
                ^ wz * 19349663
                ^ 782159
            )

            var region = (
                sin(float(wx) * 0.065)
                + cos(float(wz) * 0.081)
            ) * 0.5

            var density = 0.25 + region * 0.12

            if random.randf() > density:
                continue

            var y = world.height_at(wx, wz)

            if y <= world.SEA:
                continue

            if y >= maximum - 2:
                continue

            var ground = world.index_at(
                x,
                y,
                z
            )

            var above = world.index_at(
                x,
                y + 1,
                z
            )

            if ground < 0 or above >= data.size():
                continue

            if data[ground] != 1:
                continue

            if data[above] != 0:
                continue

            var tile = 0
            var height = 0.6

            var roll = random.randf()

            if roll < 0.55:
                tile = random.randi_range(0, 1)

                height = random.randf_range(
                    0.42,
                    0.68
                )

            elif roll < 0.84:
                tile = random.randi_range(2, 3)

                height = random.randf_range(
                    0.67,
                    1.05
                )

            elif roll < 0.89:
                tile = 4
                height = 0.76

            elif roll < 0.94:
                tile = 5
                height = 0.72

            elif roll < 0.985:
                tile = 6
                height = 0.68

            else:
                tile = 7
                height = 0.84

            var width = random.randf_range(
                0.26,
                0.36
            )

            var brightness = random.randf_range(
                0.86,
                1.08
            )

            var color = Color(
                brightness,
                brightness,
                brightness,
                1.0
            )

            var world_position = Vector3(
                wx + random.randf_range(0.3, 0.7),
                y + 1.005,
                wz + random.randf_range(0.3, 0.7)
            )

            var local_position = chunk.to_local(
                world_position
            )

            add_plant(
                surface,
                local_position,
                height,
                width,
                tile,
                color
            )

            count += 1

    if count == 0:
        return

    var mesh = surface.commit()

    if mesh == null:
        return

    var plants = MeshInstance3D.new()

    plants.name = "AetherPlants"

    plants.mesh = mesh

    plants.material_override = plant_material

    plants.cast_shadow = (
        GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    )

    plants.visibility_range_end = 58.0
    plants.visibility_range_end_margin = 5.0

    chunk.add_child(plants)

    plants.add_to_group(
        "aether_vegetation"
    )

    plants.visible = bool(
        world.get_meta(
            "vegetation_enabled",
            true
        )
    )
