extends Node3D

const Items = preload("res://Items.gd")

var current_tool = 0
var tool_models = {}

var game
var pivot=Node3D.new()
var grip=Node3D.new()
var item_root=Node3D.new()

var walking=0.0
var swing=0.0
var last_item=-100
var current_sword=-1

var sword_models={}
var block_models={}

var sword_files=[
    "wood_sword.png",
    "stone_sword.png",
    "iron_sword.png",
    "silver_sword.png",
    "diamond_sword.png",
    "kotanium_sword.png",
    "bloodfang.png"
]

var fallback_colors=[
    Color("96603c"),
    Color("808895"),
    Color("c4cfda"),
    Color("d5edff"),
    Color("27dfcd"),
    Color("bf3155"),
    Color("ff6428")
]

func setup(parent_game):
    game=parent_game

    game.camera.add_child(self)
    add_child(pivot)
    pivot.add_child(grip)
    grip.add_child(item_root)

    create_arm()

    for i in range(sword_files.size()):
        create_sword(i)

    update_item()

func make_material(c:Color)->StandardMaterial3D:
    var mat=StandardMaterial3D.new()
    mat.albedo_color=c
    mat.roughness=0.86
    return mat

func box(
    parent:Node3D,
    pos:Vector3,
    dimensions:Vector3,
    c:Color
):
    var mesh=BoxMesh.new()
    mesh.size=dimensions

    var obj=MeshInstance3D.new()
    obj.mesh=mesh
    obj.material_override=make_material(c)
    obj.position=pos

    obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

    parent.add_child(obj)
    return obj

func create_arm():
    var sleeve=Node3D.new()
    pivot.add_child(sleeve)

    sleeve.rotation_degrees=Vector3(-18,-12,-9)

    box(
        sleeve,
        Vector3(0.024,-0.071,0.088),
        Vector3(0.084,0.086,0.166),
        Color("244858")
    )

    box(
        sleeve,
        Vector3(0.016,-0.045,0.027),
        Vector3(0.09,0.091,0.045),
        Color("366a71")
    )

    box(
        sleeve,
        Vector3(0.013,-0.037,0.006),
        Vector3(0.092,0.093,0.012),
        Color("c4a05e")
    )

    box(
        sleeve,
        Vector3(0.01,-0.028,-0.019),
        Vector3(0.076,0.076,0.056),
        Color("704a32")
    )

    box(
        pivot,
        Vector3(0.0,-0.015,-0.04),
        Vector3(0.073,0.067,0.075),
        Color("c18f69")
    )

    for i in range(4):
        box(
            pivot,
            Vector3(
                -0.024+i*0.016,
                0.002,
                -0.077
            ),
            Vector3(0.014,0.043,0.023),
            Color("d4a17a")
        )

    box(
        pivot,
        Vector3(-0.036,-0.002,-0.049),
        Vector3(0.022,0.044,0.038),
        Color("b9815e")
    )

    grip.position=Vector3(-0.012,0.015,-0.059)

