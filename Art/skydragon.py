"""Blender 4.5. Rebuild the Skyfin miniature and its four-bone wing rig.
Pass -- --starflare to build the second dragon, animated jaw and star breath.
Drawing coordinates are SceneKit right, up, forward. The body origin is
the centre of the chest. The armature uses the same rest pivots as the app.
"""
import sys, json, math
from math import sin, cos, pi, sqrt
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
import workshop_core as core
from workshop_core import bpy, obj, joint, scene, base, Vector, pt, ball, paint
from mathutils import Quaternion
import bmesh

jade='12b5a4'
deep='007e83'
light='53e1c3'
cream='fff0bf'
sun='ffb32d'
apricot='ff8841'
ember='dd5037'
white='fffefa'
ink='192743'
blush='ff8074'
fire = '--starflare' in sys.argv
if fire:
    jade, deep, light = 'df3546','862341','ff7050'
    sun, apricot, blush = 'ffbc30','ffcf5c','ffab78'
name = 'Starflare' if fire else 'Skyfin'
root=core.root(name)
chest=joint(root,'Breast',0,.365,0)

def oval(parent,name,col,x,h,z,w,r,d,n=20,rot=(0,0,0)):
    return ball(parent,col,pt(x,h,z),(w,d,r),rot,n=name,seg=n)

def surface(parent,name,col,verts,faces):
    data=bpy.data.meshes.new(name)
    data.from_pydata([pt(*v) for v in verts],[],faces)
    data.materials.append(paint(col))
    bm=bmesh.new()
    bm.from_mesh(data)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    bm.to_mesh(data)
    bm.free()
    data.update()
    for f in data.polygons: f.use_smooth=True
    return obj(name,parent,data)

def tube(parent,name,col,pts,radii,sides=10):
    pts=list(map(Vector,pts))
    verts=[]
    faces=[]
    up=Vector((0,1,0))
    for i,p in enumerate(pts):
        tangent=(pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]).normalized()
        if abs(up.dot(tangent))>.97: up=Vector((1,0,0))
        side=tangent.cross(up).normalized()
        up=side.cross(tangent).normalized()
        for j in range(sides):
            a=2*pi*j/sides
            verts.append(p+(cos(a)*side+sin(a)*up)*radii[i])
            k=i*sides+j
            q=i*sides+(j+1)%sides
            if i: faces.append((k-sides,q-sides,q,k))
    faces.extend([tuple(range(sides)),tuple(range(len(verts)-sides,len(verts)))])
    return surface(parent,name,col,verts,faces)

def horn(p,name,col,x,y,z,dx,dy,dz,r):
    pts=[]
    for j in range(11):
        u=j/10
        pts.append((x+dx*u,y+dy*(1.37*u-.37*u*u),z+dz*u*u))
    return tube(p,name,col,pts,[r*(1-(j/10)**1.55)**.75+.002 for j in range(11)],14)

def star(parent, label, color, radius, thickness):
    # A cushion-shaped star with rounded tips, visible from every angle.
    pts=[]
    for i in range(10):
        r=radius*(1 if i%2==0 else .51)
        a=pi*i/5
        pts.append(Vector((r*sin(a),r*cos(a),0)))
    for _ in range(2):
        pts=[p.lerp(pts[(i+1)%len(pts)],t) for i,p in enumerate(pts) for t in (.22,.78)]
    verts=[];faces=[];n=len(pts)
    for layer,(r,d) in enumerate([(.15,-1),(.8,-.72),(1,0),(.8,.72),(.15,1)]):
        for j,v in enumerate(pts):
            verts.append((r*v.x,r*v.y,d*thickness))
            k=j+n*layer
            q=(j+1)%n+n*layer
            if layer: faces.append((k-n,q-n,q,k))
    faces.extend([tuple(range(n)),tuple(range(n*4,n*5))])
    return surface(parent,label,color,verts,faces)

