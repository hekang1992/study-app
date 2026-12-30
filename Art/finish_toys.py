"""Blender script: trim the existing jointed toys and save an editable assembly.
Use the original local frames from ToyMeshes; all details inherit the parent's animation.
"""
import bpy,json,base64,struct
from pathlib import Path
from math import sin,cos,pi
from mathutils import Vector, Quaternion

base=Path(__file__).resolve().parents[1]
file=base/'Island/ToyMeshes.json'
lib=json.loads(file.read_text())
models=lib['models']

def clean(node):
    node['children']=[v for v in node['children'] if not v['name'].startswith('Finish ')]
    for v in node['children']:clean(v)
for model in models.values():clean(model)

def descendants(node):
    yield node
    for c in node['children']:yield from descendants(c)
def joint(kind,name):
    return next(o for o in descendants(models[kind]) if o['name']==name)

sphere=joint('chick','Pip body')['mesh']
def bead(parent,name,col,x,y,z,w,h,d,angle=0):
    parent['children'].append(dict(name='Finish '+name,p=[x,y,z],s=[w,h,d],
        q=[0,0,sin(angle/2),cos(angle/2)],mesh=sphere,color=col,children=[]))

iv='fff2ce';red='f3493e';gold='ffbe27';ink='22334e'
for s in [-1,1]:
    bunny=joint('bunny','Bunny | centre of mass')
    bead(bunny,'Button',gold,s*.296,.661,.434,.047,.048,.022)
    bead(bunny,'Button thread',iv,s*.296,.661,.456,.021,.007,.004)
    bead(joint('bunny','Bunny | look'),'Whisker',iv,s*.552,-.142,.519,.092,.013,.018,.16*s)
    bead(models['chick'],'Bib seam',iv,s*.208,.509,.551,.094,.042,.023,.28*s)
    bead(models['chick'],'Down',iv,s*.104,.421,.586,.071,.031,.012,.21*s)
    bead(joint('dino','Nod'),'Mouth corner','844132',.92,-.255,s*.368+.083,.087,.018,.035,.05)
    for i in range(3):
        bead(joint('dino','Torso'),'Scale','8fe69d',-.443+.222*i,1.008+(.084 if i==1 else 0),s*.519,.064,.071,.036)
    wing=joint('butterfly','Wing pivot'+('.001' if s>0 else ''))
    sign=1 if next(x for x in wing['children'] if x['name'].startswith('Wing'))['p'][0]>0 else -1
    bead(wing,'Wing patch',iv,.208*sign,.151,.039,.067,.082,.016)
    bead(wing,'Eyespot','28548a',.215*sign,.157,.052,.034,.048,.012)
    for i in range(3):
        bead(models['fish'],'Cheek dots',iv,.28+i*.062,-.049+(i%2)*.063,s*(.291-.017*i),.023,.018,.011)
    if s==1:bead(models['fish'],'Dorsal fin','f9791a',-.043,.361,0,.201,.104,.064,.25)
    for i in range(4):
        bead(models['sub'],'Vent',ink,-.943+.074*i,.101,s*(.318+i*.026),.016,.082,.019,-.18)
    for x in ([-.41,.39] if s==1 else []):
        for j in range(6):
            a=j*pi/3
            bead(models['sub'],'Window stud',gold,x+.257*cos(a),.257*sin(a),s*.493,.024,.024,.015)
    for j in range(6):
        bead(joint('train','Spring suspension'),'Cab stud',gold,-1.109+.105*j,1.037,s*.596,.022,.022,.015)
for j in range(7):
    a=j*2.4;r=.205*(j+1)**.5
    bead(models['toast'],'Oat',iv,1.48*r*cos(a),.169,r*sin(a),.066,.015,.031)
    bead(models['cheese'],'Dimple','ef9a28',1.43*r*cos(a),.086,1.27*r*sin(a),.087,.006,.075)
for x in (-.52,.52):
    for z in (-.4,.4):
        for i in range(5):
            a=i*pi*.4
            bead(models['slice'],'Seed',iv,x+.22*cos(a),.128,z+.22*sin(a),.046,.009,.025)
for j in range(12):
    a=2*pi*j/12
    bead(models['salad'],'Leaf tip','8bca3c',.935*cos(a),.044,.775*sin(a),.131,.094,.115)

# Recreate the articulated hierarchy for inspection in Blender, preserving the
# right-handed iOS transform (X,Y,Z) -> (X,-Z,Y).
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
scene=bpy.context.scene
cache={}
mats={}
def convert(item,parent):
    mesh=None
    if 'mesh' in item:
        key=(item['mesh'],item['color'])
        if key not in cache:
            raw=lib['meshes'][key[0]]
            vertices=[(x,-z,y) for x,y,z,*_ in struct.iter_unpack('<6f',base64.b64decode(raw['vertices']))]
            mesh=bpy.data.meshes.new(item['name'])
            mesh.from_pydata(vertices,[],list(struct.iter_unpack('<3H',base64.b64decode(raw['faces']))))
            col=key[1]
            if col not in mats:
                mat=bpy.data.materials.new('Glaze '+col)
                mat.diffuse_color=[(int(col[j:j+2],16)/255)**2.2 for j in [0,2,4]]+[1]
                mats[col]=mat
            mesh.materials.append(mats[col])
            for f in mesh.polygons:f.use_smooth=True
            cache[key]=mesh
        mesh=cache[key]
    obj=bpy.data.objects.new(item['name'],mesh)
    group.objects.link(obj);obj.parent=parent
    x,y,z=item['p'];obj.location=(x,-z,y)
    x,y,z,w=item['q'];obj.rotation_mode='QUATERNION'
    obj.rotation_quaternion=Quaternion((w,x,-z,y))
    x,y,z=item['s'];obj.scale=(x,z,y)
    obj.empty_display_size=.025
    for c in item['children']:convert(c,obj)
    return obj
for i,(name,model) in enumerate(models.items()):
    group=bpy.data.collections.new(name);scene.collection.children.link(group)
    root=convert(model,None)
    root.location=((i%4-1.5)*4.6,(1-i//4)*4,0)
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        space=area.spaces.active
        space.overlay.show_overlays=False
        space.shading.color_type='MATERIAL'
        space.shading.show_cavity=True
        space.region_3d.view_distance=17
bpy.ops.wm.save_as_mainfile(filepath=str(base/'Blender/15_ToyDetails.blend'),compress=True)
file.write_text(json.dumps(lib,separators=(',',':')))
