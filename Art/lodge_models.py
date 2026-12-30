"""Run with Blender --background --python Art/lodge_models.py.
The lodge and two hatchlings are native SceneKit meshes, in right/up/forward coordinates.
"""
from pathlib import Path
import sys,json
from math import cos,sin,pi
sys.path.insert(0,str(Path(__file__).resolve().parent))
import workshop_core as core
from workshop_core import bpy, bmesh, pt, scene, Vector, obj, joint, root, paint, base
def o(p,c,x,y,z,w,h,d,r=0,pitch=0,n=24):
    return core.ball(p,c,pt(x,y,z),(w,d,h),(pitch,-r,0),seg=n)
def b(p,c,x,y,z,w,h,d,bevel=.025,r=0):
    return core.box(p,c,pt(x,y,z),(w,d,h),bevel,(0,-r,0))
def tube(p,c,rings,name='Contour',sides=26):
    # Sections are centre, lateral radius and vertical radius.
    vs=[];fs=[]
    for i,(x,y,z,rx,ry) in enumerate(rings):
        for j in range(sides):
            a=2*pi*j/sides
            vs.append(pt(x+cos(a)*rx,y+sin(a)*ry,z))
            if i:
                k=i*sides+j;v=i*sides+(j+1)%sides
                fs.append((k-sides,v-sides,v,k))
    fs.extend([tuple(range(sides)),tuple(range(len(vs)-sides,len(vs)))])
    data=bpy.data.meshes.new(name)
    data.from_pydata(vs,[],fs)
    data.materials.append(paint(c))
    bm=bmesh.new();bm.from_mesh(data)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    bm.to_mesh(data);bm.free()
    for f in data.polygons:f.use_smooth=True
    data.update()
    return obj(name,p,data)
def barn():
    a=root('Lodge')
    b(a,'df9a53',0,.058,0,2.20,.115,1.30,.05)
    b(a,'d44f2d',0,.515,0,1.98,.86,1.035,.048)
    for i in range(12):b(a,'fa693c',-.917+.167*i,.535,.52,.157,.819,.041,.012)
    for s in [-1,1]:
        b(a,cream,s*.954,.522,.537,.092,.835,.09)
        b(a,'158979',s*.213,.449,.604,.412,.69,.117,.035)
        for r in [-1,1]:b(a,cream,s*.214,.442,.677,.05,.638,.041,.015,r*.53)
        b(a,cream,s*.465,.472,.618,.066,.766,.074)
        b(a,'a44722',s*.701,.514,.565,.355,.418,.093)
        b(a,'8feaff',s*.701,.514,.628,.285,.354,.051)
        b(a,cream,s*.701,.514,.66,.033,.363,.025)
        b(a,cream,s*.701,.516,.66,.30,.035,.026)
        b(a,cream,s*.701,.315,.685,.369,.053,.131)
        b(a,'bc3326',s*.53,1.121,0,1.242,.133,1.39,.06,-s*.40)
        for j in range(8):b(a,'f45023',s*.54,1.188,-.60+.173*j,1.21,.122,.183,.052,-s*.4)
        b(a,cream,s*.538,1.142,.709,1.21,.106,.103,.043,-s*.40)
        for j in range(3):o(a,['78ce45','34a257','a2db39'][j],s*(.82+.103*j),.165,.69-j*.113,.17,.181+.034*j,.162)
        o(a,'ffc61e',s*.93,.25,.831,.061,.061,.061)
    b(a,cream,0,.846,.566,1.16,.112,.17)
    b(a,'fe953c',0,1.406,0,.216,.126,1.536,.058)
    for i in range(6):b(a,'e04d2e',0,.889+.071*i,.473,1.74-i*.27,.131,.32)
    core.cyl(a,'b94420',pt(0,1.098,.74),.329,.104,axis='y')
    core.cyl(a,'ffc228',pt(0,1.098,.8),.293,.098,axis='y')
    o(a,cream,0,1.033,.864,.14,.112,.047)
    for s in [-1,1]:
        o(a,cream,s*.065,1.237,.865,.052,.07,.031)
        o(a,cream,s*.17,1.153,.865,.045,.058,.031,-s*.55)
    return a

