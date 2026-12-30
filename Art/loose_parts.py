"""Run in Blender with Blender/10_Foundry.blend open. Reuse all original meshes."""
import bpy,sys,json,struct,hashlib,base64,re,math
from pathlib import Path
from mathutils import Vector, Matrix
from math import pi
root=Path(__file__).resolve().parents[1]
out=root/'Island'
cards=json.loads((out/'Workshop.json').read_text())
scene=bpy.context.scene
models=[bpy.data.objects['Forge%d'%n] for n in range(20)]+[bpy.data.objects['Classic']]
for m in models:
 m.location=(0,0,0);m.rotation_euler=(0,0,0)
bpy.context.view_layer.update()
def group(n,o,x,y,z):
 if 'assembly' in o:return o['assembly'],True
 p=o.parent;parents=[]
 while p!=models[n]:
  parents.append(p.name.split('.')[0]);p=p.parent
 for k in parents:
  if re.fullmatch('S[0-3][01]',k):
   slot=int(k[1]);v=int(k[2])
   title=cards[n]['parts'][slot*2+v]['name']
   if n<5 and slot<2:title+=('外侧' if z>0 else '内侧')
   return title, v==0
 if n==20:
  k=parents[-1];prefix='前' if k.startswith('Front') else '后'
  if k=='Chassis':return ('底盘' if y<75 else '驾驶室',True)
  if k in ('Belt','Gear','Motor'):return ({'Belt':'皮带','Gear':'齿轮','Motor':'马达'}[k],k!='Gear')
  return prefix+('风扇' if 'Fan' in k else '轮胎' if 'Tire' in k else '车轮'),k.endswith('Wheel')
 label=classify(n,parents,x,y,z)
 return label,True
def classify(n,a,x,y,z):
 if n<=4:
  for key,name in [('Stick','小臂'),('Boom','大臂'),('Crane','吊臂')]:
   if key in a:return name
  if y<54 and abs(x)>114:return '前保险杠' if x>0 else '后保险杠'
  if y<=69 and abs(x)<122:return '底盘'
  if abs(x-(-54 if n in [0,1,3] else 81))<50 and y>69:return '车顶' if y>=140 else '驾驶室'
  if n==4 and x< -113:return '出料架'
  return ['臂座','吊座','车斗支座','发动机','筒座'][n]
 if n==5:
  if 'GearLeg' in a or y<69 and x>50:return '前起落架'
  if 'RearStrut' in a:return '尾轮'
  if x>76:return '机头'
  if x< -75:return '尾舱'
  if y>114:return '驾驶舱'
  return '舷窗' if abs(z)>19 else '机身'
 if n==6:return '尾梁' if x< -50 else '驾驶舱' if x>45 else '主轴' if y>140 else '机身'
 if n==7:return '舷窗' if z>20 else '连接环' if y<70 else '火箭舱'
 if n==8:return '顶舱' if y>128 else '舷窗' if z>23 else '尾轴' if x< -96 else '艇身'
 if n==9:return '甲板' if 84<y<100 else '船身' if y<84 else '顶棚' if y>130 else '船舱'
 if n in [10,11,13]:
  if 'Head' in a:return '头部'
  if 'Boot' in a:return '左脚' if x<0 else '右脚'
  return '背甲' if y>119 else '躯干'
 if n==12:return ('左足' if z>0 else '右足') if 'Bug foot' in a else '头部' if x>47 else '虫身'
 if n==14:return ('左眼' if x<0 else '右眼') if y>115 else '蟹身'
 if n==15:return '塔帽' if y>135 else '彩带' if y>100 else '塔身'
 if n==16:return '轮架' if 'Rim' in a else '底座' if y<24 else '支柱'
 if n in [17,18]:return '转盘' if y<31 else '彩棚' if y>120 else '中心柱'
 return '底盘' if y<25 else '塔尖' if y>170 else '平台' if y>135 else '塔身'
