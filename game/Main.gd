extends Node3D

const Controls = preload("res://Controls.gd")

const WorldScript=preload("res://World.gd")

var world
var player=CharacterBody3D.new()
var camera=Camera3D.new()
var menu_camera=Camera3D.new()
var sun=DirectionalLight3D.new()
var water=MeshInstance3D.new()

var ui=CanvasLayer.new()
var menu=Control.new()
var hud=Control.new()
var quest=Label.new()
var message=Label.new()

var playing=false
var loaded=false
var yaw=0.0
var pitch=-0.12

var stick_id=-1
var look_id=-1
var movement=Vector2.ZERO
var previous_touch=Vector2.ZERO

var selected=1
var jump_request=false
var mine_request=false
var place_request=false

var crystals=[]
var collected=[false,false,false]

var targets=[
    Vector2i(44,-52),
    Vector2i(-78,-93),
    Vector2i(118,82)
]

var clock=0.0
var save_timer=0.0
var message_timer=0.0
var menu_title
var play_button
var quality_button
var quality=1

func _ready():
    Engine.max_fps=60

    world=WorldScript.new()
    add_child(world)

    create_environment()
    create_player()
    load_game()

    create_water()

    var start=world.key_at(player.position)
    world.build(start)

    create_crystals()
    create_ui()

    menu_camera.current=true
    loaded=true
    add_child(preload("res://Alpha.gd").new())

func create_environment():
    var environment_node=WorldEnvironment.new()
    var env=Environment.new()
    var sky=Sky.new()
    var sky_material=ProceduralSkyMaterial.new()

    sky_material.sky_top_color=Color("527fa8")
    sky_material.sky_horizon_color=Color("b8cedd")
    sky_material.ground_horizon_color=Color("a7c0ce")
    sky_material.ground_bottom_color=Color("536f7f")
    sky_material.sun_angle_max=8.0
    sky_material.sun_curve=0.1

    sky.sky_material=sky_material

    env.background_mode=Environment.BG_SKY
    env.sky=sky

    env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
    env.ambient_light_energy=0.58

    env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
    env.tonemap_exposure=0.86

    env.fog_enabled=true
    env.fog_light_color=Color("a4bdce")
    env.fog_density=0.011
    env.fog_sky_affect=0.15
    env.fog_sun_scatter=0.12

    environment_node.environment=env
    add_child(environment_node)

    sun.rotation_degrees=Vector3(-48,-33,0)
    sun.light_color=Color("ffeaca")
    sun.light_energy=0.88
    sun.shadow_enabled=true
    sun.directional_shadow_max_distance=47
    sun.shadow_bias=0.05
    add_child(sun)

    add_child(menu_camera)
    menu_camera.fov=73
    menu_camera.far=180

func create_player():
    add_child(player)

    var shape=CollisionShape3D.new()
    var capsule=CapsuleShape3D.new()

    capsule.radius=0.31
    capsule.height=1.8

    shape.shape=capsule
    shape.position.y=0.9

    player.add_child(shape)
    player.floor_snap_length=0.2

    player.add_child(camera)
    camera.position.y=1.62
    camera.fov=78
    camera.near=0.045
    camera.far=180

    player.position=Vector3(
        2.5,
        world.height_at(2,2)+1.2,
        2.5
    )

func create_water():
    var plane=PlaneMesh.new()
    plane.size=Vector2(180,180)
    plane.subdivide_width=100
    plane.subdivide_depth=100

    var material=ShaderMaterial.new()
    material.shader=preload("res://Water.gdshader")

    water.mesh=plane
    water.material_override=material
    water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    # Поверхность воды строит каждый чанк сам.
    world.water_material=material