# Rounded lake-blue hatchling. Continuous section curves define the face,
# the jawline, the belly inlay, and the silhouette of each hind leg.
cream='fff1c2'
def curve(keys,t):
    u=min(len(keys)-1,max(0,t))
    i=min(int(u),len(keys)-2)
    t=u-i
    return tuple(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3)
                 for a,b,c,d in zip(keys[max(0,i-1)],keys[i],keys[i+1],keys[min(i+2,len(keys)-1)]))
def skin(p,c,at,rows,cols,label,closed=True):
    verts=[];faces=[]
    for i in range(rows+1):
        for j in range(cols):
            verts.append(pt(*at(i/rows,j/(cols if closed else cols-1))))
            if i and (closed or j<cols-1):
                a=i*cols+j;b=i*cols+(j+1)%cols
                faces.append((a-cols,b-cols,b,a))
    if closed:faces.extend([tuple(range(cols)),tuple(range(rows*cols,rows*cols+cols))])
    mesh=bpy.data.meshes.new(label)
    mesh.from_pydata(verts,[],faces);mesh.materials.append(paint(c))
    bm=bmesh.new();bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    if not closed:
        face=list(bm.faces)[len(bm.faces)//2]
        if face.normal.y>0: bmesh.ops.reverse_faces(bm,faces=list(bm.faces))
    bm.to_mesh(mesh);bm.free();mesh.update()
    for f in mesh.polygons:f.use_smooth=True
    return obj(label,p,mesh)
def soft(v,n=.88):
    return abs(v)**n*(1 if v>=0 else -1)
from math import sqrt
def upright(p,c,keys,label):
    def surface(u,v):
        y,z,w,d=curve(keys,u*(len(keys)-1))
        return (w*sin(2*pi*v),y,z+d*cos(2*pi*v))
    return skin(p,c,surface,32,40,label)
def stroke(p,pts,r,c):
    vs=list(map(Vector,pts))
    def at(u,v):
        n=int(round((len(vs)-1)*u))
        axis=(vs[min(n+1,len(vs)-1)]-vs[max(0,n-1)]).normalized()
        a=axis.cross(Vector((0,1,0))).normalized()
        b=axis.cross(a)
        return vs[n]+r*(cos(2*pi*v)*a+sin(2*pi*v)*b)
    skin(p,c,at,len(vs)-1,10,'Smile')
    for v in (vs[0],vs[-1]):o(p,c,*v,r,r,r,n=12)
milk='fff5cf'
sugar='fffdfa'
dark='352336'
rose='fb8384'
honey='ffb533'

def frill(head):
    # Rim and inset are two nested, continuous scalloped cushions.
    for outer in (True,False):
        def shield(u,v):
            a=2*pi*v
            r=sin(pi*u)*(1+.047*cos(10*a))
            k=1 if outer else .907
            h=.158+.392*k*r*cos(a)
            return (.489*k*r*sin(a),h,-.098-.195*h+.066*cos(pi*u)+(.0 if outer else .024))
        skin(head,milk if outer else '29b69b',shield,32,100,'Scalloped frill')
    for j in range(-3,4):
        a=j*2*pi/10
        x=.407*sin(a);h=.158+.324*cos(a)
        o(head,'ffe298',x,h,-.098-.195*h+.063,.039,.049,.022,a,pitch=-.20,n=20)
def horn(head,x,y,z,h,r,dx):
    keys=[(-.01,0,r*.83,r*.85),(.22*h,.08*h,r,r),(.62*h,.25*h,.73*r,.74*r),(.91*h,.47*h,.41*r,.42*r),(h,.55*h,.06*r,.065*r)]
    a=joint(head,'Butter horn',x,y,z)
    a.rotation_euler.y=-dx
    upright(a,milk,keys,'Round ivory horn')

def petal(parent,x,h,z,size,shade,lean):
    q=joint(parent,'Petal',x,h,z)
    q.scale=(size,)*3
    q.rotation_euler.x=lean
    # Bake the scale and rest angle into the vertices for the mobile rig.
    def section(u,v):
        y,d,w,l=curve([(-.043,0,.031,.053),(.026,0,.061,.122),(.104,0,.069,.148),
                       (.201,-.011,.054,.112),(.270,-.018,.032,.060),(.289,-.018,.004,.008)],5*u)
        return (size*w*sin(2*pi*v),size*(y*cos(lean)-(d+l*cos(2*pi*v))*sin(lean)),
                size*(y*sin(lean)+(d+l*cos(2*pi*v))*cos(lean)))
    q.scale=(1,1,1);q.rotation_euler.x=0
    skin(q,shade,section,28,28,'Petal blade')

def hatchling(tri):
    coat='57d3b1' if tri else 'ffa556'
    tint='b3f5cf' if tri else 'ffdf88'
    body=root('Sprout' if tri else 'Sunny')
    torso=joint(body,'Torso',0,.346,0)
    o(torso,coat,0,.048,-.118,.308,.284,.413,n=44)
    o(torso,milk,0,-.035,.056,.256,.208,.287,n=36)
    tail=joint(torso,'Tail root',0,.019,-.337)
    def tailpoint(u,v):
        z,y,w,h=curve([(0,0,.222,.197),(-.181,-.026,.178,.152),(-.34,-.067,.113,.107),
                       (-.512,-.035,.085,.082),(-.634,.066,.057,.061),(-.69,.121,.027,.033),(-.709,.13,.003,.006)],6*u)
        return (.132*u*u + w*sin(2*pi*v),y+h*cos(2*pi*v),z*(.74 if tri else 1))
    skin(tail,coat,tailpoint,46,32,'Curled tail')
    if not tri:
        for j,(z,h,k,a) in enumerate([(.095,.25,.73,-.18),(-.096,.306,1.04,-.15),
                (-.325,.267,.95,-.37),(-.509,.128,.80,-.72),(-.68,.039,.55,-.48),(-.836,.035,.4,-.26)]):
            petal(torso if j<3 else tail,0 if j<3 else .028*(j-2),h,z if j<3 else z+.337,k,['fa6252','ff7c56','ef5360','ff8555','ec5267','ff8155'][j],a)
        for s in [-1,1]:
            o(tail,'ffe796',.094+.039*s,.13,-.624,.028,.073,.035,-s*.67,pitch=-.47)
    for s,side in [(-1,'L'),(1,'R')]:
        for j in range(3):
            a=.269+j*.006
            o(torso,tint,s*a,.159-.028*j,-.125-.076*j,.018,.034-j*.005,.041-j*.006,n=20)
        for front in [True,False]:
            leg=joint(body,('Front' if front else 'Hind')+side,s*.175,.193,.103 if front else -.331)
            upright(leg,coat,[(-.192,.033,.04,.06),(-.181,.03,.095,.123),(-.127,.025,.123,.139),(-.026,0,.111,.12),
                             (.06,-.013,.121,.135),(.126,-.021,.083,.083),(.14,-.018,.01,.012)],'Little leg')
            for j in [-1,0,1]:
                o(leg,milk,j*.052,-.141,.144-.012*abs(j),.027,.029,.025,n=18)
    head=joint(torso,'Nod',0,.224,.257)
    # Oversized round baby face, full cheeks and a very short muzzle.
    faceScale = 1 if tri else .94
    keys=[(-.281,.023,.004,.005),(-.261,.019,.154,.144),(-.212,.001,.292,.231),
          (-.134,0,.375,.286),(-.014,0,.401,.309),(.111,-.006,.381,.296),
          (.217,-.014,.305,.233),(.294,-.021,.157,.133),(.313,-.022,.004,.006)]
    upright(head,coat,keys,'Soft face')
    if tri:
        frill(head)
        for s in [-1,1]:
            horn(head,s*.182,.188,.184,.164,.066,s*.23)
    else:
        for j in range(2):
            petal(head,0,.284-j*.03,-.01-.139*j,.36 if j==0 else .47,'ff7463',-.32)
        for s in [-1,1]:
            for j in range(2):
                o(head,milk,s*(.102+j*.055),.202-j*.022,.213-j*.005,.025,.023,.016,n=22)
    o(head,milk,0,-.099,.224,.239,.147,.136,n=40)
    if tri:horn(head,0,.025,.298,.098,.046,0)
    for s in [-1,1]:
        eye=joint(head,'Eyes',s*.161,.025,.275)
        # Small glossy dark bean eyes, two reflected highlights.
        o(eye,dark,0,0,0,.052,.069,.031,n=36)
        o(eye,'563743',0,-.027,.012,.043,.038,.019,n=28)
        o(eye,'241a2a',0,.008,.015,.043,.05,.021,n=28)
        o(eye,sugar,-.015,.027,.035,.016,.018,.008,n=20)
        o(eye,'ffe9bf',.015,-.026,.031,.008,.008,.005,n=16)
        blush=o(head,rose,s*.249,-.06,.234,.052,.026,.016,n=30)
        blush.rotation_euler.z=s*.60
        for j in [-1,1]:
            o(head,'ffd0b9',s*.249+.011*j,-.06,.248-s*.007*j,.004,.009,.004,-.31,n=12)
        o(head,'89503f',s*.051,-.059,.354,.011,.013,.006,-s*.43,n=20)
    # Tiny curved smiling mouth, no exposed teeth.
    pts=[]
    for j in range(27):
        t=2*j/26-1
        y=-.153+.031*t*t
        x=.070*t
        z=.225+.136*sqrt(1-(x/.239)**2-((y+.099)/.147)**2)
        pts.append((x,y,z))
    stroke(head,pts,.007,dark)
    return body
house=barn()
first=hatchling(True)
second=hatchling(False)
bpy.context.view_layer.update()
models={p.name:core.export(p,True) for p in [house,first,second]}
(base/'Island'/'LodgeModels.json').write_text(json.dumps(dict(meshes=core.meshes,models=models),separators=(',',':')))
house.location.x=4
first.location.x=-.94;second.location.x=.89
first.rotation_euler.z=.38;second.rotation_euler.z=-.89
core.root('Lighting')
for loc,pow in [((-3,-4,5),2.8),((2,3,4),2.2),((3,-3,1),1.3)]:
    data=bpy.data.lights.new('Key','SUN');data.energy=pow;data.angle=.55
    a=obj('Light',None,data,loc);a.rotation_euler=(-Vector(loc)).to_track_quat('-Z','Y').to_euler()
cam=obj('Camera',None,bpy.data.cameras.new('Camera'),(0,-7,2.28))
cam.data.type='ORTHO';cam.data.ortho_scale=3.98
cam.rotation_euler=(Vector((0,0,.548))-cam.location).to_track_quat('-Z','Y').to_euler()
scene.camera=cam
scene.render.resolution_x=1632;scene.render.resolution_y=652
scene.render.film_transparent=True;scene.cycles.samples=14;scene.cycles.use_denoising=False
# This process is factory-started. Do not save device preferences to disk.
prefs=bpy.context.preferences.addons['cycles'].preferences
prefs.compute_device_type='METAL'
prefs.refresh_devices()
for device in prefs.devices:
    device.use=device.type=='METAL'
    print('Cycles',device.name, device.type,device.use)
scene.cycles.device='GPU' if any(d.type=='METAL' for d in prefs.devices) else 'CPU'
scene.render.filepath=str(base/'work'/'Pair.png')
(base/'work').mkdir(exist_ok=True)
bpy.ops.wm.save_as_mainfile(filepath=str(base/'Blender/21_Lodge.blend'),compress=True)
bpy.ops.render.render(write_still=True)


first.rotation_euler.z=-.88;second.rotation_euler.z=.32
scene.render.filepath=str(base/'work'/'Other.png')
bpy.ops.render.render(write_still=True)
