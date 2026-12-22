"""Sea and air workshop meshes. Coordinates in this file are X, height, depth.
The profile surfaces, glazing and inlays share sampled stations. Moving pieces
are built directly in their socket's local coordinates. Run workshop_blender.py.
"""
import bpy
import bmesh
from math import cos, sin, pi, copysign, hypot
from mathutils import Vector

navy = '193452'
rim = '264361'
steel = '91afc6'
white = 'fff7e0'
ice = 'c6f6f9'
glass = '227aaa'
shine = '63c5dd'
teal = '009595'
mint = '42dbc1'
red = 'ed4038'
wine = 'ad2638'
gold = 'ffb522'
amber = 'ef7821'
yellow = 'ffdd56'
blue = '268ee7'
dark = '13304a'
wood = 'af5a31'
oak = 'e79a4e'


def label(part, name):
    if name:
        part['assembly'] = name
    return part


def build(api):
    global start, slot, joint, B, C, O, bar, tyre, obj, paint, light
    for k in ['start','slot','joint','B','C','O','bar','tyre','obj','paint','light']:
        globals()[k] = api[k]
    plane()
    helicopter()
    rocket()
    submarine()
    paddleboat()


def component(parent, title, color, vertices, faces, owner=None, bevel=0):
    bm = bmesh.new()
    pts = [bm.verts.new((x,-d,h)) for x,h,d in vertices]
    for f in faces:
        bm.faces.new([pts[i] for i in f])
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    if bevel:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=3, affect='EDGES',clamp_overlap=True)
    data = bpy.data.meshes.new(title)
    bm.to_mesh(data)
    bm.free()
    data.materials.append(paint(color))
    for f in data.polygons: f.use_smooth=True
    return label(obj(title,parent,data),owner)


def interpolate(rows,steps):
    # Shape preserving Hermite interpolation. Keeps flat seams and avoids
    # overshooting the cowling or spinner at the end stations.
    slopes = [[(v-u)/(b[0]-a[0]) for u,v in zip(a,b)] for a,b in zip(rows,rows[1:])]
    tangents=[slopes[0]]
    for a,b in zip(slopes,slopes[1:]):
        tangents.append([2*u*v/(u+v) if u*v>0 else 0 for u,v in zip(a,b)])
    tangents.append(slopes[-1])
    result=[]
    for j,(a,b) in enumerate(zip(rows,rows[1:])):
        for m in range(steps):
            t=m/steps
            width=b[0]-a[0]
            result.append([u+(v-u)*t*t*(3-2*t)+width*t*(1-t)*((1-t)*p-t*q)
                for u,v,p,q in zip(a,b,tangents[j],tangents[j+1])])
    return result+[rows[-1]]


def sweep(parent, name, rings, color, owner=None):
    width=len(rings[0])
    verts=[v for ring in rings for v in ring]
    faces=[list(range(width)),list(range(len(verts)-width,len(verts)))]
    for row in range(len(rings)-1):
        for j in range(width):
            a=row*width+j
            b=row*width+(j+1)%width
            faces.append((a,b,b+width,a+width))
    return component(parent,name,color,verts,faces,owner)


def signed(u, power):
    return copysign(abs(u)**power,u)


def hull(p, name, rows, col, owner, power=1, segments=44):
    rings=[]
    for x,y,r,d in interpolate(rows,4):
        rings.append([(x,y+r*signed(sin(t),power),d*signed(cos(t),power))
                      for t in (2*pi*i/segments for i in range(segments))])
    return sweep(p,name,rings,col,owner)


def lathe(p,name,profile,col,owner=None,at=(0,0,0),axis='y',segments=40):
    def vertex(a,r,t):
        x,h,d=at
        u,v=r*cos(t),r*sin(t)
        if axis=='x':return (x+a,h+u,d+v)
        if axis=='z':return (x+u,h+v,d+a)
        return (x+u,h+a,d+v)
    return sweep(p,name,[[vertex(a,r,2*pi*j/segments) for j in range(segments)]
                         for a,r in profile],col,owner)