func create_crystals():
    for i in range(targets.size()):
        var p=targets[i]

        var crystal=MeshInstance3D.new()
        var mesh=PrismMesh.new()
        mesh.size=Vector3(1.2,3.2,1.2)

        var mat=StandardMaterial3D.new()
        mat.albedo_color=Color("58fff1")
        mat.emission_enabled=true
        mat.emission=Color("18dccd")
        mat.emission_energy_multiplier=1.55
        mat.metallic=0.25
        mat.roughness=0.15

        crystal.mesh=mesh
        crystal.material_override=mat

        crystal.position=Vector3(
            p.x+0.5,
            maxf(world.height_at(p.x,p.y),world.SEA+1)+3.0,
            p.y+0.5
        )

        crystal.visible=not collected[i]
        add_child(crystal)
        crystals.append(crystal)

func create_ui():
    add_child(ui)
    ui.add_child(menu)
    ui.add_child(hud)

    menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    var shade=ColorRect.new()
    shade.color=Color(0.015,0.06,0.12,0.38)
    menu.add_child(shade)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    var box=VBoxContainer.new()
    box.anchor_left=0.5
    box.anchor_right=0.5
    box.anchor_top=0.5
    box.anchor_bottom=0.5
    box.offset_left=-215
    box.offset_right=215
    box.offset_top=-188
    box.offset_bottom=188
    box.alignment=BoxContainer.ALIGNMENT_CENTER
    box.add_theme_constant_override("separation",12)
    menu.add_child(box)

    menu_title=Label.new()
    menu_title.text="A E T H E R"
    menu_title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    menu_title.add_theme_font_size_override("font_size",61)
    menu_title.add_theme_color_override(
        "font_color",Color("e6fff7"))
    menu_title.add_theme_color_override(
        "font_shadow_color",Color("123849"))
    menu_title.add_theme_constant_override(
        "shadow_offset_y",5)

    box.add_child(menu_title)

    var subtitle=Label.new()
    subtitle.text="О С К О Л К И   Н Е Б Е С"
    subtitle.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    subtitle.add_theme_font_size_override("font_size",17)
    subtitle.add_theme_color_override(
        "font_color",Color("a6f7ea"))
    box.add_child(subtitle)

    play_button=make_button("ИГРАТЬ",true)
    box.add_child(play_button)
    play_button.pressed.connect(start_game)

    quality_button=make_button("ГРАФИКА: ВЫСОКАЯ",false)
    box.add_child(quality_button)
    quality_button.pressed.connect(change_quality)

    var story=make_button("ИСТОРИЯ",false)
    box.add_child(story)
    story.pressed.connect(show_story)

    var version=Label.new()
    version.text="AETHER  /  ALPHA 0.11   •   MOBILE"
    version.position=Vector2(20,15)
    version.add_theme_font_size_override("font_size",15)
    menu.add_child(version)

    hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
    hud.draw.connect(draw_controls)
    hud.visible=false

    quest.position=Vector2(25,20)
    quest.add_theme_font_size_override("font_size",19)
    quest.add_theme_color_override(
        "font_shadow_color",Color.BLACK)
    quest.add_theme_constant_override(
        "shadow_offset_y",2)
    hud.add_child(quest)

    message.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    message.add_theme_font_size_override("font_size",23)
    message.add_theme_color_override(
        "font_shadow_color",Color.BLACK)
    message.add_theme_constant_override(
        "shadow_offset_y",3)

    ui.add_child(message)

func make_button(text:String,accent:bool)->Button:
    var b=Button.new()
    b.text=text
    b.custom_minimum_size=Vector2(410,61)
    b.add_theme_font_size_override("font_size",21)

    var style=StyleBoxFlat.new()
    style.bg_color=Color(0.04,0.14,0.21,0.87)

    if accent:
        style.bg_color=Color(0.05,0.54,0.47,0.95)

    style.set_corner_radius_all(13)
    style.set_border_width_all(2)
    style.border_color=Color(0.75,1.0,1.0,0.35)
    style.shadow_size=6
    style.shadow_color=Color(0,0,0,0.32)

    b.add_theme_stylebox_override("normal",style)
    b.add_theme_stylebox_override("hover",style)

    var pressed=style.duplicate()
    pressed.bg_color=Color("287f83")
    b.add_theme_stylebox_override("pressed",pressed)

    return b

func show_story():
    notify("Ты — последний Архитектор.\nНайди три небесных кристалла и верни миру равновесие.",6.0)

