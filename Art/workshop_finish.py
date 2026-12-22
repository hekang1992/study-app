"""Blender -b --factory-startup -P Art/workshop_finish.py
Run after the Foundry, Loose and Fleet exports, before bake_contact.py.
Each detail is fitted to its own detached mesh, then exported to both rigs.
Repeatable: remove only the generated finish layers before building again.
"""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
import workshop_core as core
from workshop_core import B,C,O,bar,root,paint,pt,obj,export,scene,meshes,base,bpy,Vector,cos,sin,pi
from mathutils.bvhtree import BVHTree
import json,base64,copy
import numpy as np
import sea_air as forms
forms.obj,forms.paint=obj,paint
app=base/'Island'
out=base/'work/hands'
out.mkdir(exist_ok=True,parents=True)
parts=json.loads((app/'ModuleList.json').read_text())
kits=json.loads((app/'Workshop.json').read_text())
navy='193450';metal='b2cbd8';ice='b3ffff';blue='238fca';mint='17c5ac'
gold='ffbb2f';white='fff6d6';red='fb5135';coal='344761';oak='98502c'
prefix='WorkshopFinish '
def read(name):
    data=json.loads((app/(name+'.json')).read_text())
    keep=set()
    def visit(n):
        n['children']=[c for c in n['children'] if not c['name'].startswith(prefix)]
        if 'mesh' in n: keep.add(n['mesh'])
        for c in n['children']:visit(c)
    for n in data['models'].values():visit(n)
    data['meshes']={k:v for k,v in data['meshes'].items() if k in keep}
    return data

def arrays(mesh):
    v=np.frombuffer(base64.b64decode(mesh['vertices']),'<f4').reshape(-1,6)
    f=np.frombuffer(base64.b64decode(mesh['faces']),'<u2').reshape(-1,3)
    return v,f

def surface(part):
    pts=[];faces=[]
    def walk(n,offset):
        offset=offset+np.array(n['p'])
        if 'mesh' in n:
            v,f=arrays(loose['meshes'][n['mesh']])
            faces.extend((f.astype(np.int32)+len(pts)).tolist())
            pts.extend((v[:,:3]+offset).tolist())
        for c in n['children']: walk(c,offset)
    walk(loose['models']['brick'+str(part['id'])],np.array(part['origin']))
    return BVHTree.FromPolygons(pts,faces,all_triangles=True)

def depth(x,h,s=1):
    v=tree.ray_cast(Vector((x,h,380*s)),Vector((0,0,-s)))[0]
    if v is None or s*v.z<=0:return None
    return abs(v.z)

def row(x,h,X,H,count,r=1.45,s=1,c=metal):
    for k in range(count):
        f=k/max(1,count-1)
        a=x*(1-f)+X*f; b=h*(1-f)+H*f
        d=depth(a,b,s)
        if d: O(trim,c,a,b,s*d,r,r,r*.72)

def port(x,h,r,s=1):
    d=depth(x,h,s)
    if not d:return
    C(trim,navy,x,h,s*(d+.2),r,2.7)
    forms.hoop(trim,metal,(x,h,s*(d+1.5)),r*.85,r*.13)
    C(trim,blue,x,h,s*(d+1.7),r*.72,1.3)
    O(trim,ice,x-r*.22,h+r*.23,s*(d+2.45),r*.27,r*.13,.55,.55)
    for j in range(4):
        a=j*pi/2
        C(trim,white,x+r*.84*cos(a),h+r*.84*sin(a),s*(d+2.6),r*.07,.75)

def badge(x,h,r,c=gold,s=1):
    d=depth(x,h,s)
    if not d:return
    C(trim,navy,x,h,s*d,r,2.6)
    C(trim,c,x,h,s*(d+1.5),r*.87,1.8)
    points=[]
    for j in range(10):
        a=pi/2+j*pi/5
        t=r*(.64 if j%2==0 else .32)
        points.append((x+t*cos(a),h+t*sin(a)))
    forms.profile(trim,white,points,s*(d+2.75),.48,bevel=.2)

def louvre(x,h,w,hgt,s=1):
    d=depth(x,h,s)
    if not d:return
    B(trim,metal,x,h,s*d,w,hgt,2.6,1.25)
    B(trim,navy,x,h,s*(d+1.4),w-2,hgt-2,1.2,.55)
    for k in [-1,0,1]:
        B(trim,coal,x,h+k*hgt*.23,s*(d+2.4),w-6,1.65,1.8,.8)

