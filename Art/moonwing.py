"""Run in a NEW Blender window with --factory-startup --python Art/moonwing.py.
Each timer step adds a single part. Timeline markers replay assembly and flight.
"""
from pathlib import Path
from math import pi, sin, cos, sqrt, exp
from mathutils import Vector, Euler
import bpy, json, base64, struct, hashlib, traceback, tempfile
progress = open(Path(tempfile.gettempdir())/"island-rider-progress.log","w",buffering=1)
def report(*items): print(*items,file=progress,flush=True)
report("Starting")

base = Path(__file__).resolve().parents[1]
target = base/'Blender/22_Moonwing_Rider_Final.blend'
app = base/'Island/Moonwing.json'
assert not bpy.app.background and not bpy.data.filepath and len(bpy.data.objects) <= 3
assert not target.exists()
scene = bpy.context.scene
scene.name = '月羽龙与小飞行员'
for obj in list(scene.objects):
    bpy.data.objects.remove(obj, do_unlink=True)
scene.render.fps=24
scene.frame_start=1
scene.frame_end=1100
scene.render.resolution_x=1400
scene.render.resolution_y=1050
scene.render.resolution_percentage=100
scene.render.film_transparent=True
scene.render.engine='CYCLES'
scene.cycles.samples=12
scene.cycles.use_denoising=True
scene.view_settings.view_transform='AgX'
scene.world.color=(.45,.49,.58)
if scene.world.use_nodes:
    scene.world.node_tree.nodes["Background"].inputs[0].default_value=(.68,.76,.96,1)
    scene.world.node_tree.nodes["Background"].inputs[1].default_value=.63
view=next(a for a in bpy.context.screen.areas if a.type=='VIEW_3D')
space=view.spaces.active
space.overlay.show_overlays=False
space.shading.type='SOLID'
space.shading.color_type='MATERIAL'
space.shading.show_cavity=True
space.shading.cavity_type='WORLD'
space.shading.show_specular_highlight=True
space.shading.background_type='VIEWPORT'
space.shading.background_color=(.14,.19,.25)
orbit=space.region_3d
orbit.view_perspective='ORTHO'
orbit.view_rotation=Euler((1.2,0,.65)).to_quaternion()
orbit.view_location=(0,0,.72)
orbit.view_distance=3.35
def v(p):return Vector((p[0],-p[2],p[1]))
def axes(p):return [p.x,p.z,-p.y]
def rgb(h):return tuple((b/255)**2.2 for b in bytes.fromhex(h))
joints={}
materials={}
stages=[]
parts=[]
def stage(name):
    global group
    group=bpy.data.collections.new(name)
    scene.collection.children.link(group)
    stages.append((name,len(parts)))
def joint(name,parent,p):
    o=bpy.data.objects.new(name,None)
    o.empty_display_size=.044
    group.objects.link(o)
    o.parent=parent
    o.location=v(p)
    joints[name]=o
    return o
def add(p,label,col,points,faces):
    parts.append((group,p,label,col,points,faces))

def egg(p,label,col,c,r,rot=(0,0,0),n=16,tip=0):
    m=Euler(rot).to_matrix()
    points=[]; faces=[]
    k=n//2
    for i in range(k+1):
        a=pi*(i/k-.5)
        for j in range(1 if i in (0,k) else n):
            b=2*pi*j/n
            w=cos(a)*(1-tip*sin(a))
            q=Vector((r[0]*w*cos(b),r[1]*sin(a),r[2]*w*sin(b)))
            points.append(v(Vector(c)+m@q))
    for j in range(n):
        h=(j+1)%n
        faces.append((0,1+j,1+h))
        for i in range(k-2):
            a=1+i*n+j; b=1+i*n+h
            faces.append((a,a+n,b+n,b))
        a=1+(k-2)*n
        faces.append((a+j,len(points)-1,a+h))
    add(p,label,col,points,faces)