def hoop(p,col,center,r,w,owner=None,axis='z'):
    x,h,d=center
    verts=[]; faces=[]
    for i in range(40):
        for j in range(8):
            a=i*pi/20
            b=j*pi/4
            u,v=(r+w*cos(b))*cos(a),(r+w*cos(b))*sin(a)
            z=w*sin(b)
            verts.append((x+u,h+v,d+z) if axis=='z' else
                         (x+z,h+u,d+v) if axis=='x' else (x+u,h+z,d+v))
            n=i*8+j
            m=i*8+(j+1)%8
            faces.append((n,m,(m+8)%320,(n+8)%320))
    component(p,'Rolled lip',col,verts,faces,owner)


def profile(p,col,points,depth,half,owner=None,bevel=1):
    n=len(points)
    component(p,'Inset',col,[(x,h,depth+k*half) for k in (-1,1) for x,h in points],
              [list(range(n)),list(range(n,2*n))]+[(j,(j+1)%n,(j+1)%n+n,j+n) for j in range(n)],
              owner, bevel)


def lens(p,x,h,d,r,side,owner,brass=False):
    # Deep metal sleeve meets the hull even on the tapered sections.
    def disc(c,step,radius,length):
        label(C(p,c,x,h,side*(d+step),radius,length),owner)
    disc(navy,-4,r+2,12)
    disc(gold if brass else white,2,r,.99)
    disc(dark,3,r*.81,2)
    disc(glass,4.1,r*.68,1.25)
    hoop(p,ice if not brass else white,(x,h,side*(d+4)),r*.715,.65,owner)
    label(O(p,shine,x-r*.08,h+r*.2,side*(d+4.68),.52*r,.35*r,.68),owner)
    label(O(p,white,x-r*.20,h+r*.32,side*(d+5.34),.20*r,.095*r,.53,.5),owner)
    if r>=16:
        for i in range(8):
            a=i*pi/4
            label(C(p,navy,x+.91*r*cos(a),h+.91*r*sin(a),side*(d+2.7),1.25,1.3),owner)


def blade(p,angle,spans,axis,tint,tip):
    # Each station has a radius, sweep, half chord and half thickness.
    # The elliptical cross section twists slightly towards the root.
    rings=[]
    for radius,sweep_x,chord,thickness in interpolate(spans,3):
        ring=[]
        for j in range(14):
            u=sweep_x+chord*cos(j*pi/7)
            v=thickness*sin(j*pi/7)+.17*chord*cos(j*pi/7)
            a=radius*cos(angle)-u*sin(angle)
            b=radius*sin(angle)+u*cos(angle)
            ring.append((v,a,b) if axis=='x' else (a,v,b) if axis=='y' else (a,b,v))
        rings.append(ring)
    cut=len(rings)-4
    sweep(p,'Swept blade',rings[:cut+1],tint)
    sweep(p,'Safety tip',rings[cut:],tip)


def propeller(a,k,r,sign):
    for i in range(k):
        blade(a,2*pi*i/k+.28,[(7,0,4,2),(.42*r,1,8,3),(.70*r,4,9,2.5),
            (.85*r,6,7.8,2.3),(r,9,1.3,.8)],'x',navy if k==3 else teal,yellow)
    lathe(a,'Spinner',[(sign*x,radius) for x,radius in
        [(-8,8),(-5,14),(1,15),(8,14),(14,11),(18,6),(19,1)]],gold,axis='x')
    hoop(a,white,(sign*4,0,0),14.4,1.2,axis='x')