def cab(x,bottom,w,h,d):
    # Wraparound gasket, angled reflection, sliding quarter light, mirror, hinges.
    for s in (-1,1):
        for sign in (-1,1):
            B(trim,navy,x+sign*(w/2-10),bottom+h*.58,s*(d+.35),2.8,h*.61,2,1)
        B(trim,navy,x-w*.16,bottom+h*.58,s*(d+.8),3.6,h*.62,2.8,1)
        for delta,width in [(0,5),(8,2.5)]:
            B(trim,ice,x+delta+1,bottom+h*.61,s*(d+.5),width,h*.29,1,.45,-.48)
        B(trim,navy,x,bottom+18,s*(d+1.2),w-12,3.6,3.5,1.4)
        B(trim,metal,x,bottom+19.5,s*(d+2.3),w-15,1.5,2,.65)
        B(trim,navy,x+w*.39,bottom+h*.57,s*(d+4),4,4,9,1)
        B(trim,navy,x+w*.39,bottom+h*.6,s*(d+9),10,16,4,2)
        B(trim,ice,x+w*.39,bottom+h*.6,s*(d+11),6,12,1,.45)
        for dx in [-.36,.36]:
            B(trim,gold,x+w*dx,bottom+h+3,s*(d+5.5),9,3.2,2,.85)
        for i in range(3):
            B(trim,white,x+5+i*6,bottom+10,s*(d+1.8),3,8,1.8,.7,-.37)
    # Rubber wipers and aluminium spindle on the windscreen.
    for side in [-1,1]:
        wiper=B(trim,navy,x+w/2,bottom+29,side*15,2,2.3,20,1)
        wiper.rotation_euler.x=.49
        C(trim,metal,x+w/2,bottom+24,side*15+8,2,3,'x')