def vec(a):return [round(v,4) for v in (a.x,a.z,-a.y)]
# Asset order is part of the saved-build format. Do not derive it from
# Blender object creation order when a cab or a lamp is remodelled.
existing=json.loads((out/'ModuleList.json').read_text())
items=[];pieces=[]
for n,m in enumerate(models):
 groups={}
 for ob in m.children_recursive:
  if ob.type!='MESH':continue
  x,y,z=vec(ob.matrix_world.translation)
  groups.setdefault(group(n,ob,x,y,z),[]).append(ob)
 meshes={};chunks={}
 order=[(part['title'],part['original']) for part in existing if part['kit']==n]
 assert set(order)==set(groups), (n,set(order)^set(groups))
 for label,on in order:
  objects=groups[label,on]
  tag='brick%d'%len(items)
  pts=[o.matrix_world@v.co for o in objects for v in o.data.vertices]
  lo=Vector([min(a[j] for a in pts) for j in range(3)])
  hi=Vector([max(a[j] for a in pts) for j in range(3)])
  center=(hi+lo)*.5
  dims=vec(hi-lo)
  # Preserve old assembly anchors even when the shell becomes asymmetric.
  previous=existing[len(items)]
  anchor=previous['origin']
  delta=[round(a-b,4) for a,b in zip(vec(center),anchor)]
  bounds=[round(abs(x)+2*abs(d),4) for x,d in zip(dims,delta)]
  items.append(dict(id=len(items),kit=n,title=label,original=on,origin=anchor,size=bounds))
  if 'priorOrigin' in previous:items[-1]['priorOrigin']=previous['priorOrigin']
  if 'legacyOrigin' in previous:items[-1]['legacyOrigin']=previous['legacyOrigin']
  if max(map(abs,delta))>=8:
   if 'legacyOrigin' in previous:items[-1]['priorOrigin']=anchor
   items[-1].update(legacyOrigin=previous.get('legacyOrigin',anchor),origin=vec(center),size=[abs(x) for x in dims])
   delta=[0,0,0]
  groupNode=bpy.data.objects.new(tag,None);scene.collection.objects.link(groupNode);pieces.append(groupNode)
  parts={}
  for ob in objects:
   mat=Matrix.Translation(-center)@ob.matrix_world
   normal=mat.to_3x3().inverted().transposed()
   color=ob.data.materials[0].name[-6:]
   data,ix=parts.setdefault(color,(bytearray(),bytearray()))
   start=len(data)//24
   for v in ob.data.vertices:data.extend(struct.pack('<6f',*vec(mat@v.co),*vec((normal@v.normal).normalized())))
   ob.data.calc_loop_triangles()
   for tri in ob.data.loop_triangles:
    ids=[i+start for i in tri.vertices]
    # Test the quantized coordinates actually delivered to SceneKit.
    a,b,c=[Vector(struct.unpack_from('<3f',data,i*24)) for i in ids]
    if (b-a).cross(c-a).length_squared>0:ix.extend(struct.pack('<3H',*ids))
   ob.parent=groupNode;ob.matrix_parent_inverse=Matrix.Identity(4);ob.matrix_basis=mat;ob.hide_render=False;ob.hide_set(False)
  def node(title):return dict(name=title,p=[0,0,0],q=[0,0,0,1],s=[1,1,1],children=[])
  chunk=node(tag);chunks[tag]=chunk
  for color,(data,ix) in parts.items():
   key=hashlib.sha256(data+ix).hexdigest()[:16]
   meshes[key]=dict(vertices=base64.b64encode(data).decode(),faces=base64.b64encode(ix).decode())
   part=node('Enamel '+color);part['p']=delta;part.update(mesh=key,color=color);chunk['children'].append(part)
 (out/f'Loose{n}.json').write_text(json.dumps(dict(meshes=meshes,models=chunks),separators=(',',':')))
(out/'ModuleList.json').write_text(json.dumps(items+[part for part in existing if part['kit']>20],ensure_ascii=False,indent=1))
print('EXPORTED',len(items),'detachable modules',flush=True)
cam=scene.camera;cam.location=(0,-6400,0);cam.rotation_euler=(pi/2,0,0)
cols=16;rows=math.ceil(len(items)/cols)
for i,g in enumerate(pieces):g.rotation_euler=(.20,0,.23)
bpy.context.view_layer.update()
for i,g in enumerate(pieces):
 pts=[o.matrix_world@Vector(v) for o in g.children for v in o.bound_box]
 x,X=min(v.x for v in pts),max(v.x for v in pts)
 z,Z=min(v.z for v in pts),max(v.z for v in pts)
 k=350/max(X-x,Z-z);g.scale=(k,)*3
 g.location=(((i%cols)-(cols-1)*.5)*400-(x+X)*k*.5,0,((rows-1)*.5-i//cols)*400-(z+Z)*k*.5)
cam.data.sensor_fit='HORIZONTAL';cam.data.ortho_scale=cols*400
scene.render.resolution_x=cols*160;scene.render.resolution_y=rows*160
scene.render.resolution_percentage=100
scene.render.film_transparent=True;scene.cycles.samples=6
scene.world.node_tree.nodes['Background'].inputs[1].default_value=.76
scene.view_settings.exposure=.3
scene.render.filepath=str(root/'work/flow/modules.png')
bpy.ops.render.render(write_still=True)
