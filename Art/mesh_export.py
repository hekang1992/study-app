import bpy,struct,base64,hashlib
meshes={}
models={}
def b64(data):return base64.b64encode(data).decode('ascii')
def rounded(v):return [round(float(x),6) for x in v]
def vec(a):return rounded((a.x,a.z,-a.y))
def visit(node,root=False):
 if node.name.startswith('Cotton steam'):return None
 p,q,s=node.matrix_local.decompose()
 item=dict(name=node.name,p=vec(p),q=rounded([q.x,q.z,-q.y,q.w]),s=rounded([s.x,s.z,s.y]),children=[])
 if root:item.update(p=[0,0,0],q=[0,0,0,1],s=[1,1,1])
 if node.type=='MESH':
  obj=node.evaluated_get(bpy.context.evaluated_depsgraph_get())
  data=obj.to_mesh()
  data.calc_loop_triangles()
  verts=bytearray();ids=bytearray()
  for v in data.vertices:verts.extend(struct.pack('<6f',*vec(v.co),*vec(v.normal)))
  for t in data.loop_triangles:ids.extend(struct.pack('<3H',*t.vertices))
  ident=hashlib.sha256(verts+ids).hexdigest()[:12]
  meshes[ident]=dict(vertices=b64(verts),faces=b64(ids))
  item['mesh']=ident
  item['color']=node.data.materials[0].name.split(' ')[-1][:6]
  obj.to_mesh_clear()
 for kid in node.children:
  val=visit(kid)
  if val:item['children'].append(val)
 return item