func create_sword(id:int):
    var path="res://"+sword_files[id]

    if not ResourceLoader.exists(path):
        create_fallback_sword(id)
        return

    var tex=load(path)

    if not tex is Texture2D:
        create_fallback_sword(id)
        return

    var image=tex.get_image()

    if image==null or image.is_empty():
        create_fallback_sword(id)
        return

    if image.is_compressed():
        if image.decompress()!=OK:
            create_fallback_sword(id)
            return

    image.convert(Image.FORMAT_RGBA8)

    var w=image.get_width()
    var h=image.get_height()

    if maxi(w,h)>96:
        var factor=96.0/float(maxi(w,h))

        image.resize(
            maxi(1,roundi(w*factor)),
            maxi(1,roundi(h*factor)),
            Image.INTERPOLATE_NEAREST
        )

    w=image.get_width()
    h=image.get_height()

    var has_transparency=false

    for y in range(h):
        for x in range(w):
            if image.get_pixel(x,y).a<0.2:
                has_transparency=true
                break
        if has_transparency:
            break

    var visible_pixels=[]

    var min_x=w
    var min_y=h
    var max_x=0
    var max_y=0

    for y in range(h):
        for x in range(w):
            var color=image.get_pixel(x,y)

            if color.a<0.45:
                continue

            if not has_transparency:
                if color.r<0.035 and color.g<0.035 and color.b<0.035:
                    continue

            visible_pixels.append([
                x,y,color
            ])

            min_x=mini(min_x,x)
            min_y=mini(min_y,y)
            max_x=maxi(max_x,x)
            max_y=maxi(max_y,y)

    if visible_pixels.is_empty():
        create_fallback_sword(id)
        return

    var model=Node3D.new()
    item_root.add_child(model)

    var voxel=BoxMesh.new()

    var longest=maxi(
        max_x-min_x+1,
        max_y-min_y+1
    )

    var pixel_size=0.205/float(longest)

    voxel.size=Vector3(
        pixel_size*1.03,
        pixel_size*1.03,
        0.012
    )

    var mat=StandardMaterial3D.new()
    mat.vertex_color_use_as_albedo=true
    mat.roughness=0.53
    mat.metallic=0.13

    voxel.material=mat

    var mm=MultiMesh.new()

    mm.transform_format=MultiMesh.TRANSFORM_3D
    mm.use_colors=true
    mm.mesh=voxel
    mm.instance_count=visible_pixels.size()

    var center_x=lerpf(
        float(min_x),
        float(max_x),
        0.17
    )

    var center_y=lerpf(
        float(min_y),
        float(max_y),
        0.83
    )

    for i in range(visible_pixels.size()):
        var data=visible_pixels[i]

        var point=Vector3(
            (float(data[0])-center_x)*pixel_size,
            (center_y-float(data[1]))*pixel_size,
            0.0
        )

        var transform_pixel=Transform3D(
            Basis.IDENTITY,
            point
        )

        var c:Color=data[2]
        c.a=1.0

        mm.set_instance_transform(i,transform_pixel)
        mm.set_instance_color(i,c)

    var obj=MultiMeshInstance3D.new()
    obj.multimesh=mm

    obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

    model.add_child(obj)

    model.rotation_degrees = Vector3(-12, -24, 10)
    model.scale = Vector3(1.38, 1.38, 1.55)
    model.visible=false

    sword_models[id]=model

func create_fallback_sword(id:int):
    var model=Node3D.new()
    item_root.add_child(model)

    box(
        model,
        Vector3(0,0.008,0),
        Vector3(0.018,0.08,0.018),
        Color("59382a")
    )

    box(
        model,
        Vector3(0,0.05,0),
        Vector3(0.1,0.018,0.024),
        Color("ac884e")
    )

    box(
        model,
        Vector3(0,0.148,0),
        Vector3(0.032,0.18,0.014),
        fallback_colors[id]
    )

    box(
        model,
        Vector3(0,0.244,0),
        Vector3(0.017,0.017,0.014),
        fallback_colors[id]
    )

    model.rotation_degrees=Vector3(-7,-12,17)
    model.visible=false

    sword_models[id]=model

func create_block(id:int):
    var root=Node3D.new()
    item_root.add_child(root)

    var obj=MeshInstance3D.new()

    var st=SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)

    var has_atlas=ResourceLoader.exists(
        "res://NatureAtlas.png"
    )

    var directions=[
        Vector3.RIGHT,
        Vector3.LEFT,
        Vector3.UP,
        Vector3.DOWN,
        Vector3.FORWARD,
        Vector3.BACK
    ]

    for n in directions:
        var u=Vector3.RIGHT

        if absf(n.x)>0.5:
            u=Vector3.BACK

        var v=u.cross(n)
        var center=n*0.5

        var corners=[
            center-u*0.5-v*0.5,
            center+u*0.5-v*0.5,
            center+u*0.5+v*0.5,
            center-u*0.5+v*0.5
        ]

        for i in [0,1,2,0,2,3]:
            var p:Vector3=corners[i]+Vector3.ONE*0.5

            var tx=p.x
            var ty=1.0-p.y

            if absf(n.x)>0.5:
                tx=p.z

            if absf(n.y)>0.5:
                ty=p.z

            var cell=Items.tile(id,int(n.y))

            var uv=Vector2(
                (cell.x+lerpf(0.02,0.98,tx))/9.0,
                (cell.y+lerpf(0.02,0.98,ty))/float(Items.ROWS)
            )

            st.set_uv(uv)
            st.set_normal(n)

            if has_atlas:
                st.set_color(Color.WHITE)
            else:
                st.set_color(Color.WHITE)

            st.add_vertex(corners[i]*0.105)

    obj.mesh=st.commit()

    var mat=StandardMaterial3D.new()
    mat.vertex_color_use_as_albedo=true

    if has_atlas:
        mat.albedo_texture=Items.atlas()
        mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
        mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST

    obj.material_override=mat
    obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

    root.add_child(obj)

    root.rotation_degrees=Vector3(12,32,-8)
    root.position=Vector3(-0.012,0.058,-0.025)

    root.visible=false
    block_models[id]=root

