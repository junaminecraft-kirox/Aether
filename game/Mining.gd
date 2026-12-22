extends CanvasLayer

# Выживание: блок ломается, пока держишь кнопку удара.
const Items = preload("res://Items.gd")
const Controls = preload("res://Controls.gd")
const Drop = preload("res://Drop.gd")

var game
var combat
var canvas: Control
var finger = -1
var progress = 0.0
var target = Vector3i.ZERO
var has_target = false


func _ready():
    combat = get_parent()
    game = combat.get_parent()
    layer = 11

    canvas = Control.new()
    add_child(canvas)
    canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
    canvas.draw.connect(draw_progress)


func reset():
    progress = 0.0
    has_target = false
    canvas.queue_redraw()


func allowed() -> bool:
    if not game.playing or combat.equipment_open:
        return false

    var inventory = game.get_meta("aether_inventory", null)

    if not is_instance_valid(inventory) or inventory.is_creative():
        return false

    var survival = game.get_meta("aether_survival", null)
    return not is_instance_valid(survival) or not survival.dead


func _input(event):
    if not event is InputEventScreenTouch:
        return

    if not event.pressed:
        if event.index == finger:
            finger = -1
            reset()
        return

    var s = get_viewport().get_visible_rect().size

    if allowed() and Controls.hit("attack", event.position, s):
        finger = event.index


func aimed_block():
    var origin = game.camera.global_position
    var end = origin - game.camera.global_transform.basis.z * 5.0
    var query = PhysicsRayQueryParameters3D.create(origin, end)
    query.exclude = [game.player.get_rid()]
    var hit = game.get_world_3d().direct_space_state.intersect_ray(query)

    if hit.is_empty():
        return null

    var point: Vector3 = hit.position - hit.normal * 0.1
    return Vector3i(point.floor())


func _physics_process(delta):
    if finger < 0:
        return

    if not allowed():
        finger = -1
        reset()
        return

    # Пока под прицелом моб, блок за ним не ломаем.
    if is_instance_valid(combat.mobs) and combat.mobs.aimed(3.6, 0.8) != null:
        reset()
        return

    var block = aimed_block()

    if block == null or block.y <= 0 or block.y >= game.world.HEIGHT - 1:
        reset()
        return

    var id = game.world.get_block(block)

    if not Items.is_block(id):
        reset()
        return

    var held = game.get_meta("aether_inventory").held_id()
    var fresh = not has_target or block != target

    if fresh:
        target = block
        has_target = true
        progress = 0.0

    # Руду слабой киркой не портим, а подсказываем.
    if not Items.can_harvest(id, held):
        if fresh:
            game.notify("Нужна кирка получше", 2.0)

        progress = 0.0
        return

    if combat.hand.swing <= 0.1:
        combat.hand.attack()

    progress += delta / Items.mine_time(id, held)

    if progress >= 1.0:
        # Сломанный сундук сначала отдаёт содержимое.
        if id == 29:
            game.get_meta("aether_crafting").open_chest(block)

        game.world.change_block(block, 0)
        spawn_drop(block, Items.drop_for(id, held))

        if id == Items.FURNACE:
            game.get_meta("aether_crafting").break_furnace(block)

        reset()
        return

    canvas.queue_redraw()


func spawn_drop(block: Vector3i, id: int):
    if id <= 0:
        return

    var drop = Drop.new()
    drop.setup(game, id)
    game.add_child(drop)
    drop.global_position = Vector3(block) + Vector3.ONE * 0.5


func draw_progress():
    if progress <= 0.0:
        return

    var center = get_viewport().get_visible_rect().size * 0.5
    canvas.draw_arc(center, 24.0, -PI / 2, -PI / 2 + TAU * progress, 40, Color("87ffe3"), 5.0, true)
