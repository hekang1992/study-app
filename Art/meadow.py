"""Build the meadow cast in Blender. Axes are right, up, forward.
The local origin is on the ground between the feet. All pivots remain
independent. Only meshes sharing a material and a pivot are batched.
"""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
import workshop_core as core
from workshop_core import (root, scene, obj, joint, ball, pt, meshes, export,
                           Vector, pi, base, bpy, json, paint)
import sea_air as forms
forms.obj,forms.paint=obj,paint

ink='2d2031'
chocolate='593339'
ivory='fff2cd'
milk='fffaf0'
rose='ff8c82'
leather='a14b35'
gold='ffb223'
dark='383141'
aqua='00a7a1'
colors=['f46724','ffedc5','d78041','fffaf2','ffaba3','f79d34']
names=['MeadowFox','MeadowSheep','MeadowFawn','MeadowPanda','MeadowPig','MeadowCorgi']

def oval(p,c,x,h,z,rx,ry,rz,tilt=0,pitch=0,n=16,label='Felt'):
    return ball(p,c,pt(x,h,z),(rx,rz,ry),(pitch,-tilt,0),n=label,seg=n)

def ear(p,s,coat,lining,width,high,out):
    # Tapered triangular ears with rounded tips and a recessed inner pad.
    for pad in (0,1):
        rings=[]
        for v,r in [(0,.74),(.16,.98),(.36,1),(.60,.78),(.83,.49),(.95,.26),(1,.07)]:
            u=.1+.70*v if pad else v
            ring=[]
            for j in range(18):
                t=j*pi/9
                x=out*u+width*r*core.cos(t)*(.64 if pad else 1)
                z=(.044 if pad else 0)+r*core.sin(t)*(.012 if pad else .044)
                ring.append((s*x,high*u,z))
            rings.append(ring)
        forms.sweep(p,'Inner ear' if pad else 'Ear',rings,lining if pad else coat)

