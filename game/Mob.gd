extends CharacterBody3D

# Овца, корова или орк: блочная модель и простое поведение.
const Items = preload("res://Items.gd")
const Drop = preload("res://Drop.gd")

const STATS = {
    "sheep": {"name": "Овца", "hp": 10, "speed": 1.3, "height": 1.1},
    "cow": {"name": "Корова", "hp": 14, "speed": 1.2, "height": 1.3},
    "orc": {"name": "Орк", "hp": 24, "speed": 2.9, "height": 1.8},
    "villager": {"name": "Житель", "hp": 16, "speed": 1.1, "height": 1.8}
}

var game
var kind = "sheep"
var hp = 10
var heading = Vector3.ZERO
var think = 0.0
var panic = 0.0
var hit_timer = 0.0
var burning = 0.0
var burn_tick = 0.0
var strike = 0.0
var walk = 0.0
var limbs = []
var paints = []
var label: Label3D
var home = Vector3.ZERO

signal died


func setup(parent_game, mob_kind: String):
    game = parent_game
    kind = mob_kind
    hp = STATS[kind]["hp"]

    # Мобы стоят на блоках, но не мешают прицелу по блокам.
    collision_layer = 0
    collision_mask = 1

    var shape = CollisionShape3D.new()
    var capsule = CapsuleShape3D.new()
    capsule.radius = 0.36
    capsule.height = STATS[kind]["height"]
    shape.shape = capsule
    shape.position.y = STATS[kind]["height"] * 0.5
    add_child(shape)

    if kind == "orc":
        build_orc()
    elif kind == "villager":
        build_villager()
    else:
        build_animal()

    label = Label3D.new()
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    label.font_size = 48
    label.pixel_size = 0.005
    label.outline_size = 12
    label.position.y = STATS[kind]["height"] + 0.35
    label.visible = false
    add_child(label)


func part(parent: Node3D, pos: Vector3, size: Vector3, color: String) -> MeshInstance3D:
    var mesh = BoxMesh.new()
    mesh.size = size

    var material = StandardMaterial3D.new()
    material.albedo_color = Color(color)
    material.roughness = 0.95
    paints.append([material, Color(color)])

    var obj = MeshInstance3D.new()
    obj.mesh = mesh
    obj.material_override = material
    obj.position = pos
    parent.add_child(obj)
    return obj


# Конечность качается вокруг верхней точки.
func limb(pos: Vector3, size: Vector3, color: String) -> Node3D:
    var joint = Node3D.new()
    joint.position = pos
    add_child(joint)
    part(joint, Vector3(0, -size.y * 0.5, 0), size, color)
    limbs.append(joint)
    return joint


func build_animal():
    var cow = kind == "cow"
    var body = "5b3b2a" if cow else "ece9e0"
    var face = "4a2f22" if cow else "cdb49c"
    var leg = 0.55 if cow else 0.45
    var tall = 0.65 if cow else 0.6
    var length = 1.2 if cow else 0.95

    part(self, Vector3(0, leg + tall * 0.5, 0.05), Vector3(0.68, tall, length), body)
    part(self, Vector3(0, leg + tall * 0.85, -length * 0.5 - 0.15), Vector3(0.45, 0.45, 0.42), face)

    for side in [-1.0, 1.0]:
        part(self, Vector3(side * 0.12, leg + tall * 0.95, -length * 0.5 - 0.37), Vector3(0.08, 0.08, 0.02), "151515")

        if cow:
            part(self, Vector3(side * 0.27, leg + tall * 1.2, -length * 0.5 - 0.1), Vector3(0.1, 0.18, 0.1), "e8dfc8")
            part(self, Vector3(side * 0.345, leg + tall * 0.55, side * 0.18), Vector3(0.02, 0.32, 0.42), "e9e4da")

    for x in [-0.22, 0.22]:
        for z in [-length * 0.36, length * 0.42]:
            limb(Vector3(x, leg, z), Vector3(0.2, leg, 0.2), face)


func build_orc():
    part(self, Vector3(0, 1.05, 0), Vector3(0.6, 0.7, 0.34), "4b3a2a")
    part(self, Vector3(0, 1.63, 0), Vector3(0.46, 0.44, 0.44), "5f8a3a")

    for side in [-1.0, 1.0]:
        part(self, Vector3(side * 0.11, 1.68, -0.23), Vector3(0.09, 0.06, 0.02), "ff3b20")
        part(self, Vector3(side * 0.13, 1.49, -0.23), Vector3(0.06, 0.13, 0.05), "eee6c8")
        limb(Vector3(side * 0.16, 0.7, 0), Vector3(0.23, 0.7, 0.25), "33291f")

    limb(Vector3(-0.41, 1.38, 0), Vector3(0.2, 0.7, 0.22), "5f8a3a")
    var arm = limb(Vector3(0.41, 1.38, 0), Vector3(0.2, 0.7, 0.22), "5f8a3a")
    part(arm, Vector3(0, -0.68, -0.32), Vector3(0.13, 0.13, 0.65), "6e4a28")
    part(arm, Vector3(0, -0.68, -0.68), Vector3(0.24, 0.24, 0.24), "777b80")


