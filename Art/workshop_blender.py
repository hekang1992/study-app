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
 return part(p,n,c,pos,(r,r,h/2),'lathe',ratio,{'x':(0,pi/2,0),'y':(pi/2,0,0),'z':(0,0,0)}[axis],24)
# Coordinates throughout the drawings are (right, up, toward viewer).
def pt(x,h,f):return (x,-f,h)
def joint(p,name,x=0,h=0,f=0):return obj(name,p,xyz=pt(x,h,f))
def B(p,c,x,h,f,w,y,d,r=4,a=0):return box(p,c,pt(x,h,f),(w,d,y),r,(0,-a,0))
def O(p,c,x,h,f,w,y=None,d=None,a=0):
 return ball(p,c,pt(x,h,f),(w,d or w,y or w),(0,-a,0),seg=24 if w>20 else 14)
def C(p,c,x,h,f,r,l,axis='y',ratio=1):return cyl(p,c,pt(x,h,f),r,l,axis,ratio)
def bar(p,c,x,h,X,H,f,t,d=None):
 return B(p,c,(x+X)/2,(h+H)/2,f,math.hypot(X-x,H-h)+t*.52,t,d or t,t*.46,math.atan2(H-h,X-x))
def pin(p,x,h,f,r=9):
 C(p,ink,x,h,f,r,5);C(p,iv,x,h,f+3,r*.64,3);B(p,blue,x,h,f+5,r*.86,r*.19,2,1,.55)
def rim(p,x,h,f,r,c):
 C(p,ink,x,h,f,r,7);C(p,iv,x,h,f+4,r*.84,4);C(p,c,x,h,f+7,r*.677,4);O(p,'d4fcff',x-r*.20,h+r*.20,f+9,r*.16,r*.21,r*.07)
def tyre(p,x,h,f,r,c,v):
 C(p,black,x,h,f,r*(.931 if v else 1),r*.83)
 if v:
  for i in range(14):
   a=i*pi/7;B(p,ink,x+.921*r*cos(a),h+.921*r*sin(a),f,r*.14,r*.287,r*.844,2,a)
 for s in [-1,1]:
  z=f+s*r*.40
  C(p,iv,x,h,z,r*.74,r*.09);C(p,c if not v else fire,x,h,z+s*r*.063,r*.624,r*.1)
  for i in range(5+v):
   a=i*2*pi/(5+v)
   C(p,ink,x+.405*r*cos(a),h+.405*r*sin(a),z+s*r*.13,r*.089,2)
  C(p,ink,x,h,z+s*r*.12,r*.25,4);C(p,sand,x,h,z+s*(r*.12+2),r*.16,3)
def truck_tyre(p,x,h,f,r,c,v):
 C(p,black,x,h,f,r*(.931 if v else 1),r*.83)
 if v:
  for i in range(14):
   a=i*pi/7;B(p,ink,x+.921*r*cos(a),h+.921*r*sin(a),f,r*.14,r*.287,r*.844,2,a)
 for s in [-1,1]:
  z=f+s*r*.40
  C(p,'354960',x,h,z,r*.862,r*.052)
  C(p,steel,x,h,z+s*r*.025,r*.743,r*.065)
  C(p,c if not v else fire,x,h,z+s*r*.063,r*.624,r*.1)
  for i in range(5+v):
   a=i*2*pi/(5+v)
   C(p,ink,x+.405*r*cos(a),h+.405*r*sin(a),z+s*r*.13,r*.089,2)
  C(p,ink,x,h,z+s*r*.12,r*.27,4)
  C(p,steel,x,h,z+s*(r*.12+2),r*.19,3)
  if not v:
   for j in range(20):
    a=j*pi/10
    B(p,'263a50',x+.919*r*cos(a),h+.919*r*sin(a),z,.115*r,.17*r,.073*r,.6,a+.18)
def gear(p,x,h,z,r,c):
 C(p,c,x,h,z,r*.81,12);C(p,iv,x,h,z+6,r*.526,4)
 for j in range(10):
  a=j*pi/5;B(p,c,x+r*.859*cos(a),h+r*.859*sin(a),z,r*.271,r*.305,11,2,a)
 pin(p,x,h,z+9,r*.32)
def fan(p,x,h,z,r,c,k):
 for j in range(k):
  a=pi*2*j/k+.2
  O(p,c,x+.56*r*cos(a),h+.56*r*sin(a),z,.47*r,r*.145,5,a+.17)
 pin(p,x,h,z+5,r*.21)
def visor(p,x,h,z,w):
 B(p,black,x,h,z,w,0.48*w,14,7)
 for s in [-1,1]:
  O(p,lake,x+s*w*.224,h,z+7,w*.063,w*.115,3)
  O(p,milk,x+s*w*.224-1,h+3,z+10,w*.03)
def vent(p,x,h,z):
 for i in range(4):B(p,ink,x+i*9,h,z,4,18,4,2,-.18)
def flag(p,v):
 C(p,ink,0,15,0,2.3,38,'z');O(p,gold,0,34,0,4)
 if v:
  for i in range(4):O(p,[red,iv][i%2],-7-i*9,23-i*1.8,0,7,8-i,8-i)
 else:
  for i in range(4):B(p,red,-12+i*2.5,28-4*i,0,25-5*i,4.3,3,1)
def light(p,v):
 B(p,ink,0,-5,0,34,7,21,3)
 if v:
  B(p,blue,0,4,0,40,15,21,5)
  for s in [-1,1]:O(p,lake,s*11,4,10,6)
 else:
  C(p,red,0,4,0,12,14,'z');O(p,fire,0,10,0,12,6,12);O(p,iv,-4,9,10,3)
def drive(p,v):
 B(p,ink,0,0,0,54,32,14)
 if v:
  for s in [-1,1]:
   B(p,teal,s*12,0,9,19,29,9);B(p,lemon,s*12,0,14,13,6,3)
 else:
  B(p,red,0,0,8,47,27,8);vent(p,-13,0,13)
sky='2e91d6';mint='52d1b1';purple='9964ed';pink='ec5487';green='79c732';steel='adbfcb';cyan='0dbaba'
colours=[gold,red,sky,green,fire,red,cyan,red,gold,sky,teal,sand,red,jade,fire,red,teal,pink,purple,red]
anchors={}
def start(n):
 global p,c,model
 model=n;c=colours[n];p=root('Forge%d'%n)
 return p
def slot(i,v,x,h,f=0,parent=None):
 a=joint(parent or p,'S%d%d'%(i,v),x,h,f);anchors[model,i,v]=a
 return a
def mould(p,c,profile,f,depth,r):
 # Extruded cab profiles, with rounded shoulders and a raked windscreen.
 bm=bmesh.new()
 midX=(min(x for x,h in profile)+max(x for x,h in profile))*.5
 midH=(min(h for x,h in profile)+max(h for x,h in profile))*.5
 loops=[[bm.verts.new(pt(x-midX,h-midH,sign*depth*.5)) for x,h in profile] for sign in [-1,1]]
 for ring in loops:bm.faces.new(ring)
 for j in range(len(profile)):
  bm.faces.new((loops[0][j-1],loops[0][j],loops[1][j],loops[1][j-1]))
 bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
 bmesh.ops.bevel(bm,geom=list(bm.edges),offset=r,segments=4,affect='EDGES')
 d=bpy.data.meshes.new('Coachwork');bm.to_mesh(d);bm.free();d.materials.append(paint(c))
 for face in d.polygons:face.use_smooth=True
 return obj('Coachwork',p,d,pt(midX,midH,f))