def wing(a,side,y,col):
    # Curved, swept planform with dihedral and painted end panels.
    rings=[]
    for d,x,chord,h,r in interpolate([(0,0,39,0,7),(47,-1,39,0,7),(108,-8,32,5,5.5),
                 (117,-10,29,6,5),(127,-12,26,7,4.8),(139,-14,20,9,4),(148,-16,5,11,2.5)],3):
        rings.append([(x+chord*cos(t),y+h+r*sin(t)*(1+.25*cos(t)),side*d)
                      for t in (i*pi/12 for i in range(24))])
    for lo,hi,c in [(0,6,col),(6,9,white),(9,12,red),(12,18,col)]:
        sweep(a,'Wing',rings[lo:hi+1],c)
    O(a,red if side>0 else mint,-16,y+11,side*148,5,3,4)


def waterline(p,body,side,h,start,end,width,exponent,owner):
    # Project a continuous inlay onto the actual cross section.
    rings=[]
    for x,y,ry,rz in interpolate(body,16):
        if not start<=x<=end:continue
        loop=[]
        for i in range(10):
            t=2*pi*i/10
            height=h+width*.5*sin(t)
            u=abs((height-y)/ry)**(2/exponent)
            z=rz*(1-u)**(exponent/2)
            loop.append((x,height,side*(z+.52+1.09*cos(t))))
        rings.append(loop)
    sweep(p,'Continuous ivory inlay',rings,white,owner)


def plane():
    p=start(5)
    body=[(-83,95,20,17),(-52,91,32,32),(-12,91,40,41),
        (44,91,41,42),(85,91,36,36),(96,91,31,31)]
    hull(p,'Tapered fuselage',body,red,'机身')
    hull(p,'Tail cone',[(-152,105,2,2),(-143,104,9,7),(-119,101,14,12),(-83,95,20,17)],red,'尾舱')
    hull(p,'Glass surround',[(8,117,4,14),(22,118,20,26),(42,118,27,33),
        (63,118,23,30),(84,117,5,15)],navy,'驾驶舱')
    hull(p,'Windscreen',[(12,121,5,13),(24,122,18,26),(44,122,25,33),
        (62,122,21,31),(81,121,5,17)],glass,'驾驶舱')
    for side in [-1,1]:
        for x,d in [(-46,35),(-10,41),(26,42)]:
            lens(p,x,100,d,12,side,'舷窗')
        label(bar(p,navy,49,124,44,139,side*31,2.5,4),'驾驶舱')
        label(O(p,ice,58,132,side*29,9,2,1,-.35),'驾驶舱')
        for j in range(3):label(B(p,navy,62+j*8,93,side*(40-j),4,13,3,1,-.21),'机头')
    for side in [-1,1]:
        waterline(p,body,side,82,-76,84,4,1.0,'机身')
    lathe(p,'Radial cowling',[(-20,35),(-14,37),(5,36),(15,32),(18,26)],wine,'机头',(105,91,0),'x')
    for x,r,c in [(88,36,gold),(95,36,white),(116,33,steel)]:
        hoop(p,c,(x,91,0),r,2.3,'机头','x')
    label(C(p,navy,124,91,0,25,5,'x'),'机头')
    label(C(p,steel,134,91,0,7,18,'x'),'机头')
    for j in range(9):
        a=j*pi*2/9
        label(C(p,steel,127,91+19*cos(a),19*sin(a),3.6,5,'x'),'机头')
    for side in [-1,1]:
        leg=joint(p,'GearLeg',57,67,23*side)
        bar(leg,navy,0,0,7,-48,0,7)
        bar(leg,steel,0,1,4,-26,0,11)
        bar(leg,navy,-18,-4,4,-32,0,4)
        tyre(joint(leg,'RunwayWheel',7,-50),0,0,0,17,gold,0)
    tail=joint(p,'RearStrut',-81,88)
    bar(tail,navy,0,0,-16,-76,0,6)
    bar(tail,steel,0,-6,-8,-50,0,9)
    tyre(joint(tail,'TailWheel',-16,-77),0,0,0,11,blue,0)
    for v in (0,1):
        propeller(slot(0,v,144,91),3+2*v,61,1)
        a=slot(1,v,-110,105)
        profile(a,teal if v else red,[(-33,0),(-28,48),(-18,56),(-4,55),(23,0)],0,7,bevel=2.8)
        bar(a,white,-29,34,2,34,7,6)
        for side in (-1,1):
            O(a,white,-12,3,28*side,23,4,32)
            if not v:profile(a,gold,[(-27,2),(-23,21),(-13,23),(1,3)],49*side,3,bevel=2)
        a=slot(2,v,-5,73)
        for h in ([0,96] if v else [0]):
            for side in (-1,1):wing(a,side,h,teal if v else gold)
        if v:
            for side in (-1,1):
                for dx in (-24,12):bar(a,navy,dx,5,dx+4,92,side*86,5)
        light(slot(3,v,52,154),v)

