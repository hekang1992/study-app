"""Conservative separating planes on the exported mesh vertices at 120 Hz.
Positive separation applies to entire triangles, including edges between vertices.
Run with Tests/check.sh. Rigid joints and deformable spoil are not obstacles.
"""
import base64, json
from math import cos, sin
from pathlib import Path
import numpy as np

def rotation(t, axis=2):
    return np.roll(np.array([[cos(t),sin(t),0],[-sin(t),cos(t),0],[0,0,1]]),
                   (axis-2,axis-2),axis=(0,1))

def asset(i):
    doc=json.loads(Path(f'Island/Forge{i}.json').read_text())
    parts,origins={},{}
    def read(n):
        key=n['name'].split('.')[0]
        if key in parts: key=n['name']
        assert n['q']==[0,0,0,1] and n['s']==[1,1,1]
        origins[key]=np.array(n['p'])
        groups=[]
        for c in n['children']:
            if 'mesh' not in c:
                read(c)
                continue
            mesh=doc['meshes'][c['mesh']]
            vertices=np.frombuffer(base64.b64decode(mesh['vertices']),'<f').reshape(-1,6)[:,:3]
            indices=np.frombuffer(base64.b64decode(mesh['faces']),'<H')
            groups.append(vertices[np.unique(indices)])
        if groups: parts[key]=np.vstack(groups).astype(float)
    read(doc['models'][f'Forge{i}'])
    return parts,origins

samples=np.loadtxt('work/clearance.dat')
minima={}
def gap(label,t,d):
    if label not in minima or d<minima[label][0]: minima[label]=(float(d),float(t))

p,o=asset(0)
truck=p['Forge0'][:,0].max()
for _,t,travel,x,y,curl,turn,jaw,binX,boomX,main,fore in samples[samples[:,0]==0]:
    assert o['Boom'][0]==boomX
    elbow=o['Boom']+o['Stick']@rotation(main)
    pivot=elbow+o['S30']@rotation(main+fore)
    assert np.linalg.norm(pivot-[x,y,0])<0.001
    stick=p['Stick']@rotation(main+fore)+elbow
    gap('stick / chassis top',t,stick[:,1].min()-76.5)
    for key in ['S30','S31']:
        tool=p[key]
        if key=='S31':
            jaws=[p[n]@rotation(jaw*np.sign(o[n][0]))+o[n] for n in p if n.startswith('Finger')]
            gap('closed jaws',t,jaws[1][:,0].min()-jaws[0][:,0].max())
            tool=np.vstack([tool,*jaws])
        local=tool@rotation(curl if key=='S30' else 0)+pivot
        world=local@rotation(turn,1)+[travel,0,0]
        low=world[:,1].min()
        gap(key+' / bumper',t,local[:,0].min()-truck)
        gap(key+' / ground',t,low)
        gap(key+' / bin',t,max(low-54,binX-55.5-world[:,0].max()))
        gap(key+' / fence & cones',t,min(world[:,2].min()+124,100-world[:,2].max()))
    body=p['Forge0']@rotation(turn,1)
    gap('truck / bin',t,binX-55.5-travel-body[:,0].max())
    for name in ['S00','S01','S10','S11']:
        tire=p[name]@rotation(-travel/33)+o[name]
        gap('tire / road',t,tire[:,1].min())
        tire=tire@rotation(turn,1)
        gap('tire / curbs',t,79-abs(tire[:,2]).max())

p,o=asset(5)
body=p['Forge5']
# Exclude the central shaft where it enters the spinner.
nose=body[np.hypot(body[:,1]-91,body[:,2])>10,0].max()
for key in ['S00','S01']:
    gap(key+' propeller / nose',0,o[key][0]+p[key][:,0].min()-nose)
fixed=np.vstack([p[k]+o[k] for k in ['Forge5','S10','S11','S20','S21','S30','S31']])
for _,t,travel,lift,yaw,pitch,bank,distance,wind,road,spin,_ in samples[samples[:,0]==5]:
    r=rotation(bank,0)@rotation(yaw,1)@rotation(pitch)
    for key in ['RunwayWheel','RunwayWheel.001','TailWheel']:
        tail=key=='TailWheel'
        parent='RearStrut' if tail else key.replace('RunwayWheel','GearLeg')
        wheel=p[key]@rotation(-distance/(11 if tail else 17))+o[key]+o[parent]
        gap(key+' / belly',t,body[:,1].min()-wheel[:,1].max())
        gap(key+' / runway',t,lift+(wheel@r[:,1]).min()-road)
    for key,speed in [('S00',102),('S01',78)]:
        prop=p[key]@rotation(spin*speed,0)+o[key]
        gap('prop / ground',t,lift+(prop@r[:,1]).min()-road)
    gap('wings / mast',t,(fixed@r[:,2]).min()-wind-9)
    gap('wings / lights',t,lift+(fixed@r[:,1]).min()-8)
# Rigid pivots and supports are intentionally joined. Test rotating parts against the deck.
for kit in (2,4,6):
    p,o=asset(kit)
    for _,t,tilt,spin,back,skid,pitch,y0,y1,_,_,_ in samples[samples[:,0]==kit]:
        for v in (0,1):
            k=f"S{2 if kit==6 else 3}{v}"
            if kit==2:
                gap(k+' dump bed / deck',t,(p[k]@rotation(tilt))[:,1].min()+o[k][1]-76.5)
            if kit==4:
                gap(k+' mixer / deck',t,(p[k]@rotation([spin,back][v],0))[:,1].min()+o[k][1]-76.5)
            if kit==6:
                undercarriage=(p[k]@rotation(skid)+o[k])@rotation(pitch)
                gap(k+' gear / helipad',t,undercarriage[:,1].min()+[y0,y1][v]-3)
for label,(d,t) in minima.items():
    print(f'{label:30} {d:8.3f} at {t:.4f}')
assert all(d>=-0.0001 for d,_ in minima.values()),'Hard clearance violation'
print('PASS 120 Hz exported mesh separation, both tools, wings, propellers and wheels')