def make_breath():
    # Small rolling fire puffs. Each has a broad rounded nose and a curled,
    # tapering wake. Raised inlays keep the colours legible from above.
    mouth=joint(head,'Breath',0,-.165,.307)
    puffs=[]
    def drop(parent,col,base,radius,reach,curve):
        verts=[]; faces=[]
        for i in range(25):
            u=i/24
            r=radius*(.013+(sin(pi*u)**.52)*(.31+1.04*u))
            y=base[1]+curve*((1-u)**2.1-.29*sin(pi*u))
            x=base[0]+.06*curve*sin(2*pi*u)
            for j in range(18):
                a=j*pi/9
                verts.append((x+r*cos(a),y+r*sin(a),base[2]+reach*(u-.66)))
                if i:
                    k=18*i+j; m=18*i+(j+1)%18
                    faces.append((k-18,m-18,m,k))
        faces.extend([tuple(range(18)),tuple(range(len(verts)-18,len(verts)))])
        surface(parent,'Cinder curl',col,verts,faces)
    oval(mouth,'Ignition','ffef72',0,0,.11,.071,.065,.17,18)
    for i in range(3):
        piece=joint(mouth,'Puff'+str(i))
        puffs.append(piece)
        drop(piece,'ff4316',(0,0,0),.232,.76,.29)
        drop(piece,'ff8120',(0,-.095,-.008),.157,.61,-.135)
        drop(piece,'ff7615',(0,.056,.036),.164,.53,.214)
        drop(piece,'ffb311',(0,.15,.041),.124,.48,.15)
        for s in (-1,1):
            drop(piece,'ffad0b',(s*.129,0,.02),.133,.55,.12)
            drop(piece,'fff49a',(s*.219,.003,.076),.064,.295,.065)
        drop(piece,'ffef72',(0,.223,.092),.072,.30,.088)
    stars=[]
    for j in range(10):
        spark=joint(mouth,'Spark'+str(j))
        oval(spark,'Firefly',['ff8b16','fff175','ff4e19'][j%3],0,0,0,.045,.045,.061,12)
        stars.append(spark)
    for color in ('ff4316','ff8120','ff7615','ffad0b','ffb311','fff49a','ffef72','ff8b16','fff175','ff4e19'):
        shader=paint(color).node_tree.nodes['Principled BSDF']
        shader.inputs['Emission Color'].default_value=paint(color).diffuse_color
        shader.inputs['Emission Strength'].default_value=.72 if color.startswith('ff4') else 1.45
    return mouth,puffs,stars

# Pear-shaped body, raised gorget and segmented belly.
oval(chest,'Barrel',jade,0,.006,-.022,.242,.234,.354,32)
oval(chest,'Bib',cream,0,-.054,.101,.196,.201,.252,28)
oval(chest,'Neck',jade,0,.14,.165,.219,.247,.192,30)
oval(chest,'Throat',cream,0,.103,.234,.181,.199,.153,26)
for j in range(2):
    y=-.117+.070*j
    tube(chest,'Belly seam', 'f7c875',[(x,y+.33*x*x,.101+.252*sqrt(max(.01,1-((y+.054)/.201)**2-(x/.196)**2))) for x in [-.113,-.08,-.04,0,.04,.08,.113]],[.006]*7)
head=joint(chest,'Crown',0,.325,.258)
oval(head,'Brow',jade,0,.012,0,.308,.278,.275,36)
if fire:
    jaw=joint(head,'Chin',0,-.147,.091)
    oval(jaw,'Chin',cream,0,-.038,.129,.208,.062,.17,30)
    oval(jaw,'Smile bed',deep,0,.005,.143,.182,.036,.146,24)
    oval(jaw,'Tongue','ff7992',0,.025,.189,.119,.025,.094,24)
    oval(head,'Palate',deep,0,-.132,.232,.192,.041,.145,24)
    emblem=joint(head,'Daystar',0,.171,.224)
    star(emblem,'Star brooch',sun,.079,.022)
    oval(emblem,'Glint',cream,0,.001,.022,.019,.019,.01,16)
    mouth,puffs,stars=make_breath()
else:
    oval(head,'Jaw',cream,0,-.127,.157,.231,.121,.208,28)