def helicopter():
    p=start(6)
    hull(p,'Rescue cabin',[(-72,100,14,13),(-59,97,29,28),(-29,95,47,43),
        (7,94,52,48),(41,94,50,47),(75,91,37,36),(97,86,20,20),
        (108,85,5,5)],teal,'机身',.82)
    # Faceted, wraparound glazed nose with one closed surface per band.
    for begin,end,col in [(38,45,navy),(45,79,glass),(79,84,navy),
                                  (84,113,shine),(113,121,glass)]:
        sections=interpolate([(38,110,36,48),(45,110,36,49),(79,106,33,44),
                              (84,105,32,42),(113,96,20,24),(119,94,13,15),(121,94,1,1)],4)
        hull(p,'Cockpit',[(x,y,h,d) for x,y,h,d in sections if begin<=x<=end],
            col,'驾驶舱',.79,36)
    hull(p,'Chin fairing',[(17,64,6,24),(43,63,19,42),(72,65,15,43),(104,72,12,33),
        (117,79,7,17),(119,82,1,3)],gold,'机身',.76)
    hull(p,'Tail boom',[(-148,123,5,6),(-134,121,8,8),(-87,111,12,12),(-51,103,20,20)],teal,'尾梁')
    label(profile_return(p,[-146,100,-145,153,-129,158,-119,115,-126,90],0,6,gold),'尾梁')
    label(O(p,navy,-125,115,0,15,4,42),'尾梁')
    for i in range(3):label(C(p,white,-106-i*8,115+i*1.7,0,12.7-i*.7,4,'x'),'尾梁')
    for s in [-1,1]:
        label(B(p,navy,7,99,s*46,55,58,6,3),'机身')
        label(B(p,'127c8b',7,99,s*49,50,53,3,1.45),'机身')
        label(B(p,navy,6,107,s*51,42,31,4,1.9),'机身')
        label(B(p,glass,6,107,s*53,36,24,3,1.4),'机身')
        label(B(p,ice,0,110,s*55,5,16,1,.48,-.55),'机身')
        label(B(p,white,7,81,s*51,45,6,2,1),'机身')
        label(B(p,steel,24,88,s*52,8,3,2,1),'机身')
        label(C(p,white,-36,101,s*42,17,5),'机身')
        for w,h in [(20,6),(6,20)]:label(B(p,red,-36,101,s*45,w,h,3,1.4),'机身')
        label(O(p,ice,62,119,s*46,10,2,1,.63),'驾驶舱')
    hull(p,'Turbine',[(-48,138,5,9),(-32,141,14,22),(9,142,13,20),(26,138,5,11)],navy,'主轴')
    for s in [-1,1]:
        for j in range(4):label(B(p,steel,-28+j*7,146,s*21,3,11,3,1,.25),'主轴')
    label(C(p,steel,0,158,0,7,21,'z'),'主轴')
    for v in (0,1):
        main=slot(0,v,0,171)
        r=146 if v else 124
        for i in range(4 if v else 3):
            blade(main,2*pi*i/(4 if v else 3),[(7,0,4,2),(23,0,8,3),(r-22,6,9,2.8),
                (r-13,8,8,2.6),(r,12,3,1.6)],'y',navy if not v else blue,gold)
        C(main,steel,0,0,0,12,12,'z')
        O(main,gold,0,6,0,13,6,13)
        a=slot(1,v,-133,120,24)
        for i in range(5 if v else 3):
            blade(a,2*pi*i/(5 if v else 3),[(4,0,2,2),(14,0,5,2),(23,2,5,2),(32,4,2,1)],'z',blue if v else red,white)
        C(a,navy,0,0,-6,6,20)
        C(a,gold,0,0,4,8,6)
        a=slot(2,v,18,41)
        for s in [-1,1]:
            for t in [-1,1]:
                bar(a,navy,t*25,23,t*45,-24,32*s,8)
                if v:tyre(a,t*45,-24,32*s,17,amber,0)
            if not v:
                B(a,navy,0,-29,32*s,143,11,10)
                bar(a,navy,69,-29,83,-15,32*s,10)
                B(a,gold,0,-22,32*s,56,4,12,2)
        light(slot(3,v,86,58),v)


