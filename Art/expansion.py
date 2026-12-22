"""Blender -b --factory-startup -P Art/expansion.py
The same local meshes drive the articulated toy, free assembly and icons.
A root child is a detachable part. Its origin is the actual pivot, never a
bounding-box approximation. Dimensions in workshop units (right, up, near).
"""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
import workshop_core as core
from workshop_core import *
import sea_air as forms
forms.obj,forms.paint=obj,paint
from sea_air import hull,lathe,hoop,profile,blade,component
from copy import deepcopy
from itertools import product
import numpy as np

app=base/'Island'
out=base/'work/expansion'
out.mkdir(parents=True,exist_ok=True)
steel='93afc6'; sky='56cdf2'; azure='197bca'; sea='00aa99'; coal='283957'
cream='fff6db'; violet='815ad6'; coral='fc4b45'; mango='ff991c'
sides=(-1,1)
catalog=json.loads((app/'Workshop.json').read_text())[:20]
bricks=[b for b in json.loads((app/'ModuleList.json').read_text()) if b['kit']<=20]
assert len(bricks)==277 and len(catalog)==20
groups={}
def begin(n,title,action):
    global body,parts
    assert n==len(catalog)
    body=root('Forge%d'%n)
    parts=groups[n]=[]
    catalog.append(dict(id=n,name=title,action=action,parts=[None]*8))

def piece(title,x=0,h=0,d=0,slot=None):
    tag=title if slot is None else 'S%d%d'%divmod(slot,2)
    p=joint(body,tag,x,h,d)
    p['零件']=title
    parts.append((p,title,slot))
    return p

def pair(i,titles,x,h,d=0):
    for v,title in enumerate(titles.split()):
        yield piece(title,x,h,d,2*i+v),v

def lamp(p,x,h,d,c=gold):
    C(p,ink,x,h+2,d,9,4,'z')
    lathe(p,'Beacon',[(4,7),(11,7),(14,5),(15,2)],c,at=(x,h,d))
    hoop(p,cream,(x,h+6,d),7,.65,axis='y')

def cab(p,c,w=74,h=69,d=76):
    # Soft gasket around the panoramic glass and a separate roof visor.
    B(p,c,0,10,0,w,20,d,7)
    B(p,ink,0,h/2+7,0,w-3,h-14,d-4,10)
    B(p,azure,0,h/2+8,0,w-1,h-21,d-2,10)
    for s in sides:
        for x in [-w/2+5,w/2-5]:
            B(p,c,x,h/2+9,s*(d/2-5),7,h-15,8,3)
        B(p,sky,-3,h-11,s*(d/2-.8),w-28,4,1.8,1)
        B(p,cream,-w*.27,11,s*d/2,13,3,2,1)
        B(p,milk,w/2,10,s*d*.31,4,9,12,2)
    B(p,cream,0,h+3,0,w+7,7,d+8,3)
    B(p,c,-2,h+8,0,w+2,5,d+4,2)
    lamp(p,-w*.25,h+10.5,0)

def motor(p,c,w=72,h=41):
    B(p,c,0,h/2,0,w,h,76,9)
    for s in sides:
        B(p,ink,0,h/2,s*38,w-20,h*.59,3,1)
        for x in range(-int(w/2)+16,int(w/2)-10,8):
            B(p,steel,x,h/2,s*40,3,h*.43,2,1,-.22)
    for i in range(4):
        B(p,cream,i*7-10,h,0,3,2,46,1)

def wheels(i,x,r):
    names=('后轮组 后雪地轮','前轮组 前雪地轮')[i]
    for p,v in pair(i,names,x,r):
        C(p,steel,0,0,0,8,96)
        for s in sides:
            f=s*49
            lathe(p,'Rubber',[(-11,r-4),(-10,r-1),(-7,r),(7,r),(10,r-1),(11,r-4)],black,at=(0,0,f),axis='z')
            hoop(p,coal,(0,0,s*59),r-4,1.4)
            C(p,cream,0,0,s*60,r*.69,3)
            C(p,fire if v else gold,0,0,s*62,r*.59,3)
            C(p,ink,0,0,s*64,r*.27,4)
            C(p,steel,0,0,s*66,r*.17,3)
            for j in range(6 if v else 5):
                a=2*pi*j/(6 if v else 5)
                C(p,ink,r*.42*cos(a),r*.42*sin(a),s*64,2.4,2)
            for j in range(18):
                a=j*pi/9
                B(p,steel if v else coal,(r-3)*cos(a),(r-3)*sin(a),s*59,3,5,2,1,a+.32)