func build_villager():
    var robes = ["6a4a8a", "3f7a55", "8a5a30", "3d6fa8"]
    var robe = robes[randi() % robes.size()]
    part(self, Vector3(0, 0.95, 0), Vector3(0.55, 0.9, 0.34), robe)
    part(self, Vector3(0, 1.63, 0), Vector3(0.44, 0.46, 0.42), "d9a882")
    part(self, Vector3(0, 1.89, 0.02), Vector3(0.48, 0.1, 0.46), "5a3c25")
    part(self, Vector3(0, 1.56, -0.25), Vector3(0.1, 0.18, 0.1), "c58f6c")

    for side in [-1.0, 1.0]:
        part(self, Vector3(side * 0.11, 1.68, -0.22), Vector3(0.07, 0.07, 0.02), "2a5a3a")
        limb(Vector3(side * 0.14, 0.52, 0), Vector3(0.2, 0.52, 0.22), "3a2a1c")

    part(self, Vector3(0, 1.08, -0.22), Vector3(0.62, 0.18, 0.18), robe)


func center() -> Vector3:
    return global_position + Vector3(0, STATS[kind]["height"] * 0.6, 0)


func hurt(amount: int, from: Vector3):
    if hp <= 0:
        return

    hp -= amount
    hit_timer = 0.25

    if kind != "orc":
        panic = 4.0

    var away = global_position - from
    away.y = 0.0
    velocity += away.normalized() * 5.0
    velocity.y = 4.0

    label.text = "%s %d/%d" % [STATS[kind]["name"], maxi(0, hp), STATS[kind]["hp"]]
    label.visible = true

    if hp <= 0:
        die()


func die():
    var loot = []

    if kind == "cow":
        loot = [Items.RAW_MEAT, Items.RAW_MEAT]

        if randf() < 0.5:
            loot.append(Items.RAW_MEAT)

    elif kind == "sheep":
        loot = [Items.WOOL, Items.RAW_MEAT]

    elif kind == "orc":
        loot = [Items.IRON if randf() < 0.3 else Items.COAL]

    for id in loot:
        var drop = Drop.new()
        drop.setup(game, id)
        game.add_child(drop)
        drop.global_position = global_position + Vector3(randf_range(-0.3, 0.3), 0.6, randf_range(-0.3, 0.3))

    died.emit()
    queue_free()


func target_player() -> Vector3:
    var survival = game.get_meta("aether_survival", null)
    var inventory = game.get_meta("aether_inventory", null)

    if kind != "orc" or not is_instance_valid(survival) or survival.dead:
        return Vector3.ZERO

    if not is_instance_valid(inventory) or inventory.is_creative():
        return Vector3.ZERO

    var offset = game.player.global_position - global_position

    if offset.length() > 18.0:
        return Vector3.ZERO

    if absf(offset.x) < 1.5 and absf(offset.z) < 1.5 and absf(offset.y) < 1.8 and strike <= 0.0:
        strike = 1.3
        survival.take_damage(3, "Тебя убил орк")

    return offset


func _physics_process(delta):
    var combat_busy = not game.playing or not game.is_physics_processing()

    # Пока открыто меню или инвентарь, мобы замирают.
    if combat_busy or not game.world.chunks.has(game.world.key_at(global_position)):
        return

    think -= delta
    panic = maxf(0.0, panic - delta)
    strike = maxf(0.0, strike - delta)
    hit_timer = maxf(0.0, hit_timer - delta)

    var speed = float(STATS[kind]["speed"])
    var chase = target_player()

    if chase != Vector3.ZERO:
        heading = Vector3(chase.x, 0, chase.z).normalized()

        if Vector2(chase.x, chase.z).length() < 1.1:
            speed = 0.0

    elif think <= 0.0:
        think = randf_range(1.0, 3.5)
        var angle = randf() * TAU
        heading = Vector3(cos(angle), 0, sin(angle))

        if panic <= 0.0 and randf() < 0.45:
            heading = Vector3.ZERO

    if panic > 0.0:
        speed *= 2.6

        if heading == Vector3.ZERO:
            heading = Vector3.FORWARD

    # Жители не уходят далеко от деревни.
    if home != Vector3.ZERO and kind == "villager" and panic <= 0.0:
        var back = home - global_position
        back.y = 0.0

        if back.length() > 12.0:
            heading = back.normalized()

    # Без погони в воду не заходят.
    var ahead = global_position + heading

    if chase == Vector3.ZERO and game.world.has_water(floori(ahead.x), floori(ahead.z)):
        heading = -heading

    velocity.x = move_toward(velocity.x, heading.x * speed, 22.0 * delta)
    velocity.z = move_toward(velocity.z, heading.z * speed, 22.0 * delta)

    if game.world.is_water(global_position, 0.3):
        velocity.y = 2.0
    else:
        velocity.y -= 20.0 * delta

    if is_on_floor() and is_on_wall() and heading != Vector3.ZERO:
        velocity.y = 7.5

    move_and_slide()

    if heading.length() > 0.1:
        rotation.y = lerp_angle(rotation.y, atan2(-heading.x, -heading.z), delta * 8.0)

    walk += Vector2(velocity.x, velocity.z).length() * delta * 4.0

    for i in range(limbs.size()):
        var side = 1.0 if (i % 3 == 0) else -1.0
        limbs[i].rotation.x = sin(walk) * 0.55 * side

    for entry in paints:
        entry[0].albedo_color = Color("ff5548") if hit_timer > 0.0 else entry[1]

    if burning > 0.0:
        burning -= delta
        burn_tick -= delta

        if burn_tick <= 0.0:
            burn_tick = 1.0
            hurt(2, global_position)

    if global_position.y < -8.0:
        queue_free()