oval(head,'Snout',light,0,-.058,.210,.234,.115,.183,32)
if not fire: tube(head,'Smile',ink,[(x,-.129+.59*x*x,.365-2.36*x*x) for x in [j*.016 for j in range(-12,13)]],[.006]*25,8)
for side,tag in [(-1,'L'),(1,'R')]:
    if fire:
        horn(head,'Antler',cream,.158*side,.176,-.079,side*.156,.205,-.177,.075)
        horn(head,'Tine',sun,.223*side,.277,-.115,side*.108,.042,-.152,.040)
        for j in range(3):
            horn(head,'Flame mane',sun if j==1 else light,.206*side,.098-.084*j,-.084,
                 side*(.165-.019*j),.07-.056*j,-.21,.077)
        oval(head,'Ember brow',deep,.141*side,.136,.19,.072,.025,.034,20,(0,side*.18,0))
    else:
        horn(head,'Sun horn',sun,.161*side,.188,-.086,side*.056,.178,-.14,.068)
    oval(head,'Horn collar',deep,.165*side,.205,-.095,.083,.044,.074)
    if not fire: horn(head,'Ear fin',jade,.23*side,.048,-.11,.164*side,.118,-.145,.085)
    if not fire: horn(head,'Inlaid ear',light,.265*side,.062,-.065,.109*side,.089,-.122,.048)
    eye=joint(head,'Blink'+tag,.153*side,.042,.219)
    oval(eye,'Ivory rim',cream,0,0,0,.092,.108,.048,24)
    oval(eye,'Espresso',ink,side*.002,.001,.016,.080,.097,.052,28)
    oval(eye,'Iris','a14120' if fire else '166675',0,-.024,.039,.068,.066,.032)
    oval(eye,'Pupil','121934',0,.005,.049,.055,.072,.028)
    oval(eye,'Large glint',white,-.021,.039,.077,.025,.026,.012,16)
    oval(eye,'Dew glint',white,.026,-.024,.075,.011,.011,.008,12)
    oval(head,'Cheek',blush,.235*side,-.061,.153,.046,.022,.032)
    oval(head,'Nostril',deep,.087*side,.015,.329,.024,.015,.026,16)
    horn(head,'Milk tooth',white,.139*side,-.104,.321,0,-.048,.006,.017)
    for j in range(3):
        oval(head,'Freckle',cream,side*(.195+j*.026),.143-.026*j,.172-.012*j,.012,.012,.012,12)
    for j in range(3):
        oval(chest,'Scale',light,side*(.219-.013*j),.008-.035*j,-.153-.027*j,.024,.026-j*.003,.034,14)
for j in range(3):
    horn(head,'Crest',sun if fire else apricot,0,.247-.025*j,.026-.088*j,0,(.144 if fire else .074)+.020*j,-(.15 if fire else .058),.041+.004*j)

tail=joint(chest,'Rudder',0,-.007,-.20)
tailPts=[(0,-.081*sin(pi*u)+.086*u*u,-.67*u) for u in [j/24 for j in range(25)]]
tube(tail,'Tail',jade,tailPts,[.155*(1-j/26)**1.45+.015 for j in range(25)],20)
for j in range(5):
    x,y,z=tailPts[j*4+2]
    horn(tail,'Dorsal plate',sun,x,y+.122-j*.022,z,0,.12-j*.014,-.046,.049-.005*j)
for s in (-1,1):
    if fire:
        horn(tail,'Fan',light,0,.07,-.6,s*.144,.047,-.095,.044)
        horn(tail,'Fan edge',sun,0,.076,-.61,s*.079,.105,-.142,.056)
    else: horn(tail,'Kite fin',apricot,0,.081,-.61,s*.091,.056,-.114,.045)
for s,tag in [(-1,'L'),(1,'R')]:
    for front in (True,False):
        paw=joint(root,('Front' if front else 'Rear')+tag,s*.141,.213,.159 if front else -.20)
        oval(paw,'Haunch',jade,0,-.031,0,.091,.138,.099,20)
        oval(paw,'Boot',light,0,-.140,.034,.094,.073,.123)
        for j in (-1,0,1):
            oval(paw,'Toe',cream,.044*j,-.168,.129-.014*abs(j),.025,.031,.041,14)
    # The cuff is part of the torso. The first rings of the membrane and
    # spar extend inside it and have 100% weight on the fixed chest bone.
    oval(chest,'Scapula',jade,s*.175,.104,.024,.124,.123,.172,32)
    for j in range(3):
        oval(chest,'Mantle',light,s*(.158+.014*j),.212-.012*j,.035-.054*j,.054,.031,.053,18)