def tube(p,label,col,path,radii,n=10):
    ring=[]; faces=[]
    for i,q in enumerate(path):
        axis=(Vector(path[min(len(path)-1,i+1)])-Vector(path[max(0,i-1)])).normalized()
        if i==0: normal=axis.orthogonal().normalized()
        normal=(normal-axis*normal.dot(axis)).normalized()
        other=axis.cross(normal)
        for j in range(n):
            angle=j*2*pi/n
            ring.append(v(Vector(q)+radii[i]*(normal*cos(angle)+other*sin(angle))))
            if i:
                a=i*n+j;b=i*n+(j+1)%n
                faces.append((a-n,b-n,b,a))
    faces.extend([tuple(reversed(range(n))),tuple(range(len(ring)-n,len(ring)))])
    add(p,label,col,ring,faces)

def line(p,name,col,a,b,r,n=14):
    delta=Vector(b)-Vector(a)
    q=Vector((0,1,0)).rotation_difference(delta.normalized())
    egg(p,name,col,(Vector(b)+Vector(a))/2,(r,delta.length/2+r*.65,r),q.to_euler(),n)

sides=[(-1,'L'),(1,'R')]
ink='291c3a'; purple='8960d8'; lilac='ba97ff'; milk='fff1d5'; snow='fffdf7'
rose='ff8085'; gold='ffb12c'; honey='ffdb68'; violet='593e9d'; sky='62e0ed'
leather='84422f'; copper='ce6731'; sea='087d8e'; coat='1cb9b4'; skin='ffbf8b'; hair='703322'
stage("01  龙身与四爪")
root=joint("Moonwing",None,(0,0,0))
chest=joint('Breast',root,(0,.365,0))
egg(chest,'圆背',purple,(0,.028,-.047),(.302,.287,.466),n=32)
egg(chest,'奶油肚皮',milk,(0,-.048,.023),(.267,.239,.391),n=28)
egg(chest,'颈肩',purple,(0,.141,.252),(.24,.293,.246),n=28)
egg(chest,'胸绒',milk,(0,.095,.346),(.221,.238,.182),n=24)
for s,tag in sides:
    for front in [True,False]:
        leg=joint(('Front' if front else 'Rear')+tag,root,(s*.157,.213,.217 if front else -.245))
        egg(leg,'后腿' if not front else '前腿',purple,(0,-.032,0),(.117,.147,.114),n=20)
        egg(leg,'软爪',lilac,(0,-.143,.046),(.116,.071,.14),n=20)
        for j in [-1,0,1]:
            egg(leg,'爪尖',milk,(.056*j,-.169,.149-.019*abs(j)),(.032,.031,.057),n=12)
stage("02  尾巴与星芒")
tail=joint('Rudder',chest,(0,.018,-.345))
tube(tail,'弯尾',purple,[(0,-.11*sin(pi*t)+.124*t*t,-.76*t) for t in [j/24 for j in range(25)]],
     [.16*(1-j/26)**1.42+.022 for j in range(25)],20)
for j in range(5):
    t=.08+.16*j
    egg(tail,'背鳍',lilac,(0,.16-.11*sin(t*pi)-.105*t+.124*t*t,-.76*t),
        (.05-j*.004,.102-j*.009,.075-j*.006),(-.64,0,0),n=14,tip=.48)
for j in range(5):
    a=j*2*pi/5
    egg(tail,'星尾',honey,(.059*sin(a),.124,-.76-.059*cos(a)),(.051,.036,.097),(0,-a,0),n=14)