def chassis(c,x1,x2,back,front=None):
    p=piece('底盘')
    mid=(x2+x1)/2
    B(p,ink,mid,50,0,x2-x1,20,66,6)
    B(p,c,mid,71,0,x2-x1,18,92,6)
    for s in sides:
        B(p,cream,mid,72,s*46,x2-x1-14,4,2,1)
        for j in range(4):
            B(p,ink,x1+15+j*9,71,s*47,5,12,2,1,-.4)
        B(p,red,x1,68,s*30,4,12,16,2)
        B(p,milk,x2,70,s*30,4,10,16,2)
    for x in [back]+([] if front is None else [front]):
        B(p,ink,x,39,0,27,26,62,4)
    wheels(0,back,30)
    if front is not None:wheels(1,front,30)

def roller():
    begin(20,'压路机','往返压实路面')
    chassis(gold,-136,29,-87)
    a=piece('前叉架')
    for s in sides:
        bar(a,gold,15,66,92,44,s*56,19,10)
        C(a,ink,92,44,s*56,16,11)
        C(a,cream,92,44,s*62,10,4)
        C(a,steel,92,44,s*65,6,3)
    B(a,gold,18,66,0,18,18,110)
    for p,v in pair(1,'光面钢轮 条纹钢轮',92,44):
        C(p,steel if not v else blue,0,0,0,44,94)
        for s in sides:
            C(p,ink,0,0,s*47,36,3)
            C(p,gold if not v else coral,0,0,s*49,31,2)
            C(p,steel,0,0,s*50,9,2)
            for j in range(8):
                a=j*pi/4
                C(p,ink,23*cos(a),23*sin(a),s*50,3,1.6)
        if v:
            for z in range(-36,37,12):hoop(p,steel,(0,0,z),43,1)
    for p,v in pair(2,'金色驾驶室 橘色驾驶室',-15,80):cab(p,fire if v else gold,72+6*v)
    for p,v in pair(3,'后引擎 散热引擎',-96,80):motor(p,fire if v else gold,73,42+11*v)

def forklift():
    begin(21,'叉车','托起货物再放稳')
    chassis(mango,-132,47,-88,14)
    cab(piece('驾驶室',-15,80),mango,77,78)
    motor(piece('配重箱',-97,80),mango,72,38)
    p=piece('门架')
    for s in sides:
        B(p,coal,59,101,s*36,18,184,12,3)
        B(p,steel,68,101,s*36,2,176,7,1)
        C(p,steel,59,102,s*21,4,160,'z')
    for h in (18,72,184):B(p,ink,57,h,0,16,14,84,3)
    for p,v in pair(2,'窄货叉 宽货叉',74,9):
        B(p,coal,0,28,0,10,58,88,3)
        for s in sides:
            profile(p,fire if v else gold,[(5,0),(89,0),(89,3),(78,7),(5,7)],s*(21+6*v),8,bevel=.8)
            B(p,steel,0,26,s*36,12,14,12,2)
    for p,v in pair(3,'木条箱 蓝货箱',121,16):
        B(p,azure if v else oak,0,29,0,74,58,76,5)
        for s in sides:
            for y in (6,52):B(p,cream if v else sand,0,y,39*s,74,9,3,1)
            for x in (-30,30):B(p,cream if v else sand,x,29,39*s,9,41,3,1)
            bar(p,cream if v else sand,-24,11,24,47,s*39,7,3)
            B(p,ink,37,32,20*s,2,8,20,1)