func change_quality():
    quality=(quality+1)%3

    var names=["БАЛАНС","ВЫСОКАЯ","УЛЬТРА"]

    quality_button.text="ГРАФИКА: "+names[quality]
    world.radius=[3,4,5][quality]

    get_viewport().scaling_3d_scale=[0.68,0.85,1.0][quality]
    sun.directional_shadow_max_distance=[30.0,47.0,64.0][quality]

func start_game():
    playing=true
    menu.visible=false
    hud.visible=true
    camera.current=true
    notify("Люми: Найди три осколка небесного ядра.",5.0)
    hud.queue_redraw()

func return_menu():
    playing=false
    movement=Vector2.ZERO
    stick_id=-1
    look_id=-1
    menu.visible=true
    hud.visible=false
    menu_camera.current=true
    play_button.text="ПРОДОЛЖИТЬ"
    save_game()

func notify(text:String,duration:float=3.0):
    message.text=text
    message_timer=duration
    message.visible=true

func stick_center()->Vector2:
    var s=get_viewport().get_visible_rect().size
    return Controls.pos("stick",s)

func hotbar_rect(i:int)->Rect2:
    var s=get_viewport().get_visible_rect().size
    return Rect2(
        s.x*0.5-165+(i-1)*55,
        s.y-73,
        49,49
    )
func draw_controls():
    var s=hud.size
    var center=s*0.5
    var base=stick_center()

    var transparent=Color(0.03,0.12,0.19,0.48)
    var outline=Color(0.85,1,1,0.66)

    hud.draw_circle(base,82,transparent)
    hud.draw_arc(base,82,0,TAU,60,outline,2.5,true)

    hud.draw_circle(
        base+movement*48,
        31,
        Color(0.85,0.98,1,0.72)
    )

    hud.draw_line(
        center-Vector2(10,0),
        center+Vector2(10,0),
        Color.WHITE,2.5)

    hud.draw_line(
        center-Vector2(0,10),
        center+Vector2(0,10),
        Color.WHITE,2.5)

    var positions=[
        Vector2(s.x-85,s.y-182),
        Vector2(s.x-181,s.y-81),
        Vector2(s.x-78,s.y-81),
        Vector2(s.x-53,50)
    ]

    var names=["ВВЕРХ","ЛОМАТЬ","+","II"]
    var font=ThemeDB.fallback_font

    for i in range(4):
        var r=44.0
        if i==3:
            r=30.0

        hud.draw_circle(positions[i],r,transparent)
        hud.draw_arc(
            positions[i],r,0,TAU,48,
            outline,2.5,true)

        var fs=15
        if i>=2:
            fs=27

        hud.draw_string(
            font,
            positions[i]+Vector2(-44,7),
            names[i],
            HORIZONTAL_ALIGNMENT_CENTER,
            88,fs,Color.WHITE
        )

    for i in range(1,7):
        var rect=hotbar_rect(i)
        hud.draw_rect(rect,transparent)

        var color=Color(1,1,1,0.45)

        if selected==i:
            color=Color("8dfff0")

        hud.draw_rect(rect,color,false,3.0)

        var inner=rect.grow(-9)
        hud.draw_rect(inner,world.colors[i])

        hud.draw_line(
            inner.position,
            inner.position+Vector2(inner.size.x,0),
            Color(1,1,1,0.45),3.0
        )

func _input(event):
    if not playing:
        return

    var s=get_viewport().get_visible_rect().size

    if event is InputEventScreenTouch:
        var p=event.position

        if event.pressed:
            if Controls.hit("pause",p,s):
                return_menu()
                return

            if Controls.hit("jump",p,s):
                jump_request=true
                return

            if Controls.hit("attack",p,s):
                mine_request=true
                return

            if Controls.hit("build",p,s):
                place_request=true
                return

            if Controls.stick_zone(p,s):
                if stick_id==-1:
                    stick_id=event.index
                    movement=((p-stick_center())/(58.0*Controls.scale_of("stick"))).limit_length()
                    hud.queue_redraw()
                    return

            if look_id==-1:
                look_id=event.index
                previous_touch=p

        else:
            if event.index==stick_id:
                stick_id=-1
                movement=Vector2.ZERO
                hud.queue_redraw()

            if event.index==look_id:
                look_id=-1

    if event is InputEventScreenDrag:
        if event.index==stick_id:
            movement=((event.position-stick_center())/(58.0*Controls.scale_of("stick"))).limit_length()
            hud.queue_redraw()

        if event.index==look_id:
            var delta=event.position-previous_touch
            previous_touch=event.position

            yaw-=delta.x*0.004
            pitch=clampf(pitch-delta.y*0.004,-1.46,1.46)