def profile_return(p,flat,d,depth,col):
    # Closed stabilizer with an airfoil-shaped outline.
    pts=list(zip(flat[::2],flat[1::2]))
    n=len(pts)
    return component(p,'Tail stabilizer',col,[(x,y,d+s*depth) for s in [-1,1] for x,y in pts],
        [list(range(n)),list(range(n,2*n))]+[(j,(j+1)%n,(j+1)%n+n,j+n) for j in range(n)],bevel=2)


def rocket():
    p=start(7)
    lathe(p,'Pressure shell',interpolate([(52,31),(68,43),(93,47),(121,46),(145,42),(161,36)],4),
        white,'火箭舱')
    lathe(p,'Booster skirt',[(41,26),(43,32),(53,37),(61,41),(66,43)],teal,'连接环')
    for h,r,c in [(47,34,navy),(59,41,gold),(70,44,navy),(150,41,red),(160,37,navy)]:
        hoop(p,c,(0,h,0),r,2.25,'连接环' if h<71 else '火箭舱','y')
    for s in [-1,1]:
        lens(p,0,115,47,22,s,'舷窗',True)
        for j in range(-2,3):label(B(p,navy,j*7,81,s*(45-abs(j)),4,10,4,1.8),'火箭舱')
        profile(p,red,[(s*34,49),(s*53,30),(s*56,27),(s*49,66),(s*42,87)],s*30,4,'火箭舱',1.8)
    for v in (0,1):
        a=slot(0,v,0,161)
        lathe(a,'Ogive',interpolate([(0,36),(9,34),(21,28 if v else 24),
            (31,20 if v else 14),(41,3 if v else 5),(43,1)],4),gold if v else red)
        hoop(a,white,(0,7,0),34.7,1.7,axis='y')
        for j,s in enumerate([-1,1]):
            a=slot(j+1,v,74*s,39)
            color=amber if v else blue
            B(a,navy,-s*24,41,0,34,14,14,3)
            lathe(a,'Auxiliary booster',interpolate([(8,14),(14,21),(34,22),(77,22),
                (90,20),(103,13),(112 if v else 111,1)],3),color)
            for h,r,c in [(16,21,navy),(22,22,gold),(71,22,white),(78,22,white),(90,20,navy)]:
                hoop(a,c,(0,h,0),r,1.7,axis='y')
            for end in [-1,1]:
                for j in range(3):B(a,navy,0,39+j*7,end*22,18,3,3,1)
            lathe(a,'Nozzle',[(-10,20),(-7,20),(4,14),(11,15)],navy)
            hoop(a,steel,(0,-6,0),19,2,axis='y')
        a=slot(3,v,0,29)
        for x in ([-15,15] if v else [0]):
            r=14 if v else 27
            lathe(a,'Bell',[(-16,r),(-13,r),(-4,r*.82),(10,r*.67),(15,r*.7)],navy,at=(x,0,0))
            hoop(a,gold,(x,-12,0),r,1.4,axis='y')
            C(a,amber,x,-16,0,r*.82,2,'z')

