extends Node3D

const SIZE=12
const LIFT=20
const SEA=28
const HEIGHT=72

var radius=4
var chunks={}
var edits={}
var dirty={}
var chunk_data={}
const Items = preload("res://Items.gd")

var cave_a=FastNoiseLite.new()
var cave_b=FastNoiseLite.new()
var water_material: Material


# Вода есть только там, где дно ниже уровня моря.
func has_water(x:int,z:int)->bool:
    return height_at(x,z)<SEA

func is_water(p:Vector3,level:float)->bool:
    var x=floori(p.x)
    var z=floori(p.z)

    if not has_water(x,z):
        return false

    return p.y<SEA+level and p.y>height_at(x,z)-0.5

const Structures = preload("res://Structures.gd")
const REGION = 224
const MARGIN = 14

var regions: Dictionary = {}
var fixed_sites: Array = []

# Один замок и одна деревня всегда недалеко от старта.
func make_site(x:int,z:int,type:String)->Dictionary:
    return {
        "x":x, "z":z, "type":type,
        "half":Structures.half_of(type),
        "base":clampi(natural_height(x,z),SEA+2,36)
    }

func region_site(k:Vector2i)->Dictionary:
    if regions.has(k):
        return regions[k]

    var result:Dictionary={}
    var center=Vector2(k.x*REGION+REGION/2.0,k.y*REGION+REGION/2.0)

    if center.length()>250.0:
        var seed_value=absi(hash(Vector3i(k.x,k.y,7741)))

        if seed_value%100<80:
            var x=int(center.x)+seed_value%81-40
            var z=int(center.y)+int(seed_value/97.0)%81-40

            if natural_height(x,z)>=SEA:
                var type="castle" if int(seed_value/7.0)%2==0 else "village"
                result=make_site(x,z,type)

    regions[k]=result
    return result

# Постройка, в чьих границах (с запасом) лежит точка, или пустой словарь.
func site_at(x:int,z:int,extra:int=MARGIN)->Dictionary:
    if fixed_sites.is_empty():
        fixed_sites=[make_site(0,-90,"castle"),make_site(90,40,"village")]

    for site in fixed_sites:
        if maxi(absi(x-site["x"]),absi(z-site["z"]))<=site["half"]+extra:
            return site

    var site=region_site(Vector2i(floori(float(x)/REGION),floori(float(z)/REGION)))

    if not site.is_empty() and maxi(absi(x-site["x"]),absi(z-site["z"]))<=site["half"]+extra:
        return site

    return {}

func stamp_structures(k:Vector2i,data:PackedByteArray)->PackedByteArray:
    var ox=k.x*SIZE
    var oz=k.y*SIZE

    for x in range(-1,SIZE+1):
        for z in range(-1,SIZE+1):
            var site=site_at(ox+x,oz+z,0)

            if site.is_empty():
                continue

            var plan=Structures.blueprint(site["type"])
            var half=plan["half"]
            var size=plan["size"]
            var column=ox+x-site["x"]+half+size*(oz+z-site["z"]+half)
            var bottom=site["base"]-Structures.DEPTH

            for ly in range(Structures.HEIGHT):
                var id=plan["data"][column+size*size*ly]
                var y=bottom+ly

                if id==Structures.KEEP or y<1 or y>=HEIGHT-1:
                    continue

                if edits.has(Vector3i(ox+x,y,oz+z)):
                    continue

                data[index_at(x,y,z)]=id

    return data

func is_cave(x:int,y:int,z:int)->bool:
    if absf(cave_a.get_noise_3d(x,y*1.6,z))>0.1:
        return false

    return absf(cave_b.get_noise_3d(x,y*1.6,z))<0.1

# Жилы 2x2x2: чем ценнее руда, тем глубже и реже.
func ore_at(x:int,y:int,z:int)->int:
    if posmod(hash(Vector3i(x,y,z)),3)==0:
        return 3

    var roll=posmod(hash(Vector3i(floori(x/2.0),floori(y/2.0),floori(z/2.0))),1000)

    if roll<8 and y<=12:
        return 19

    if roll<20 and y<=18:
        return 18

    if roll<36 and y<=28:
        return 17

    if roll<62 and y<=40:
        return 16

    if roll<97:
        return 15

    return 3