# Shared coordinates for the convex leading edge, scalloped trailing edge,
# membrane, ribs and piping. Two watertight skins with a rolled border.
def wing(s,tag):
    parent=joint(chest,'Sail'+tag)
    bays=[0,.29,.54,.79,1] if fire else [0,.32,.59,.81,1]
    def line(t,v):
        x=.088+1.29*t
        front=.12+.258*sin(pi*t*.91)-.257*t**3
        if fire: front+=.091*sin(pi*t)-.117*t**4
        i=next(k for k in range(4) if t<=bays[k+1]+1e-6)
        u=(t-bays[i])/(bays[i+1]-bays[i])
        chord=(.34+.38*sin(t*pi))*(1-t**5)**.54 + .012
        if fire: chord*=1.18
        back=front-chord*(1-.19*max(0,sin(pi*u))**.82)
        return (s*x,.122+.11*sin(pi*t)-.028*t+.078*sin(pi*v)*sin(pi*t)+.044*(1-v)*t,front*(1-v)+back*v)
    def rim(name,col,points,r):
        tube(parent,name,col,points,r,10)
    N,M=80,14
    verts=[];faces=[]
    for side in (-1,1):
        for i in range(N+1):
            t=i/N
            for j in range(M+1):
                x,y,z=line(t,j/M)
                h=.006+.013*(1-t)*(.6+.4*sin(pi*j/M))
                verts.append((x,y+side*h,z))
                a=len(verts)-1
                if i*j: faces.append((a-M-2,a-M-1,a,a-1))
    shift=len(verts)//2
    for i in range(N):
        for j in (0,M):
            a=i*(M+1)+j;b=a+M+1
            faces.append((a,b,b+shift,a+shift))
    for j in range(M):
        for i in (0,N):
            a=i*(M+1)+j
            faces.append((a,a+1,a+1+shift,a+shift))
    surface(parent,'Wing leather',apricot,verts,faces)
    rim('Leading spar',jade,[line(i/N,0) for i in range(N+1)],[.089*(1-i/N)**1.3+.013 for i in range(N+1)])
    if fire:
        # The inset border follows the same curved surface as the wing.
        for j in range(4):
            a,b=bays[j],bays[j+1]
            pts=[line(a+(b-a)*u/16,1-.19*sin(pi*u/16)) for u in range(17)]
            rim('Sunburst arch',light,pts,[.022]*17)
        rim('Scapular tendon',light,[line(.016+.38*i/24,.13) for i in range(25)],[.052-.029*i/24 for i in range(25)])
    rim('Gold piping',deep if fire else sun,[line(i/N,1) for i in range(N+1)],[.014]*(N+1))
    for j,t in enumerate(bays[1:-1]):
        start=.28+.06*j
        pts=[line(start+(t-start)*k/24,k/24) for k in range(25)]
        rim('Radial finger',jade if fire else sun,pts,[.029-.012*k/24 for k in range(25)])
        oval(parent,'Finger pad',cream,*pts[-1],.023,.018,.027,12)
    for j in range(4):
        t=(bays[j]+bays[j+1])/2
        for d in (-1,1):
            x,y,z=line(t,.75)
            oval(parent,'Sail marking',cream,x,y+d*.012,z,.028,.008,.041,14)
    if fire:
        for j in range(5):
            x,y,z=line(.068+.025*j,.19+.145*j)
            oval(parent,'Wing root lamella',sun if j%2 else light,x,y+.043,z,.108,.036,.057,20)
        for j in range(3):
            x,y,z=line(.255+.034*j,.118)
            oval(parent,'Shoulder spot',cream,x,y+.054,z,.017,.011,.019,12)
    # Flexible overlapping scales cover the transition into the upper arm.
    for j in range(4):
        x,y,z=line(.107+.023*j,.25+.15*j)
        oval(parent,'Shoulder covert',jade if j%2 else light,x,y+.021,z,.091,.033,.053,18)
    oval(parent,'Carpal shield',light,*line(.398,0),.077,.068,.081)
    horn(parent,'Thumb',cream,*line(.412,0),s*.038,.065,.067,.031)
    return parent
