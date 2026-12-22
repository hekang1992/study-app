"""Blender 4.5. Create the Harbour Line collection, runtime meshes and a studio preview."""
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
def wheel(p,x,y,z,r,sg):
 pivot=obj('Driving wheel',p,xyz=(x,y,z))
 cyl(pivot,ink,(0,0,0),r,.062,'y')
 cyl(pivot,red,(0,sg*.032,0),r*.85,.022,'y')
 for j in range(3):box(pivot,gold,(0,sg*.047,0),(r*1.32,.013,.014),.006,(0,j*pi/3,0))
 cyl(pivot,iv,(0,sg*.057,0),r*.31,.031,'y')
 cyl(pivot,blue,(0,sg*.075,0),r*.143,.014,'y')
 return pivot
p=root('harbourEngine')
box(p,ink,(0,0,.185),(.93,.407,.105),.041,n='Chassis')
box(p,red,(0,0,.228),(.96,.45,.074),.023)
box(p,gold,(0,0,.276),(.905,.446,.021))
for s in [-1,1]:
 for x in [-.303,-.025,.265]:wheel(p,x,s*.202,.132,.13,s)
 bar=obj('Piston bar',p,xyz=(-.019,s*.29,.185))
 box(bar,sand,(0,0,0),(.617,.026,.044))
 for x in [-.284,-.006,.284]:cyl(bar,iv,(x,s*.014,0),.024,.018,'y')
box(p,red,(-.26,0,.454),(.335,.391,.401),.042,n='Cab')
for s in [-1,1]:
 box(p,iv,(-.259,.197*s,.497),(.237,.017,.204),.008)
 box(p,blue,(-.259,.212*s,.497),(.19,.024,.164),.011)
 box(p,lake,(-.259,.225*s,.515),(.151,.012,.109),.006)
 ball(p,milk,(-.303,.233*s,.54),(.036,.007,.008),(0,-.71,0))
 for j in range(3):cyl(p,gold,(-.314+.056*j,s*.209,.339),.014,.019,'y')
box(p,ink,(-.258,0,.671),(.42,.523,.078),.039,n='Roof eave')
box(p,teal,(-.258,0,.704),(.435,.538,.066),.031)
for j in range(3):box(p,'2bb3a4',(-.367+.11*j,0,.742),(.019,.456,.013),.006)
cyl(p,teal,(.141,0,.415),.169,.47,'x',n='Pressure vessel')
for x in [.001,.286,.369]:cyl(p,gold,(x,0,.415),.177,.029,'x')
cyl(p,ink,(.392,0,.415),.162,.044,'x')
cyl(p,blue,(.416,0,.415),.131,.027,'x')
cyl(p,gold,(.435,0,.415),.079,.033,'x')
ball(p,'fff5a6',(.46,0,.415),(.037,.058,.058))
for k in range(8):ball(p,iv,(.437,.112*cos(pi*k/4),.415+.112*sin(pi*k/4)),(.009,)*3,seg=10)
cyl(p,ink,(.257,0,.638),.061,.166,ratio=1.32,n='Chimney')
cyl(p,red,(.257,0,.721),.094,.066)
cyl(p,gold,(.257,0,.761),.097,.029)
cyl(p,black,(.257,0,.777),.073,.007)
cyl(p,gold,(.031,0,.591),.049,.096)
ball(p,lemon,(.031,0,.64),(.071,.071,.051))
for s in [-1,1]:
 ball(p,ink,(.457,.153*s,.202),(.046,.049,.044))
 box(p,milk,(.13,.17*s,.36),(.431,.015,.017))
box(p,red,(.454,0,.139),(.088,.443,.089),.02,(0,-.21,0))
for j in range(-2,3):box(p,iv,(.5,.076*j,.142),(.012,.027,.067),.006,(0,-.21,-.13))
# Rounded rail hardware follows the corresponding animated joint.
for side in (-1,1):
 for j in range(6):
  cyl(p,iv,(.021+.047*j,.168*side,.455),.006,.014,'y',n='Boiler rivet')
 cyl(p,oak,(.145,.182*side,.462),.009,.331,'x',n='Handrail')
 for x in (.018,.267):
  cyl(p,gold,(x,.174*side,.462),.013,.032,'y',n='Handrail mount')
 box(p,ink,(-.26,.204*side,.381),(.26,.027,.018),.006,n='Window sill')
 box(p,iv,(-.259,.234*side,.501),(.012,.006,.136),.002,n='Glazing bar')
 for x in (-.394,-.121):
  box(p,gold,(x,.197*side,.484),(.013,.013,.201),.005,n='Cab piping')
 cyl(p,ink,(-.155,.212*side,.339),.017,.021,'y',n='Latch')
 cyl(p,gold,(-.155,.226*side,.339),.01,.014,'y',n='Latch handle')
