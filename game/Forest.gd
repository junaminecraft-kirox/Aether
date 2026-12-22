extends RefCounted

const OAK_LOG = 4
const OAK_LEAVES = 5

const BIRCH_LOG = 8
const BIRCH_LEAVES = 9

const SPRUCE_LOG = 10
const SPRUCE_LEAVES = 11

const TREE_GRID = 5

static var forest_atlas: ImageTexture
static var forest_noise: FastNoiseLite
static var biome_noise: FastNoiseLite


static func setup_noise():
    if forest_noise != null:
        return

    forest_noise = FastNoiseLite.new()

    forest_noise.seed = 818471

    forest_noise.noise_type = (
        FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    )

    forest_noise.frequency = 0.019
    forest_noise.fractal_octaves = 3

    biome_noise = FastNoiseLite.new()

    biome_noise.seed = 294773

    biome_noise.noise_type = (
        FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    )

    biome_noise.frequency = 0.012
    biome_noise.fractal_octaves = 2


static func bark_pixel(
    random: RandomNumberGenerator,
    birch: bool,
    x: int,
    y: int
) -> Color:

    var color: Color

    if birch:
        var shade = random.randf_range(
            0.88,
            1.04
        )

        color = Color("e3e0cf") * shade

        if y % 5 == 0:
            color = color.darkened(0.08)

        if x % 7 == 0:
            color = color.darkened(0.045)

    else:
        var shade = random.randf_range(
            0.85,
            1.12
        )

        color = Color("553b29") * shade

        if x % 4 == 0:
            color = color.darkened(0.25)

        if x % 5 == 1:
            color = color.lightened(0.09)

    color.a = 1.0

    return color


static func paint_bark(
    image: Image,
    row: int,
    birch: bool,
    random: RandomNumberGenerator
):
    var ox = 3 * 16
    var oy = row * 16

    for x in range(16):
        for y in range(16):
            var color = bark_pixel(
                random,
                birch,
                x,
                y
            )

            image.set_pixel(
                ox + x,
                oy + y,
                color
            )

    if birch:
        for i in range(13):
            var x = random.randi_range(0, 14)
            var y = random.randi_range(0, 15)

            var length = random.randi_range(
                1,
                5
            )

            var color = Color("393733")

            if i % 3 == 0:
                color = Color("65635a")

            for j in range(length):
                if x + j >= 16:
                    continue

                image.set_pixel(
                    ox + x + j,
                    oy + y,
                    color
                )

                if j == 1 and y < 15:
                    image.set_pixel(
                        ox + x + j,
                        oy + y + 1,
                        color
                    )

    else:
        for i in range(12):
            var x = random.randi_range(0, 15)
            var y = random.randi_range(0, 12)

            var length = random.randi_range(
                2,
                6
            )

            for j in range(length):
                if y + j >= 16:
                    continue

                image.set_pixel(
                    ox + x,
                    oy + y + j,
                    Color("39271e")
                )


static func paint_rings(
    image: Image,
    row: int,
    birch: bool,
    random: RandomNumberGenerator
):
    var ox = 8 * 16
    var oy = row * 16

    var wood = Color("e4c998")
    var ring = Color("c2a374")
    var edge = Color("dedacd")

    if not birch:
        wood = Color("aa8053")
        ring = Color("805631")
        edge = Color("523725")

    for x in range(16):
        for y in range(16):
            var distance = maxi(
                absi(x - 7),
                absi(y - 7)
            )

            var color = wood

            if distance == 2 or distance == 5:
                color = ring

            if (
                x == 0 or x == 15
                or y == 0 or y == 15
            ):
                color = edge

            color *= random.randf_range(
                0.93,
                1.06
            )

            color.a = 1.0

            image.set_pixel(
                ox + x,
                oy + y,
                color
            )


static func paint_leaves(
    image: Image,
    row: int,
    birch: bool,
    random: RandomNumberGenerator
):
    var ox = 4 * 16
    var oy = row * 16

    var colors = [
        Color("458039"),
        Color("55943c"),
        Color("609e40"),
        Color("73ac49"),
        Color("85b855")
    ]

    if not birch:
        colors = [
            Color("183f35"),
            Color("20503f"),
            Color("285e49"),
            Color("327054"),
            Color("3b7b58")
        ]

    for bx in range(8):
        for by in range(8):
            var index = random.randi_range(
                0,
                colors.size() - 1
            )

            for dx in range(2):
                for dy in range(2):
                    var color = colors[index]

                    color *= random.randf_range(
                        0.92,
                        1.08
                    )

                    color.a = 1.0

                    image.set_pixel(
                        ox + bx * 2 + dx,
                        oy + by * 2 + dy,
                        color
                    )