def cab(p,c,x):
 previous=set(p.children)
 rake=[12,9,15,6,13][model]
 trim=[teal,'8b252d',blue,'337150','bf4524'][model]
 def panel(col,points,f,depth,r):
  mould(p,col,[(x+u,h) for u,h in points],f,depth,r)
 panel(c,[(-43.5,57),(43.5,57),(43.5,99),(43.5-rake,141),(-39,141),(-43.5,125)],0,82,5)
 # Continuous wraparound glazing with side pillars, sill and header.
 panel(ink,[(-42,87),(43,87),(43,98),(43-rake,136),(-39,136),(-42,125)],0,84,2.5)
 for side in [-1,1]:
  panel('256c97',[(-38,91),(39,91),(39,98),(39-rake,132),(-35,132),(-38,124)],side*42,3,1)
  panel('53b4d1',[(-35,113),(32-rake*.50,113),(36-rake,129),(-34,129)],side*43.7,1.1,.38)
  B(p,ink,x-12,111,side*44.6,4,44,2,1)
  B(p,ink,x+1,90,side*44,76,3,2,1)
  for dx in (0,8):
   B(p,'a3e1f0',x+1+dx,111,side*44.9,3 if dx else 6,24,1,.45,-.48)
  B(p,trim,x,80,side*40.7,73,10,3,1.4)
  B(p,steel,x-25,81,side*43,12,3,3,1)
  B(p,ink,x+32,105,side*44.7,4,18,4,1.5,.18)
  B(p,ink,x+36,111,side*45,9,14,5,2.3)
  B(p,lake,x+36,111,side*47,6,10,1,.44)
  for j in [-1,1]:
   B(p,gold,x+j*29,145,side*45,11,4,2,1)
 B(p,sky,x+44-rake*.5,114,0,3,36,67,1.4,rake/40)
 B(p,blue,x-42,111,0,3,36,63,1.4)
 B(p,ink,x,144,0,97,11,92,5)
 B(p,c,x,150,0,92,6,87)
 for j in [-1,1]:B(p,trim,x,152,j*31,68,2,5,1)
 for part in set(p.children)-previous:
  part['assembly']='车顶' if part.location.z>=140 else '驾驶室'
def truck(n):
 start(n);x=-54 if n in [0,1,3] else 81
 B(p,ink,0,46,0,241,35,83,12);B(p,c,0,65,0,242,23,92,9)
 B(p,iv,0,62,0,244,7,94)
 for s in [-1,1]:
  B(p,ink,s*121,46,0,16,21,96,6)
  for t in [-1,1]:O(p,lemon if s>0 else red,s*128,47,31*t,6,7,9)
  # Recessed step and a pair of reflectors, attached to the chassis.
  B(p,black,0,45,s*41,76,25,6,2)
  B(p,steel,0,35,s*44,72,4,6,1.8)
  B(p,blue,0,47,s*44,62,14,3,1.3)
  for j in range(5):B(p,gold if j%2==0 else iv,-24+12*j,47,s*46,6,12,2,.85,.41)
  for a in [-1,1]:
   B(p,ink,104*a,63,s*45,19,8,4,1.9)
   B(p,gold if a>0 else red,104*a,63,s*46,14,5,2,.95)
 cab(p,c,x)
 for v in range(2):
  for i,xx in enumerate([-78,78]):
   a=slot(i,v,xx,33)
   for side in [-1,1]:truck_tyre(a,0,0,side*46,33,c,v)
  light(slot(2,v,x,159),v)
 if n==0:
  B(p,teal,7,92,0,42,45,64,7);vent(p,-4,91,34)
  # Separate the arm mount from the cab so the teeth can curl behind the load.
  B(p,teal,66,82,0,92,19,63,7)
  for side in [-1,1]:
   B(p,ink,86,88,side*20,38,28,7,3)
   pin(p,86,87,side*25,11)
   for j in range(3):B(p,iv,41+9*j,82,side*32,4,11,2,1,.35)
  main=joint(p,'Boom',86,87)
  bar(main,gold,0,0,65,77,0,24,32)
  bar(main,ink,2,16,46,66,19,7);bar(main,steel,44,65,58,79,19,4)
  for side in [-1,1]:
   bar(main,'dd7620',14,16,54,64,side*16,12,2)
   bar(main,iv,19,21,49,57,side*17,4,1.75)
  pin(main,0,0,20,12)
  stick=joint(main,'Stick',65,77)
  bar(stick,gold,0,0,72,-68,0,23,26)
  bar(stick,ink,3,-18,39,-53,15,7);bar(stick,steel,39,-53,69,-68,15,4)
  for side in [-1,1]:
   bar(stick,fire,13,-11,61,-56,side*13,10,2)
   for i in range(3):B(stick,ink,27+9*i,-24-8.5*i,side*14,4,10,2,.95,-.45)
  pin(stick,0,0,23,12)
  for v in range(2):
   a=slot(3,v,72,-68,0,stick);pin(a,0,0,26,9)
   if not v:
    bar(a,ink,0,0,14,-27,0,13,39)
    B(a,gold,15,-47,0,12,48,62,5,.18);B(a,ink,-26,-67,0,12,9,64,3,-.09)
    B(a,gold,-4,-69,0,56,11,64,4,-.09)
    for s in [-1,1]:B(a,gold,1,-50,s*30,38,35,6,3,-.23);bar(a,fire,-11,-59,9,-47,s*34,4);pin(a,8,-42,s*34,6)
    for i in [-1,0,1]:B(a,ink,-32,-67,i*23,16,8,10,2,.15)
   else:
    B(a,ink,0,-21,0,32,23,38,8)
    for s in [-1,1]:
     k=joint(a,'Finger',s*11,-27);bar(k,red,0,0,16*s,-23,0,10,40)
     bar(k,ink,16*s,-23,-6*s,-42,0,9,40);pin(k,0,0,22,7)
 if n==1:
  arm=joint(p,'Crane',27,80)
  bar(arm,red,0,0,72,91,0,24,32);bar(arm,red,72,91,152,91,0,19,31)
  # A two-tone telescoping jib with a real ram, a collar and sheave plates.
  B(arm,ink,1,1,0,26,10,38,3)
  for side in [-1,1]:
   bar(arm,'a72d32',8,11,70,87,side*16,11,2.4)
   bar(arm,iv,12,17,67,85,side*17,3,1.8)
   bar(arm,ink,14,7,54,45,side*18,8,6)
   bar(arm,steel,52,43,88,78,side*18,4,4)
   bar(arm,ink,88,78,88,90,side*17,7,5)
   C(arm,steel,88,78,side*20,4,2)
   B(arm,ink,117,91,side*15.4,47,10,3,1.2)
   for j in range(5):
    B(arm,gold,99+9*j,91,side*17,4.1,9,1.8,.85,-.44)
   C(arm,ink,73,91,side*16,9,4)
   C(arm,steel,73,91,side*19,5,2)
  B(arm,'a72d32',92,91,0,7,23,37,3)
  pin(arm,0,0,22,13);pin(arm,152,91,21,12)
  for v in range(2):
   a=slot(3,v,179,171)
   rope=joint(a,'Cable');C(rope,black,0,-48,0,2.8,96,'z')
   b=joint(a,'Cargo',0,-92);B(b,gold,0,-6,0,23,21,18);pin(b,0,-6,10,5)
   if v:O(b,ink,0,-42,0,30);C(b,gold,0,-42,0,31,10,'z')
   else:
    B(b,oak,0,-45,0,58,53,54)
    for s in [-1,1]:
     for dx in [-17,-6,6,17]:B(b,'c97b39',dx,-45,s*27,10,43,1.4,.65)
     for h in [-23,-67]:B(b,sand,0,h,s*27,54,6,2,1)
     for dx in [-24,24]:
      B(b,sand,dx,-45,s*27,6,43,2,1)
      for h in [-24,-66]:C(b,ink,dx,h,s*28,1.25,1)
     bar(b,sand,-20,-62,20,-28,s*28.7,4.5,1.7)
 if n==2:
  # Cradle above the deck. The hinge pin is supported on both sides.
  B(p,ink,-39,80,0,126,10,64,4)
  for sign in [-1,1]:
   B(p,steel,-109,84,sign*32,19,25,9,4)
   B(p,steel,7,82,sign*26,23,15,10,4)
  for v in range(2):
   a=slot(3,v,-109,94);clr=gold if not v else teal
   B(a,ink,65,4,0,152,14,94);B(a,clr,135,37,0,9,64,100)
   for s in [-1,1]:
    B(a,clr,61,32,49*s,146,53,9)
    for j in range(5):B(a,lemon if not v else mint,j*28,33,s*55,7,39,6)
    B(a,ink,63,61,49*s,155,8,12)
   pin(a,0,0,56,8)
 if n==3:
  B(p,green,49,94,0,103,49,74,9)
  for s in [-1,1]:vent(p,44,94,s*38)
  for v in range(2):
   a=slot(3,v,102,43);bar(a,steel,0,0,50,-13,0,13,54)
   if not v:
    B(a,gold,54,5,0,18,78,138,6,.19);B(a,ink,64,-35,0,39,9,141)
    for i in [-1,0,1]:B(a,lemon,65,6,i*45,6,63,7,2,.19)
   else:
    B(a,teal,45,0,0,14,71,105)
    for i in [-1,1]:B(a,red,77,-32,i*37,81,8,12)
   pin(a,0,0,44,9)
 if n==4:
  for v in range(2):
   a=slot(3,v,-47,139);O(a,teal if v else gold,0,0,0,71,51,51)
   for i in range(3+v):
    r=i*2*pi/(3+v);O(a,milk,34*cos(r),29*sin(r),35,14,23,12,r+.3)
   pin(a,0,0,52,14)
  B(p,ink,-126,107,0,14,66,39)
  C(p,steel,-119,139,0,10,24,'x')
  B(p,ink,-44,78,0,124,6,72)
  for side in [-1,1]:
   for axle in [-76,-18]:
    C(p,steel,axle,81,side*27,9,12,'x')
  bar(p,steel,-125,94,-149,71,0,11,32)
