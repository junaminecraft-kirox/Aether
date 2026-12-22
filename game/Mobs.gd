extends Node

# Появление мобов вокруг игрока и удары по ним.
const Items = preload("res://Items.gd")
const Mob = preload("res://Mob.gd")

const LIMITS = {"sheep": 4, "cow": 4, "orc": 3}
const SWORD_DAMAGE = [5, 7, 9, 10, 12, 15, 22]

var game
var combat
var list = []
var spawn_timer = 1.0
var cooldown = 0.0
var guards: Dictionary = {}
var slain: Dictionary = {}


func _ready():
    combat = get_parent()
    game = combat.get_parent()
    combat.mobs = self


func alive() -> Array:
    list = list.filter(func(mob): return is_instance_valid(mob) and not mob.is_queued_for_deletion())
    return list


func count(kind: String) -> int:
    var total = 0

    for mob in alive():
        if mob.kind == kind and mob.home == Vector3.ZERO:
            total += 1

    return total


func _process(delta):
    cooldown = maxf(0.0, cooldown - delta)

    if not game.playing or not game.is_physics_processing():
        return

    spawn_timer -= delta

    if spawn_timer > 0.0:
        return

    spawn_timer = 1.5

    for mob in alive():
        if mob.global_position.distance_to(game.player.global_position) > 55.0:
            mob.queue_free()

    spawn_guards()

    for kind in LIMITS:
        if count(kind) < LIMITS[kind]:
            try_spawn(kind)


func try_spawn(kind: String):
    var world = game.world
    var angle = randf() * TAU
    var distance = randf_range(14.0, 28.0)
    var x = floori(game.player.global_position.x + cos(angle) * distance)
    var z = floori(game.player.global_position.z + sin(angle) * distance)

    if not world.chunks.has(world.key_at(Vector3(x, 0, z))):
        return

    if world.has_water(x, z) or not world.site_at(x, z, 0).is_empty():
        return

    # Орки не появляются рядом с точкой старта.
    if kind == "orc" and Vector2(x - 2, z - 2).length() < 30.0:
        return

    var y = world.height_at(x, z)
    var ground = world.get_block(Vector3i(x, y, z))

    if ground == 0 or (kind != "orc" and ground != 1 and ground != 7):
        return

    if world.get_block(Vector3i(x, y + 1, z)) != 0 or world.get_block(Vector3i(x, y + 2, z)) != 0:
        return

    var mob = Mob.new()
    mob.setup(game, kind)
    game.add_child(mob)
    mob.global_position = Vector3(x + 0.5, y + 1.1, z + 0.5)
    list.append(mob)


# Стража замков и жители деревень стоят на своих местах.
func spawn_guards():
    var world = game.world
    var at = game.player.global_position
    var site = world.site_at(floori(at.x), floori(at.z), 20)

    if site.is_empty():
        return

    var plan = world.Structures.blueprint(site["type"])
    var kind = "orc" if site["type"] == "castle" else "villager"

    for i in range(plan["guards"].size()):
        var key = "%d:%d:%d" % [site["x"], site["z"], i]

        if slain.has(key) or (guards.has(key) and is_instance_valid(guards[key])):
            continue

        var local = plan["guards"][i]
        var point = Vector3(site["x"] + local.x + 0.5, site["base"] + local.y + 0.1, site["z"] + local.z + 0.5)

        if point.distance_to(at) < 7.0 or point.distance_to(at) > 45.0:
            continue

        if not world.chunks.has(world.key_at(point)):
            continue

        var mob = Mob.new()
        mob.setup(game, kind)
        mob.home = point
        mob.died.connect(func(): slain[key] = true)
        game.add_child(mob)
        mob.global_position = point
        guards[key] = mob
        list.append(mob)


# Ближайший моб под прицелом, не закрытый блоками.
func aimed(reach: float, width: float):
    var origin = game.camera.global_position
    var forward = -game.camera.global_transform.basis.z
    var best = null
    var best_distance = reach

    for mob in alive():
        var offset = mob.center() - origin
        var along = offset.dot(forward)

        if along <= 0.0 or along > best_distance:
            continue

        if (offset - forward * along).length() > width:
            continue

        var query = PhysicsRayQueryParameters3D.create(origin, mob.center())
        query.exclude = [game.player.get_rid()]

        if not game.get_world_3d().direct_space_state.intersect_ray(query).is_empty():
            continue

        best = mob
        best_distance = along

    return best


func held_damage() -> int:
    var inventory = game.get_meta("aether_inventory", null)

    if not is_instance_valid(inventory):
        return 2

    var id = inventory.held_id()

    if Items.is_sword(id):
        return SWORD_DAMAGE[id - Items.SWORD_BASE]

    if Items.is_axe(id):
        return 4 + id - Items.AXE_BASE

    if Items.is_pickaxe(id):
        return 3 + int((id - Items.PICKAXE_BASE) / 2)

    return 2


# Возвращает true, если удар пришёлся в моба.
func melee() -> bool:
    var mob = aimed(3.6, 0.8)

    if mob == null:
        return false

    if cooldown <= 0.0:
        cooldown = 0.4
        var damage = held_damage()

        if combat.selected == 5:
            mob.burning = 3.0

        mob.hurt(damage, game.player.global_position)

    return true


func flame(reach: float, width: float, damage: int):
    var mob = aimed(reach, width)

    if mob != null:
        mob.hurt(damage, game.player.global_position)