def sweeper():
    begin(22,'清扫车','旋转双刷清扫路面')
    chassis(teal,-139,89,-98,47)
    cab(piece('驾驶室',43,80),sea,78)
    p=piece('刷架')
    B(p,ink,106,53,0,40,10,30)
    B(p,gold,124,53,0,14,12,105)
    for s in sides:
        C(p,steel,124,38,s*42,7,23,'z')
    for p,v in pair(2,'圆顶集尘箱 方顶集尘箱',-68,80):
        B(p,cream if not v else sky,0,37,0,124,74,89,10 if v else 24)
        B(p,sea,0,73,0,90,9,68,4)
        for s in sides:
            B(p,teal,0,33,44*s,90,12,3,1)
            for j in range(3):B(p,cream,-32+j*11,33,46*s,6,12,2,1,-.35)
        for x in [-39,39]:B(p,coal,x,77,0,6,5,56,2)
    for p,v in pair(3,'双圆刷 加密双刷',124,0):
        for s in sides:
            q=joint(p,'Broom',0,0,s*42)
            C(q,coal,0,20,0,21,9,'z')
            C(q,fire if v else gold,0,25,0,15,4,'z')
            for i in range(20+8*v):
                a=i*2*pi/(20+8*v)
                b=C(q,sky if i%3 else cream,21*cos(a),9,21*sin(a),3.1,16,'z')
                b.rotation_mode='QUATERNION'
                b.rotation_quaternion=Vector((-.38*cos(a),.38*sin(a),1)).to_track_quat('Z','Y')


def platform():
    begin(23,'登高车','升高工作台')
    chassis(coral,-135,135,-90,90)
    cab(piece('驾驶室',94,80),coral,61,59)
    p=piece('升降柱')
    for s in sides:
        B(p,ink,-44,84,s*25,48,8,40,3)
        for x in (-64,-24):C(p,steel,x,89,s*25,3,5,'z')
    for s in sides:
        B(p,ink,-44,115,s*25,32,70,29,5)
        B(p,gold,-44,115,s*39,13,58,3,1)
        for j in range(4):
            B(p,coal,-44,94+j*13,s*41,13,6,2,1,-.35)
    for p,v in pair(2,'液压臂 双液压臂',-44,150):
        for s in sides:
            C(p,steel,0,0,s*25,12,10,'z')
            for x in ([-6,6] if v else [0]):
                C(joint(p,'Ram',x,5,s*25),gold if v else steel,0,5,0,5 if v else 10,10,'z')
    for p,v in pair(3,'安全吊篮 观景吊篮',-44,165):
        c=sea if v else coral
        B(p,c,0,5,0,137,10,94,4)
        for s in sides:
            for x in (-64,-22,22,64):
                B(p,c,x,30,s*42,5,40,5,2)
            for h in [25,50]:
                B(p,cream if v else gold,0,h,42*s,134,5,5,2)
                B(p,gold,s*64,h,0,5,5,84,2)
        B(p,ink,47,17,29,26,15,16,3)
        for x in (42,52):C(p,red if x==42 else jade,x,26,29,3,4,'z')

def drill():
    begin(24,'隧道钻机','转动刀盘向前钻')
    chassis(azure,-154,63,-108,21)
    cab(piece('驾驶室',4,80),azure,74)
    motor(piece('动力箱',-100,80),gold,91,52)
    p=piece('轴座')
    B(p,ink,62,98,0,25,89,80,6)
    C(p,coal,78,83,0,40,18,'x')
    for p,v in pair(2,'推进筒 加强推进筒',87,83):
        C(p,steel,12,0,0,29,24,'x')
        for x in (4,18):hoop(p,fire if v else gold,(x,0,0),30,3,axis='x')
        C(joint(p,'Slide'),steel,29,0,0,19,10,'x')
    for p,v in pair(3,'五刃刀盘 七刃刀盘',121,83):
        lathe(p,'Shield',[(0,34),(5,63),(10,71),(20,71),(25,65)],gold if not v else coral,axis='x')
        hoop(p,ink,(24,0,0),60,4,axis='x')
        C(p,steel,33,0,0,25,17,'x',.24)
        for i in range(5+2*v):
            a=i*2*pi/(5+2*v)
            for j in range(3):
                r=29+11*j
                b=B(p,ink,30,r*cos(a),r*sin(a),10,10,15,2)
                b.rotation_euler.x=a
                C(p,cream,36,r*cos(a),r*sin(a),4,5,'x',.67)