for i in range(5):truck(i)
def prop(a,v,r):
 for i in range(3+2*v):
  t=i*2*pi/(3+2*v)+.13
  ball(a,sky if v else ink,pt(0,.533*r*sin(t),.533*r*cos(t)),(6,r*.506,r*.128),(-t,0,0))
  O(a,lemon,0,.91*r*sin(t),.91*r*cos(t),6)
 C(a,steel,0,0,0,13,19,'x');O(a,gold,9,0,0,14,12,12)
start(5)
O(p,red,8,91,0,122,41,39);O(p,red,-94,97,0,59,17,18,-.11)
O(p,lake,45,116,0,46,29,29)
C(p,gold,86,91,0,34,6,'x')
for j in [-1,1]:
 B(p,milk,6,84,j*38,144,5,4,1)
 for i in range(3):B(p,ink,82,82+i*8,j*31,16,3,5,1)
C(p,steel,130,91,0,8,23,'x');C(p,ink,109,91,0,29,26,'x');C(p,iv,102,91,0,33,8,'x')
for s in [-1,1]:
 for i,x in enumerate([-42,0,42]):rim(p,x,102,s*32,13,sky)
 geararm=joint(p,'GearLeg',57,67,23*s)
 bar(geararm,ink,0,0,7,-48,0,7)
 tyre(joint(geararm,'RunwayWheel',7,-50),0,0,0,17,gold,0)
tailleg=joint(p,'RearStrut',-81,88)
bar(tailleg,ink,0,0,-16,-76,0,6)
bar(tailleg,steel,0,-7,-8,-52,0,8)
tyre(joint(tailleg,'TailWheel',-16,-77),0,0,0,11,sky,0)
for s in [-1,1]:
 bar(p,steel,54,67,61,51,23*s,10)
 B(p,ink,-108,102,15*s,16,5,3)
 B(p,iv,-117,102,15*s,7,5,3)

for v in range(2):
 prop(slot(0,v,144,91),v,61)
 a=slot(1,v,-110,105)
 B(a,gold if v else teal,-11,24,0,36,60,14,6,0 if v else .34)
 B(a,milk,-16,40,0,39,9,16,3,.0 if v else .34)
 B(a,red,-7,6,0,46,10,107)
 a=slot(2,v,-5,73)
 for h in ([0,72] if v else [0]):
  B(a,teal if v else gold,0,h,0,74,13,276,6)
  for s in [-1,1]:
   O(a,teal if v else gold,0,h,136*s,37,6,15)
   B(a,red if not v else gold,0,h,111*s,75,14,7,3)
  for s in [-1,1]:
   B(a,iv,0,h,s*126,75,14,13)
   O(a,red if s>0 else jade,0,h,s*144,8,6,7)
 if v:
  for s in [-1,1]:B(a,ink,0,36,s*101,7,72,7)
 light(slot(3,v,43,151),v)
start(6)
O(p,cyan,16,95,0,99,57,49);O(p,ink,69,107,0,48,42,48);O(p,lake,74,109,0,46,40,49)
B(p,teal,-83,108,0,134,25,25,9,-.12);B(p,gold,-132,126,0,17,64,17,6,.24)
rim(p,-6,100,46,24,sky);C(p,ink,0,151,0,8,41,'z')
for v in range(2):
 a=slot(0,v,0,171);r=147 if v else 122
 B(a,blue if v else ink,0,0,0,17,6,r*2)
 for s in [-1,1]:B(a,gold,0,0,s*(r-11),18,7,21)
 B(a,blue if v else ink,0,0,0,2*r,7,18)
 for s in [-1,1]:B(a,red if v else gold,s*(r-12),0,0,24,8,19)
 C(a,gold,0,0,0,13,14,'z')
 fan(slot(1,v,-133,120,24),0,0,0,34,sky if v else red,5 if v else 3)
 a=slot(2,v,18,41)
 for s in [-1,1]:
  for t in [-1,1]:
   bar(a,ink,t*25,23,t*45,-24,32*s,8)
   if v:tyre(a,t*45,-24,32*s,17,fire,0)
  if not v:
   B(a,blue,0,-29,32*s,143,11,10)
   bar(a,blue,69,-29,83,-15,32*s,10)
 light(slot(3,v,86,58),v)