wings=[wing(s,tag) for s,tag in [(-1,'L'),(1,'R')]]
bpy.context.view_layer.update()
model=core.export(root,True)
(base/'Island'/(name+'.json')).write_text(json.dumps(dict(meshes=core.meshes,models={name:model}),separators=(',',':')))

# Axis-aligned edit bones make rest-space transforms identical on iOS.
pivots=[(0,0,0),(.184,.125,.024),(.58,.224,.07),(.98,.196,.05)]
def weights(x):
    prev=0
    for k,(mid,width) in enumerate([(.205,.093),(.58,.146),(.98,.156)]):
        a=min(1,max(0,(x-mid+width)/(2*width)))
        if a<1:
            a=a*a*(3-2*a)
            return [(k,1-a),(k+1,a)]
    return [(3,1)]
def rigWing(parent,s,tag):
    arm=bpy.data.armatures.new('Wing skeleton '+tag)
    rig=obj('Rig '+tag,parent,arm)
    bpy.context.view_layer.objects.active=rig
    rig.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT')
    last=None
    for i,(x,y,z) in enumerate(pivots):
        b=arm.edit_bones.new(['Collar','Shoulder','Elbow','Wrist'][i])
        b.head=pt(s*x,y,z)
        b.tail=b.head+Vector((0,.125,0))
        b.parent=last
        last=b
    bpy.ops.object.mode_set(mode='OBJECT')
    rig.show_in_front=True
    arm.display_type='STICK'
    for part in parent.children:
        if part.type!='MESH': continue
        part.data=part.data.copy()
        groups=[part.vertex_groups.new(name=b.name) for b in arm.bones]
        for v in part.data.vertices:
            x=abs((part.matrix_local @ v.co).x)
            for idx,w in weights(x):
                if w: groups[idx].add([v.index],w,'REPLACE')
        part.modifiers.new('Continuous wing','ARMATURE').object=rig
    return rig

def smooth(t):
    t=max(0,min(1,t))
    return t*t*(3-2*t)