def balloon():
    begin(25,'热气球','点火升空随风漂')
    p=piece('吊索')
    for s,u in product(sides,repeat=2):
        bar(p,ink,s*23,29,s*16,75,u*15,3)
    hoop(p,steel,(0,71,0),23,2,axis='y')
    q=piece('燃烧器')
    C(q,coal,0,49,0,12,13,'z')
    B(q,steel,0,46,0,40,4,32,2)
    for i in range(3):hoop(q,gold,(0,46+i*4,0),12,1.4,axis='y')
    O(joint(q,'Fire',0,55),mango,0,6,0,7,8,7)
    for p,v in pair(0,'藤编吊篮 彩色吊篮',0,0):
        B(p,oak if not v else sea,0,16,0,54,32,40,7)
        for h in range(5,31,5):B(p,sand if not v else sky,0,h,0,55,2,41,1)
        for x in (-18,0,18):B(p,cream,x,17,0,3,29,43,1)
        B(p,ink,0,31,0,58,5,45,2)
    for p,v in pair(1,'朝霞气囊 蓝天气囊',0,71):
        rows=forms.interpolate([(0,22),(13,31),(48,60),(80,70),(105,66),(129,52),(145,26),(148,12)],4)
        for j in range(16):
            vertices=[]
            faces=[]
            for h,r in rows:
                for k in range(7):
                    a=(j+k/6)*pi/8
                    radius=r*(1+.038*sin(k*pi/6))
                    vertices.append((radius*cos(a),h,radius*sin(a)))
            for i in range(len(rows)-1):
                for k in range(6):
                    a=i*7+k
                    faces.append([a,a+7,a+8,a+1])
            c=([sea,cream,azure,sky] if v else [red,cream,fire,gold])[j%4]
            component(p,'Silk',c,vertices,faces)
        C(p,ink,0,2,0,24,4,'z')
        C(p,cream,0,147,0,18,2,'z')
    for p,v in pair(2,'金色顶阀 红色顶阀',0,219):
        C(p,red if v else gold,0,3,0,14,6,'z')
        O(p,cream,0,6,0,8,4,8)
    for p,v in pair(3,'三角彩旗 燕尾彩旗',22,33,15):
        B(p,oak,0,11,0,3,26,3,1)
        profile(p,azure if v else coral,[(1,22),(39,20),(29,13),(39,6),(1,8)] if v else [(1,23),(42,15),(1,5)],0,1.4,bevel=.35)

def prop(p,n,r,axis,c):
    for i in range(n):
        blade(p,i*2*pi/n+.37,[(5,0,3,1.8),(r*.5,1,6,2),(r*.8,3,5,1.6),(r*.94,4,4,1),(r,5,1,.6)],axis,c,gold)
    C(p,ink,0,0,0,8,12,'x' if axis=='x' else 'z')
    O(p,cream,0,0,0,7,8,7)

def windows(p,xs,h,d):
    for s,x in product(sides,xs):
        C(p,ink,x,h,d*s,10,3)
        hoop(p,cream,(x,h,(d+2)*s),8,1.7)
        C(p,azure,x,h,(d+2)*s,6.5,2)
        O(p,sky,x-2,h+2,(d+3)*s,2,2,1)