for k in range(12):
 t=k*pi/6
 cyl(p,gold,(.419,.143*cos(t),.415+.143*sin(t)),.006,.013,'x',n='Front bolt')
for dx in (-.054,.054):
 cyl(p,gold,(.257+dx,0,.596),.009,.081,n='Smoke stack stay')
cyl(p,teal,(.257,0,.702),.093,.016,n='Stack collar')
p=root('harbourCoach')
box(p,blue,(0,0,.129),(.604,.427,.074))
box(p,sand,(0,0,.205),(.641,.415,.103),.03)
box(p,iv,(0,0,.248),(.569,.346,.047))
for s in [-1,1]:
 for x in [-.189,.189]:wheel(p,x,s*.191,.091,.087,s)
 box(p,red,(0,s*.206,.29),(.641,.048,.105))
 box(p,gold,(0,s*.206,.35),(.672,.059,.031))
 for j in range(3):box(p,iv,(.208*(j-1),s*.237,.282),(.141,.009,.037))
 box(p,teal,(.297*s,0,.281),(.055,.419,.094))
for side in [-1,1]:
 for i in [-1,0,1]:
  box(p,oak,(i*.202,.227*side,.194),(.181,.013,.052),.005)
  for x in [-.061,.061]:cyl(p,gold,(i*.202+x,.239*side,.196),.009,.009,'y')
p=root('bayStation')
box(p,oak,(0,0,.045),(.928,.8,.09),.036)
box(p,'ffd48a',(0,0,.104),(.961,.806,.073),.033)
box(p,'ffca65',(0,.055,.367),(.785,.509,.488),.034)
for s in [-1,1]:
 for t in [-1,1]:box(p,iv,(.38*s,.055+.24*t,.373),(.048,.054,.465))
 box(p,milk,(s*.254,-.208,.359),(.156,.041,.214))
 box(p,teal,(s*.254,-.232,.359),(.129,.018,.164))
 box(p,iv,(s*.254,-.243,.369),(.13,.018,.019))
 box(p,iv,(s*.254,-.243,.363),(.017,.018,.18))
 box(p,red,(s*.254,-.247,.227),(.171,.079,.038))
 for j in range(3):ball(p,'47ad60',(s*.254+.045*(j-1),-.25,.259),(.035,)*3)
 box(p,milk,(s*.399,.05,.353),(.031,.224,.206))
 box(p,blue,(s*.416,.05,.353),(.022,.19,.168))
 box(p,iv,(s*.433,.05,.353),(.017,.024,.173))
 box(p,iv,(s*.433,.05,.353),(.017,.22,.019))
 # Half roofs with individual terracotta ribs
 box(p,'d23e33',(0,.045+s*.162,.677),(.89,.423,.077),.028,(-s*.527,0,0))
 for j in range(-5,6):
  box(p,'fa6843',(j*.078,.045+s*.177,.709),(.052,.412,.035),.016,(-s*.527,0,0))
box(p,red,(0,.045,.797),(.94,.084,.086),.033)
box(p,blue,(0,-.221,.30),(.197,.066,.332))
box(p,lake,(0,-.258,.337),(.143,.022,.179))
box(p,teal,(0,-.255,.204),(.182,.032,.123))
ball(p,gold,(.056,-.278,.269),(.018,)*3)
for j in range(-4,5):
 c=teal if j%2==0 else milk
 box(p,c,(.091*j,-.285,.501),(.091,.205,.04),.011,(.18,0,0))
 ball(p,c,(.091*j,-.381,.479),(.046,.026,.043))
box(p,iv,(0,-.096,.745),(.274,.322,.39),.021)
for s in [-1,1]:box(p,blue,(.085*s,-.098,.957),(.238,.405,.055),.022,(0,s*.54,0))
cyl(p,ink,(0,-.27,.782),.127,.043,'y')
cyl(p,milk,(0,-.297,.782),.103,.016,'y')
box(p,ink,(0,-.313,.818),(.014,.013,.072))
box(p,ink,(.025,-.313,.782),(.054,.016,.016))
cyl(p,fire,(0,-.323,.782),.015,.02,'y')
box(p,'af4934',(.30,.13,.829),(.104,.098,.24));box(p,'ffae70',(.30,.13,.956),(.133,.137,.054))
for side in [-1,1]:
 box(p,oak,(.26*side,-.26,.231),(.173,.091,.06),.014)
 for i in [-1,0,1]:
  ball(p,jade,(.26*side+i*.054,-.27,.269),(.034,.03,.035),seg=12)
  ball(p,red if i else gold,(.26*side+i*.054,-.285,.298),(.023,.02,.023),seg=12)
