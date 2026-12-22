extends Node3D

# Выпавший блок: падает, крутится и летит к игроку.
const Items = preload("res://Items.gd")

var game
var id = 0
var age = 0.0
var fall = 2.5


func setup(parent_game, item_id: int):
    game = parent_game
    id = item_id

    # Уголь и алмаз выпадают значком, а не кубиком.
    if not Items.is_block(id):
        var sprite = Sprite3D.new()
        sprite.texture = Items.item_icon(id)
        sprite.pixel_size = 0.35 / maxf(1.0, sprite.texture.get_width())
        sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
        sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
        add_child(sprite)
        return

    var st = SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)

    for n in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.FORWARD, Vector3.BACK]:
        var u = Vector3.BACK if absf(n.x) > 0.5 else Vector3.RIGHT
        var v = u.cross(n)
        var cell = Items.tile(id, int(n.y))
        var corners = [-u - v, u - v, u + v, -u + v]
        var uvs = [Vector2(0.02, 0.98), Vector2(0.98, 0.98), Vector2(0.98, 0.02), Vector2(0.02, 0.02)]

        for i in [0, 1, 2, 0, 2, 3]:
            st.set_normal(n)
            st.set_uv(Vector2((cell.x + uvs[i].x) / 9.0, (cell.y + uvs[i].y) / float(Items.ROWS)))
            st.add_vertex((n + corners[i]) * 0.14)

    var material = StandardMaterial3D.new()
    material.albedo_texture = Items.atlas()
    material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
    material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
    material.cull_mode = BaseMaterial3D.CULL_DISABLED

    var model = MeshInstance3D.new()
    model.mesh = st.commit()
    model.material_override = material
    add_child(model)


func _physics_process(delta):
    if not game.playing:
        return

    age += delta
    rotation.y += delta * 2.0

    var inventory = game.get_meta("aether_inventory", null)
    var survival = game.get_meta("aether_survival", null)

    if age > 0.5 and is_instance_valid(inventory) and not inventory.is_creative():
        var alive = not is_instance_valid(survival) or not survival.dead
        var target = game.player.global_position + Vector3(0, 0.8, 0)
        var distance = global_position.distance_to(target)

        if alive and distance < 2.2:
            global_position = global_position.move_toward(target, delta * 7.0)

            if distance < 0.7:
                if inventory.add_item(id, 1) == 0:
                    queue_free()
                    return

                age = -3.0

            return

    fall -= delta * 14.0
    var next = global_position + Vector3(0, fall * delta, 0)
    var query = PhysicsRayQueryParameters3D.create(global_position, next + Vector3(0, -0.2, 0))
    query.exclude = [game.player.get_rid()]

    if fall < 0.0 and not get_world_3d().direct_space_state.intersect_ray(query).is_empty():
        fall = 0.0
    else:
        global_position = next

    if age > 300.0 or global_position.y < -10.0:
        queue_free()