# Нажатие «Ставить» по верстаку или печи открывает их.
func try_use_block() -> bool:
    var origin=camera.global_position
    var end=origin-camera.global_transform.basis.z*5.0
    var query=PhysicsRayQueryParameters3D.create(origin,end)
    query.exclude=[player.get_rid()]
    var hit=get_world_3d().direct_space_state.intersect_ray(query)

    if hit.is_empty():
        return false

    var point:Vector3=hit.position-hit.normal*0.1
    var block=Vector3i(point.floor())
    var id=world.get_block(block)

    if id!=13 and id!=14 and id!=29:
        return false

    var inventory=get_meta("aether_inventory",null)

    if not is_instance_valid(inventory) or inventory.is_creative():
        notify("Крафт работает в выживании",2.0)
        return true

    if id==29:
        get_meta("aether_crafting").open_chest(block)
        return true

    get_meta("aether_crafting").open("table" if id==13 else "furnace",block)
    return true

# Мясо в руке: кнопка «Ставить» съедает его.
func try_eat() -> bool:
    var inventory=get_meta("aether_inventory",null)
    var survival=get_meta("aether_survival",null)

    if not is_instance_valid(inventory) or inventory.is_creative():
        return false

    var id=inventory.held_id()

    if (id!=206 and id!=207) or not is_instance_valid(survival):
        return false

    if survival.hunger>=19.95:
        notify("Ты уже сыт",1.5)
        return true

    var value=3.0 if id==206 else 8.0
    survival.hunger=minf(20.0,survival.hunger+value)
    survival.save_survival()
    inventory.consume_held()
    notify("Сытость +%d" % int(value),1.5)
    return true

func interact(place:bool):
    var inventory=get_meta("aether_inventory",null)
    var survival_mode=is_instance_valid(inventory) and not inventory.is_creative()

    # В выживании блоки ломает Mining.gd удержанием кнопки.
    if survival_mode and not place:
        return

    if place and selected<=0:
        return

    var origin=camera.global_position
    var end=origin-camera.global_transform.basis.z*7.0

    var query=PhysicsRayQueryParameters3D.create(origin,end)
    query.exclude=[player.get_rid()]

    var hit=get_world_3d().direct_space_state.intersect_ray(query)

    if hit.is_empty():
        return

    var point:Vector3=hit.position
    var normal:Vector3=hit.normal

    if place:
        point+=normal*0.1
    else:
        point-=normal*0.1

    var block=Vector3i(point.floor())

    if place:
        var center=Vector3(block)+Vector3.ONE*0.5
        var delta=center-player.position

        if absf(delta.x)<0.82 and absf(delta.z)<0.82:
            if delta.y>-0.48 and delta.y<2.3:
                return

        if block.y<=0 or block.y>=world.HEIGHT-1:
            return

        world.change_block(block,selected)

        if survival_mode:
            inventory.consume_held()
    else:
        world.change_block(block,0)