def smile(parent,pos,w,h):
 # A crescent with a curved upper edge and a warm pink tongue.
 for idx,c in enumerate(['662639','fc7579','fff2db']):
  pts=[];faces=[]
  for j in range(21):
   u=(j/10-1)*[1,.69,.75][idx]
   ix=j*2
   depth=-.002-idx*.002+.009*u*u
   base=-h*(1-u*u)**.8
   lip=-h*.189*(1-u*u)
   if idx==1:lip,base=base+.38*h*(1-(u/.69)**2),base+.001
   if idx==2:base=lip-.19*h*(1-(u/.75)**2)
   pts.extend([(w*u,depth,base),(w*u,depth,lip)])
   if j:faces.append((ix-2,ix,ix+1,ix-1))
  data=bpy.data.meshes.new('Smile')
  data.from_pydata(pts,[],faces);data.materials.append(paint(c));data.update()
  obj('Grin',parent,data,pos)
for k in range(3):
 p=root(['Sunny','Poppy','Sky'][k])
 jacket=[gold,'f95449','378beb'][k];accent=[teal,'af3263','294491'][k]
 skin=['ffbc80','ffbc91','d18a5c'][k];hair=['793923','452538','382638'][k]
 body=obj('Jumper',p,xyz=(0,0,.17))
 box(body,accent,(0,.112,.093),(.32,.149,.246),.064)
 ball(body,jacket,(0,0,.092),(.169,.135,.175),seg=24)
 ball(body,accent,(0,0,.001),(.144,.116,.068))
 cyl(body,milk,(0,0,.198),.144,.04)
 for s in [-1,1]:
  foot=obj('Step',p,xyz=(.078*s,0,.189))
  ball(foot,ink,(0,0,-.054),(.061,.058,.097))
  ball(foot,iv,(0,-.031,-.152),(.074,.099,.034))
  ball(foot,accent,(0,-.028,-.128),(.075,.094,.052))
  for i in [0,1]:
   box(foot,milk,(0,-.089-i*.015,-.096-i*.012),(.058,.023,.012),.005,(.52,0,0))
  arm=obj('Wave',body,xyz=(.132*s,0,.161))
  ball(arm,jacket,(.05*s,0,-.054),(.062,.067,.104),(0,-s*.68,0))
  hand=obj('Wrist',arm,xyz=(s*.102,0,-.107))
  ball(hand,iv,(0,0,0),(.049,.063,.023),(0,-s*.69,0))
  ball(hand,skin,(.031*s,-.009,-.03),(.051,.048,.061),(0,-s*.69,0))
  ball(hand,skin,(.005*s,-.049,-.021),(.024,.021,.031))
  ball(body,accent,(s*.099,-.1,.102),(.02,.018,.089),(0,s*.107,0))
  ball(body,lemon,(s*.098,-.123,.095),(.013,.01,.014))
 box(body,milk,(0,-.131,.079),(.121,.027,.089),.013)
 ball(body,accent,(0,-.149,.082),(.029,.01,.025))
 for side in (-1,1):
  box(body,iv,(side*.106,-.122,.154),(.028,.014,.019),.004,(0,.08*side,0))
  ball(body,accent,(side*.057,.183,.122),(.046,.016,.023),seg=12)
 box(body,iv,(0,.185,.068),(.20,.02,.04),.008)
 for i in range(k+1):ball(body,jacket,((i-k*.5)*.046,-.159,.082),(.012,.007,.012),seg=12)
 h=obj('Face',body,xyz=(0,-.009,.408))
 for s in [-1,1]:
  ball(h,skin,(s*.247,0,-.026),(.052,.046,.062))
  ball(h,'ee946f',(s*.26,-.037,-.024),(.027,.012,.033))
 ball(h,hair,(0,.032,.046),(.269,.236,.247),seg=28)
 ball(h,skin,(0,-.034,0),(.257,.226,.224),seg=34)
 for s in [-1,1]:
  eye=obj('Look',h,xyz=(s*.103,-.24,.002))
  ball(eye,iv,(0,0,0),(.046,.021,.058),seg=22)
  ball(eye,'633331',(-.004*s,-.012,0),(.041,.021,.054))
  ball(eye,black,(-.005*s,-.02,.008),(.033,.017,.043))
  ball(eye,milk,(-.015,-.037,.026),(.012,.006,.013))
  ball(eye,milk,(.006,-.037,-.005),(.006,.003,.006))
  ball(h,'ff8475',(s*.155,-.209,-.049),(.04,.015,.022),(0,0,s*.66))
  ball(h,hair,(s*.102,-.218,.087),(.041,.013,.011),(0,s*.16,s*.32))
  ball(h,hair,(s*.213,-.109,.104),(.051,.072,.097),(0,-.37*s,0))
  if k==2:
   for j in range(2):ball(h,'a85639',(s*(.134+.02*j),-.227+.011*j,-.041),(.006,)*3,seg=10)
 ball(h,skin,(0,-.256,-.012),(.024,.023,.02))
 smile(h,(0,-.257,-.049),[.069,.074,.066][k],.059)
 if k==0:
  for i in range(4):
   ball(h,hair,(-.147+.096*i,-.174,.165-.012*sin(i*3)),(.079,.067,.072),(0,-.59,0))
  ball(h,gold,(0,.014,.223),(.29,.26,.133))
  ball(h,gold,(0,-.146,.205),(.281,.171,.04))
  ball(h,teal,(0,0,.351),(.038,.038,.021))
  cyl(h,milk,(0,-.211,.28),.044,.016,'y')
  ball(h,teal,(0,-.221,.277),(.029,.011,.02))
 elif k==1:
  for s in [-1,1]:
   ball(h,hair,(s*.241,.055,.17),(.109,.112,.116))
   ball(h,hair,(s*.118,-.158,.185),(.154,.078,.068),(0,s*.42,s*.14))
   for i in range(5):
    a=2*pi*i/5
    ball(h,iv,(s*.203+.036*sin(a),-.082,.19+.036*cos(a)),(.026,.022,.027))
   ball(h,gold,(s*.203,-.105,.19),(.027,.016,.027))
  ball(h,hair,(0,.014,.169),(.266,.222,.158))
 else:
  for i in range(8):
   a=(i-3.5)*.372
   ball(h,hair,(.215*sin(a),-.194*cos(a),.164+.02*cos(5*i)),(.081,.067,.069))
  ball(h,jacket,(0,.045,.247),(.267,.225,.133))
  ball(h,accent,(.135,.162,.211),(.168,.201,.039))
  cyl(h,gold,(0,-.179,.262),.035,.018,'y')