egg(tail,'尾星芯',gold,(0,.149,-.76),(.071,.032,.071))
stage("03  圆吻与表情")
head=joint('Crown',chest,(0,.331,.456))
egg(head,'面颊',lilac,(0,0,0),(.351,.306,.318),n=40,tip=.065)
egg(head,'下颌',milk,(0,-.137,.172),(.274,.145,.234),n=30)
egg(head,'吻部','ddc3ff',(0,-.063,.243),(.271,.134,.213),n=32)
xs=[.017*j for j in range(-9,10)]
tube(head,'笑线',ink,[(x,-.141+.83*x*x,.419-1.12*x*x) for x in xs],[.009]*len(xs),8)
for s,tag in sides:
    eye=joint('Blink'+tag,head,(s*.176,.064,.263))
    egg(eye,'眼睛',ink,(0,0,0),(.061,.078,.039),(0,s*.47,0),24)
    egg(eye,'瞳光',snow,(s*.009,.024,.038),(.019,.023,.013),n=14)
    egg(eye,'星光',sky,(s*.024,-.034,.028),(.011,.009,.009),n=10)
    egg(head,'腮红',rose,(s*.265,-.039,.209),(.058,.031,.034),(0,s*.6,0))
    egg(head,'鼻孔',violet,(s*.09,.003,.414),(.021,.013,.019),n=12)
    egg(head,'乳牙',snow,(s*.121,-.156,.392),(.021,.034,.019),tip=-.35)
    for j in range(3):
        egg(head,'星屑',milk,(s*(.193+j*.032),.146-j*.013,.223-.022*j),(.015,.014,.012),n=10)
stage("04  金角与耳鳍")
for s,tag in sides:
    tube(head,'月牙角',gold,[(s*(.166+.121*t),.191+.267*t-.066*t*t,-.06-.182*t*t) for t in [i/12 for i in range(13)]],
         [.09*(1-i/12)**.78+.003 for i in range(13)],18)
    egg(head,'角环',honey,(s*.19,.239,-.068),(.089,.042,.092),(-.33,0,-s*.45))
    egg(head,'耳鳍',purple,(s*.32,.083,-.042),(.097,.192,.062),(-.45,0,-s*1.0),20,.34)
    egg(head,'耳心','ffadbe',(s*.347,.098,.009),(.057,.119,.028),(-.45,0,-s*1.0))
for j in range(3):
    egg(head,'额冠',purple,(0,.294-j*.024,.04-.086*j),(.062,.092,.068),(-.74,0,0),18,.4)
for a in [0,pi/2]:
    egg(head,'星斑',milk,(0,.176,.258),(.016,.066,.018),(-.49,0,a),12)
