extends Node

const HandScript=preload("res://Hand.gd")

const SWORD_NAMES=[
    "Деревянный меч",
    "Каменный меч",
    "Железный меч",
    "Серебряный меч",
    "Алмазный меч",
    "Котаниумовый меч",
    "Блудфэнг"
]

const DAMAGE=[4,5,6,7,7,9,13]

const FILES=[
    "wood_sword.png",
    "stone_sword.png",
    "iron_sword.png",
    "silver_sword.png",
    "diamond_sword.png",
    "kotanium_sword.png",
    "bloodfang.png"
]

const COLORS=[
    Color("c59b69"),
    Color("a3adb9"),
    Color("e0e5ea"),
    Color("a8dbff"),
    Color("42efdc"),
    Color("f15689"),
    Color("ff793d")
]

var game
var hand

var layer=CanvasLayer.new()
var overlay=Control.new()

var icons=[]
var equipment_open=false

var selected=-1
var attack_timer=0.0
var fire_timer=0.0
var cooldown=0.0
var flame_tick=0.0

var dummy=null
var dummy_center=Vector3.ZERO
var dummy_hp=100
var burning=0.0
var burn_tick=0.0
var spawn_request=false

var damage_text=""
var damage_timer=0.0

var flame_objects=[]
var flame_light=OmniLight3D.new()

var elapsed=0.0
var previous_playing=false

func _ready():
    game = get_parent()
    call_deferred("add_child", preload("res://Settings.gd").new())
    call_deferred("add_child", preload("res://Hotbar.gd").new())
    call_deferred("add_child", preload("res://Atmosphere.gd").new())
    call_deferred("add_child", preload("res://GameModes.gd").new())
    call_deferred("add_child", preload("res://Survival.gd").new())
    hand=HandScript.new()
    hand.setup(game)

    layer.layer=8
    add_child(layer)

    layer.add_child(overlay)
    overlay.set_anchors_and_offsets_preset(
        Control.PRESET_FULL_RECT
    )

    overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
    overlay.draw.connect(draw_overlay)

    for file in FILES:
        var path="res://"+file

        if ResourceLoader.exists(path):
            icons.append(load(path))
        else:
            icons.append(null)

    create_flames()

    game.notify(
        "AETHER 0.3 — Боевая система",
        2.0
    )

func create_flames():
    var sphere=BoxMesh.new()
    sphere.size=Vector3.ONE

    var materials=[]

    for c in [
        Color("ff4515"),
        Color("ff8b12"),
        Color("ffd043"),
        Color("fff0ae")
    ]:
        var mat=StandardMaterial3D.new()
        mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
        mat.albedo_color=c
        materials.append(mat)

    for i in range(42):
        var obj=MeshInstance3D.new()
        obj.mesh=sphere
        obj.material_override=materials[i%4]
        obj.visible=false

        obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

        game.add_child(obj)
        flame_objects.append(obj)

    flame_light.light_color=Color("ff7629")
    flame_light.light_energy=2.1
    flame_light.omni_range=5.0
    flame_light.shadow_enabled=false
    flame_light.visible=false

    game.add_child(flame_light)

func screen_size()->Vector2:
    return get_viewport().get_visible_rect().size

func equipment_button()->Rect2:
    var s=screen_size()

    return Rect2(
        s.x-227,18,
        126,53
    )

func fire_button()->Rect2:
    var s=screen_size()

    return Rect2(
        s.x-130,
        s.y-345,
        92,87
    )

func panel_rect()->Rect2:
    var s=screen_size()

    var w=minf(890.0,s.x-40.0)
    var h=minf(505.0,s.y-20.0)

    return Rect2(
        (s.x-w)*0.5,
        (s.y-h)*0.5,
        w,h
    )

func sword_rect(i:int)->Rect2:
    var p=panel_rect()

    var w=(p.size.x-50.0)/4.0
    var h=(p.size.y-178.0)/2.0

    var col=i%4
    var row=floori(i/4.0)

    return Rect2(
        p.position.x+16+col*(w+6),
        p.position.y+65+row*(h+7),
        w,h
    )

func target_button()->Rect2:
    var p=panel_rect()

    return Rect2(
        p.position.x+18,
        p.end.y-71,
        p.size.x*0.49,
        53
    )

func close_button()->Rect2:
    var p=panel_rect()

    return Rect2(
        p.end.x-176,
        p.end.y-71,
        156,53
    )

func block_button()->Rect2:
    return sword_rect(7)

func draw_text(
    text:String,
    pos:Vector2,
    width:float,
    size:int,
    color:Color
):
    overlay.draw_string(
        ThemeDB.fallback_font,
        pos,
        text,
        HORIZONTAL_ALIGNMENT_CENTER,
        width,
        size,
        color
    )

