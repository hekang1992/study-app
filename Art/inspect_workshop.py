"""Render an inspection atlas from 17_WorkshopDetails.blend in background mode."""
import bpy,math,sys
from pathlib import Path
from mathutils import Vector
scene=bpy.context.scene
out=Path(__file__).resolve().parents[1]/'work'/'inspection'
out.mkdir(parents=True,exist_ok=True)
scene.cycles.samples=4
scene.cycles.use_denoising=False
scene.render.resolution_x=2000
scene.render.resolution_y=2016
scene.render.resolution_percentage=100
toys=sorted([o for o in scene.objects if o.type=='EMPTY' and o.parent is None], key=lambda o:(-round(o.location.z/140),o.location.x))
assert len(toys)==31,len(toys)
import json
kits=json.loads((out.parents[1]/'Island/Workshop.json').read_text())
for i,name in enumerate([k['name'] for k in kits]+['经典小车']):
    bpy.data.objects[name]['cell']=[i%5,i//5]
for pose,rx,rz in [('front',0,-1.48),('back',.19,2.87),('base',-1.23,-.19)]:
    for o in toys:
        o['anchor']=tuple(o.location)
        o.rotation_euler=(rx,0,rz)
        o.scale=(1,1,1)
        o.location=(0,0,0)
    bpy.context.view_layer.update()
    for o in toys:
        pts=[c.matrix_world@Vector(v) for c in o.children_recursive if c.type=='MESH' and not c.hide_render for v in c.bound_box]
        x,X=min(v.x for v in pts),max(v.x for v in pts)
        h,H=min(v.z for v in pts),max(v.z for v in pts)
        k=min(367/(X-x),254/(H-h))
        col,row=o['cell']
        o.scale=(k,k,k)
        o.location=((col-2)*396-(x+X)*k*.5,0,(3-row)*285-(h+H)*k*.5)
    scene.render.filepath=str(out/(pose+'.png'))
    bpy.ops.render.render(write_still=True)