# Open-topped school shuttle, positive X faces forward.
p=root('schoolBus')
cab=obj('Suspension',p,xyz=(0,0,.137))
box(cab,ink,(0,0,.01),(1.132,.461,.121),.055)
box(cab,'fc9a1e',(0,0,.117),(1.21,.575,.208),.098)
box(cab,lemon,(0,0,.183),(1.197,.561,.132),.059)
box(cab,teal,(-.134,0,.269),(.865,.495,.099),.048)
for i in range(3):
 x=.115-.249*i
 box(cab,'ff7951',(x,0,.308),(.227,.403,.079),.036)
 box(cab,'d54c35',(x-.099,0,.34),(.054,.39,.123),.026)
box(cab,gold,(-.552,0,.259),(.085,.552,.175),.042)
for s in [-1,1]:
 box(cab,gold,(-.143,.25*s,.263),(.849,.071,.169),.032)
 box(cab,iv,(-.143,.251*s,.348),(.849,.081,.03),.014)
 box(cab,teal,(-.149,.289*s,.225),(.851,.017,.046),.008)
 for i in range(3):
  x=.103-i*.24
  box(cab,iv,(x,.292*s,.265),(.148,.011,.057),.005)
  for j in range(i+1):cyl(cab,teal,(x+(j-i*.5)*.034,.3*s,.266),.012,.01,'y')
 for j in [-1,1]:box(cab,ink,(j*.533,.274*s,.102),(.04,.02,.048),.007)
 box(cab,blue,(.332,.29*s,.445),(.02,.019,.169),.006)
 for x in [-.38,.375]:
  pivot=obj('Tyre',p,xyz=(x,s*.258,.132))
  cyl(pivot,black,(0,0,0),.132,.1,'y')
  cyl(pivot,milk,(0,.049*s,0),.094,.018,'y')
  cyl(pivot,teal,(0,.064*s,0),.068,.024,'y')
  cyl(pivot,gold,(0,.08*s,0),.029,.021,'y')
  for j in range(4):
   ball(pivot,iv,(.048*cos(j*pi/2),s*.079,.048*sin(j*pi/2)),(.009,)*3,seg=10)