def airship():
    begin(26,'飞艇','启动尾桨巡航')
    p=piece('气囊')
    hull(p,'Envelope',[(-132,126,14,14),(-112,126,28,28),(-47,126,55,55),(35,126,65,65),(91,126,59,59),(128,126,40,40),(142,126,13,13)],gold,None)
    for x,r in [(-112,28),(-47,55),(35,65),(91,59),(128,40)]:hoop(p,cream,(x,126,0),r,2,axis='x')
    B(p,ink,13,57,0,63,20,18,6)
    p=piece('悬挂梁')
    for s in sides:bar(p,coal,-24,72,38,48,s*12,4)
    B(p,cream,8,51,0,85,7,29,3)
    for s in sides:
        # Band and emblem sit on the envelope centre station.
        C(p,red,35,126,s*65,19,3)
        hoop(p,cream,(35,126,s*67),17,1.7)
        for i in range(5):
            a=i*2*pi/5
            bar(p,cream,35,126,35+12*sin(a),126+12*cos(a),s*68,4,2)
    for p,v in pair(0,'双叶尾桨 三叶尾桨',-146,126):
        C(p,steel,10,0,0,6,8,'x')
        prop(p,2+v,40,'x',sea if v else ink)
    for p,v in pair(1,'红尾翼 蓝尾翼',-110,126):
        for s in sides:
            profile(p,azure if v else red,[(-20,s*17),(19,s*29),(32,s*38),(-9,s*(68-7*v)),(-23,s*68)],0,5,bevel=2)
            B(p,cream,-14,53*s,0,5,20,11,2,-s*.2)
    for p,v in pair(2,'观光舱 探险舱',10,47):
        B(p,sea if v else fire,0,-17,0,117,34,44,14)
        windows(p,[-34,-11,12,35],-16,22)
        B(p,ink,0,-33,0,73,5,25,2)
    for p,v in pair(3,'蓝色机鼻 红色机鼻',142,126):
        lathe(p,'Bow',[(0,14),(5,12),(11+v*6,7),(13+v*6,1)],red if v else sea,axis='x')

def drone():
    begin(27,'四旋翼无人机','垂直升空再降落')
    p=piece('机身')
    hull(p,'Canopy',[(-72,78,8,14),(-52,78,18,36),(20,78,24,43),(57,78,18,33),(72,78,7,14)],cream,None,.75)
    B(p,ink,0,61,0,82,10,55,4)
    for s in sides:
        B(p,coal,0,79,s*41,63,12,5,2)
        for x in range(-23,25,9):B(p,sea,x,79,s*44,4,8,2,1,-.3)
    q=piece('起落架')
    for s in sides:
        for x in sides:bar(q,coal,x*17,60,x*38,6,s*26,7)
        B(q,teal,0,5,s*26,109,10,13,4)
    q=piece('云台镜头',46,42)
    B(q,ink,0,0,0,35,30,38,8)
    C(q,steel,18,0,0,13,8,'x')
    C(q,azure,23,0,0,10,5,'x')
    hoop(q,sky,(26,0,0),8,1.4,axis='x')
    for i,(x,s) in enumerate(product(sides,sides)):
        q=piece('后后前前'[i]+('左' if s<0 else '右')+'机臂')
        a=B(q,ink,58*x,80,44*s,104,12,17,5)
        a.rotation_euler.z=-x*s*.72
        C(q,mango if x>0 else sea,x*96,88,s*77,16,31,'z')
        C(q,coal,x*96,102,s*77,13,8,'z')
        C(q,steel,x*96,109,s*77,5,8,'z')
        for p,v in pair(i,' '.join([q['零件'][:2]+n for n in ('双叶桨','三叶桨')]),x*96,119,s*77):
            prop(p,2+v,64,'y',sea if v else coal)
            C(p,coral if x>0 else sky,0,8,0,6,5,'z')

def sailboat():
    begin(28,'帆船','迎风转帆')
    p=piece('船身')
    hull(p,'Keel',[(-132,44,11,27),(-107,35,20,43),(-34,31,24,49),(50,32,23,46),(108,41,14,26),(148,53,2,2)],azure,None,.62)
    hull(p,'Deck',[(-133,56,3,28),(-100,56,4,43),(-27,56,4,49),(52,56,4,45),(115,56,4,23),(149,56,2,2)],cream,None,.58)
    for s in sides:
        bar(p,oak,-105,64,-105,73,s*29,3)
        B(p,oak,-105,62,0,7,5,70,2)
        hoop(p,red,(-107,43,s*44),11,3)
        for j in range(4):
            a=j*pi/2
            B(p,cream,-107+11*cos(a),43+11*sin(a),s*44,6.5,5,6.5,1,a)
    q=piece('桅杆')
    C(q,oak,0,139,0,4,160,'z')
    C(q,gold,0,66,0,9,12,'z')
    for p,v in pair(0,'后舱 蓝顶后舱',-67,60):
        B(p,cream,0,15,0,76,30,53,8)
        windows(p,[-20,4],15,26)
        B(p,sea if v else red,0,31,0,80,6,57,3)
    for p,v in pair(1,'夕阳主帆 翡翠主帆',0,103):
        bar(p,oak,-4,0,-114,0,0,5)
        profile(p,sea if v else coral,[(-5,3),(-112,3),(-8,107),(-5,107)],0,2.5,bevel=.8)
        for s in sides:
            for j in range(2):
                h=14+16*j
                profile(p,cream,[(-8,h),(-106+h,h),(-100+h,h+6),(-8,h+6)],s*2.6,.45,bevel=.15)
    for p,v in pair(2,'金色前帆 蓝色前帆',0,74):
        profile(p,sky if v else gold,[(5,0),(118,0),(5,128)],0,2,bevel=.55)
        bar(p,oak,4,-2,120,-2,0,4)
        for s in sides:
            C(p,cream,36,36,s*2,17,1.7)
            C(p,coral,36,36,s*3,11,1.7)
    for p,v in pair(3,'三角旗 双尾旗',0,219):
        O(p,gold,0,0,0,5)
        profile(p,sea if v else red,[(4,2),(40,3),(31,-4),(40,-11),(4,-11)] if v else [(4,3),(44,-5),(4,-11)],0,1,bevel=.3)

