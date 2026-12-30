import bpy,bmesh,sys,math,json,struct,hashlib,base64
from math import pi,cos,sin
from mathutils import Vector,Matrix
from pathlib import Path
base=Path(__file__).resolve().parents[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
bpy.context.preferences.filepaths.save_version=0
scene.render.engine='CYCLES'
scene.cycles.samples=18;scene.cycles.use_denoising=True
scene.render.resolution_x=1460;scene.render.resolution_y=890;scene.render.resolution_percentage=100
scene.view_settings.view_transform='AgX';scene.view_settings.look='AgX - Medium High Contrast'
scene.world=bpy.data.worlds.new('Azure');scene.world.use_nodes=True
scene.world.node_tree.nodes['Background'].inputs[0].default_value=(.74,.86,1,1)
scene.world.node_tree.nodes['Background'].inputs[1].default_value=.58
mats={};roots={};cache={}
ink='213855';teal='009595';blue='245780';red='ed4038';fire='ff693a';gold='ffb522';lemon='ffda50';iv='fff1ca';milk='fffaf0';lake='69ccdd';black='172138';oak='ac6336';sand='f5a654';rose='fa8072';jade='169960'
def paint(c):
 if c in mats:return mats[c]
 m=bpy.data.materials.new('Enamel '+c);m.diffuse_color=[(int(c[i:i+2],16)/255)**2.2 for i in (0,2,4)]+[1]
 m.use_nodes=True;sh=m.node_tree.nodes['Principled BSDF'];sh.inputs[0].default_value=m.diffuse_color
 sh.inputs['Roughness'].default_value=.34 if c in [gold,ink,blue,red,teal] else .48
 if c==gold:sh.inputs['Metallic'].default_value=.23
 mats[c]=m;return m
def obj(n,p=None,d=None,xyz=(0,0,0),rot=(0,0,0)):
 o=bpy.data.objects.new(n,d);group.objects.link(o);o.parent=p;o.location=xyz;o.rotation_euler=rot
 if not d:o.empty_display_type='PLAIN_AXES';o.empty_display_size=.07
 return o
def root(n):
 global group
 group=bpy.data.collections.new(n);scene.collection.children.link(group)
 a=obj(n);roots[n]=a;return a
def part(p,n,c,xyz,dim,mode='box',r=.01,rot=(0,0,0),sides=20):
 key=(mode,dim if mode=='box' else None,r,sides,c)
 if key not in cache:
  bm=bmesh.new()
  if mode=='box':
   bmesh.ops.create_cube(bm,size=1)
   for v in bm.verts:
    for j in range(3):v.co[j]*=dim[j]
   if r:bmesh.ops.bevel(bm,geom=list(bm.edges),offset=min(r,min(dim)*.47),segments=3,affect='EDGES',profile=.5)
  elif mode=='ball':bmesh.ops.create_uvsphere(bm,u_segments=sides,v_segments=sides//2,radius=1)
  else:
   bmesh.ops.create_cone(bm,cap_ends=True,cap_tris=False,segments=sides,radius1=1,radius2=r,depth=2)
   bmesh.ops.bevel(bm,geom=[e for e in bm.edges if abs(e.verts[0].co.z-e.verts[1].co.z)<.001],offset=.075,segments=2,affect='EDGES')
  d=bpy.data.meshes.new(n);bm.to_mesh(d);bm.free();d.materials.append(paint(c))
  for f in d.polygons:f.use_smooth=True
  cache[key]=d
 o=obj(n,p,cache[key],xyz,rot)
 if mode!='box':o.scale=dim
 return o
def box(p,c,pos,dim,r=.015,rot=(0,0,0),n='Trim'):return part(p,n,c,pos,dim,r=r,rot=rot)
def ball(p,c,pos,dim,rot=(0,0,0),n='Glaze',seg=18):return part(p,n,c,pos,dim,'ball',0,rot,seg)
def cyl(p,c,pos,r,h,axis='z',ratio=1,n='Lathe'):
 return part(p,n,c,pos,(r,r,h/2),'lathe',ratio,{'x':(0,pi/2,0),'y':(pi/2,0,0),'z':(0,0,0)}[axis],36 if r>=16 else 24)
# Coordinates throughout the drawings are (right, up, toward viewer).
def pt(x,h,f):return (x,-f,h)
def joint(p,name,x=0,h=0,f=0):return obj(name,p,xyz=pt(x,h,f))
def B(p,c,x,h,f,w,y,d,r=4,a=0):return box(p,c,pt(x,h,f),(w,d,y),r,(0,-a,0))
def O(p,c,x,h,f,w,y=None,d=None,a=0):
 return ball(p,c,pt(x,h,f),(w,d or w,y or w),(0,-a,0),seg=32 if w>20 else (20 if w>9 else 14))
def C(p,c,x,h,f,r,l,axis='y',ratio=1):return cyl(p,c,pt(x,h,f),r,l,axis,ratio)
def bar(p,c,x,h,X,H,f,t,d=None):
 return B(p,c,(x+X)/2,(h+H)/2,f,math.hypot(X-x,H-h)+t*.52,t,d or t,t*.46,math.atan2(H-h,X-x))
def pin(p,x,h,f,r=9):
 C(p,ink,x,h,f,r,5);C(p,iv,x,h,f+3,r*.64,3);B(p,blue,x,h,f+5,r*.86,r*.19,2,1,.55)
def rim(p,x,h,f,r,c):
 C(p,ink,x,h,f,r,7);C(p,iv,x,h,f+4,r*.84,4);C(p,c,x,h,f+7,r*.677,4);O(p,'d4fcff',x-r*.20,h+r*.20,f+9,r*.16,r*.21,r*.07)
meshes={}
def V(a):return [round(y,6)for y in (a.x,a.z,-a.y)]
def record(name,offset):return dict(name=name,p=V(offset),q=[0,0,0,1],s=[1,1,1],children=[])
def export(o,top=False):
 node=record(o.name,Vector((0,0,0)) if top else o.location)
 parts={}
 for kid in o.children:
  if kid.type=='EMPTY':
   node['children'].append(export(kid));continue
  m=kid.matrix_local;normal=m.to_3x3().inverted().transposed();col=kid.data.materials[0].name[-6:]
  data,indices=parts.setdefault(col,(bytearray(),bytearray()))
  start=len(data)//24
  for v in kid.data.vertices:data.extend(struct.pack('<6f',*V(m@v.co),*V((normal@v.normal).normalized())))
  kid.data.calc_loop_triangles()
  for tri in kid.data.loop_triangles:indices.extend(struct.pack('<3H',*[i+start for i in tri.vertices]))
 for col,(data,indices) in parts.items():
  key=hashlib.sha256(data+indices).hexdigest()[:16]
  meshes[key]={'vertices':base64.b64encode(data).decode(),'faces':base64.b64encode(indices).decode()}
  piece=record('Enamel '+col,Vector((0,0,0)));piece.update(mesh=key,color=col)
  node['children'].append(piece)
 return node