start(7)
O(p,iv,0,109,0,46,80,46);C(p,teal,0,57,0,41,14,'z')
rim(p,0,115,43,23,sky)
for v in range(2):
 a=slot(0,v,0,161)
 if v:O(a,gold,0,8,0,38,32,38)
 else:C(a,red,0,14,0,39,54,'z',.074)
 for i,s in enumerate([-1,1]):
  a=slot(i+1,v,74*s,39);clr=fire if v else sky
  B(a,blue,-s*27,34,0,57,19,14)
  O(a,clr,0,58,0,24,67 if v else 54,24)
  C(a,iv,0,52,0,24,10,'z');C(a,ink,0,-1,0,19,19,'z',.73)
 a=slot(3,v,0,29)
 for x in ([-15,15] if v else [0]):
  C(a,ink,x,0,0,14 if v else 27,29,'z',.72)
  C(a,fire,x,-14,0,12 if v else 22,4,'z')
start(8)
O(p,gold,2,86,0,123,56,54)
B(p,red,0,137,0,87,34,43,12)
for i in [-46,6,58]:rim(p,i,89,48 if i!=6 else 55,21,sky)
C(p,ink,-113,85,0,15,49,'x')
for v in range(2):
 a=slot(0,v,0,151);B(a,teal,0,20,0,14,43,16);C(a,ink,15,39,0,11,40,'x');C(a,lemon if v else lake,36,39,0,14 if v else 11,6,'x')
 prop(slot(1,v,-143,85),v,43)
 B(slot(2,v,-12,49,43),teal if not v else fire,-14,0,9,83 if v else 52,12,51,6,.22)
 a=slot(3,v,121,90)
 for h in ([-13,13] if v else [0]):
  C(a,ink,0,h,0,14 if v else 20,20,'x');O(a,lake if v else lemon,11,h,0,8,12 if v else 17,12 if v else 17)
start(9)
B(p,blue,0,43,0,232,36,79,16);B(p,red,0,69,0,267,45,97,21);B(p,iv,0,90,0,286,13,104)
B(p,milk,29,113,0,167,44,75,9);B(p,teal,30,137,0,181,9,83)
for j in range(4):B(p,sky,-23+35*j,113,37,22,20,6)
for v in range(2):
 a=slot(0,v,-73,62)
 for s in [-1,1]:
  for j in range(6+v*3):
   t=j*2*pi/(6+v*3)
   B(a,teal if v else oak,22*cos(t),22*sin(t),s*57,47,10,16,3,t)
   B(a,gold,42*cos(t),42*sin(t),s*57,8,15,23,3,t)
  pin(a,0,0,s*68,12)
 a=slot(1,v,-7,141)
 for x in ([-18,18] if v else [0]):
  C(a,red,x,18,0,13,42,'z');C(a,ink,x,39,0,15,8,'z')
 flag(slot(2,v,94,141),v)
 a=slot(3,v,78,62,47)
 for x in ([-24,21] if v else [0]):rim(a,x,0,0,14,sky)
def claws(a,s,v):
 bar(a,steel,0,0,42*s,32,0,17)
 pin(a,0,0,12)
 if v:B(a,fire,50*s,42,0,39,45,34,11)
 else:
  for t in [-1,1]:
   b=joint(a,'Pincer',42*s,32)
   O(b,red,14*t,17,0,10,25,11,t*.34)
   O(b,iv,8*t,36,0,5,8,6,t*.45)
start(10)
B(p,teal,0,78,0,109,86,62,17)
head=joint(p,'Head',0,151)
B(head,cyan,0,0,0,138,78,76,26);visor(head,0,0,36,108)
C(head,ink,0,44,0,4,23,'z');O(head,fire,0,56,0,10)
for s in [-1,1]:
 O(head,gold,s*68,0,0,10,19,19)
 foot=joint(p,'Boot',32*s,46);B(foot,steel,0,-15,0,19,35,21);B(foot,blue,0,-34,8,49,24,65,11)
for v in range(2):
 for i,s in enumerate([-1,1]):claws(slot(i,v,s*57,91),s,v)
 drive(slot(2,v,0,81,32),v)
 a=slot(3,v,-45,55)
 if v:fan(a,-36,4,4,26,sky,4);B(a,ink,-16,0,0,37,9,8)
 else:bar(a,teal,0,0,-52,10,0,13);O(a,gold,-52,10,0,12)
for n in (11,13):
 start(n)
 B(p,c,-18,86,0,154,77,76,25);B(p,iv,-19,73,39,97,14,6)
 head=joint(p,'Head',65,122)
 B(head,c,0,0,0,106,76,82,23);visor(head,9,1,40,74)
 O(head,iv,50,-16,0,31,18,44);O(head,black,75,-9,0,9,7,14)
 if n==13:
  for i in range(4):O(p,gold,-78+i*24,129,0,9,16,10)
 for v in range(2):
  for i,x in enumerate([-67,39]):
   a=slot(i,v,x,52)
   for s in [-1,1]:
    if v:tyre(a,0,-21,s*35,31,fire,0)
    else:
     B(a,blue,0,-18,34*s,29,51,25)
     B(a,c,7,-39,35*s,48,25,31,10)
     pin(a,0,0,s*48,10)
  a=slot(2,v,-93,89)
  if v:fan(a,-49,14,0,31,teal,4);bar(a,ink,0,0,-49,14,0,10)
  elif n==13:
   O(a,jade,-41,2,0,63,19,19,-.1)
   for j in range(3):O(a,lemon,-j*25-22,19,0,7,13-j*2,8)
  else:O(a,sand,-26,19,0,39,12,13,-.67);O(a,iv,-53,40,0,13)
  a=slot(3,v,0,35,0,head)
  if n==11:
   for s in [-1,1]:O(a,oak if not v else red,-34,7 if v else -18,s*42,15,31,10,1.05 if v else -.28)
  else:
   for x in ([-27,0,27] if v else [0]):C(a,gold,x,14,0,12,36,'z',.09)