func draw_panel(
    rect:Rect2,
    fill:Color,
    border:Color,
    radius:int=12
):
    var style=StyleBoxFlat.new()

    style.bg_color=fill
    style.border_color=border
    style.set_border_width_all(2)
    style.set_corner_radius_all(radius)

    overlay.draw_style_box(style,rect)

func draw_overlay():
    if not game.playing:
        return

    var s=screen_size()

    if equipment_open:
        draw_equipment()
        return

    var equipment=equipment_button()

    draw_panel(
        equipment,
        Color(0.035,0.11,0.17,0.85),
        Color(0.72,0.94,1.0,0.6)
    )

    draw_text(
        "ОРУЖИЕ",
        equipment.position+Vector2(0,34),
        equipment.size.x,17,
        Color.WHITE
    )

    if selected>=0:
        draw_text(
            SWORD_NAMES[selected],
            Vector2(s.x*0.5-170,s.y-149.0),
            340,20,COLORS[selected]
        )

    if selected==6:
        var r=fire_button()

        var fill=Color(0.38,0.10,0.025,0.78)

        if cooldown>0.0:
            fill=Color(0.1,0.12,0.16,0.82)

        draw_panel(
            r,fill,
            Color("ff945c"),35
        )

        if cooldown>0.0:
            draw_text(
                str(ceili(cooldown))+" с",
                r.position+Vector2(0,51),
                r.size.x,22,
                Color.WHITE
            )
        else:
            draw_text(
                "ОГОНЬ",
                r.position+Vector2(0,50),
                r.size.x,18,
                Color("ffd28a")
            )

    if is_instance_valid(dummy):
        var dist=game.player.global_position.distance_to(
            dummy_center
        )

        if dist<30.0:
            var rect=Rect2(
                s.x*0.5-180,
                47,360,15
            )

            draw_text(
                "ТРЕНИРОВОЧНАЯ МИШЕНЬ",
                Vector2(s.x*0.5-200,34),
                400,17,Color.WHITE
            )

            overlay.draw_rect(
                rect,Color(0.07,0.04,0.05,0.85)
            )

            var bar=rect.grow(-2)
            bar.size.x*=float(dummy_hp)/100.0

            overlay.draw_rect(
                bar,Color("d9534f")
            )

            draw_text(
                str(dummy_hp)+" / 100",
                Vector2(s.x*0.5-70,82),
                140,15,Color.WHITE
            )

    if damage_timer>0.0:
        draw_text(
            damage_text,
            Vector2(
                s.x*0.5-135,
                s.y*0.5-55-(1.0-damage_timer)*28
            ),
            270,27,
            Color(1.0,0.63,0.24,damage_timer)
        )

func draw_equipment():
    var s=screen_size()
    var panel=panel_rect()

    overlay.draw_rect(
        Rect2(Vector2.ZERO,s),
        Color(0.01,0.025,0.05,0.74)
    )

    draw_panel(
        panel,
        Color("152735"),
        Color("7197a5"),
        18
    )

    draw_text(
        "О Р У Ж И Е",
        panel.position+Vector2(0,40),
        panel.size.x,25,
        Color("d7f7ee")
    )

    for i in range(7):
        var r=sword_rect(i)

        var border=Color("405f6d")

        if selected==i:
            border=COLORS[i]

        draw_panel(
            r,
            Color("203847"),
            border
        )

        var icon_size=minf(
            80.0,r.size.y-53.0
        )

        if icons[i]!=null:
            overlay.draw_texture_rect(
                icons[i],
                Rect2(
                    r.get_center().x-icon_size*0.5,
                    r.position.y+5,
                    icon_size,
                    icon_size
                ),
                false
            )
        else:
            draw_text(
                "МЕЧ",
                r.position+Vector2(0,48),
                r.size.x,21,COLORS[i]
            )

        draw_text(
            SWORD_NAMES[i],
            Vector2(
                r.position.x,
                r.end.y-29
            ),
            r.size.x,15,
            COLORS[i]
        )

        draw_text(
            "Урон: "+str(DAMAGE[i]),
            Vector2(
                r.position.x,
                r.end.y-9
            ),
            r.size.x,14,
            Color("c2d5de")
        )

    var block=block_button()

    draw_panel(
        block,
        Color("244737"),
        Color("709b70")
    )

    draw_text(
        "ВЗЯТЬ БЛОК",
        block.position+Vector2(
            0,block.size.y*0.5+6
        ),
        block.size.x,
        17,Color.WHITE
    )

    var target=target_button()

    draw_panel(
        target,
        Color("55412a"),
        Color("a4875e")
    )

    draw_text(
        "ПОСТАВИТЬ МИШЕНЬ",
        target.position+Vector2(0,34),
        target.size.x,
        17,Color.WHITE
    )

    var close=close_button()

    draw_panel(
        close,
        Color("296b64"),
        Color("72bbb0")
    )

    draw_text(
        "ЗАКРЫТЬ",
        close.position+Vector2(0,34),
        close.size.x,17,
        Color.WHITE
    )

