"""Blender -b --factory-startup -P Tests/inspect_moving_meshes.py after workshop_probe.sh.
Compare moving rigid groups against trim on other groups. A part's own substrate
and intentional internal mounts are not free clearance surfaces.
"""
import json,base64
from pathlib import Path
from mathutils.bvhtree import BVHTree
import numpy as np

root=Path(__file__).resolve().parents[1]
run=root/'work/inspection'
def batch(items):
    xyz=[];tri=[];n=0
    for node in items:
        raw=doc['meshes'][node['mesh']]
        v=np.frombuffer(base64.b64decode(raw['vertices']),'<f4').reshape(-1,6)[:,:3]
        xyz.append(v+node['p'])
        tri.append(np.frombuffer(base64.b64decode(raw['faces']),'<u2').reshape(-1,3).astype(np.int32)+n)
        n+=len(v)
    v=np.vstack(xyz);f=np.vstack(tri).tolist()
    return v,f,v.min(0),v.max(0)
def collect(node):
    original=[];finish=[]
    for child in node['children']:
        if 'mesh' in child:
            (finish if child['name'].startswith('WorkshopFinish ') else original).append(child)
        else:collect(child)
    if original:rig[node['name']]=batch(original)
    if finish:details[node['name']]=batch(finish)
def tree(v,f):
    return BVHTree.FromPolygons(v.tolist(),f,all_triangles=True,epsilon=0)
def transform(data):
    m=np.eye(4)
    m[:3,:]=np.asarray(data).reshape(4,3).T
    return m
report=[]
for i in range(31):
    tag='Classic' if i==30 else 'Forge'+str(i)
    doc=json.loads((root/'Island'/(tag+'.json')).read_text())
    poses=json.loads((run/f'poses_{i}.json').read_text())
    assert len(poses)==66
    rig={};details={};contacts={};tested=set();cache={}
    collect(doc['models'][tag])
    assert details and all(tag in pose for pose in poses)
    for j,pose in enumerate(poses):
        m={key:transform(a) for key,a in pose.items()}
        for a,(vertices,faces,_,_) in details.items():
            if a not in m:continue
            for b,(v,f,low,high) in rig.items():
                if b==a or b not in m:continue
                relative=np.linalg.solve(m[b],m[a])
                key=(a,b,tuple(relative.round(4).flatten()))
                if key not in cache:
                    transformed=vertices.dot(relative[:3,:3].T)+relative[:3,3]
                    overlap=0
                    if (transformed.min(0)<=high).all() and (transformed.max(0)>=low).all():
                        if b not in tested:
                            cache[b]=tree(v,f)
                            tested.add(b)
                        other=tree(transformed,faces)
                        overlap=len(cache[b].overlap(other))
                    cache[key]=overlap
                count=cache[key]
                if count:
                    k=a+' / '+b
                    contacts[k]=max(contacts.get(k,0),count)
    print(tag,len(poses),len(cache)-len(tested),contacts,flush=True)
    report.append(dict(model=i,poses=len(poses),pairs=len(cache)-len(tested),contacts=contacts))
(run/'clearances.json').write_text(json.dumps(report,ensure_ascii=False,indent=1))
assert all(r["pairs"]>0 and not r["contacts"] for r in report), "Check mesh clearance report"