static func atlas() -> Texture2D:
    if forest_atlas != null:
        return forest_atlas

    var original = preload(
        "res://NatureAtlas.png"
    )

    var source = original.get_image()

    if source.is_compressed():
        if source.decompress() != OK:
            push_error(
                "Unable to decompress NatureAtlas"
            )

            return original

    source.convert(Image.FORMAT_RGBA8)

    var image = Image.create(
        144,
        48,
        false,
        Image.FORMAT_RGBA8
    )

    for row in range(3):
        image.blit_rect(
            source,
            Rect2i(0, 0, 144, 16),
            Vector2i(0, row * 16)
        )

    var random = RandomNumberGenerator.new()

    random.seed = 932671

    paint_bark(image, 1, true, random)
    paint_bark(image, 2, false, random)

    paint_rings(image, 1, true, random)
    paint_rings(image, 2, false, random)

    paint_leaves(image, 1, true, random)
    paint_leaves(image, 2, false, random)

    forest_atlas = ImageTexture.create_from_image(
        image
    )

    return forest_atlas


static func forest_uv(
    original: Vector2,
    block: int
) -> Vector2:

    var row = 0

    if block == BIRCH_LOG or block == BIRCH_LEAVES:
        row = 1

    if block == SPRUCE_LOG or block == SPRUCE_LEAVES:
        row = 2

    var y = clampf(
        original.y,
        0.001,
        0.999
    )

    return Vector2(
        original.x,
        (float(row) + y) / 3.0
    )


static func original_block(block: int) -> int:
    if block == BIRCH_LOG or block == SPRUCE_LOG:
        return OAK_LOG

    if block == BIRCH_LEAVES or block == SPRUCE_LEAVES:
        return OAK_LEAVES

    return block


static func place(
    world,
    data: PackedByteArray,
    key: Vector2i,
    wx: int,
    y: int,
    wz: int,
    block: int,
    trunk: bool
):
    var size = int(world.SIZE)

    var x = wx - key.x * size
    var z = wz - key.y * size

    if x < -1 or x > size:
        return

    if z < -1 or z > size:
        return

    if y < 1 or y >= world.HEIGHT - 1:
        return

    var point = Vector3i(wx, y, wz)

    if world.edits.has(point):
        return

    var index = world.index_at(x, y, z)

    if index < 0 or index >= data.size():
        return

    var previous = int(data[index])

    if previous != 0:
        if not trunk:
            return

        if previous not in [
            OAK_LEAVES,
            BIRCH_LEAVES,
            SPRUCE_LEAVES
        ]:
            return

    data[index] = block


static func leaf_layer(
    world,
    data: PackedByteArray,
    key: Vector2i,
    wx: int,
    y: int,
    wz: int,
    radius: int,
    block: int,
    shape_seed: int
):
    for dx in range(-radius, radius + 1):
        for dz in range(-radius, radius + 1):
            var distance = (
                dx * dx + dz * dz
            )

            var limit = (
                radius * radius + radius
            )

            if distance > limit:
                continue

            var leaf_hash = absi(
                (wx + dx) * 73856093
                ^ (wz + dz) * 19349663
                ^ y * 83492791
                ^ shape_seed
            )

            if distance > radius * radius:
                if leaf_hash % 4 == 0:
                    continue

            place(
                world,
                data,
                key,
                wx + dx,
                y,
                wz + dz,
                block,
                false
            )


static func oak(
    world,
    data: PackedByteArray,
    key: Vector2i,
    wx: int,
    y: int,
    wz: int,
    random: RandomNumberGenerator
):
    var height = random.randi_range(4, 6)

    var top = y + height

    var wide = random.randf() < 0.28

    for i in range(1, height + 1):
        place(
            world,
            data,
            key,
            wx,
            y + i,
            wz,
            OAK_LOG,
            true
        )

    var radius = 3 if wide else 2

    leaf_layer(
        world, data, key,
        wx, top - 2, wz,
        radius, OAK_LEAVES, 151
    )

    leaf_layer(
        world, data, key,
        wx, top - 1, wz,
        radius, OAK_LEAVES, 312
    )

    leaf_layer(
        world, data, key,
        wx, top, wz,
        2, OAK_LEAVES, 419
    )

    leaf_layer(
        world, data, key,
        wx, top + 1, wz,
        1, OAK_LEAVES, 217
    )

    if wide:
        leaf_layer(
            world, data, key,
            wx, top + 2, wz,
            0, OAK_LEAVES, 436
        )


