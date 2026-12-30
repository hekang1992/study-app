# Common toy-scale modelling primitives for the island and harbour.
import bpy,bmesh
from mathutils import Matrix
from math import sin, cos, pi

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0
scene = bpy.context.scene
palette, roots = {}, {}
cream, milk, ink, sky = 'fff1cc','fffaf1','234467','55c5de'
honey, wood, red, leaf = 'ffb633','a85129','e84336','23895d'

def start(name, x, y):
    global group, parent
    group = bpy.data.collections.new(name)
    scene.collection.children.link(group)
    parent = bpy.data.objects.new(name, None)
    group.objects.link(parent)
    parent.location = (x, y, 0)
    roots[name] = parent

def part(name, color, pos, bm, angles=(0,0,0), edge=0):
    if edge:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=edge, segments=3, profile=.5, affect='EDGES')
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    for f in mesh.polygons: f.use_smooth = True
    if color not in palette:
        mat = bpy.data.materials.new('Glaze ' + color)
        mat.diffuse_color = [pow(int(color[i:i+2],16)/255,2.2) for i in (0,2,4)] + [1]
        mat.roughness = .39
        palette[color] = mat
    mesh.materials.append(palette[color])
    node = bpy.data.objects.new(name,mesh)
    group.objects.link(node)
    node.parent = parent
    node.location = pos
    node.rotation_euler = angles

def box(name,c,p,size,r=.025,a=(0,0,0)):
    bm=bmesh.new()
    bmesh.ops.create_cube(bm,size=1,matrix=Matrix.Diagonal((*size,1)))
    part(name,c,p,bm,a,min(r,min(size)*.45))

def ball(name,c,p,size,a=(0,0,0)):
    bm=bmesh.new()
    u,v=(10,6) if parent.name=='daisyPatch' else (16,10)
    bmesh.ops.create_uvsphere(bm,u_segments=u,v_segments=v,radius=1,matrix=Matrix.Diagonal((*size,1)))
    part(name,c,p,bm,a)

def roundel(name,c,p,r,h,a=(0,0,0)):
    bm=bmesh.new()
    bmesh.ops.create_cone(bm,cap_ends=True,segments=28,radius1=r,radius2=r,depth=h)
    part(name,c,p,bm,a,min(h*.3,r*.19,.035))

def turned(name,c,p,profile,detail=32,warp=None):
    bm=bmesh.new()
    rings=[]
    for r,h in profile:
        ring=[]
        for i in range(detail):
            t=i*2*pi/detail
            radius,z=warp(t,r,h) if warp else (r,h)
            ring.append(bm.verts.new((radius*cos(t),radius*sin(t),z)))
        if rings:
            prev=rings[-1]
            for i in range(detail):
                bm.faces.new((prev[i-1],prev[i],ring[i],ring[i-1]))
        rings.append(ring)
    for ring in (rings[0],rings[-1]): bm.faces.new(ring)
    part(name,c,p,bm)