def shape(i):
    if i in [18,36,53,71,91]:
        x=81 if i in (53,91) else -54
        for s in [-1,1]:
            B(trim,navy,x+8,80,s*42.5,29,9,2.5,1.2)
            for dx in [-8,0,8]:B(trim,gold,x+8+dx,80,s*44,4,7,1.6,.65,-.42)
            for h in [96,121]:
                B(trim,metal,x-38,h,s*43,4,8,3,1.4)
            row(x-29,94,x+22,94,6,1.08,s)
            B(trim,navy,x-24,108,s*44,14,2.2,1.5,.7)
    elif i in [19,37,54,72,92]:
        x=81 if i in (54,92) else -54
        B(trim,navy,x+7,153,0,44,4,41,1.8)
        B(trim,metal,x+7,155,0,38,2.5,36,1)
        for k in range(-2,3):B(trim,coal,x+7+k*6,156.6,0,3,1.5,26,.65)
    elif i in [0,20]:
        if i==0:row(96,100,142,153,7,2)
        else:row(60,106,155,161,10,1.6)
    elif i==50:
        for s in [-1,1]:row(-102,139,9,139,11,1.6,s)
    elif i==94:
        for s in [-1,1]:
            row(-59,75,66,75,14,1.2,s)
            badge(-42,93,11,blue,s)
    elif i==108:
        for s in [-1,1]:
            row(-51,79,53,79,12,1.3,s)
            louvre(-39,100,23,15,s)
    elif i==120:
        for s in [-1,1]:
            row(-29,65,29,65,9,1.7,s)
            row(-31,140,31,140,10,1.45,s)
            badge(0,78,10,red,s)
    elif i==131:
        for s in [-1,1]:
            row(-85,69,77,69,16,1.5,s)
            louvre(-72,99,21,13,s)
    elif i==151:
        for s in [-1,1]:
            row(-107,46,98,46,20,1.45,s)
            for x in [-63,-40,47,70]:port(x,60,7,s)
    elif i==166:
        louvre(0,71,31,18)
        for x in [-35,35]:row(x,59,x,82,3,2)
    elif i==176:
        badge(-13,93,11,red)
        row(-45,73,3,73,6,2,c=gold)
    elif i==179:
        for s in [-1,1]:
            for x in [-71,-47,-23]:port(x,69,6,s)
            row(-79,96,-33,96,6,1.8,s,gold)
    elif i==199:
        for s in [-1,1]:
            for x,h in [(-48,101),(-31,105),(-14,101),(-23,92)]:
                d=depth(x,h,s)
                if d:O(trim,gold if h<101 else mint,x,h,s*d,5,4,2)
    elif i==200:
        for s in [-1,1]:
            for dx,dh in [(0,0),(8,4),(15,1)]:
                q=s*(44+dx)
                d=depth(q,91+dh)
                if d:O(trim,white,q,91+dh,d,2.2,2.2,1.7)
        row(-24,117,24,117,6,1.6,c=gold)
    elif i==211:
        for x in [-32,32]:port(x,52,8)
        row(-43,24,-22,24,4,1.45)
        row(22,24,43,24,4,1.45)
    elif i in [222,233,244]:
        width,h,r={222:(80,9,3.5),233:(117,138,4.2),244:(134,12,4.6)}[i]
        for s in [-1,1]:
            for k in range(-6,7):
                x=width*sin(k*pi/15)
                d=depth(x,h,s)
                if d:
                    O(trim,navy,x,h,s*d,r+1,r+1,2)
                    O(trim,[gold,ice,white,red][k%4],x,h,s*(d+1.2),r,r,2.2)
    elif i==255:
        for h in [55,83,108]:port(-21,h,6)
        for s in [-1,1]:row(-29,33,29,33,9,1.5,s)
    elif i==268:
        for s in [-1,1]:
            B(trim,navy,46,112,s*42,3,39,2,1)
            for j in (0,7):B(trim,ice,54+j,114,s*42.5,3,18,1,.45,-.46)
            row(31,92,84,92,7,1.3,s)
    elif i in (283,284,292,304,315,326,383,384):
        cab(*{283:(-15,80,72,69,37),284:(-15,80,78,69,37),292:(-15,80,77,78,37),
              304:(43,80,78,69,37),315:(94,80,61,59,37),326:(4,80,74,69,37),
              383:(45,54,123,56,38.5),384:(45,54,123,56,38.5)}[i])
    elif i in (277,287,299,310,321):
        x={277:-32,287:-37,299:-24,310:0,321:-41}[i]
        for s in [-1,1]:
            B(trim,navy,x,55,s*34,44,13,6,2)
            B(trim,metal,x,48,s*38,49,4,15,1.8)
            for j in [-2,-1,0,1,2]:B(trim,coal,x+8*j,50,s*40,4,1.4,8,.65)
    elif i in [306,307]:
        for s in [-1,1]:
            row(-106,99,-28,99,8,1.4,s)
            louvre(-70,134,46,17,s)
    elif i in (337,338):
        # Wrapped leather waist band on each balloon gore.
        for s in [-1,1]:
            for j in range(-7,8):
                x=61*sin(pi*j/16)
                d=depth(x,128,s)
                if d:O(trim,white,x,128,d*s,2.1,2.1,1.5)
    elif i==343:
        for s in [-1,1]:
            row(-71,111,12,111,10,1.4,s,white)
            row(58,111,108,111,7,1.4,s,white)
            for x in [-31,-10,11]:port(x,129,6,s)
    elif i==353:
        for s in [-1,1]:
            row(-28,89,27,89,7,1.3,s,metal)
            for x in [-43,42]:port(x,78,6.5,s)
        B(trim,navy,8,101,0,41,5,30,2.5)
        B(trim,mint,8,104,0,28,3,18,1.4)
    elif i==368:
        for s in [-1,1]:
            for x in [-72,-43,-14,15,44,73]:port(x,40,7,s)
            row(-82,28,79,28,17,1.18,s)
    elif i==379:
        for s in [-1,1]:row(-110,49,110,49,16,1.65,s)

def source_mesh(n,parent):
    v,f=arrays(forge['meshes'][n['mesh']])
    m=bpy.data.meshes.new(n['name'])
    m.from_pydata((v[:,[0,2,1]]*[1,-1,1]).tolist(),[],f.tolist())
    m.materials.append(paint(n['color']))
    m.polygons.foreach_set('use_smooth',np.ones(len(f),dtype=bool))
    m.normals_split_custom_set_from_vertices((v[:,[3,5,4]]*[1,-1,1]).tolist())
    return obj(n['name'],parent,m,pt(*n['p']))

def add_assembly(n,parent,offset):
    key=n['name'].split('.')[0]
    target=n
    if parent is None:
        o=root(title)
    else:
        o=obj(key,parent,xyz=pt(*n['p']))
    at=offset+np.array(n['p'])
    anchors[key]=(target,o,at)
    for ch in n['children']:
        if 'mesh' in ch:source_mesh(ch,o)
        else:add_assembly(ch,o,at)
    if (key.startswith('S') and len(key)==3 and key[1].isdigit() and key[2]=='1') or key in ['Gear','FrontFan','RearFan','FrontTire','RearTire']:
        hidden.append(o)
    return o

def save(name,doc):
    (out/(name+'.json')).write_text(json.dumps(doc,ensure_ascii=False,separators=(',',':')))