start(12)
O(p,ink,-12,80,0,102,48,52);O(p,blue,78,85,0,44,40,49);visor(p,80,88,43,55)
for i in range(6):
 leg=joint(p,'Bug foot',-70+i//2*48,60,(-1)**i*26)
 bar(leg,blue,0,0,-14,-25,0,10);bar(leg,ink,-14,-25,-7,-54,0,8)
for v in range(2):
 for i,s in enumerate([-1,1]):
  a=slot(i,v,-31,115,s*13)
  O(a,sky if not v else cyan,-19,19,s*37,87 if v else 74,16,40,-.13)
  for j in range(3):O(a,iv,-61+j*39,36,s*37,7,3,8)
 a=slot(2,v,107,98);bar(a,gold,0,0,41,35,0,13)
 for s in ([-1,1] if v else [1]):bar(a,lemon,41,35,39+17*s,64,0,9)
 drive(slot(3,v,-9,65,52),v)
start(14)
O(p,fire,0,85,0,97,50,52);O(p,iv,0,65,32,57,24,17)
for s in [-1,1]:
 O(p,rose,54*s,92,43,11,5,3)
 bar(p,ink,0,78,s*15,85,51,4)
for s in [-1,1]:
 C(p,fire,s*36,134,0,8,42,'z');O(p,milk,s*36,155,0,23);O(p,black,s*36,156,18,12);O(p,milk,s*36-3,160,28,4)
 for v in range(2):
  i=int(s>0)
  claws(slot(i,v,88*s,95),s,v)
  a=slot(2+i,v,s*53,51)
  if v:tyre(a,s*17,-21,0,30,sky,1)
  else:
   for j in [-1,0,1]:
    bar(a,red,0,0,(40+18*j)*s,-7,j*20,13)
    bar(a,fire,(40+18*j)*s,-7,(62+22*j)*s,-47,j*20,11)
start(15)
C(p,iv,0,76,0,64,144,'z',.48);C(p,red,0,158,0,49,64,'z',.055);C(p,blue,0,131,0,49,11,'z')
for v in range(2):
 a=slot(0,v,0,122,79)
 for k in range(4+2*v):
  r=k*2*pi/(4+2*v)+.43
  B(a,oak,49*cos(r),49*sin(r),0,95,7,9,3,r)
  B(a,[teal,red,gold,sky,pink,jade][k],64*cos(r),64*sin(r),3,59,23,6,3,r)
  B(a,iv,75*cos(r),75*sin(r),7,6,23,3,1,r)
 pin(a,0,0,12,16)
 for i,s in enumerate([-1,1]):gear(slot(i+1,v,s*51,43,54),0,0,0,31,teal if v else gold)
 flag(slot(3,v,0,177),v)
start(16)
B(p,teal,0,9,0,196,18,111,9)
for j in range(9):O(p,lemon,-84+21*j,10,55,4)

for s in [-1,1]:bar(p,red,s*68,16,0,124,0,16)
spokes=joint(p,'Rim',0,124,16)
for j in range(16):
 a=j*pi/8;b=a+pi/8
 bar(spokes,sky,73*cos(a),73*sin(a),73*cos(b),73*sin(b),0,8)
 if j%2==0:bar(spokes,gold,0,0,73*cos(a),73*sin(a),0,5)
pin(spokes,0,0,14,18)
for i,(x,y) in enumerate([(-73,0),(0,73),(73,0),(0,-73)]):
 for v in range(2):
  a=slot(i,v,x,y,35,spokes)
  B(a,[red,gold,teal,purple][i],0,-14,0,53,25,45,10)
  O(a,milk if v else lemon,0,5,0,20,20,17)
  for s in [-1,1]:
   O(a,black,s*8,8,16,3)
   if v:O(a,milk,s*9,23,0,5,11,5,s*.16)
  O(a,rose if v else fire,0,2,18,5,3,3)
start(17)
C(p,red,0,9,0,130,18,'z');C(p,gold,0,23,0,124,13,'z');C(p,teal,0,101,0,18,160,'z')
for j in range(16):
 r=j*pi/8
 O(p,[lemon,pink][j%2],121*cos(r),147,121*sin(r),12,6,12)
C(p,red,0,165,0,137,56,'z',.072);C(p,iv,0,138,0,134,11,'z')
for i in range(18):
 r=i*pi/9;O(p,gold,127*cos(r),137,127*sin(r),8)
for i in range(3):
 for v in range(2):
  angle=(i-1)*2*pi/3
  a=slot(i,v,86*sin(angle),81,86*cos(angle))
  C(a,gold,0,0,0,3.6,103,'z')
  a=joint(a,'Pony')
  O(a,milk,0,0,0,30,14,12);O(a,milk,19,13,0,11,20,12,-.39)
  O(a,milk,26,25,0,14,9,11);O(a,black,27,27,10,2)
  O(a,pink,7,17,0,8,18,7,-.37);O(a,red,-25,-1,0,14,7,7,.82)
  for j in [-1,1]:B(a,oak,j*19,-13,0,8,29,11,4,j*.48)
  if v:O(a,sky,-9,8,12,18,8,6,-.68)
for v in range(2):flag(slot(3,v,0,182),v)
start(18)
C(p,purple,0,10,0,147,20,'z');C(p,iv,0,21,0,143,8,'z');C(p,teal,0,82,0,13,118,'z')
for j in range(3):
 for v in range(2):
  angle=(j-1)*2*pi/3
  a=slot(j,v,92*sin(angle),27.5,92*cos(angle))
  col=purple if v else red
  C(a,iv,0,2,0,40,9,'z');C(a,col,0,24,0,25,46,'z',1.47)
  C(a,iv,0,46,0,37,6,'z');C(a,'963f43',0,50,0,30,4,'z')
  for i in range(7):O(a,lemon,31*cos(i*.898),28,31*sin(i*.898),4)
  O(a,col,36,26,0,14,16,6);O(a,iv,37,26,0,8,9,7)
for v in range(2):fan(slot(3,v,0,141,19),0,0,0,49,sky if v else pink,6 if v else 4)
start(19)
C(p,ink,0,12,0,64,21,'z')
for k in range(4):C(p,iv if k%2==0 else red,0,37+k*30,0,48-5*k,31,'z',.89)
C(p,blue,0,143,0,53,12,'z');C(p,red,0,190,0,46,37,'z',.14)
for v in range(2):
 a=slot(0,v,0,161);C(a,sky if v else lemon,0,0,0,32,34,'z');O(a,iv,0,0,30,12)
 for j,s in enumerate([-1,1]):
  a=slot(1+j,v,115*s,36)
  if v:
   B(a,teal,0,0,0,72,19,33,9);B(a,milk,0,15,0,35,18,31);B(a,red,0,25,0,42,6,33)
   for x in [-10,10]:O(a,blue,x,15,16,5)
  else:
   O(a,red,0,0,0,22,17,21);C(a,iv,0,0,0,23,9,'z');C(a,ink,0,20,0,3,23,'z');O(a,gold,0,32,0,7)
 flag(slot(3,v,-42,144,13),v)
p=root('Classic')
a=joint(p,'Chassis')
B(a,red,0,49,0,245,44,82,15);B(a,iv,0,58,0,249,9,84)
B(a,gold,8,90,0,177,54,76,20);B(a,sky,58,111,0,63,42,74,15)
B(a,ink,52,132,0,79,9,79);O(a,lemon,119,56,29,11)
for name in ['Motor','Belt','Gear']:
 a=joint(p,name,-50 if name=='Motor' else 12,96,44)
 if name=='Motor':
  B(a,teal,0,0,0,47,43,16,7);gear(joint(a,'MotorShaft'),0,0,12,15,gold)
 else:
  for s in [-1,1]:
   b=joint(a,'Input' if s<0 else 'Output',18*s,0)
   if name=='Gear':gear(b,0,0,0,19,fire if s<0 else teal)
   else:C(b,ink,0,0,0,15,9);pin(b,0,0,6,10)
  if name=='Belt':
   for s in [-1,1]:B(a,black,0,s*15,0,36,4,8,1)
for k,x in [('Rear',-78),('Front',78)]:
 for i,name in enumerate(['Wheel','Tire','Fan']):
  a=joint(p,k+name,x,33)
  for s in [-1,1]:
   if i==2:fan(a,0,0,52*s,34,teal,4)
   else:tyre(a,0,0,s*49,41 if i else 33,gold,i)
# Refine rigid pieces in their local frames. The stock sockets, pivot names
# and the child's saved part IDs remain valid when the geometry is rebuilt.
def child(r,name):
 return next(k for k in r.children if k.name.split('.')[0]==name)

def band(p,x,h,f,r,thickness,colour,axis='z'):
 return C(p,colour,x,h,f,r,thickness,axis)

def rivets(p,x,h,f,r,count,colour):
 for k in range(count):
  a=2*pi*k/count
  C(p,colour,x+r*cos(a),h+r*sin(a),f,1.65,1.8)

for n in range(21):
 p=roots['Forge%d'%n if n<20 else 'Classic']
 group=p.users_collection[0]
 if n<5:
  # Individually coloured marker lights, skirt and anti-slip access steps.
  for s in [-1,1]:
   B(p,ink,0,64,s*46,69,8,4,1.5)
   for i in range(6):B(p,steel,-27.5+11*i,64,s*48,6,3,1.5,.6)
   B(p,iv,-103,46,s*47,10,5,2,.8)
  if n==0:
   for s in [-1,1]:
    B(p,blue,9,107,s*32,31,6,2,1)
    for j in range(4):B(p,steel,1+j*5,107,s*33,2,4,1,.37)
   for j in range(4):B(p,ink,5,115,-18+12*j,26,2,5,1)
  if n==1:
   arm=child(p,'Crane')
   for s in [-1,1]:
    C(arm,ink,72,91,s*19,6,2)
    C(arm,gold,72,91,s*21,3,2)
   # Winch and mechanical linkage belong to the removable boom.
   B(arm,ink,51,1,0,53,10,37,3)
   C(arm,steel,51,14,0,12,31)
   for s in [-1,1]:
    C(arm,ink,51,14,s*16,14,4)
    C(arm,red,51,14,s*19,9,3)
    C(arm,iv,51,14,s*21,4,2)
  if n==2:
   for v in range(2):
    tub=anchors[n,3,v]
    for side in [-1,1]:
     B(tub,oak if not v else blue,62,9,side*54,136,5,3,1)
     for j in range(5):C(tub,steel,j*28,48,side*58,2.2,2)
  if n==3:
   for s in [-1,1]:
    B(p,ink,74,92,s*37,19,27,3,2)
    for j in range(4):B(p,steel,74,84+5*j,s*39,14,2,1.6,.7)
   C(p,ink,7,131,22,5,32,'z')
   C(p,steel,7,146,22,6,5,'z')
  if n==4:
   for v in range(2):
    drum=anchors[n,3,v]
    for side in [-1,1]:
     C(drum,ink,0,0,side*49,18,4)
     C(drum,steel,0,0,side*52,12,3)
     C(drum,teal,0,0,side*55,7,3)
 elif n==5:
  # Canopy ribs, twin side scuttles and anti-glare engine louvers.
  for side in [-1,1]:
   for x in [-42,0,42]:
    rivets(p,x,102,side*36,11,6,iv)
   B(p,ink,52,114,side*28,4,30,3,1,.3)
   B(p,iv,-84,100,side*18,26,4,4,1)
   for j in range(4):B(p,steel,92+j*6,93,side*31,2.3,18,3,.9,.19)
  for v in range(2):
   a=anchors[n,2,v]
   for side in [-1,1]:
    for h in ([0,72] if v else [0]):
     B(a,iv,-27,h+6.6,side*78,6,1.7,54,.7)
 elif n==6:
  for s in [-1,1]:
   B(p,iv,-85,109,s*13,73,5,2,1,-.12)
   for j in range(3):B(p,gold,-109+j*8,112,s*14,4,20,2,1,-.35)
   B(p,ink,27,94,s*47,4,56,4,1)
   B(p,iv,4,69,s*43,42,4,5,2)
   B(p,ink,-29,81,s*43,13,4,3,1)
   if s<0:rim(p,-6,100,-47,24,sky)
   for j in range(4):B(p,ink,-48+j*6,112,s*36,3,17,3,1,-.32)
   O(p,milk,92,124,s*38,9,4,3,.55)
  C(p,blue,0,152,0,19,9,'z')
  C(p,steel,0,161,0,10,8,'z')
 elif n==7:
  C(p,red,0,153,0,39,6,'z')
  C(p,gold,0,65,0,40,5,'z')
  rivets(p,0,115,47,19,8,iv)
  for j in [-1,0,1]:B(p,ink,9*j,81,43,5,10,4,2)
  for v in range(2):
   for i in (1,2):
    a=anchors[n,i,v]
    C(a,ink,0,11,0,16,7,'z')
    C(a,gold,0,52,0,25,4,'z')
    for j in range(3):B(a,ink,0,68+6*j,22,17,3,3,1)
 elif n==8:
  for x,f in [(-46,48),(6,55),(58,48)]:rivets(p,x,89,f+4,18,8,iv)
  for j in range(4):B(p,ink,-28+10*j,139,22,5,14,3,1,-.18)
  B(p,iv,21,139,22,18,6,3,1)
  for k in [-1,1]:
   B(p,teal,0,54,k*43,139,5,4,2)
   for j in range(3):B(p,ink,-92+j*6,91,k*39,3,15,4,1)
  C(p,steel,-121,85,0,19,7,'x')
 elif n==9:
  for s in [-1,1]:
   for j in range(4):
    x=-23+35*j
    if s<0:B(p,sky,x,113,s*37,22,20,6)
    B(p,iv,x,113,s*40,2,20,2,.7)
    B(p,blue,x,102,s*39,24,3,3,1)
   for j in range(4):B(p,teal,-129+20*j,107,s*39,3,22,4,1)
   B(p,teal,-97,118,s*39,72,4,4,2)
   B(p,iv,11,56,s*47,73,5,4,2)
   C(p,blue,118,68,s*42,7,4)
   C(p,steel,118,68,s*45,4,3)
  for v in (0,1):
   a=anchors[n,1,v]
   for dx in ([-18,18] if v else [0]):C(a,iv,dx,27,0,14,6,'z')
 elif n==10:
  head=child(p,'Head')
  for s in [-1,1]:
   O(head,rose,s*39,-14,44,7,3,2)
   for j in range(3):B(p,steel,s*40,68+7*j,31,13,3,3,1)
   C(head,ink,s*69,0,12,8,5)
  for foot in [k for k in p.children if k.name.startswith('Boot')]:
   B(foot,ink,0,-42,9,46,7,64,3)
   B(foot,sky,0,-32,40,28,7,4,2)
 elif n in (11,13):
  head=child(p,'Head')
  for side in [-1,1]:
   O(head,rose,34,-10,side*47,7,4,2)
   for i in range(3):
    O(head,oak,54+i*5,-15+i%2*3,side*43,1.7)
   B(p,teal if n==13 else red,-23,98,side*38,52,8,3,2)
   for v in range(2):
    for i in range(2):
     if v==0:
      a=anchors[n,i,v]
      B(a,ink,7,-46,35*side,42,8,31,3)
      for j in range(3):B(a,iv,-3+10*j,-39,side*50,5,7,2,1)
  if n==11:
   C(p,red,19,81,40,13,6)
   C(p,gold,19,81,44,9,4)
   C(p,iv,19,81,46,4,2)
  else:
   for j in range(4):O(p,teal,-77+23*j,107,35,7,6,4)
   for j in range(3):O(head,iv,42+9*j,-29,29,4,6,4)
 elif n==12:
  for leg in [k for k in p.children if k.name.startswith('Bug foot')]:
   pin(leg,-14,-25,5,6)
   O(leg,teal,-6,-54,1,10,5,7)
  for v in range(2):
   for i,side in enumerate([-1,1]):
    a=anchors[n,i,v]
    for j in range(4):
     O(a,gold if not v else mint,-63+j*30,22,side*(66+6*(j in (1,2))),6,5,5)
   C(anchors[n,2,v],ink,41,35,6,9,4)
   C(anchors[n,2,v],gold,41,35,9,5,4)
 elif n==14:
  for s in [-1,1]:
   C(p,red,s*36,137,0,12,7,'z')
   O(p,iv,s*44,108,41,5,4,3)
   for k in range(3):O(p,iv,s*(60+k*8),85,39-k*4,2.6)
   for j in [-1,0,1]:
    pin(anchors[n,2+int(s>0),0],(40+18*j)*s,-7,j*20+7,6)
 elif n==15:
  C(p,teal,0,14,0,64,14,'z')
  C(p,iv,0,24,0,62,6,'z')
  for side in [-1,1]:
   rim(p,side*22,81,43,11,sky)
  C(p,blue,0,122,50,11,57)
  for v in (0,1):
   a=anchors[n,0,v]
   for j in range(4+2*v):
    angle=2*pi*j/(4+2*v)+.43
    for radius in (46,57,68):B(a,iv,radius*cos(angle),radius*sin(angle),8,2,21,2,.7,angle)
 elif n==16:
  wheel=child(p,'Rim')
  for j in range(16):
   a=j*pi/8
   C(wheel,iv,73*cos(a),73*sin(a),5,4,3)
   C(wheel,red if j%2 else gold,73*cos(a),73*sin(a),7,2.5,2)
  for i in range(4):
   for v in (0,1):
    a=anchors[n,i,v]
    B(a,iv,0,-12,22,44,4,3,1)
    C(a,ink,0,-12,24,5,2)
    C(a,gold,0,-12,26,3,2)
    C(a,ink,0,0,-27,4,13)
 elif n==17:
  for i in range(3):
   for v in range(2):
    a=child(anchors[n,i,v],'Pony')
    B(a,[teal,red,purple][i],-6,7,0,25,13,27,4)
    for side in [-1,1]:
     C(a,gold,-7,5,side*14,5,2)
     O(a,oak,18,32,side*5,4,7,3,.3)
     O(a,black,27,27,side*10,2.5)
    for s in [-1,1]:B(a,ink,s*26,-25,0,10,5,13,2)
  for j in range(12):
   a=j*pi/6
   O(p,iv,122*cos(a),13,122*sin(a),9,5,9)
 elif n==18:
  for j in range(18):
   a=j*pi/9
   O(p,gold if j%2 else sky,146*cos(a),11,146*sin(a),4)
  for j in range(3):
   for v in (0,1):
    a=anchors[n,j,v]
    C(a,gold,0,42,0,36.8,3,'z')
    C(a,iv,0,9,0,29,4,'z')
    for k in range(3):O(a,iv,-10+10*k,52,4*k-6,5,1.4,3)
 elif n==19:
  for h,d in [(50,45),(112,34)]:rim(p,0,h,d,10,blue)
  for j in range(8):
   a=j*pi/4
   C(p,ink,40*cos(a),160,40*sin(a),2.2,26,'z')
  C(p,ink,0,173,0,45,5,'z')
  O(p,gold,0,209,0,6)
 else:
  chassis=child(p,'Chassis')
  B(chassis,ink,57,108,37,60,39,6,3)
  B(chassis,sky,57,108,40,52,31,4,2)
  B(chassis,ink,57,108,42,4,32,3,1)
  B(chassis,lake,71,111,43,6,19,2,1,-.48)
  B(chassis,red,52,139,0,87,7,84,3)
  for s in [-1,1]:
   B(chassis,ink,s*119,40,0,16,15,88,5)
   O(chassis,lemon if s>0 else red,s*121,55,-29,10)
   for j in range(3):B(chassis,steel,-12+12*j,49,42*s,6,11,3,1,.3)
  for j in range(3):B(child(p,'Motor'),ink,-12+j*12,0,9,4,23,3,1)

# Functional finishing pass. Parts stay on their owning joint when removed.
for n in range(21):
 p=roots['Forge%d'%n if n<20 else 'Classic']
 group=p.users_collection[0]
 if n<5:
  # Paired work lamps recessed into the sun visor and split rear markers.
  x=-54 if n in (0,1,3) else 81
  for side in (-1,1):
   B(p,ink,x+44,145,side*28,9,10,18,3)
   B(p,iv,x+49,145,side*28,3,6,13,1)
   B(p,ink,-119,47,side*47,10,16,3,1)
   for h,col in [(44,red),(51,gold)]:B(p,col,-119,h,side*49,7,5,2,1)
  if n==0:
   for side in (-1,1):C(child(p,'Boom'),steel,43,51,side*18,3,2)
  if n==1:
   for v in (0,1):
    latch=child(anchors[n,3,v],'Cargo')
    for side in (-1,1):B(latch,ink,side*7,-6,9,3,12,2,1,.32)
  if n==2:
   for v in (0,1):
    for side in (-1,1):
     B(anchors[n,3,v],ink,106,19,side*54,18,10,3,1)
     B(anchors[n,3,v],iv,106,19,side*56,12,5,2,1)
  if n==3:
   for side in (-1,1):bar(anchors[n,3,0],steel,12,-4,48,18,side*31,7)
  if n==4:
   for v in (0,1):
    for j in range(8):
     a=j*pi/4
     C(anchors[n,3,v],iv,14*cos(a),14*sin(a),52,1.65,2)
 elif n==5:
  for v in (0,1):
   a=anchors[n,1,v]
   for side in (-1,1):
    B(a,ink,-11,29,side*7,16,7,2,1,.34 if not v else 0)
    B(a,iv,-11,29,side*8,9,3,2,1,.34 if not v else 0)
 elif n==6:
  for s in (-1,1):
   bar(p,ink,73,75,67,137,s*45,5)
   O(p,milk,94,121,s*39,6,3,2,.44)
  C(p,gold,0,180,0,7,4,'z')
 elif n==7:
  for j in range(8):
   a=pi*j/4
   O(p,steel,40*cos(a),72,40*sin(a),2)
  for v in (0,1):
   for i in [1,2]:
    C(anchors[n,i,v],ink,0,6,0,17,4,'z')
 elif n==8:
  for j in [-1,1]:
   B(p,ink,10,155,j*12,46,3,4,1)
   for x in (-28,30):O(p,iv,x,144,j*21,3)
 elif n==9:
  # Mooring posts with caps on the bow.
  for side in (-1,1):
   C(p,ink,124,102,side*31,5,13,'z')
   C(p,steel,124,109,side*31,7,4,'z')
 elif n in (10,11,13):
  face=child(p,'Head')
  for s in (-1,1):
   if n==10:
    B(face,blue,s*50,21,39,14,4,4,1)
    for k in range(3):B(p,[jade,gold,fire][k],s*39,96-k*6,31,9,3,3,1)
   elif n==11:
    O(face,oak,58,-23,s*32,7,2,3,.13)
    O(face,rose,59,-26,s*26,6,5,5)
   else:
    for k in range(3):O(face,teal,-31+14*k,31,s*33,5,4,5)
 elif n==12:
  for side in (-1,1):
   for j in range(4):O(p,cyan,-73+j*19,82,side*(44+j*2),4)
 elif n==14:
  for side in (-1,1):
   O(p,lake,side*36+4,151,28,2.8)
   for dx in [-13,0,13]:O(p,red,side*49+dx,95,44,2)
 elif n==15:
  for v in (0,1):
   for i in (1,2):
    rivets(anchors[n,i,v],0,0,9,19,6,iv)
  B(p,oak,0,33,59,23,42,5,2)
  B(p,teal,0,32,62,17,36,3,1)
  O(p,gold,5,32,64,2)
 elif n==16:
  for i in range(4):
   for v in (0,1):
    a=anchors[n,i,v]
    for side in (-1,1):O(a,rose,side*14,4,12,3,2,2)
    if not v:
     for side in (-1,1):O(a,gold,side*3,24,0,3,6,3,side*-.47)
 elif n==17:
  for i in range(3):
   for v in (0,1):
    a=child(anchors[n,i,v],'Pony')
    bar(a,oak,27,19,34,29,10,3)
    C(a,gold,27,19,11,3,2)
 elif n==18:
  for i in range(3):
   for v in (0,1):
    a=anchors[n,i,v]
    for j in range(7):
     phi=(j+.5)*2*pi/7
     O(a,milk,31*cos(phi),28,31*sin(phi),2.1)
 elif n==19:
  for j in range(10):
   a=j*pi/5
   C(p,ink,49*cos(a),146,49*sin(a),2,15,'z')
  for j in range(10):
   a=j*pi/5
   box(p,blue,(47*cos(a),-47*sin(a),154),(3,31.5,3),1,(0,0,-a))
 else:
  a=child(p,'Chassis')
  for s in [-1,1]:
   B(a,ink,-43,114,s*37,29,7,4,2)
   for j in range(3):B(a,steel,-51+j*8,114,s*39,4,5,2,1)
   B(a,iv,100,56,s*42,19,6,4,1)
# Batch each rigid piece by material offline, keeping axles and facial controls independent.
bpy.context.view_layer.update()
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
# One catalogue per design, decoded on demand.
catalog=json.loads((base/'Island/Workshop.json').read_text())
project=base/'Island'
for name,o in roots.items():
 idx=20 if name=='Classic' else int(name[5:])
 meshes.clear()
 modelData=export(o,True)
 (project/(name+'.json')).write_text(json.dumps(dict(meshes=meshes,models={name:modelData}),separators=(',',':')))
 if idx<20:
  for slotIndex in range(8):
   a=anchors[idx,slotIndex//2,slotIndex%2]
   geo=[ch for ch in a.children_recursive if ch.type=='MESH']
   points=[ch.matrix_world@Vector(pt) for ch in geo for pt in ch.bound_box]
   position=catalog[idx]['parts'][slotIndex]
   for ax,val in [('x',[pt.x for pt in points]),('y',[97-pt.z for pt in points])]:
    position[ax]=round((min(val)+max(val))*.5,2)
   if idx==0:
    position['x']=round((position['x']-49)*250/260,2)
    position['y']=round(position['y']*250/260,2)
   if idx==1 and slotIndex>=6:position['y']=42
   if idx==12 and slotIndex<4:position['x']=-93 if slotIndex<2 else -9
   position['y']=max(-88,min(88,position['y']))
   if slotIndex%2:
    for ch in [a]+a.children_recursive:ch.hide_set(True);ch.hide_render=True
 if idx==20:
  for child in o.children:
   if child.name.split('.')[0] in ('RearTire','RearFan','FrontTire','FrontFan','Gear'):
    for ch in [child]+child.children_recursive:ch.hide_set(True);ch.hide_render=True
 o.location=((idx%5-2)*445,0,(2-idx//5)*289)
 o.rotation_euler.z=.29
(project/'Workshop.json').write_text(json.dumps(catalog,ensure_ascii=False,indent=1))
group=bpy.data.collections.new('Display');scene.collection.children.link(group)
def light(pos,power,rgb):
 l=bpy.data.lights.new('Softbox','SUN');l.energy=power;l.color=rgb;l.angle=.48
 o=obj('Panel',None,l,pos);o.rotation_euler=(-Vector(pos)).to_track_quat('-Z','Y').to_euler()
light((-1,-2,3),2.26,(1,.90,.78));light((1.5,2,3),1.74,(.82,.93,1))
cam=obj('Camera',None,bpy.data.cameras.new('Camera'),(0,-4800,1230))
cam.data.type='ORTHO';cam.data.clip_end=15000;cam.data.ortho_scale=2260
cam.rotation_euler=(Vector((0,0,105))-cam.location).to_track_quat('-Z','Y').to_euler()
scene.camera=cam
scene.render.resolution_x=2340;scene.render.resolution_y=1480
for area in bpy.context.screen.areas:
 if area.type=='VIEW_3D':
  sp=area.spaces.active;sp.clip_end=30000;sp.region_3d.view_perspective='CAMERA';sp.overlay.show_overlays=False;sp.shading.color_type='MATERIAL';sp.shading.show_cavity=True
bpy.ops.wm.save_as_mainfile(filepath=str(base/'Blender/10_Foundry.blend'),compress=True)
print('BUILT',len(roots),'models',len(anchors),'items',len(scene.objects),'objects',flush=True)
if '--' in sys.argv:
 out=Path(sys.argv[sys.argv.index('--')+1]).resolve()
 out.mkdir(exist_ok=True,parents=True)
 scene.render.film_transparent=True;scene.cycles.samples=6
 scene.world.node_tree.nodes['Background'].inputs[1].default_value=.76
 scene.view_settings.exposure=.3
 cam.location=(0,-5600,0);cam.rotation_euler=(pi/2,0,0)
 def atlas(rows,cols,items,w,h,filename):
  width=400;height=width*h/w
  for idx,key in enumerate(items):
   o=key;o.parent=None
   o.rotation_euler=(.215,0,.33)
   o.location=(0,0,0);o.scale=(1,1,1)
   for ch in [o]+o.children_recursive:ch.hide_render=False
  bpy.context.view_layer.update()
  for idx,o in enumerate(items):
   pts=[ch.matrix_world@Vector(v) for ch in o.children_recursive if ch.type=='MESH' and not ch.hide_render for v in ch.bound_box]
   x0,x1=min(i.x for i in pts),max(i.x for i in pts)
   h0,h1=min(i.z for i in pts),max(i.z for i in pts)
   scale=.91*min(width/(x1-x0),height/(h1-h0))
   o.scale=(scale,)*3;o.location=((idx%cols-(cols-1)/2)*width-scale*(x1+x0)/2,0,((rows-1)/2-idx//cols)*height-scale*(h1+h0)/2)
  cam.data.ortho_scale=width*cols
  scene.render.resolution_x=w*cols;scene.render.resolution_y=h*rows
  scene.render.filepath=str(out/(filename+'.png'));bpy.ops.render.render(write_still=True)
 picked=[roots['Forge%d'%id] for id in range(20)]
 for k in roots['Classic'].children_recursive:k.hide_render=True
 for i,o in enumerate(picked):
  o.rotation_euler=(.215,0,.33);o.location=(0,0,0)
 # Temporarily detach alternatives during the poster pass.
 for k,a in anchors.items():
  if k[2]:a.parent=None
 atlas(4,5,picked,540,308,'shelf')
 for o in picked:
  for ch in o.children_recursive:ch.hide_render=True
 atlas(10,16,[anchors[i,s,v] for i in range(20) for s in range(4) for v in range(2)],148,148,'icons')