func equip_tool(id:int):
    current_sword=-1
    current_tool=id
    last_item=-100
    update_item()

func create_tool(id:int):
    var image=Items.item_image(id)
    var w=image.get_width()
    var h=image.get_height()
    var pixels=[]
    var low=Vector2(w,h)
    var high=Vector2.ZERO

    for y in range(h):
        for x in range(w):
            var color=image.get_pixel(x,y)

            if color.a>0.45:
                color.a=1.0
                pixels.append([x,y,color])
                low=Vector2(minf(low.x,x),minf(low.y,y))
                high=Vector2(maxf(high.x,x),maxf(high.y,y))

    var model=Node3D.new()
    item_root.add_child(model)

    if not pixels.is_empty():
        var longest=maxf(high.x-low.x,high.y-low.y)+1.0
        var pixel=0.32/longest

        # Держим за низ рукояти: в текстуре он слева внизу.
        var grip_x=lerpf(low.x,high.x,0.15)
        var grip_y=lerpf(low.y,high.y,0.85)

        var voxel=BoxMesh.new()
        voxel.size=Vector3(pixel*1.03,pixel*1.03,pixel)

        var mat=StandardMaterial3D.new()
        mat.vertex_color_use_as_albedo=true
        mat.roughness=0.6
        voxel.material=mat

        var mm=MultiMesh.new()
        mm.transform_format=MultiMesh.TRANSFORM_3D
        mm.use_colors=true
        mm.mesh=voxel
        mm.instance_count=pixels.size()

        for i in range(pixels.size()):
            var data=pixels[i]
            # Отражаем по горизонтали: головка смотрит к центру экрана.
            var point=Vector3((grip_x-data[0])*pixel,(grip_y-data[1])*pixel,0.0)
            mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,point))
            mm.set_instance_color(i,data[2])

        var obj=MultiMeshInstance3D.new()
        obj.multimesh=mm
        obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        model.add_child(obj)

    model.position=Vector3(0.018,-0.004,0.0)
    model.rotation_degrees=Vector3(-5,45,12)
    model.visible=false
    tool_models[id]=model

func equip_sword(id:int):
    current_tool=0
    current_sword=id
    last_item=-100
    update_item()

func equip_block():
    current_tool=0
    current_sword=-1
    last_item=-100
    update_item()

func update_item():
    if game==null:
        return

    var key=int(game.selected)

    if current_sword>=0:
        key=100+current_sword
    elif current_tool>0:
        key=1000+current_tool

    if key==last_item:
        return

    last_item=key

    for obj in sword_models.values():
        obj.visible=false

    for obj in block_models.values():
        obj.visible=false

    for obj in tool_models.values():
        obj.visible=false

    if current_sword>=0:
        if sword_models.has(current_sword):
            sword_models[current_sword].visible=true
    elif current_tool>0:
        if not tool_models.has(current_tool):
            create_tool(current_tool)

        tool_models[current_tool].visible=true
    else:
        var id=int(game.selected)

        if id<=0:
            return

        if not block_models.has(id):
            create_block(id)

        block_models[id].visible=true

func attack():
    swing=1.0

func _process(dt):
    if game==null:
        return

    visible = game.playing and custom_hand_visible

    if not visible:
        return

    update_item()

    var speed=game.movement.length()

    walking+=dt*(4.0+speed*6.0)

    swing=maxf(swing-dt*3.7,0.0)

    var attack_wave=sin(swing*PI)

    var bx=sin(walking)*0.007*speed
    var by=absf(cos(walking))*0.009*speed

    var breath=sin(Time.get_ticks_msec()*0.002)*0.002

    var weapon_offset = Vector3(0.072, -0.025, 0.0) if current_sword >= 0 else Vector3.ZERO
    pivot.position = weapon_offset + (custom_weapon_offset if current_sword >= 0 else Vector3.ZERO) + Vector3(
        0.205+bx-attack_wave*0.065,
        -0.158+by+breath-attack_wave*0.025,
        -0.305-attack_wave*0.065
    )

    pivot.rotation_degrees=Vector3(
        -7.0-attack_wave*29.0,
        -6.0-attack_wave*18.0,
        -5.0+attack_wave*28.0
    )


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