mounts={0:'Boom',20:'Crane',50:'S30',268:'Chassis',283:'S20',284:'S21',
        306:'S20',307:'S21',337:'S10',338:'S11',383:'S10',384:'S11'}
targets=[0,18,19,20,36,37,50,53,54,71,72,91,92,94,108,120,131,151,166,176,179,199,200,
         211,222,233,244,255,268,277,283,284,287,292,299,304,306,307,310,315,321,326,
         337,338,343,353,368,379,383,384]
hidden=[]
layouts=[]
for k in list(range(20))+list(range(21,31))+[20]:
    idx=k if k<20 else k-1
    name='Classic' if k==20 else f'Forge{idx}'
    title='经典小车' if k==20 else kits[idx]['name']
    forge=read(name)
    loose=read('Loose'+str(k))
    anchors={}
    group=add_assembly(forge['models'][name],None,np.zeros(3))
    made=0
    for i in targets:
        part=parts[i]
        if part['kit']!=k:continue
        tree=surface(part)
        key=mounts.get(i,part['title'] if k>20 else name)
        node,parent,origin=anchors[key]
        trim=obj('Detail '+part['title'],parent)
        shape(i)
        bpy.context.view_layer.update()
        meshes.clear()
        result=export(trim,True)
        for material in result['children']:
            material['name']=prefix+str(i)+' '+material['color']
            for doc,dst,anchor in ((forge,node,origin),(loose,loose['models']['brick'+str(i)],part['origin'])):
                child=copy.deepcopy(material)
                child['p']=(-np.asarray(anchor)).round(6).tolist()
                dst['children'].append(child)
                doc['meshes'][child['mesh']]=meshes[child['mesh']]
        trim.location=pt(*(-origin))
        made+=len(trim.children)
    assert made>0,name
    save(name,forge);save('Loose'+str(k),loose)
    print('FINISH',k,title,made,flush=True)
    layouts.append(group)
    group.rotation_euler=(.36 if idx==27 else .21,0,-.65 if idx==24 else .57 if idx==29 else -.28)
for o in hidden:
    for ch in [o]+list(o.children_recursive):
        ch.hide_render=True;ch.hide_set(True)

bpy.context.view_layer.update()
for i,o in enumerate(layouts):
    pts=[ch.matrix_world@Vector(p) for ch in o.children_recursive if ch.type=='MESH' and not ch.hide_render for p in ch.bound_box]
    x,X=min(v.x for v in pts),max(v.x for v in pts)
    z,Z=min(v.z for v in pts),max(v.z for v in pts)
    factor=min(367/(X-x),253/(Z-z))
    o.scale=(factor,)*3
    o.location=((i%5-2)*396-(x+X)*factor/2,0,(3-i//5)*285-(z+Z)*factor/2)
core.group=bpy.data.collections.new('Studio')
scene.collection.children.link(core.group)
for pos,power,rgb in [((-1,-2,3),2.5,(1,.90,.78)),((1.5,2,3),1.84,(.82,.93,1))]:
    l=bpy.data.lights.new('Softbox','SUN')
    l.energy=power;l.color=rgb;l.angle=.48
    o=obj('Panel',None,l,pos);o.rotation_euler=(-Vector(pos)).to_track_quat('-Z','Y').to_euler()
cam=obj('Camera',None,bpy.data.cameras.new('Camera'),(0,-4800,0))
cam.data.type='ORTHO';cam.data.clip_end=15000;cam.data.ortho_scale=1980
cam.data.sensor_fit='HORIZONTAL';cam.rotation_euler=(pi/2,0,0)
scene.camera=cam
scene.render.resolution_x=2640;scene.render.resolution_y=2660
scene.render.film_transparent=True;scene.cycles.samples=6
scene.world.node_tree.nodes['Background'].inputs[1].default_value=.78
scene.view_settings.exposure=.32
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        sp=area.spaces.active;sp.clip_end=30000;sp.region_3d.view_perspective='CAMERA'
        sp.overlay.show_overlays=False;sp.shading.color_type='MATERIAL';sp.shading.show_cavity=True
bpy.ops.wm.save_as_mainfile(filepath=str(base/'Blender/17_WorkshopDetails.blend'),compress=True)
if '--publish' in sys.argv:
    for name in ['Classic']+['Forge'+str(n) for n in range(30)]+['Loose'+str(n) for n in range(31)]:
        (app/(name+'.json')).write_bytes((out/(name+'.json')).read_bytes())
scene.render.filepath=str(out/'sheet.png')
bpy.ops.render.render(write_still=True)