box(cab,gold,(.368,0,.294),(.421,.579,.313),.11)
box(cab,'2a5573',(.34,0,.453),(.313,.525,.242),.098)
box(cab,lake,(.481,0,.456),(.061,.434,.169),.028)
box(cab,iv,(.32,0,.583),(.416,.607,.084),.042)
for s in [-1,1]:
 box(cab,'83d7e0',(.33,.255*s,.451),(.203,.026,.14),.012)
 box(cab,teal,(.335,.328*s,.422),(.103,.084,.101),.033)
 ball(cab,gold,(.382,s*.18,.638),(.048,.047,.043))
 cyl(cab,iv,(.578,s*.19,.235),.056,.03,'x')
 cyl(cab,'fff193',(.596,s*.19,.235),.041,.02,'x')
 eye=obj('Headlight',cab,xyz=(.511,s*.099,.459))
 ball(eye,black,(0,0,0),(.018,.029,.044))
 ball(eye,milk,(.017,-.012,.015),(.006,.008,.01))
 ball(cab,rose,(.582,s*.13,.309),(.015,.037,.017))
box(cab,iv,(.596,0,.107),(.069,.546,.064),.027)
grill=obj('Hood smile',cab,xyz=(.613,0,.291))
# Turn the smile to the front using a rotated mesh group.
smile(grill,(0,0,0),.071,.045)
for kid in grill.children:kid.rotation_euler.z=pi/2
for fir in [True,False]:
 p=root('blueSpruce' if fir else 'orchard')
 for n in range(6):
  a=n*2*pi/6
  ball(p,['73b84d','368f5a','79c241'][n%3],(.235*cos(a),.193*sin(a),.067),(.114,.108,.109),seg=14)
 cyl(p,oak,(0,0,.226),.093,.45,ratio=.65)
 if fir:
  for z,r,c in [(.351,.333,'128777'),(.507,.279,'1bab82'),(.663,.207,'53ba6b')]:
   cyl(p,c,(0,0,z),r,.324,ratio=.17)
   ball(p,c,(0,0,z+.15),(r*.18,r*.18,.049))
  for i in range(8):
   t=i*pi/4
   ball(p,'32a472',(.217*cos(t),.217*sin(t),.368),(.061,.053,.074),seg=10)
  for n in range(6):
   a=n*2*pi/6
   ball(p,'b7d653',(.196*cos(a),.173*sin(a),.423),(.027,.029,.041))
 else:
  for a,c in enumerate(['37ad58','64c756','4eb065','3a9859']):
   ball(p,c,(.158*cos(a*pi/2),.126*sin(a*pi/2),.427),(.205,.192,.226))
  ball(p,'83ce49',(0,.008,.581),(.267,.244,.226),seg=24)
  for x,y,z in [(-.221,-.159,.49),(.045,-.247,.57),(.25,-.178,.386),(-.084,-.18,.735),(.228,.044,.632)]:
   cyl(p,oak,(x,y,z+.058),.009,.061,ratio=.82)
   ball(p,'ff4d2b',(x,y,z),(.059,.059,.062))
   ball(p,'248442',(x+.016,y,z+.056),(.043,.02,.016),(0,-.558,0))
   ball(p,'ffbc62',(x-.022,y-.053,z+.017),(.011,)*3,seg=10)
 for x in [-.21,.185]:
  for n in range(5):
   a=n*pi*.4
   ball(p,milk,(x+.036*sin(a),-.302,.117+.035*cos(a)),(.027,.024,.027),seg=10)
  ball(p,gold,(x,-.322,.117),(.026,)*3,seg=10)
p=root('shoreBoat')
ball(p,fire,(0,0,.016),(.238,.092,.069))
ball(p,iv,(0,0,.041),(.206,.081,.062))
cyl(p,oak,(0,0,.228),.011,.397)
for s in [-1,1]:
 for i in range(11):
  w=(.162 if s>0 else .14)*(1-i/12)
  box(p,milk if s>0 else gold,(s*(w/2+.022),0,.134+i*(.025 if s>0 else .021)),(w,.032,.031),.008)