def submarine():
    p=start(8)
    pressure=[(-118,85,11,12),(-97,85,26,24),(-72,85,43,45),
        (-48,85,49,50),(28,85,51,52),(69,85,47,49),(98,85,37,40),
        (117,85,22,23),(121,85,17,16)]
    hull(p,'Pressure hull',pressure,gold,'艇身',.94)
    hull(p,'Ballast keel',[(-77,48,2,9),(-50,43,10,32),(40,42,13,35),
        (72,44,9,26),(91,51,1,6)],teal,'艇身')
    for side in (-1,1):
        for x,d in [(-48,50),(3,52),(54,51)]:
            lens(p,x,89,d,18,side,'舷窗')
        for i in range(3):
            label(B(p,navy,-92+i*6,85,(29+i*5)*side,3,14,4,1.4,-.13),'艇身')
        waterline(p,pressure,side,62,-50,58,3,.94,'艇身')
        label(C(p,navy,89,87,side*44,9,7),'艇身')
        label(C(p,ice,89,87,side*48,6,3),'艇身')
    hull(p,'Conning tower',[(-45,134,3,8),(-35,138,12,22),(-19,140,15,24),
        (19,140,15,23),(38,137,10,17),(46,132,2,8)],red,'顶舱',.67)
    for s in (-1,1):
        label(B(p,navy,0,141,s*23,47,12,4,1.8),'顶舱')
        for j in (-1,0,1):label(B(p,shine,14*j,141,s*25,10,7,3,1.4),'顶舱')
    label(C(p,navy,0,155,0,13,5,'z'),'顶舱')
    label(C(p,steel,-119,85,0,13,23,'x'),'尾轴')
    label(C(p,navy,-128,85,0,8,19,'x'),'尾轴')
    for s in (-1,1):
        profile(p,teal,[(-120,85),(-115,85+s*35),(-103,85+s*31),(-91,85)],0,4,'尾轴',1.8)
    for v in (0,1):
        a=slot(0,v,0,151)
        C(a,teal,0,20,0,7,43,'z')
        C(a,steel,0,15,0,8,6,'z')
        O(a,navy,0,39,0,11)
        C(a,navy,16,39,0,11,32,'x')
        C(a,gold,32,39,0,14,6,'x')
        O(a,yellow if v else shine,35,39,0,5,10,10)
        propeller(slot(1,v,-143,85),5 if v else 3,43,-1)
        a=slot(2,v,-12,49,43)
        # Both dive planes share one shaft and one animation pivot.
        for side in (-1,1):
            rings=[]
            for d,w in [(29,33),(48,35),(63,31),(82 if v else 73,18),(87 if v else 78,3)]:
                rings.append([(-.38*(d-29)+w*cos(j*pi/12),5*sin(j*pi/12),side*d-43) for j in range(24)])
            sweep(a,'Diving plane',rings,amber if v else teal)
            C(a,navy,-9,0,side*51-43,5,3)
        a=slot(3,v,121,90)
        for h in ([-13,13] if v else [0]):
            r=13 if v else 20
            C(a,navy,0,h,0,r,19,'x')
            hoop(a,steel,(10,h,0),r-1,1.8,axis='x')
            O(a,shine if v else yellow,10,h,0,r*.45,r*.79,r*.79)