func carve_underground(data:PackedByteArray,ox:int,oz:int):
    for x in range(-1,SIZE+1):
        for z in range(-1,SIZE+1):
            var wx=ox+x
            var wz=oz+z
            var h=height_at(wx,wz)
            var roof=h

            # Под постройками пещеры идут глубже.
            if not site_at(wx,wz,0).is_empty():
                roof=h-9

            # Под водой и у точки появления вход не прорезаем.
            if h<=SEA+1 or Vector2(wx-2,wz-2).length()<16:
                roof=h-5

            for y in range(2,h+1):
                var index=index_at(x,y,z)

                if y<=roof and is_cave(wx,y,wz):
                    data[index]=0
                elif data[index]==3:
                    data[index]=ore_at(wx,y,wz)

var noise=FastNoiseLite.new()
var detail=FastNoiseLite.new()
var material=StandardMaterial3D.new()

var colors=[
    Color.BLACK,
    Color("7ebd48"),
    Color("91603c"),
    Color("9299a3"),
    Color("946035"),
    Color("37934c"),
    Color("e8d28d"),
    Color("b4d8e5")
]

const DIRS=[
    Vector3i(1,0,0),
    Vector3i(-1,0,0),
    Vector3i(0,1,0),
    Vector3i(0,-1,0),
    Vector3i(0,0,1),
    Vector3i(0,0,-1)
]

func _ready():
    noise.seed=729351
    noise.frequency=0.014
    noise.fractal_octaves=4
    noise.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH

    detail.seed=41922
    detail.frequency=0.055
    detail.fractal_octaves=3

    cave_a.seed=9157
    cave_a.frequency=0.035
    cave_a.fractal_type=FastNoiseLite.FRACTAL_NONE

    cave_b.seed=62011
    cave_b.frequency=0.035
    cave_b.fractal_type=FastNoiseLite.FRACTAL_NONE

    material.vertex_color_use_as_albedo=true
    material.roughness=0.96
    material.albedo_texture=Items.atlas()
    material.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
    material.metallic=0.0
    material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR

# Под постройками земля выровнена, вокруг плавный склон.
func calculate_height(x:int,z:int)->int:
    var natural=natural_height(x,z)
    var site=site_at(x,z)

    if site.is_empty():
        return natural

    var distance=maxi(absi(x-site["x"]),absi(z-site["z"]))-site["half"]

    if distance<=0:
        return site["base"]

    return int(round(lerpf(site["base"],natural,float(distance)/MARGIN)))

func natural_height(x:int,z:int)->int:
    var a=noise.get_noise_2d(x,z)
    var b=detail.get_noise_2d(x,z)

    var h=12.0+a*16.0+b*3.4
    h+=pow(maxf(0.0,a),2.0)*11.0

    var d=Vector2(x,z).length()
    if d<14:
        h=lerpf(13.0,h,d/14.0)

    return clampi(floori(h),3,36)+LIFT

func random_at(x:int,z:int)->float:
    return float(abs(hash(Vector2i(x,z)))%10007)/10007.0

func key_at(p:Vector3)->Vector2i:
    return Vector2i(
        floori(p.x/SIZE),
        floori(p.z/SIZE)
    )

func index_at(x:int,y:int,z:int)->int:
    return (x+1)+(SIZE+2)*((z+1)+(SIZE+2)*y)