func _physics_process(dt):
    if not playing:
        return

    player.rotation.y=yaw
    camera.rotation.x=pitch

    var dir=Vector3(movement.x,0,movement.y)
    dir=player.transform.basis*dir

    player.velocity.x=dir.x*aether_movement_speed()
    player.velocity.z=dir.z*aether_movement_speed()

    if world.is_water(player.position,0.35):
        player.velocity.y=lerpf(
            player.velocity.y,
            3.1,dt*5.0)

        player.velocity.x*=0.62
        player.velocity.z*=0.62
    elif not player.is_on_floor():
        player.velocity.y-=20.5*dt

    if jump_request:
        if player.is_on_floor() or world.is_water(player.position,0.6):
            player.velocity.y=8.1
        jump_request=false

    # Авто-прыжок на ступеньку в один блок.
    if player.is_on_floor() and movement.length()>0.3:
        var step=Vector3(dir.x,0,dir.z).normalized()*0.6
        var foot=Vector3i((player.position+step+Vector3(0,0.3,0)).floor())

        if world.get_block(foot)!=0 and world.get_block(foot+Vector3i.UP)==0 and world.get_block(foot+Vector3i(0,2,0))==0:
            player.velocity.y=7.4

    var modes04 = get_meta("aether_game_modes", null)
    if is_instance_valid(modes04) and modes04.is_flying():
        player.velocity = modes04.flight_velocity()
    player.move_and_slide()

    if player.position.y < -8:
        player.position=Vector3(2.5,world.height_at(2,2)+6,2.5)
        player.velocity=Vector3.ZERO

    if mine_request:
        interact(false)
        mine_request=false

    if place_request:
        interact(true)
        place_request=false

func update_quest():
    var nearest=999999.0
    var target=-1
    var count=0

    for i in range(crystals.size()):
        if collected[i]:
            count+=1
            continue

        var delta=crystals[i].global_position-player.global_position
        var distance=Vector2(delta.x,delta.z).length()

        if distance<3.0:
            collected[i]=true
            crystals[i].visible=false
            notify("Небесный кристалл найден!")
            save_game()
            count+=1
        elif distance<nearest:
            nearest=distance
            target=i

    if count==3:
        quest.text="Кристаллы: 3 / 3\nРавновесие восстановлено!"
        return

    if target>=0:
        var pos=targets[target]
        quest.text="Кристаллы: %d / 3\nДо цели: %d м\nЦель: X %d   Z %d\nТы: X %d   Z %d" % [
            count,int(nearest),
            pos.x,pos.y,
            int(player.position.x),
            int(player.position.z)
        ]

func save_game():
    if not loaded:
        return

    var file=FileAccess.open("user://aether.save",FileAccess.WRITE)

    if file:
        file.store_var({
            "ver":2,
            "position":player.position,
            "yaw":yaw,
            "pitch":pitch,
            "edits":world.edits,
            "collected":collected
        })
        file.close()

func load_game():
    if not FileAccess.file_exists("user://aether.save"):
        return

    var file=FileAccess.open("user://aether.save",FileAccess.READ)

    if file:
        var data=file.get_var()
        file.close()

        if data is Dictionary and int(data.get("ver",1))>=2:
            player.position=data.get("position",player.position)
            yaw=data.get("yaw",0.0)
            pitch=data.get("pitch",-0.12)
            world.edits=data.get("edits",{})
            collected=data.get("collected",collected)

func _notification(what):
    if what==NOTIFICATION_APPLICATION_PAUSED:
        save_game()

    if what==NOTIFICATION_WM_GO_BACK_REQUEST:
        if playing:
            return_menu()
        else:
            save_game()
            get_tree().quit()

func _process(dt):
    clock+=dt
    save_timer+=dt

    if save_timer>12.0:
        save_timer=0.0
        save_game()

    world.update_world(player.position)


    for crystal in crystals:
        crystal.rotation.y+=dt*1.4

    if not playing:
        var a=clock*0.055
        var focus=player.position+Vector3(0,2,0)

        menu_camera.position=focus+Vector3(
            sin(a)*19,
            12.0+sin(clock*0.3)*1.6,
            cos(a)*19
        )

        menu_camera.look_at(focus,Vector3.UP)
    else:
        update_quest()

    if message_timer>0:
        message_timer-=dt
        message.visible=true

        var s=get_viewport().get_visible_rect().size
        message.position=Vector2(0,s.y*0.74)
        message.size=Vector2(s.x,75)

        if not playing:
            message.position.y=s.y-83

    else:
        message.visible=false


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