def paddleboat():
    p=start(9)
    # Waterlines from the blunt transom to the raised flared bow.
    def waterline(name,levels,col,owner):
        rings=[]
        for height,scale in levels:
            ring=[]
            for i in range(56):
                a=2*pi*i/56
                x=cos(a)
                flank=signed(sin(a),.43)*(1-.77*max(0,x)**5)
                ring.append((scale*(136*signed(x,.75)+4),height+10*max(0,x)**5,
                             51*flank*scale))
            rings.append(ring)
        sweep(p,name,rings,col,owner)
    waterline('Keel',[(14,.62),(16,.70),(24,.81),(41,.927)],navy,'船身')
    waterline('Boot stripe',[(41,.927),(47,.95)],white,'船身')
    waterline('Bulwark',[(47,.95),(73,1.0),(83,1.015)],red,'船身')
    waterline('Gilded rubbing strake',[(78,1.02),(84,1.02)],gold,'船身')
    waterline('Gunwale',[(84,1.044),(90,1.044),(92,1.032)],white,'甲板')
    waterline('Teak deck',[(92,1.01),(94,1.01)],oak,'甲板')
    label(B(p,white,15,115,0,148,44,71,9),'船舱')
    label(B(p,navy,15,113,0,151,8,73,4),'船舱')
    label(B(p,teal,15,138,0,166,10,88,4.8),'顶棚')
    for s in (-1,1):
        for j in range(4):
            x=-42+32*j
            label(B(p,navy,x,117,36*s,24,27,4,1.8),'船舱')
            label(B(p,glass,x,117,38*s,19,22,3,1.4),'船舱')
            label(B(p,shine,x,122,40*s,17,7,2,.8),'船舱')
            label(B(p,white,x,117,41*s,2,22,2,.7),'船舱')
        hoop(p,red,(72,116,39*s),11,3.3,'船舱')
        for h in [105,127]:label(B(p,white,72,h,42*s,7,6,3,1),'船舱')
        for x in [-105,-90,-75,95,107]:
            label(C(p,navy,x,105,29*s,1.8,24,'z'),'甲板')
        label(B(p,white,-90,116,s*29,35,4,4,1.9),'甲板')
        label(B(p,white,101,116,s*29,17,4,4,1.9),'甲板')
        for x in [-10,17]:
            lens(p,x,63,50,8,s,'船身')
    label(B(p,white,46,153,0,67,25,53,6),'船舱')
    label(B(p,navy,46,156,0,69,14,55,4),'船舱')
    for s in [-1,1]:
        for dx in [-18,0,18]:label(B(p,shine,46+dx,156,s*28,14,10,3,1),'船舱')
    label(B(p,teal,46,168,0,77,8,61,3.9),'顶棚')
    for v in (0,1):
        a=slot(0,v,-73,62)
        C(a,navy,0,0,0,7,136)
        for s in (-1,1):
            for j in range(9 if v else 6):
                t=j*2*pi/(9 if v else 6)
                B(a,teal if v else wood,22*cos(t),22*sin(t),s*76,45,7,9,2,t)
                B(a,gold,40*cos(t),40*sin(t),s*71,8,15,21,2.5,t)
            hoop(a,navy,(0,0,s*79),29,3.2)
            hoop(a,gold,(0,0,s*82.1),29,1.35)
            C(a,navy,0,0,s*74,12,17)
            C(a,white,0,0,s*84,9,4)
            C(a,red,0,0,s*87,5,3)
        a=slot(1,v,-20,141)
        for x in ([-16,16] if v else [0]):
            lathe(a,'Funnel',[(0,15),(5,15),(8,12),(43,14),(48,15)],red,at=(x,0,0))
            C(a,white,x,33,0,14,7,'z')
            C(a,navy,x,48,0,16,7,'z')
            C(a,dark,x,52,0,11,2,'z')
        a=slot(2,v,46,172)
        C(a,navy,0,15,0,2,34,'z')
        O(a,gold,0,32,0,3)
        if v:
            for j in range(4):O(a,red if j%2==0 else white,-6-8*j,24-j,0,6,7-j*.8,5)
        else:profile(a,red,[(0,28),(-31,22),(0,15)],0,1.5)
        a=slot(3,v,62,62,47)
        for x in ([-15,15] if v else [0]):
            lens(a,x,0,3,10,1,None)