stage("05  羽翼与金边")
for s,tag in sides:
    shoulder=joint("Sail"+tag,chest,(.251*s,.115,.048))
    egg(shoulder,'翼根',purple,(s*.208,.058,-.026),(.337,.106,.263),(0,0,s*.26),24)
    elbow=joint("Fan"+tag,shoulder,(s*.341,.094,.033))
    for j in range(7):
        t=j/6
        x=.49-.33*t
        z=.081-.484*t
        length=.55-.236*t
        a=.17-1.33*t
        egg(elbow,'月白长翎',('eeebff','ddcbff','c09aff','ab7df2')[min(3,j//2)],
            (s*x,-.095*t+.02,z),(.048,length,.117),(a,0,-s*1.57),20,.31)
    for j in range(5):
        t=j/4
        egg(elbow,'覆羽','8960d8' if j%2 else 'a57aef',
            (s*(.227-.15*t),.074-.067*t,.064-.33*t),(.054,.36-.115*t,.105),
            (.16-1.26*t,0,-s*1.55),18,.25)
    tube(elbow,'翼弧',violet,[(s*t*.71,.102+.048*sin(pi*t),.126+.105*t) for t in [i/12 for i in range(13)]],
         [.063*(1-i/13)+.009 for i in range(13)],12)
    for j in range(3):
        egg(elbow,'金点',honey,(s*(.104+.144*j),.136+.018*j,.133+.022*j),(.031,.024,.032),n=12)
stage("06  软鞍与脚蹬")
egg(chest,'鞍垫',sea,(0,.251,-.138),(.28,.075,.258),n=26)
egg(chest,'鞍座',leather,(0,.287,-.138),(.249,.067,.235),n=26)
egg(chest,'后鞍桥',copper,(0,.333,-.313),(.206,.079,.064),n=22)
for s,tag in sides:
    line(chest,'蹬带',leather,(s*.19,.283,-.16),(s*.294,.12,-.14),.024)
    egg(chest,'踏板',gold,(s*.293,.123,-.092),(.077,.026,.096))
    line(chest,'把手支架',copper,(s*.12,.301,.031),(s*.142,.441,.078),.027)
line(chest,'握把',leather,(-.208,.441,.078),(.208,.441,.078),.026)
stage("07  小骑手与飞行服")
rider=joint('Pilot',chest,(0,.332,-.145))
ribbon=joint('Stream',rider,(0,.299,-.143))
for s,tag in sides:
    egg(ribbon,'飘带','ff5a32',(s*.046,.002,-.135),(.042,.016,.177),(s*.21,-s*.18,0))
    line(chest,'裤腿','32395f',(s*.103,.379,-.145),(s*.268,.318,-.073),.079)
    line(chest,'靴筒',leather,(s*.268,.309,-.073),(s*.293,.196,-.114),.067)
    egg(chest,'短靴',copper,(s*.295,.193,-.082),(.074,.058,.116))
    egg(chest,'鞋底','573149',(s*.295,.152,-.082),(.076,.022,.113))
    egg(chest,'金扣',honey,(s*.358,.213,-.128),(.013,.023,.029))
    line(rider,'衣袖',coat,(s*.139,.235,.025),(s*.198,.141,.109),.064)
    line(rider,'手腕',sea,(s*.198,.141,.109),(s*.162,.117,.192),.052)
    egg(chest,'手套','79342a',(s*.16,.453,.073),(.056,.051,.056))
    egg(chest,'拇指',copper,(s*.121,.471,.084),(.029,.027,.032))
stage("08  冬日小团子 · 骑手二创")
face=joint('PilotFace',rider,(0,.504,-.004))
for sign,tag in sides:
    joint('PilotEye'+tag,face,(sign*.09675,-.025296,.217))
    joint('PilotLash'+tag,face,(sign*.09675,-.025296,.212226))
# Append independent copies. Keep the saved study untouched.
origin=base/'outputs/Winter-Chibi/Winter-Chibi.blend'
scene['骑手原型']=str(origin.relative_to(base))
with bpy.data.libraries.load(str(origin),link=False) as (original,loaded):
    loaded.objects=list(original.objects)
stage_source=bpy.data.collections.new("导入原型")
scene.collection.children.link(stage_source)
copies=[]
for ob in loaded.objects:
    if not ob:continue
    part=ob.get('keeper_joint','')
    if part not in ('Keeper','Look','EyeL','EyeR','LashL','LashR'):continue
    if part=='Keeper' and not ob.name.startswith(('Puffer','Hem','Placket','Zip','Caramel','Core','Pocket lip','Down hood','Hood','Piping','围巾','针织','流苏','Scarf')):continue
    if part=='Look' and ob.name.startswith('头顶翘发'):continue
    stage_source.objects.link(ob)
    ob.hide_viewport=False
    copies.append(ob)
    for mod in ob.modifiers:
        if mod.type=='SUBSURF':mod.show_viewport=False
    if ob.type=='CURVE':
        ob.data.bevel_resolution=1
        ob.data.resolution_u=2
    elif not ob.get('keeper_trim') and len(ob.data.vertices)>260:
        budget=4800 if ob.name.startswith('Soft cheeks') else 800 if ob.name.startswith('Cocoa cap') else 340
        ob.modifiers.new('Flight','DECIMATE').ratio=min(1,budget/len(ob.data.vertices))
bpy.context.view_layer.update()
deps=bpy.context.evaluated_depsgraph_get()
inherited={}
for ob in sorted(copies,key=lambda o:o.name):
    part=ob['keeper_joint']
    source=ob.evaluated_get(deps)
    data=source.to_mesh()
    matrix=source.matrix_world
    targetJoint=face if part=='Look' else rider if part=='Keeper' else joints['Pilot'+part]
    points=[]
    for vert in data.vertices:
        q=matrix@vert.co
        if part=='Keeper':
            q=(q-Vector((0,0,.975)))*.198
        else:
            q=(q-Vector((0,0,3.48)))*.2
            if targetJoint != face:q-=targetJoint.location
        points.append(q)
    color=ob.active_material.diffuse_color
    attr=data.color_attributes.active_color
    if attr and attr.domain=='CORNER':
        loops={loop.vertex_index:loop.index for loop in data.loops}
    colors=[]
    for vert in data.vertices:
        c=color if not attr else attr.data[vert.index if attr.domain=='POINT' else loops[vert.index]].color
        if ob.name.startswith('Puffer'):c=(c[0]*.35,c[1]*2.65,c[2]*1.51,1)
        colors.append(tuple(c[:3]))
    triangles=[tuple(f.vertices) for f in data.polygons]
    if matrix.is_negative:triangles=[tuple(reversed(q)) for q in triangles]
    if len(points):
        inherited[len(parts)]=(colors,part)
        add(targetJoint,"冬日 · "+ob.name,None,points,triangles)
    source.to_mesh_clear()
bpy.data.collections.remove(stage_source)
report("APPENDED",len(inherited))
stage("09  蜂蜜色飞行帽与护目镜")
egg(face,'飞行帽',gold,(0,.179,-.016),(.331,.229,.303),n=36)
egg(face,'帽顶扣',copper,(0,.405,-.023),(.047,.022,.047))
egg(face,'皮带',leather,(0,.197,-.005),(.339,.067,.315),n=32)
for s,tag in sides:
    egg(face,'护耳',gold,(s*.271,.035,-.026),(.064,.146,.129),n=22)
    egg(face,'耳机垫',leather,(s*.31,.006,-.004),(.043,.092,.095))
    egg(face,'耳机',honey,(s*.34,.006,-.004),(.033,.066,.067))
    for col,z,r in [(leather,.265,.119),(milk,.284,.104),('214265',.296,.092),('258bb3',.306,.077)]:
        egg(face,'护目镜',col,(s*.122,.203,z),(r,r*.91,.043),(-.22,s*.27,0),24)
    egg(face,'镜片反光','c4f7ff',(s*.124-.021,.228,.344),(.032,.011,.008),(0,0,.63))
line(face,'镜桥',copper,(-.049,.20,.29),(.049,.20,.29),.019)
def paint(h):
    if h not in materials:
        mat=bpy.data.materials.new("釉色 "+h)
        mat.diffuse_color=(*rgb(h),1)
        mat.use_nodes=True
        shader=mat.node_tree.nodes.get('Principled BSDF') or next(n for n in mat.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
        shader.inputs[0].default_value=mat.diffuse_color
        mat.roughness=.4
        materials[h]=mat
    return materials[h]

meshes={}
def encode(record):
    return base64.b64encode(record).decode('ascii')
def export(o):
    children=[]
    vertex=bytearray()
    indices=bytearray()
    rgba=bytearray()
    for child in o.children:
        if child.type=='EMPTY':
            children.append(export(child))
            continue
        if child.type!='MESH':continue
        m=child.matrix_local
        normal=m.to_3x3().inverted().transposed()
        color=child.active_material.diffuse_color
        data=child.data
        start=len(vertex)//24
        for vert in data.vertices:
            n=(normal@vert.normal).normalized()
            vertex.extend(struct.pack('<6f',*axes(m@vert.co),*axes(n)))
            if data.color_attributes.get('Winter'):
                color=data.color_attributes['Winter'].data[vert.index].color
            shade=.88+.12*n.z
            rgba.extend(bytes(round(255*min(1,max(0,ch*shade))) for ch in color[:3])+bytes([255]))
        data.calc_loop_triangles()
        for tri in data.loop_triangles:
            indices.extend(struct.pack('<3H',*[start+i for i in tri.vertices]))
    node=dict(name=o.name,p=axes(o.location),q=[0,0,0,1],s=[1,1,1],children=children)
    if vertex:
        key=hashlib.sha256(vertex+indices+rgba).hexdigest()[:16]
        meshes[key]=dict(vertices=encode(vertex),faces=encode(indices),rgba=encode(rgba))
        node['mesh']=key
    return node

def fit_helmet(ob):
    """Fit an open, rolled brim over the original Winter-Chibi hairline."""
    label=ob.name.split('.')[0]
    if label not in ('飞行帽','皮带','护目镜','镜片反光','镜桥','帽顶扣','护耳','耳机','耳机垫'):
        return False
    m=ob.matrix_local.copy()
    inv=m.inverted()
    for vert in ob.data.vertices:
        x,h,z=axes(m @ vert.co)
        if label=='飞行帽':
            # Remap the top half to a dome. The bottom half rolls inward and
            # finishes at the scalp, allowing a clear forehead and temples.
            t=(h-.179)/.229
            front=(z+.016)/.303
            brim=.107+.055*front
            if t>=0:
                h=brim+(.389-brim)*t
            else:
                h=brim+.032*t
            x*=.995
            z+=.009
        elif label=='帽顶扣':
            h-=.019
        elif label=='皮带':
            t=(h-.197)/.067
            h=.176+.047*((z+.005)/.315)+.038*t
            x*=.99
            z=.977*z-.001
        elif label in ('护目镜','镜片反光','镜桥'):
            sign=-1 if x<0 else 1
            x=x*.835
            h=.246+(h-.203)*.80
            z=.264+(z-.265)*.84-.045*(h-.246)
        else:
            h+=.012
            z-=.022
        vert.co=inv@v((x,h,z))
    ob.data.update()
    return True

def piece(i):
    collection,p,label,col,xyz,faces=parts[i]
    data=bpy.data.meshes.new(label)
    center=sum(xyz,Vector())/len(xyz)
    data.from_pydata([q-center for q in xyz],[],faces)
    data.update()
    for f in data.polygons:f.use_smooth=True
    if i in inherited:
        colors,part=inherited[i]
        mat=bpy.data.materials.new(label)
        mat.diffuse_color=(*tuple(sum(c[j] for c in colors)/len(colors) for j in range(3)),1)
        mat.use_nodes=True
        attr=data.color_attributes.new(name='Winter',type='FLOAT_COLOR',domain='POINT')
        for value,c in zip(attr.data,colors):value.color=(*c,1)
        bsdf=next(n for n in mat.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
        shader=mat.node_tree.nodes.new('ShaderNodeVertexColor')
        shader.layer_name='Winter'
        mat.node_tree.links.new(shader.outputs['Color'],bsdf.inputs[0])
        data.materials.append(mat)
    else:
        data.materials.append(paint(col))
    obj=bpy.data.objects.new(label,data)
    collection.objects.link(obj)
    obj.parent=p
    obj.location=center
    obj['制作顺序']=i+1
    if i in inherited:
        obj['来自原型']=inherited[i][1]
        if inherited[i][1].startswith('Lash'):
            obj.hide_render=True
            obj.hide_viewport=True
    if p == face and col is not None:
        bpy.context.view_layer.update()
        fit_helmet(obj)
    frame=1+i*5
    obj.scale=(.00001,)*3
    obj.keyframe_insert(data_path="scale",frame=frame)
    obj.scale=(1,1,1)
    obj.keyframe_insert(data_path="scale",frame=frame+4)
    scene.frame_set(frame+4)
    stageName=collection.name
    view.header_text_set(f"月羽龙  /  {stageName}    ·    {i+1} / {len(parts)}    {label}")
    orbit.view_rotation=Euler((1.21+.12*cos(i*.03),0,.49+.48*sin(i*.053))).to_quaternion()
    orbit.view_location=(0,0,.53+.29*min(1,i/len(parts)))
    view.tag_redraw()
    report("PART",i+1,stageName,label)

def pose(o,angles,frame):
    o.rotation_euler=Euler((angles[0],-angles[2],angles[1]),'ZXY')
    o.keyframe_insert(data_path='rotation_euler',frame=frame)

def smooth(u):
    x=min(1,max(0,u))
    return x*x*(3-2*x)

def flight(frame):
    t=(frame-rest)/24
    spread=smooth(t/.95)
    rise=smooth((t-1)/1.5)
    phase=2*pi*(1.6*t + .22*t*rise)
    root.location.z=.62*rise+.038*rise*cos(phase)
    root.keyframe_insert(data_path='location',frame=frame)
    pose(root,(-.13*rise,.19*sin(t*1.35),.08*sin(t*1.8)*rise),frame)
    chest.location.z=.365-.07*sin(pi*min(1,t))
    chest.keyframe_insert(data_path='location',frame=frame)
    pose(head,(-.12+.045*sin(t*3),.105*sin(t*1.8),0),frame)
    pose(tail,(.09*rise*sin(phase-1.1),.19*sin(t*3.4),0),frame)
    pose(rider,(.07*rise-.024*rise*cos(phase),0,-.06*rise*sin(t*1.8)),frame)
    pose(face,(-.18+.065*sin(t*2),.18*cos(t*1.73),0),frame)
    pose(ribbon,(.09+.15*sin(phase)*rise,0,0),frame)
    for s,tag in sides:
        shoulder=joints['Sail'+tag]
        tip=joints['Fan'+tag]
        pose(shoulder,(0,s*(1.04-.98*spread),s*(.37-.23*spread+.61*spread*sin(phase))),frame)
        pose(tip,(0,s*.26*(1-spread),s*(-.36+.28*spread+.36*spread*sin(phase-.92))),frame)
        for limb in ['Front','Rear']:
            pose(joints[limb+tag],(rise*(.99 if limb=='Front' else .82),0,0),frame)

def finish():
    global rest
    rest=len(parts)*5+12
    for tag in ['L','R']:
        for ob in joints['PilotLash'+tag].children:ob.hide_viewport=False
    scene.frame_set(rest)
    bpy.context.view_layer.update()
    model=export(root)
    for tag in ['L','R']:
        for ob in joints['PilotLash'+tag].children:ob.hide_viewport=True
    assert len(meshes)>16 and len(inherited)>40
    app.write_text(json.dumps(dict(meshes=meshes,models={"Moonwing":model}),separators=(',',':')))
    scene.frame_end=rest+144
    for name,frame in [('完整造型',rest-2),('舒展双翼',rest),('腾空',rest+24),('飞行',rest+60)]:
        scene.timeline_markers.new(name,frame=frame)
    for frame in range(rest,rest+145,2):
        flight(frame)
    stage('10  摄影棚')
    camera=bpy.data.cameras.new('展示镜头')
    camera.type='ORTHO'
    camera.ortho_scale=3.94
    cam=bpy.data.objects.new('展示镜头',camera)
    group.objects.link(cam)
    scene.camera=cam
    cam.location=(3.8,-6.4,3.42)
    cam.rotation_euler=(Vector((0,0,1.36))-cam.location).to_track_quat('-Z','Y').to_euler()
    for pos,E in [((-3,-4,5),490),((4,-1,3),260),((0,3,4),480)]:
        light=bpy.data.lights.new('柔光','AREA')
        light.energy=E
        light.size=4
        ob=bpy.data.objects.new('柔光',light)
        group.objects.link(ob)
        ob.location=pos
        ob.rotation_euler=(Vector((0,0,1))-ob.location).to_track_quat('-Z','Y').to_euler()
    orbit.view_rotation=Euler((1.18,0,.49)).to_quaternion()
    orbit.view_location=(0,0,1.12)
    orbit.view_distance=4.0
    view.header_text_set(None)
    scene.frame_set(rest+72)
    bpy.ops.wm.save_as_mainfile(filepath=str(target),compress=True)
    report("SAVED",target,rest)
    scene.frame_set(rest)
    return .05

index=0
def advance():
    global index
    try:
        if index<len(parts):
            piece(index)
            index+=1
            return .205 if index < 145 else .26
        if index==len(parts):
            index+=1
            return finish()
        frame=rest+index-len(parts)
        if frame>scene.frame_end:
            scene.frame_set(rest+72)
            report('DONE')
            return None
        scene.frame_set(frame)
        index+=1
        return 1/24
    except Exception:
        traceback.print_exc(file=progress)
        return None

for name,i in stages:
    scene.timeline_markers.new(name,frame=1+5*i)
scene.frame_end=len(parts)*5+156
bpy.context.preferences.view.show_splash=False
report("READY",len(parts))
bpy.app.timers.register(advance,first_interval=2.0)