def hovercraft():
    begin(29,'气垫船','鼓起气垫滑行')
    p=piece('橡胶气垫')
    for h,w in [(17,154),(33,150)]:
        hull(p,'Skirt',[(-w,h,5,38),(-w+20,h,12,59),(85,h,12,65),(w-22,h,11,53),(w,h,4,24)],coal if h<20 else ink,None,.7)
    p=piece('甲板')
    B(p,gold,0,48,0,274,12,110,6)
    for s in sides:
        B(p,sea,0,53,s*51,242,12,8,4)
        B(p,cream,0,54,s*55,222,4,2,1)
    p=piece('风扇护圈')
    for s in sides:
        hoop(p,red,(-115+s*8,112,0),53,5,axis='x')
        B(p,steel,-97,109,s*24,6,6,56,2)
    B(p,ink,-97,84,0,12,63,13,4)
    C(p,steel,-103,112,0,6,14,'x')
    for i in range(8):
        a=i*pi/4
        C(p,cream,-115,112+53*cos(a),53*sin(a),2.4,17,'x')
    for p,v in pair(0,'四叶风扇 六叶风扇',-115,112):prop(p,4+2*v,43,'x',sea if v else gold)
    for p,v in pair(1,'红色座舱 蓝色座舱',45,54):cab(p,azure if v else red,123,56,79)
    for p,v in pair(2,'行李箱 备用油箱',-53,54):motor(p,sea if v else fire,59,45+v*10)
    for p,v in pair(3,'探照灯 双探照灯',122,54):
        B(p,coal,0,7,0,19,14,63,4)
        for f in ([-17,17] if v else [0]):
            C(p,ink,0,18,f,12,19,'x')
            C(p,cream,11,18,f,9,5,'x')
            hoop(p,gold,(13,18,f),9,1.2,axis='x')

for make in (roller,forklift,sweeper,platform,drill,balloon,airship,drone,sailboat,hovercraft):
    make()
    print('Built',make.__name__,len(parts),flush=True)

def bounds(node,origin):
    pos=np.array(node['p'])+origin
    if 'mesh' in node:
        raw=base64.b64decode(meshes[node['mesh']]['vertices'])
        yield np.frombuffer(raw,'<f4').reshape(-1,6)[:,:3]+pos
    for kid in node['children']:yield from bounds(kid,pos)

def save(path,models):
    path.write_text(json.dumps(dict(meshes=meshes,models=models),separators=(',',':')))