func create_base_terrain(k:Vector2i)->PackedByteArray:
    var data=PackedByteArray()
    data.resize((SIZE+2)*(SIZE+2)*HEIGHT)

    var ox=k.x*SIZE
    var oz=k.y*SIZE

    for x in range(-1,SIZE+1):
        for z in range(-1,SIZE+1):
            var h=height_at(ox+x,oz+z)

            for y in range(h+1):
                var b=3

                if y==h:
                    b=1
                elif y>h-3:
                    b=2

                if h<=SEA+1 and y>=h-2:
                    b=6

                if h>=29+LIFT and y>=h-1:
                    b=7

                data[index_at(x,y,z)]=b

    carve_underground(data,ox,oz)

    for x in range(-3,SIZE+3):
        for z in range(-3,SIZE+3):
            var wx=ox+x
            var wz=oz+z

            if posmod(wx,4)!=0 or posmod(wz,4)!=0:
                continue

            if random_at(wx,wz)<0.62:
                continue

            if Vector2(wx,wz).length()<7:
                continue

            var h=height_at(wx,wz)

            if h<=SEA+1 or h>=26+LIFT:
                continue

            var trunk=4+int(random_at(wz,wx)*3)

            for dy in range(1,trunk+1):
                if x>=-1 and x<=SIZE and z>=-1 and z<=SIZE:
                    data[index_at(x,h+dy,z)]=4

            for dy in range(-2,3):
                for dx in range(-2,3):
                    for dz in range(-2,3):
                        var xx=x+dx
                        var zz=z+dz

                        if xx < -1 or xx>SIZE:
                            continue
                        if zz < -1 or zz>SIZE:
                            continue

                        if dx*dx+dz*dz+dy*dy>6:
                            continue

                        var i=index_at(xx,h+trunk+dy,zz)

                        if data[i]==0:
                            data[i]=5

    for p in edits:
        var ex=p.x-ox
        var ez=p.z-oz

        if ex>=-1 and ex<=SIZE and ez>=-1 and ez<=SIZE:
            if p.y>=0 and p.y<HEIGHT:
                data[index_at(ex,p.y,ez)]=edits[p]

    return data

func build(k:Vector2i):
    var data=create_data(k)
    chunk_data[k]=data
    call_deferred("aether_decorate_chunk", k, data)
    var st=SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)

    var ox=k.x*SIZE
    var oz=k.y*SIZE

    for x in range(SIZE):
        for z in range(SIZE):
            for y in range(HEIGHT):
                var b=data[index_at(x,y,z)]

                if b==0:
                    continue

                var variation=0.91+random_at(
                    ox+x+y*29,oz+z-y*17)*0.15

                for d in DIRS:
                    var ny=y+d.y

                    if ny<0:
                        continue

                    if ny<HEIGHT:
                        var adjacent=data[index_at(
                            x+d.x,ny,z+d.z)]

                        # Сквозь стекло, решётку и пшеницу видно соседей.
                        if adjacent!=0 and not (Items.is_clear(adjacent) and adjacent!=b):
                            continue

                    var col:Color=Color.WHITE

                    if b==1 and d.y==0:
                        col=Color("849345")

                    var light=variation

                    if d.y<0:
                        light*=0.56
                    elif d.y==0:
                        light*=0.88

                    # В пещерах темнее, чем на поверхности.
                    var ax=ox+x+d.x
                    var az=oz+z+d.z

                    if ny<height_at(ax,az)-2 and site_at(ax,az,0).is_empty():
                        light*=0.55

                    if b==27:
                        light=1.2

                    if b==5:
                        light*=0.9+random_at(
                            ox+x,oz+z)*0.22

                    col*=light
                    col.a=1.0

                    add_face(
                        st,
                        Vector3(x,y,z),
                        Vector3(d),b,light,
                        col
                    )

    var mesh=st.commit()

    if chunks.has(k):
        var previous=chunks[k]
        remove_child(previous)
        previous.queue_free()

    var obj=MeshInstance3D.new()
    obj.mesh=mesh
    obj.material_override=material
    obj.position=Vector3(ox,0,oz)

    add_child(obj)
    obj.create_trimesh_collision()
    add_water(obj,ox,oz)

    chunks[k]=obj
    dirty.erase(k)