static func birch(
    world,
    data: PackedByteArray,
    key: Vector2i,
    wx: int,
    y: int,
    wz: int,
    random: RandomNumberGenerator
):
    var height = random.randi_range(5, 8)

    var top = y + height

    for i in range(1, height + 1):
        place(
            world,
            data,
            key,
            wx,
            y + i,
            wz,
            BIRCH_LOG,
            true
        )

    var radii = [2, 2, 2, 1, 1]

    for i in range(radii.size()):
        leaf_layer(
            world,
            data,
            key,
            wx,
            top - 2 + i,
            wz,
            radii[i],
            BIRCH_LEAVES,
            620 + i * 13
        )


static func spruce(
    world,
    data: PackedByteArray,
    key: Vector2i,
    wx: int,
    y: int,
    wz: int,
    random: RandomNumberGenerator
):
    var height = random.randi_range(9, 14)

    var top = y + height

    for i in range(1, height + 1):
        place(
            world,
            data,
            key,
            wx,
            y + i,
            wz,
            SPRUCE_LOG,
            true
        )

    var layers = [
        3, 2, 1,
        3, 2, 1,
        2, 1, 1,
        0
    ]

    if height < 11:
        layers = [
            3, 2, 1,
            2, 1, 1,
            0
        ]

    var start = (
        top + 2 - layers.size()
    )

    for i in range(layers.size()):
        leaf_layer(
            world,
            data,
            key,
            wx,
            start + i,
            wz,
            layers[i],
            SPRUCE_LEAVES,
            781 + i * 17
        )


static func generate(
    world,
    key: Vector2i,
    data: PackedByteArray
) -> PackedByteArray:

    setup_noise()

    var size = int(world.SIZE)
    var height_limit = int(world.HEIGHT)

    var origin_x = key.x * size
    var origin_z = key.y * size

    for x in range(-1, size + 1):
        for z in range(-1, size + 1):
            var wx = origin_x + x
            var wz = origin_z + z

            var ground = world.height_at(
                wx,
                wz
            )

            for y in range(
                maxi(1, ground - 3),
                height_limit
            ):
                var index = world.index_at(
                    x,
                    y,
                    z
                )

                var block = int(data[index])

                if block != OAK_LOG and block != OAK_LEAVES:
                    continue

                var point = Vector3i(
                    wx,
                    y,
                    wz
                )

                if world.edits.has(point):
                    continue

                data[index] = 0

    var first_x = floori(
        float(origin_x - 5) / TREE_GRID
    )

    var last_x = floori(
        float(origin_x + size + 4) / TREE_GRID
    )

    var first_z = floori(
        float(origin_z - 5) / TREE_GRID
    )

    var last_z = floori(
        float(origin_z + size + 4) / TREE_GRID
    )

    for gx in range(first_x, last_x + 1):
        for gz in range(first_z, last_z + 1):
            var random = RandomNumberGenerator.new()

            random.seed = (
                gx * 73856093
                ^ gz * 19349663
                ^ 174269
            )

            var wx = (
                gx * TREE_GRID
                + random.randi_range(1, 3)
            )

            var wz = (
                gz * TREE_GRID
                + random.randi_range(1, 3)
            )

            if wx < origin_x - 4:
                continue

            if wx > origin_x + size + 3:
                continue

            if wz < origin_z - 4:
                continue

            if wz > origin_z + size + 3:
                continue

            if Vector2(
                wx - 2,
                wz - 2
            ).length() < 5.0:
                continue

            var y = world.height_at(wx, wz)

            if y <= world.SEA + 1:
                continue

            # Деревья не растут сквозь постройки.
            if not world.site_at(wx, wz, 4).is_empty():
                continue

            if y >= height_limit - 7:
                continue

            var density_noise = forest_noise.get_noise_2d(
                wx,
                wz
            )

            var density = clampf(
                0.58 + density_noise * 1.05,
                0.08,
                0.92
            )

            if random.randf() > density:
                continue

            var biome = biome_noise.get_noise_2d(
                wx,
                wz
            )

            var roll = random.randf()

            var species = 0

            if biome > 0.24:
                species = 1 if roll < 0.83 else 0

            elif biome < -0.24 or y > 23 + int(world.LIFT):
                species = 2 if roll < 0.85 else 0

            else:
                if roll < 0.20:
                    species = 1

                elif roll < 0.32:
                    species = 2

            if species == 2 and y + 15 >= height_limit - 1:
                species = 0

            if species == 1 and y + 10 >= height_limit - 1:
                species = 0

            if y + 8 >= height_limit - 1:
                continue

            match species:
                0:
                    oak(
                        world,
                        data,
                        key,
                        wx,
                        y,
                        wz,
                        random
                    )

                1:
                    birch(
                        world,
                        data,
                        key,
                        wx,
                        y,
                        wz,
                        random
                    )

                2:
                    spruce(
                        world,
                        data,
                        key,
                        wx,
                        y,
                        wz,
                        random
                    )

    return data