rigs=[rigWing(w,s,tag) for w,s,tag in zip(wings,[-1,1],['L','R'])]
scene.render.fps=60
scene.frame_start=1;scene.frame_end=300
for f in range(1,302,2):
    t=(f-1)/60
    spread=smooth((t-.35)/.57)*smooth((4.65-t)/.57)
    lift=smooth((t-.75)/.85)*smooth((4.2-t)/.84)
    power=spread*(.48+.52*lift)*(1-.88*smooth((t-2.05)/.35)*smooth((3.28-t)/.35))
    phase=(t-.86)*pi*4.6+pi/2
    root.location.z=lift*(.64+.047*cos(phase))
    root.keyframe_insert('location',frame=f)
    for s,rig in zip([-1,1],rigs):
        for j,bone in enumerate(list(rig.pose.bones)[1:]):
            fold=1-spread
            sweep=[1.14,.31,.18][j]*fold+[.035,.03,.02][j]*spread
            stroke=[.91,-1.00,-.45][j]*fold+[.21,-.03,-.09][j]*spread
            stroke+=power*[.63,.25,.20][j]*sin(phase-[0,.94,1.64][j])
            pitch=[.22,-.06,-.14][j]*fold + power*.10*cos(phase-j*.48)
            bone.rotation_mode='QUATERNION'
            bone.rotation_quaternion=Quaternion((0,0,1),s*sweep) @ Quaternion((0,-1,0),s*stroke) @ Quaternion((1,0,0),pitch)
            bone.keyframe_insert('rotation_quaternion',frame=f)
    for j,n in enumerate(['FrontL','RearR','FrontR','RearL']):
        leg=bpy.data.objects[n]
        leg.rotation_euler.x=lift*.94+(1-lift)*.31*sin(12*t+j//2*pi)
        leg.keyframe_insert('rotation_euler',frame=f)
    head.rotation_euler.x=-.12+.04*sin(t*4.1)
    if fire:
        h=max(0,1-abs(t-2.60)/1.12,1-abs(t-4.74)/.34)
        puff=smooth(h*2.4)
        jaw.rotation_euler.x=.49*smooth(h*3)
        jaw.keyframe_insert('rotation_euler',frame=f)
        head.rotation_euler.x-=.18*puff
        for part in mouth.children:
            if part.type=='MESH':
                part.scale=(.071*max(.001,puff),.17*max(.001,puff),.065*max(.001,puff))
                part.keyframe_insert('scale',frame=f)
        for k,node in enumerate(puffs):
            u=(t*1.23+k/3)%1
            node.location=pt(.065*sin(6*u+k)*u,.265*u*u+.035*sin(8*u),.08+1.42*u)
            node.rotation_euler=(.23*u-.08,.44*sin(4*u+k),0)
            size=(.24+.70*smooth(u*2.1))*smooth((1-u)*2.45)*smooth(u*14)*puff
            node.scale=(max(.0001,size),max(.0001,size*.85),max(.0001,size))
            for key in ['location','rotation_euler','scale']:node.keyframe_insert(key,frame=f)
        for k,node in enumerate(stars):
            u=(t*1.27+k/10)%1
            node.location=pt(.37*cos(k*2.4)*u,u*(.51+.45*sin(k*2.4)),.33+u*(1.28+.18*sin(k)))
            node.scale=(max(.0001,sin(pi*u)*puff),)*3
            for key in ['location','scale']:node.keyframe_insert(key,frame=f)
    tail.rotation_euler.z=.16*sin(5*t)
    for part in (head,tail):part.keyframe_insert('rotation_euler',frame=f)
for frame,marker in [(1,'Fold'),(39,'Open'),(54,'Push off'),(106,'Flight'),(153,'Glide'),(210,'Brake'),(253,'Touch down')]:
    scene.timeline_markers.new(marker,frame=frame)

core.group=bpy.data.collections.new('Studio')
scene.collection.children.link(core.group)
for pos,power,col in [((-3,-4,5),2.75,(1,.87,.72)),((2,3,4),3.3,(.68,.9,1)),((3,-3,2),1.0,(1,.95,.86))]:
    l=bpy.data.lights.new('Softbox','SUN')
    l.energy=power;l.angle=.68;l.color=col
    o=obj('Light',None,l,pos);o.rotation_euler=(-Vector(pos)).to_track_quat('-Z','Y').to_euler()
cam=obj('Camera',None,bpy.data.cameras.new('Camera'),(3,-6,3.7))
cam.data.type='ORTHO'
scene.camera=cam
scene.render.resolution_x=1500;scene.render.resolution_y=1050
scene.render.film_transparent=True
scene.cycles.samples=22
scene.cycles.use_denoising=False
scene.view_settings.exposure=-.32
scene.world.node_tree.nodes["Background"].inputs[1].default_value=.43
def view(f,pos,target,span):
    scene.frame_set(f)
    cam.location=pos;cam.data.ortho_scale=span
    cam.rotation_euler=(Vector(target)-cam.location).to_track_quat('-Z','Y').to_euler()
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        sp=area.spaces.active
        sp.region_3d.view_perspective='CAMERA';sp.overlay.show_overlays=False
        sp.shading.color_type='MATERIAL';sp.shading.show_cavity=True
if fire:
    shots=[('air',155,(6,-3.9,3.65),(0,-.55,1.23),3.75),
           ('walk',285,(6,-3.4,2.25),(0,-.60,.67),3.35),
           ('back',73,(1.9,3.8,6),(0,0,1.13),3.25),
           ('joint',137,(1.95,3.1,4),(.31,.04,1.18),1.28),
           ('portrait',21,(2,-6,3.4),(0,0,.55),1.85)]
else:
    shots=[('air',153,(3,-6,4.4),(0,0,1.08),3.15),
           ('walk',1,(4,-6,3.5),(0,0,.53),1.98),
           ('back',153,(2,4,6),(0,0,1.12),3.12),
           ('joint',106,(1.6,3,3),(.34,0,1.16),1.35)]
view(*shots[0][1:])
outputs=base/'work'/name.lower()
outputs.mkdir(exist_ok=True,parents=True)
bpy.ops.wm.save_as_mainfile(filepath=str(base/'Blender'/('20_Starflare.blend' if fire else '19_Skyfin.blend')),compress=True)
for key,f,pos,target,span in shots:
    view(f,pos,target,span)
    scene.render.filepath=str(outputs/(key+'.png'))
    bpy.ops.render.render(write_still=True)