func open_equipment():
    equipment_open=true

    game.movement=Vector2.ZERO
    game.stick_id=-1
    game.look_id=-1

    game.set_process_input(false)
    game.set_physics_process(false)

    game.hud.visible=false
    hand.visible=false

    overlay.queue_redraw()

func close_equipment():
    equipment_open=false

    game.set_process_input(true)
    game.set_physics_process(true)

    game.hud.visible=game.playing
    hand.visible=game.playing

    overlay.queue_redraw()

func equip(id:int):
    selected=id

    if id>=0:
        hand.equip_sword(id)
        game.notify(
            SWORD_NAMES[id]+" • Урон "+str(DAMAGE[id]),
            2.0
        )
    else:
        hand.equip_block()

    close_equipment()

func _input(event):
    if not game.playing:
        return

    if equipment_open:
        get_viewport().set_input_as_handled()

        if event is InputEventScreenTouch:
            if event.pressed:
                var p=event.position

                for i in range(7):
                    if sword_rect(i).has_point(p):
                        equip(i)
                        return

                if block_button().has_point(p):
                    equip(-1)
                    return

                if target_button().has_point(p):
                    spawn_request=true
                    close_equipment()
                    return

                if close_button().has_point(p):
                    close_equipment()
                    return

        return

    if not event is InputEventScreenTouch:
        return

    if not event.pressed:
        return

    var p=event.position
    var s=screen_size()

    if equipment_button().has_point(p):
        get_viewport().set_input_as_handled()
        open_equipment()
        return

    if selected==6 and fire_button().has_point(p):
        get_viewport().set_input_as_handled()

        if cooldown<=0.0:
            fire_timer=3.0
            cooldown=12.0
            flame_tick=0.0
            hand.attack()

        return

    for i in range(1,7):
        if game.hotbar_rect(i).has_point(p):
            selected=-1
            hand.equip_block()
            return

    var attack_pos=Vector2(
        s.x-181,s.y-81
    )

    if p.distance_to(attack_pos)<55:
        hand.attack()

        if selected>=0:
            get_viewport().set_input_as_handled()

            if attack_timer<=0.0:
                attack_timer=0.43
                attack_target()

        return

    var placement=Vector2(
        s.x-78,s.y-81
    )

    if p.distance_to(placement)<55:
        if selected>=0:
            get_viewport().set_input_as_handled()

            if selected==6 and cooldown<=0:
                fire_timer=3.0
                cooldown=12.0
                flame_tick=0.0

            return

        hand.attack()

func target_in_sight(
    max_distance:float,
    tolerance:float
)->bool:
    if not is_instance_valid(dummy):
        return false

    var origin=game.camera.global_position
    var dir=-game.camera.global_transform.basis.z

    var delta=dummy_center-origin
    var along=delta.dot(dir)

    if along<0.0 or along>max_distance:
        return false

    var nearest=origin+dir*along

    if nearest.distance_to(dummy_center)>tolerance:
        return false

    return true

func attack_target():
    if target_in_sight(5.0,1.15):
        apply_damage(DAMAGE[selected])

        if selected==5:
            burning=3.0
            burn_tick=0.0

func apply_damage(amount:int):
    if not is_instance_valid(dummy):
        return

    dummy_hp=maxi(0,dummy_hp-amount)

    damage_text="-"+str(amount)
    damage_timer=1.0

    dummy.rotation.z=0.1

    if dummy_hp<=0:
        game.notify("Мишень уничтожена!",2.0)

        dummy.queue_free()
        dummy=null

        burning=0.0

func add_target_piece(
    parent:Node3D,
    pos:Vector3,
    dimensions:Vector3,
    c:Color
):
    var mesh=BoxMesh.new()
    mesh.size=dimensions

    var mat=StandardMaterial3D.new()
    mat.albedo_color=c
    mat.roughness=0.93

    mesh.material=mat

    var obj=MeshInstance3D.new()
    obj.mesh=mesh
    obj.position=pos

    parent.add_child(obj)