box(p,red,(.04,0,.415),(.109,.018,.059))
for side in [-1,1]:
 for i in range(-2,3):cyl(p,blue,(.055*i,side*.082,.052),.015,.011,'y')
 box(p,teal,(side*.083,0,.183),(.125,.039,.023),.006)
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
  for tri in kid.data.loop_triangles:
   ids=[i+start for i in tri.vertices]
   a,b,c=[Vector(struct.unpack_from('<3f',data,i*24)) for i in ids]
   if (b-a).cross(c-a).length_squared>0:indices.extend(struct.pack('<3H',*ids))
 for col,(data,indices) in parts.items():
  key=hashlib.sha256(data+indices).hexdigest()[:16]
  meshes[key]={'vertices':base64.b64encode(data).decode(),'faces':base64.b64encode(indices).decode()}
  piece=record('Enamel '+col,Vector((0,0,0)));piece.update(mesh=key,color=col)
  node['children'].append(piece)
 return node
models={n:export(o,True)for n,o in roots.items()}
(base/'Island/HarbourLine.json').write_text(json.dumps(dict(models=models,meshes=meshes),separators=(',',':')))
print('EXPORTED',len(models),len(meshes))
# A separate studio display in the editable file.
placements={'harbourEngine':(-3.14,.3,0),'harbourCoach':(-3.39,-.45,0),'bayStation':(.83,.85,0),'blueSpruce':(-2.16,.92,0),'orchard':(1.69,.65,0),'shoreBoat':(3.2,-.6,0),'Sunny':(-1.38,-.18,0),'Poppy':(-.60,-.20,0),'Sky':(.155,-.22,0),'schoolBus':(1.275,-.32,0)}
for name,pose in placements.items():roots[name].location=pose
roots['schoolBus'].rotation_euler.z=-.39
group=bpy.data.collections.new('Presentation');scene.collection.children.link(group)
box(None,'92d9db',(0,0,-.094),(100,100,.185))
def aim(o):o.rotation_euler=(Vector((.106,0,.47))-o.location).to_track_quat('-Z','Y').to_euler()
for pos,watts,size in [((-2,-3,5),360,4),((3,3,4),312,3)]:
 lamp=bpy.data.lights.new('Softbox','AREA');lamp.energy=watts;lamp.size=size;aim(obj('Studio',None,lamp,pos))
cam=obj('Camera',None,bpy.data.cameras.new('Camera'),(1.74,-9,3.31));cam.data.type='ORTHO';cam.data.ortho_scale=4.79;aim(cam);scene.camera=cam
for area in bpy.context.screen.areas:
 if area.type=='VIEW_3D':
  sp=area.spaces.active;sp.region_3d.view_perspective='CAMERA';sp.overlay.show_overlays=False;sp.shading.color_type='MATERIAL';sp.shading.show_cavity=True
# An editable 2-second loop for inspecting the rig. The app drives the neutral joints itself.
scene.frame_start=1;scene.frame_end=49;scene.render.fps=24
for i,name in enumerate(['Sunny','Poppy','Sky']):
 actor=roots[name]
 for f in range(1,50,3):
  t=(f-1)*2*pi/48+i*.63
  actor.location.z=.092*max(0,sin(t*2))**2
  actor.keyframe_insert('location',frame=f)
  for joint in actor.children_recursive:
   if joint.name.startswith('Wave'):
    side=1 if joint.location.x>0 else -1
    joint.rotation_euler.y=-side*(1.82+.49*sin(t*3)) if side==1 else -side*(.32+.27*sin(t*2))
   elif joint.name.startswith('Face'):
    joint.rotation_euler.z=.21*sin(t);joint.rotation_euler.y=.124*cos(t*2)
   elif joint.name.startswith('Step'):
    joint.rotation_euler.x=.28*sin(t*2)*(1 if joint.location.x>0 else -1)
   else:continue
   joint.keyframe_insert('rotation_euler',frame=f)
for part in roots['schoolBus'].children:
 if part.name.startswith('Suspension'):
  for f in range(1,50,3):
   part.location.z=.137+.012*sin((f-1)*pi/6)
   part.keyframe_insert('location',frame=f)
scene.frame_set(5)
bpy.ops.wm.save_as_mainfile(filepath=str(base/'Blender/09_HarbourLine.blend'),compress=True)
if '--' in sys.argv:
 scene.render.filepath=str(Path(sys.argv[sys.argv.index('--')+1]).resolve())
 bpy.ops.render.render(write_still=True)