bpy.context.view_layer.update()
icons=[]
for n,items in groups.items():
    meshes.clear()
    name='Forge%d'%n
    toy=export(roots[name],True)
    save(app/(name+'.json'),{name:toy})
    loose={}
    for p,title,slot in items:
        node=deepcopy(next(c for c in toy['children'] if c['name']==p.name))
        pts=np.vstack(list(bounds(node,0)))
        lo,hi=pts.min(0),pts.max(0)
        center=(lo+hi)/2
        idx=len(bricks)
        original=slot is None or slot%2==0
        bricks.append(dict(id=idx,kit=n+1,title=title,original=original,
            origin=center.round(6).tolist(),size=(hi-lo).round(6).tolist()))
        node['p']=(node['p']-center).round(6).tolist()
        b='brick%d'%idx
        loose[b]=record(b,Vector((0,0,0)))
        loose[b]['children']=[node]
        icons.append(p)
        if slot is not None:
            x,y,z=center
            x=round(float(x*.987+z*.16),2)
            y=round(float(max(-89,min(89,104-y+.14*z))),2)
            catalog[n]['parts'][slot]=dict(name=title,image='build%d_%d'%(n,slot),
                anim='joint',x=x,y=y,w=55,h=55,px=x,py=y,depth=1)
        if not original:
            for ch in [p]+list(p.children_recursive):
                ch.hide_render=True
                ch.hide_set(True)
    save(app/('Loose%d.json'%(n+1)),loose)
    o=roots[name]
    o.location=((n%5-2)*430,0,(1-n//25)*330)
    o.rotation_euler=(.42 if n==27 else .23,0,-.76 if n==24 else .76 if n==29 else -.33)
for path,data in [('Workshop',catalog),('ModuleList',bricks)]:
    (app/(path+'.json')).write_text(json.dumps(data,ensure_ascii=False,indent=1))
print('BRICKS',len(bricks),flush=True)
core.group=bpy.data.collections.new('Studio')
scene.collection.children.link(core.group)
for pos,power,rgb in [((-1,-2,3),2.5,(1,.90,.78)),((1.5,2,3),1.84,(.82,.93,1))]:
    l=bpy.data.lights.new('Softbox','SUN')
    l.energy=power;l.color=rgb;l.angle=.48
    o=obj('Panel',None,l,pos);o.rotation_euler=(-Vector(pos)).to_track_quat('-Z','Y').to_euler()
cam=obj('Camera',None,bpy.data.cameras.new('Camera'),(0,-4800,252))
cam.data.type='ORTHO';cam.data.clip_end=15000;cam.data.ortho_scale=2160
cam.rotation_euler=(pi/2,0,0)
scene.camera=cam
scene.render.resolution_x=2500;scene.render.resolution_y=850
scene.render.film_transparent=True;scene.cycles.samples=8
scene.world.node_tree.nodes['Background'].inputs[1].default_value=.76
scene.view_settings.exposure=.35
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        sp=area.spaces.active;sp.clip_end=30000;sp.region_3d.view_perspective='CAMERA'
        sp.overlay.show_overlays=False;sp.shading.color_type='MATERIAL';sp.shading.show_cavity=True
bpy.ops.wm.save_as_mainfile(filepath=str(base/'Blender/16_WorkshopFleet.blend'),compress=True)
cam.location.z=0
def atlas(objs,cols,w,h,name):
    rows=math.ceil(len(objs)/cols)
    for o in objs:
        if name=='bricks':
            o.parent=None
            o.rotation_euler=(.27,0,.36)
            for c in [o]+list(o.children_recursive):c.hide_render=False
        o.location=(0,0,0)
        o.scale=(1,)*3
    bpy.context.view_layer.update()
    for i,o in enumerate(objs):
        pts=[c.matrix_world@Vector(v) for c in o.children_recursive if c.type=='MESH' and not c.hide_render for v in c.bound_box]
        x,X=min(v.x for v in pts),max(v.x for v in pts)
        z,Z=min(v.z for v in pts),max(v.z for v in pts)
        k=.93*min(w/(X-x),h/(Z-z))
        o.scale=(k,)*3
        o.location=(((i%cols)-(cols-1)*.5)*w-(x+X)*k*.5,0,((rows-1)*.5-i//cols)*h-(z+Z)*k*.5)
    cam.data.sensor_fit='HORIZONTAL';cam.data.ortho_scale=cols*w
    scene.render.resolution_x=cols*w;scene.render.resolution_y=rows*h
    scene.render.filepath=str(out/(name+'.png'))
    bpy.ops.render.render(write_still=True)
atlas(list(roots.values()),5,520,390,'poster')
for items in groups.values():
    for p,title,slot in items:
        if slot is not None:
            for c in p.children_recursive:c.hide_render=True
atlas(list(roots.values()),5,360,260,'base')
atlas(icons,12,184,184,'bricks')