def make(i):
    coat=colors[i]
    p=root(names[i])
    body=joint(p,'Breathe',0,.245,-.065)
    oval(body,coat,0,0,0,.204,.193,.263,n=28,label='Back')
    oval(body,ivory,0,-.041,.076,.171,.155,.195,n=20)
    if i==1:
        for j in range(9):
            a=2*pi*j/9
            oval(body,coat,.146*core.cos(a),.07,.19*core.sin(a),.103,.127,.11,n=16)
    if i==3:
        oval(body,dark,0,.015,.095,.213,.168,.115,n=22)
    if i==2:
        for s in (-1,1):
            for x,h,z in [(.174,.071,.075),(.172,.084,-.061),(.195,.018,-.009),(.146,.06,-.153)]:
                oval(body,ivory,s*x,h,z,.026,.026,.03,n=12)
    tail=joint(body,'Wag',0,.027,-.218)
    if i==0:
        oval(tail,coat,0,.074,-.081,.089,.159,.087,pitch=-.59,n=22)
        oval(tail,ivory,0,.188,-.145,.066,.093,.069,pitch=-.41,n=18)
    elif i==4:
        forms.hoop(tail,rose,(0,.042,-.061),.039,.014)
    else:
        oval(tail,dark if i==3 else milk,0,.052,-.043,.063,.082,.058,pitch=-.32)
    for s in (-1,1):
        for d in (-1,1):
            leg=joint(p,('Front' if d>0 else 'Rear')+('L' if s<0 else 'R'),s*.117,.172,.066 if d>0 else -.2)
            c=dark if i==3 else chocolate if i==1 else coat
            oval(leg,c,0,-.041,0,.065,.102,.072,n=16)
            foot=[chocolate,chocolate,chocolate,dark,rose,milk][i]
            oval(leg,foot,0,-.118,.015,.072,.054,.088,n=16,label='Paw')
    # Each character has different proportions and a distinctive silhouette.
    head=joint(p,'Sniff',0,.421 if i!=2 else .47,.13)
    w=[.255,.231,.218,.268,.25,.261][i]
    face= '955749' if i==1 else coat
    oval(head,face,0,.014,0,w,.229,.203,n=32,label='Crown')
    for s in [-1,1]:
        a=joint(head,'EarL' if s<0 else 'EarR',s*w*.62,.144,-.027)
        if i in [0,5]:
            ear(a,s,coat,rose if i==5 else ivory,.09,.21 if i==0 else .19,.067)
        elif i==1:
            oval(a,face,s*.079,-.045,0,.11,.057,.057,-s*.48)
            oval(a,rose,s*.089,-.052,.044,.071,.029,.027,-s*.48)
        elif i==3:
            oval(a,dark,s*.024,.042,0,.105,.098,.074,n=20)
            oval(a,'62434a',s*.024,.042,.049,.067,.064,.033)
        elif i==4:
            oval(a,rose,s*.046,.027,.015,.077,.098,.059,-s*.72)
            oval(a,'d5555d',s*.055,.03,.054,.049,.063,.027,-s*.72)
        else:
            oval(a,coat,s*.075,.034,0,.067,.122,.057,-s*.88)
            oval(a,ivory,s*.081,.043,.036,.039,.079,.027,-s*.88)
            oval(head,chocolate,s*.093,.258,-.043,.023,.097,.024,-s*.19)
            oval(head,chocolate,s*.132,.274,-.045,.021,.057,.021,-s*.91)
        if i in [0,5]:
            oval(head,ivory,s*.107,-.067,.132,.133,.098,.069,s*.32,n=22)
        if i==3:
            oval(head,dark,s*.114,.028,.16,.078,.098,.047,-s*.53,n=20)
        eye=joint(head,'BlinkL' if s<0 else 'BlinkR',s*.111,.033,.202 if i==3 else .177)
        oval(eye,ink,0,0,0,.032,.043,.023,n=18,label='Eye')
        oval(eye,milk,-.008,.014,.019,.010,.012,.006,n=12)
        oval(head,'f97c75',s*.162,-.034,.168 if i in [0,5,3] else .145,.035,.018,.016)
    if i==1:
        for j in range(5):
            oval(head,coat,(j-2)*.074,.191-abs(2-j)*.012,.079,.086,.082,.09,n=17)
        oval(head,ivory,0,.211,-.032,.19,.094,.126,n=20)
    if i==2:
        for j in (-1,0,1):oval(head,ivory,j*.054,.14-.024*abs(j),.16,.017,.025,.011)
    if i==5:oval(head,ivory,0,.054,.181,.052,.125,.023)
    if i==4:
        oval(head,'ff7787',0,-.038,.204,.111,.079,.056,n=22)
        for s in (-1,1):oval(head,'a3374c',s*.042,-.037,.256,.016,.027,.009)
    else:
        oval(head,ivory,0,-.053,.187,.114,.088,.083,n=24,label='Muzzle')
        oval(head,ink,0,-.022,.26,.046,.031,.027,n=18,label='Nose')
        for s in (-1,1):oval(head,chocolate,s*.017,-.078,.262,.021,.006,.005,s*.36,n=12)
    collar=[aqua,'ec443e',aqua,'df3438','8354c9',aqua][i]
    oval(body,collar,0,.049,.134,.213,.061,.15,n=24)
    oval(body,gold,0,-.009,.272,.047,.049,.023)
    oval(body,leather,0,-.016,.294,.021,.006,.004)
    return p

toys=[make(i) for i in range(6)]
bpy.context.view_layer.update()
catalog={name:export(node,True) for name,node in zip(names,toys)}
app=base/'Island'
(app/'Meadow.json').write_text(json.dumps(dict(meshes=meshes,models=catalog),separators=(',',':')))
for i,node in enumerate(toys):
    node.location=((i%3-1)*1.12,0,(1-i//3)*1.03)
    node.rotation_euler.z=.35 if i%2 else -.29
core.group=bpy.data.collections.new('Light')
scene.collection.children.link(core.group)
for pos,power in [((-2,-3,4),2.8),((2,1,3),1.8)]:
    l=bpy.data.lights.new('Softbox','SUN')
    l.energy=power;l.angle=.5
    o=obj('Light',None,l,pos);o.rotation_euler=(-Vector(pos)).to_track_quat('-Z','Y').to_euler()
cam=obj('Camera',None,bpy.data.cameras.new('Camera'),(0,-8,4.2))
cam.data.type='ORTHO';cam.data.ortho_scale=3.5
cam.rotation_euler=(Vector((0,0,.9))-cam.location).to_track_quat('-Z','Y').to_euler()
scene.camera=cam
scene.render.resolution_x=1560;scene.render.resolution_y=990
scene.render.film_transparent=True;scene.cycles.samples=12;scene.cycles.use_denoising=False
scene.view_settings.exposure=.36
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        sp=area.spaces.active
        sp.region_3d.view_perspective='CAMERA';sp.overlay.show_overlays=False
        sp.shading.color_type='MATERIAL';sp.shading.show_cavity=True
bpy.ops.wm.save_as_mainfile(filepath=str(base/'Blender/18_Meadow.blend'),compress=True)
scene.render.filepath=str(base/'work/meadow/cast.png')
bpy.ops.render.render(write_still=True)
