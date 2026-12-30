"""Final offline pass between Blender export and bake_contact.py.
Split curved silhouette edges only on scenery and characters. For matching
assembly and loose assets, never alter the coordinates of a socket or vertex.
"""
from pathlib import Path
import json, base64, hashlib
import numpy as np

project=Path(__file__).resolve().parents[1]
app=project/'Island'
out=project/'work/meadow'
out.mkdir(parents=True,exist_ok=True)
revision="polish-1"
cache={}

def unit(x):
    return x/np.maximum(1e-16,np.linalg.norm(x,axis=1,keepdims=True))

def polish(data,curved):
    raw=base64.b64decode(data['vertices'])
    face=base64.b64decode(data['faces'])
    v=np.frombuffer(raw,'<f4').reshape(-1,6).astype(float)
    f=np.frombuffer(face,'<u2').reshape(-1,3).astype(int)
    xyz=v[:,:3]
    normals=unit(v[:,3:])
    a,b,c=xyz[f].transpose(1,0,2)
    cross=np.cross(b-a,c-a)
    area=np.linalg.norm(cross,axis=1)
    direction=unit(cross)
    # Large flat faces should stay flat all the way to the rounded rim.
    # Angle weighting makes the result independent of cap triangulation.
    accum=np.zeros_like(normals)
    for j in range(3):
        l,m,n=xyz[np.roll(f,-j,axis=1)].transpose(1,0,2)
        angle=np.arctan2(area,((m-l)*(n-l)).sum(axis=1))
        np.add.at(accum,f[:,j],direction*(angle*area**.36)[:,None])
    weighted=unit(accum)
    agree=(weighted*normals).sum(axis=1)
    amount=np.where(agree>.72,np.clip((1-agree)*20,.09,.74),0)[:,None]
    v[:,3:]=unit(normals+(weighted-normals)*amount)
    if curved:
        # One midpoint per undirected edge. Both incident triangles see it.
        edges,inverse=np.unique(np.sort(f[:,[[0,1],[1,2],[2,0]]].reshape(-1,2),axis=1),
                                 axis=0,return_inverse=True)
        x,y=xyz[edges].transpose(1,0,2)
        u,w=normals[edges].transpose(1,0,2)
        chord=y-x
        length=np.linalg.norm(chord,axis=1)
        dot=(u*w).sum(1)
        along=unit(chord)
        cross_u=(along*u).sum(1)
        cross_w=(along*w).sum(1)
        ok=(dot>.79)&(dot<.969)&(cross_u<-.04)&(cross_w>.04)&(abs(cross_u+cross_w)<.065)
        # Lock rims, planar fans, long diagonals and potential boundary seams.
        ok &= (np.bincount(inverse.ravel())==2)&(length>1e-6)
        indices=np.flatnonzero(ok)
        if len(indices)>65534-len(v):indices=indices[:65534-len(v)]
        if len(indices):
            mid=(x+y)/2
            shift=(w*cross_w[:,None]-u*cross_u[:,None])*length[:,None]/8
            high=np.clip(mid+shift,xyz.min(0),xyz.max(0))
            new=np.column_stack((high,unit(v[edges[:,0],3:]+v[edges[:,1],3:])))[indices]
            mapping=np.full(len(edges),-1)
            mapping[indices]=len(v)+np.arange(len(new))
            sub=mapping[inverse.reshape(-1,3)]
            output=[]
            for (a,b,c),(x,y,z) in zip(f,sub):
                if x>=0 and y>=0 and z>=0:
                    output.extend(((a,x,z),(x,b,y),(z,y,c),(x,y,z)))
                elif x<0 and y<0 and z<0:output.append((a,b,c))
                else:
                    if (x<0 and y>=0) or (z>=0 and x>=0):
                        a,b,c,x,y,z=b,c,a,y,z,x
                    if x<0:
                        a,b,c,x,y,z=c,a,b,z,x,y
                    if x>=0 and z>=0:
                        a,b,c,x,y,z=c,a,b,z,x,y
                    assert x>=0 and z<0
                    output.append((a,x,c))
                    if y>=0:output.extend(((x,b,y),(x,y,c)))
                    else:output.append((x,b,c))
            trial=np.vstack((v,new))
            tris=np.asarray(output)
            pts=trial.astype('<f4')[tris,:3]
            normals2=np.cross(pts[:,1]-pts[:,0],pts[:,2]-pts[:,0])
            counts=(sub>=0).sum(1)+1
            # Preserve the original topology when a cap or a thin bevel folds over.
            if np.all((normals2*np.repeat(cross,counts,axis=0)).sum(1)>0):
                v,f=trial,tris
    pos=v.astype('<f4')[f,:3]
    cross=np.cross(pos[:,1]-pos[:,0],pos[:,2]-pos[:,0])
    assert np.all(np.linalg.norm(cross,axis=1)>0)
    assert np.isfinite(v).all() and len(v)<65536 and f.min()>=0 and f.max()<len(v)
    vb=v.astype('<f4').tobytes()
    fb=f.astype('<u2').tobytes()
    key=hashlib.sha256(vb+fb).hexdigest()[:16]
    return key,dict(vertices=base64.b64encode(vb).decode(),faces=base64.b64encode(fb).decode())

def run():
    ledger=[]
    for file in sorted(app.glob('*.json')):
        doc=json.loads(file.read_text())
        if not isinstance(doc,dict) or 'meshes' not in doc:continue
        curved=file.stem in ('AtlasLandmarks','HarbourLine','ToyMeshes','DockModels','Meadow')
        if doc.get('surfacePass')==revision:continue
        old=doc['meshes']
        result={}; mapping={}
        for key,data in old.items():
            if (key,curved) not in cache:cache[key,curved]=polish(data,curved)
            ident,value=cache[key,curved]
            mapping[key]=ident
            result[ident]=value
        def fix(n):
            n0=n1=0
            if 'mesh' in n:
                n0=len(base64.b64decode(old[n['mesh']]['faces']))//6
                n['mesh']=mapping[n['mesh']]
                n1=len(base64.b64decode(result[n['mesh']]['faces']))//6
            for child in n['children']:
                a,b=fix(child)
                n0+=a;n1+=b
            return n0,n1
        for title,node in doc['models'].items():
            a,b=fix(node)
            ledger.append([file.stem,title,a,b])
        doc.update(meshes=result,surfacePass=revision)
        file.write_text(json.dumps(doc,ensure_ascii=False,separators=(',',':')))
        print(file.stem,len(old),len(result),flush=True)
    if ledger:(out/'models.json').write_text(json.dumps(ledger,ensure_ascii=False))
if __name__=='__main__':run()