func spawn_target():
    var origin=game.camera.global_position
    var forward=-game.camera.global_transform.basis.z

    forward.y=0.0
    forward=forward.normalized()

    var pos=origin+forward*3.7
    var x=floori(pos.x)
    var z=floori(pos.z)

    var y=game.world.height_at(x,z)+1

    if y<=game.world.SEA:
        game.notify("Найди сухое место для мишени.")
        return

    if is_instance_valid(dummy):
        dummy.queue_free()

    dummy=Node3D.new()
    game.add_child(dummy)

    dummy.position=Vector3(
        x+0.5,y,z+0.5
    )

    dummy.rotation.y=game.player.rotation.y

    dummy_center=dummy.position+Vector3(0,1.35,0)

    dummy_hp=100
    burning=0.0

    add_target_piece(
        dummy,
        Vector3(0,0.9,0),
        Vector3(0.18,1.8,0.18),
        Color("66452c")
    )

    add_target_piece(
        dummy,
        Vector3(0,1.3,0),
        Vector3(0.87,0.99,0.49),
        Color("b78a52")
    )

    add_target_piece(
        dummy,
        Vector3(0,2.04,0),
        Vector3(0.56,0.56,0.56),
        Color("d5ad75")
    )

    add_target_piece(
        dummy,
        Vector3(0,1.52,0),
        Vector3(1.72,0.17,0.17),
        Color("815636")
    )

    add_target_piece(
        dummy,
        Vector3(0,1.35,0.255),
        Vector3(0.62,0.62,0.024),
        Color("e4d7ae")
    )

    add_target_piece(
        dummy,
        Vector3(0,1.35,0.275),
        Vector3(0.4,0.4,0.024),
        Color("b33935")
    )

    add_target_piece(
        dummy,
        Vector3(0,1.35,0.295),
        Vector3(0.18,0.18,0.024),
        Color("f5dfae")
    )

    game.notify("Мишень: 100 здоровья",2.0)

func update_flames(dt):
    var active=fire_timer>0.0

    flame_light.visible=active

    if not active:
        for obj in flame_objects:
            obj.visible=false
        return

    var cam=game.camera
    var origin=cam.global_position

    var forward=-cam.global_transform.basis.z
    var right=cam.global_transform.basis.x
    var up=cam.global_transform.basis.y

    var start=origin+forward*0.5+right*0.22-up*0.16

    var maximum=16.0

    var ray=PhysicsRayQueryParameters3D.create(
        origin,origin+forward*maximum
    )

    ray.exclude=[game.player.get_rid()]

    var hit=game.get_world_3d().direct_space_state.intersect_ray(ray)

    if not hit.is_empty():
        maximum=origin.distance_to(hit.position)

    for i in range(flame_objects.size()):
        var obj=flame_objects[i]

        var fraction=fposmod(
            elapsed*1.65+i*0.037,1.0
        )

        var d=fraction*maximum

        var spread=0.05+fraction*0.65

        obj.position=(
            start
            +forward*d
            +right*sin(elapsed*13+i*7.1)*spread
            +up*cos(elapsed*10+i*4.5)*spread
            +up*fraction*0.24
        )

        var size=0.12+fraction*0.35

        obj.scale=Vector3(
            size,
            size*1.15,
            size*1.2
        )

        obj.rotation=Vector3(
            elapsed*4.0+i,
            elapsed*3.0,
            i*0.4
        )

        obj.visible=true

    flame_light.position=start+forward*minf(maximum,2.0)

    flame_tick-=dt

    if flame_tick<=0.0:
        flame_tick=0.5

        if target_in_sight(maximum+0.3,1.25):
            apply_damage(3)

    fire_timer=maxf(fire_timer-dt,0.0)

func _physics_process(dt):
    if not game.playing:
        fire_timer=0.0
        flame_light.visible=false

        for obj in flame_objects:
            obj.visible=false

        return

    if equipment_open:
        return

    if spawn_request:
        spawn_request=false
        spawn_target()

    update_flames(dt)

func _process(dt):
    if previous_playing!=game.playing:
        previous_playing=game.playing

        if not game.playing:
            if equipment_open:
                close_equipment()

        overlay.queue_redraw()

    if not game.playing:
        return

    elapsed+=dt

    if equipment_open:
        hand.visible=false
        return

    cooldown=maxf(0.0,cooldown-dt)
    attack_timer=maxf(0.0,attack_timer-dt)
    damage_timer=maxf(0.0,damage_timer-dt)

    if is_instance_valid(dummy):
        dummy.rotation.z=lerpf(
            dummy.rotation.z,0.0,
            minf(1.0,dt*8.0)
        )

        if burning>0.0:
            burning-=dt
            burn_tick-=dt

            if burn_tick<=0.0:
                burn_tick=1.0
                apply_damage(1)

    overlay.queue_redraw()

