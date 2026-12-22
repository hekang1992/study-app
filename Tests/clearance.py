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

# New fleet. Circular envelopes cover every angle between frames. Sliding
# assemblies are measured against the actual poses sampled from WorkshopAction.
def radius(points, axes):
    return np.hypot(points[:,axes[0]],points[:,axes[1]]).max()

for kit in range(20,30):
    p,o=asset(kit)
    frames=samples[samples[:,0]==kit]
    assert len(frames)>900 and np.isfinite(frames).all()
    assert frames[0,1]==0 and frames[-1,1]==1
    for v in (0,1):
        a,b,c,d=[f'S{i}{v}' for i in range(4)]
        if kit<=24:
            for key in (a,b):
                gap(f'{kit} wheel / road',0,o[key][1]-radius(p[key],(0,1)))
        if kit==20:
            gap('drum / chassis',0,o[b][0]-radius(p[b],(0,1))-p['底盘'][:,0].max())
        if kit==21:
            # Exclude vertical fork backrest. The box base rides on the two tines.
            fork=p[c][p[c][:,0]>9]
            for u in (0,1):
                k=f'S3{u}'
                gap('crate / forks',0,o[k][1]+p[k][:,1].min()-o[c][1]-fork[:,1].max())
                gap('crate / mast',0,o[k][0]+p[k][:,0].min()-p['门架'][:,0].max())
            for row in frames:
                gap('fork / road',row[1],row[2]+o[c][1]+p[c][:,1].min())
        if kit==22:
            brushes=[key for key in p if key.startswith('Broom')]
            assert len(brushes)==4
            for k in brushes:
                r=radius(p[k],(0,2))
                gap('opposite brushes',0,2*(abs(o[k][2])-r))
                gap('brush / front tire',0,o[d][0]-r-o[b][0]-radius(p[b],(0,1)))
        if kit==23:
            gap('lift basket / cab',0,o['驾驶室'][0]+p['驾驶室'][:,0].min()-o[d][0]-p[d][:,0].max())
            for row in frames:
                gap('lift basket / pillar',row[1],o[d][1]+row[2]+p[d][:,1].min()-p['升降柱'][:,1].max())
        if kit==24:
            gap('drill / road',0,o[d][1]-radius(p[d],(1,2)))
            shafts=[key for key in p if key.startswith('Slide')]
            assert len(shafts)==2
            for key in shafts:
                ends=np.array([p[key][:,0].min(),p[key][:,0].max()])
                for row in frames:
                    _,t,stroke,scale,offset=row[:5]
                    left,right=ends*scale+offset+o[c][0]
                    assert abs(left-111)<1e-4 and abs(right-o[d][0]-stroke)<1e-4,(t,left,right)
                    gap('shaft / rotating head',t,o[d][0]+stroke+p[d][:,0].min()-right)
        if kit==25:
            gap('burner / balloon',0,o[b][1]+p[b][:,1].min()-o['Fire'][1]-.97*p['Fire'][:,1].max())
        if kit==26:
            # Each fin lies entirely above or below the shaft. Use opposing
            # sloped planes so the central hub does not inflate the blade span.
            forward=(p[a][:,0]+.15*np.hypot(p[a][:,1],p[a][:,2])).max()+o[a][0]
            for u in (0,1):
                k=f'S1{u}'
                aft=(p[k][:,0]+.15*abs(p[k][:,1])).min()+o[k][0]
                gap('tail prop / fins',0,(aft-forward)/np.hypot(1,.15))
        if kit==27:
            for i in range(4):
                k=f'S{i}{v}'
                for j in range(i):
                    for u in (0,1):
                        q=f'S{j}{u}'
                        gap('adjacent rotors',0,np.linalg.norm(o[k]-o[q])-radius(p[k],(0,2))-radius(p[q],(0,2)))
        if kit==28:
            for u in (0,1):
                k=f'S0{u}'
                gap('main boom / roof',0,o[b][1]+p[b][:,1].min()-o[k][1]-p[k][:,1].max())
            for row in frames:
                angle=row[6]
                gap('sail / jib',row[1],(p[c]@rotation(-.65*angle,1))[:,0].min()-(p[b]@rotation(angle,1))[:,0].max())
        if kit==29:
            guard=p['风扇护圈']
            rim=guard[guard[:,0]<-119]
            inner=np.hypot(rim[:,1]-o[a][1],rim[:,2]).min()
            gap('fan / shroud',0,inner-radius(p[a],(1,2)))
            gap('fan / deck',0,o[a][1]-radius(p[a],(1,2))-p['甲板'][:,1].max())
print('Checked',sum(samples[:,0]>=20),'new fleet poses with telescoping shaft anchored at both ends')
for label,(d,t) in minima.items():
    print(f'{label:30} {d:8.3f} at {t:.4f}')
assert all(d>=-0.0001 for d,_ in minima.values()),'Hard clearance violation'
print('PASS 120 Hz exported mesh separation, both tools, wings, propellers and wheels')