func add_water(obj:MeshInstance3D,ox:int,oz:int):
    var st=SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var found=false
    var level=SEA+0.75

    for x in range(SIZE):
        for z in range(SIZE):
            if not has_water(ox+x,oz+z):
                continue

            found=true

            for corner in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
                st.set_normal(Vector3.UP)
                st.add_vertex(Vector3(x+corner.x,level,z+corner.y))

    if not found:
        return

    var surface=MeshInstance3D.new()
    surface.mesh=st.commit()
    surface.material_override=water_material
    surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    obj.add_child(surface)

func add_face(st:SurfaceTool,p:Vector3,n:Vector3,b:int,light:float,c:Color):
    var u=Vector3.RIGHT

    if absf(n.x)>0.5:
        u=Vector3.BACK

    var v=u.cross(n)

    var center=p+Vector3.ONE*0.5+n*0.5

    var corners=[
        center-u*0.5-v*0.5,
        center+u*0.5-v*0.5,
        center+u*0.5+v*0.5,
        center-u*0.5+v*0.5
    ]

    for i in [0,1,2,0,2,3]:
        var shade=1.0

        if n.y==0.0 and corners[i].y<center.y:
            shade=0.84

        var local_pos:Vector3=corners[i]-p
        var tx=local_pos.x
        var ty=1.0-local_pos.y

        if absf(n.x)>0.5:
            tx=local_pos.z

        if absf(n.y)>0.5:
            tx=local_pos.x
            ty=local_pos.z

        var cell=Items.tile(b,int(n.y))

        st.set_uv(Vector2(
            (cell.x+lerpf(0.002,0.998,tx))/9.0,
            (cell.y+lerpf(0.002,0.998,ty))/float(Items.ROWS)
        ))

        var brightness=clampf(light*shade,0.3,1.0)
        var col=Color.WHITE*brightness
        col.a=1.0

        st.set_normal(n)
        st.set_color(col)
        st.add_vertex(corners[i])

func stream_world_original(pos:Vector3):
    var center=key_at(pos)

    for k in chunks.keys():
        var dist=k-center

        if maxi(abs(dist.x),abs(dist.y))>radius+1:
            chunks[k].queue_free()
            chunks.erase(k)
            dirty.erase(k)
            chunk_data.erase(k)

    if not dirty.is_empty():
        var first=dirty.keys()[0]
        if chunks.has(first):
            build(first)
        else:
            dirty.erase(first)
        return

    var nearest=Vector2i.ZERO
    var best=999999
    var found=false

    for x in range(-radius,radius+1):
        for z in range(-radius,radius+1):
            var k=center+Vector2i(x,z)

            if not chunks.has(k):
                var d=x*x+z*z

                if d<best:
                    best=d
                    nearest=k
                    found=true

    if found:
        build(nearest)

func get_block(p:Vector3i)->int:
    if p.y<0 or p.y>=HEIGHT:
        return 0

    if edits.has(p):
        return int(edits[p])

    var k=Vector2i(
        floori(float(p.x)/SIZE),
        floori(float(p.z)/SIZE)
    )

    if not chunk_data.has(k):
        return 0

    return int(chunk_data[k][index_at(p.x-k.x*SIZE,p.y,p.z-k.y*SIZE)])

func change_block(p:Vector3i,b:int):
    if p.y<=0 or p.y>=HEIGHT-1:
        return

    edits[p]=b

    var k=Vector2i(
        floori(float(p.x)/SIZE),
        floori(float(p.z)/SIZE)
    )

    dirty[k]=true

    if posmod(p.x,SIZE)==0:
        dirty[k+Vector2i.LEFT]=true

    if posmod(p.x,SIZE)==SIZE-1:
        dirty[k+Vector2i.RIGHT]=true

    if posmod(p.z,SIZE)==0:
        dirty[k+Vector2i.UP]=true

    if posmod(p.z,SIZE)==SIZE-1:
        dirty[k+Vector2i.DOWN]=true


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



const Forest04 = preload("res://Forest.gd")


func create_data(
    key: Vector2i
) -> PackedByteArray:

    var result = create_base_terrain(key)

    var forest_data = Forest04.generate(self, key, result)
    return stamp_structures(key, forest_data)

