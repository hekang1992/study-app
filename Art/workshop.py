"""Render modular toys. One design point is two output pixels. Pivots use screen coordinates."""
from world import *
import math
G=A/'Workshop';G.mkdir(exist_ok=True)
(G/'Contents.json').write_text(json.dumps(dict(info=info)))
ink='233956';rim='44607a';seaBlue='138bba';lime='90d731';lemon='ffe030';candy='ff5e88';orchid='985de9';pumpkin='fc7822';ruby='ed3440';pool='20cbca';snow='fffcec';glass='92edfa';black='172837'
swatches=[ruby,gold,pool,seaBlue,candy,orchid]
palette=[gold,red,seaBlue,lime,pumpkin,red,pool,red,gold,seaBlue,teal,toast,ruby,green,pumpkin,red,pool,candy,orchid,ruby]
S=55
def ball(x,y,w,h,f,z=0,a=0,deep=None):
 b(x/S,-z/S,-y/S,w/S,(deep or min(w,h)*.68)/S,h/S,f,-1,-a)
def dot(x,y,r,f,z=0):ball(x,y,r,r,f,z)
def block(x,y,w,h,f,z=0,r=6,a=0):
 d=max(3,min(w,h)*.27)
 box(x/S,-z/S,-y/S,w/2/S,d/S,h/2/S,f,min(r,w/2,h/2,d)/S,-a,7,2)
def bar(x,y,X,Y,w,f,z=0):
 block((x+X)/2,(y+Y)/2,math.hypot(X-x,Y-y)+w*.43,w,f,z,w/2,-math.degrees(math.atan2(Y-y,X-x)))
def ring(x,y,r,q,f,z=0):
 for j in range(36):
  a=j*pi/18
  ball(x+r*cos(a),y+r*sin(a),r*.13+q,q,f,z,90-j*10)
def bolt(x,y,r=9,z=26):
 dot(x,y,r,ink,z);dot(x,y,r*.69,'dce7eb',z+r*.48)
 block(x,y,r*.89,r*.23,rim,z+r*.97,1,32)
def visor(x,y,k=1,z=25):
 block(x,y,74*k,41*k,ink,z,15)
 for i in [-1,1]:
  ball(x+i*17*k,y,5*k,9*k,glass,z+12*k)
  dot(x+(i*17-1)*k,y-3*k,2*k,snow,z+16*k)
def wheel(x,y,v,clr,r=31):
 dot(x,y,r,ink)
 if v:
  for i in range(14):
   a=i*pi/7
   block(x+r*.99*sin(a),y+r*.99*cos(a),r*.345,r*.188,black,0,3,180*i/7)
 dot(x,y,r*.766,snow,r*.375)
 dot(x,y,r*.674,clr if not v else pumpkin,r*.523)
 for i in range(5+v):
  a=i*2*pi/(5+v)
  dot(x+r*.464*sin(a),y+r*.464*cos(a),r*.092,ink,r*.85)
 bolt(x,y,r*.246,r)
def rotor(x,y,v,r=34):
 for j in range(3+v*2):
  a=j*pi*2/(3+v*2)+.26
  ball(x+.52*r*sin(a),y+.52*r*cos(a),r*(.17 if v else .23),r*.52,seaBlue if v else ruby,0,math.degrees(a)+11)
 dot(x,y,.298*r,gold,3);bolt(x,y,r*.139,r*.212)
def lamp(x,y,v):
 block(x,y+9,37,12,ink,0,5)
 if v:
  block(x,y-3,44,17,seaBlue,3,5)
  for i in [-1,1]:dot(x+i*12,y-3,7,glass,12)
 else:
  ball(x,y-3,14,17,red);dot(x-4,y-8,5,butter,10)
def flag(x,y,v):
 bar(x,y,x,y-41,5,ink);dot(x,y-41,5,gold,7)
 if v:
  for i in range(3):ball(x-14*i-8,y-29,11,9-i*2,[ruby,snow,ruby][i],5-i)
 else:
  for i in range(4):block(x-15+i*2,y-35+i*4,31-i*5,6,candy,0)
def window(x,y,k=1):
 dot(x,y,19*k,ink,16);dot(x,y,15*k,snow,23);dot(x,y,12*k,seaBlue,28);dot(x-4,y-4,4*k,glass,35)
def cab(x,y,k,f):
 block(x,y,91*k,83*k,f,3,15)
 block(x,y-5,75*k,50*k,ink,23,10)
 block(x,y-6,62*k,40*k,seaBlue,32,9)
 block(x-14*k,y-13*k,8*k,25*k,glass,44,4,-32)
 block(x,y-40*k,99*k,10*k,ink,12)
def engine(x,y,v):
 if v:
  for j in [-1,1]:
   block(x+j*13,y,22,32,seaBlue,0)
   block(x+j*13,y-16,10,4,ink,0)
   block(x+j*13,y,16,6,lemon,10)
 else:
  block(x,y,49,32,ruby,0,8)
  for i in [-1,0,1]:block(x+i*10,y,4,20,ink,12)
def hood(x,y,v):
 if v:
  ball(x,y,33,18,blue)
  for i in [-1,0,1]:dot(x+16*i,y,5,snow,15)
 else:visor(x,y,.83,0)
def save(name,pic):
 path=G/(name+'.imageset');path.mkdir(exist_ok=True)
 (path/'Contents.json').write_text(json.dumps(dict(info=info,images=[dict(filename=name+'.png',idiom='universal',scale='1x')])))
 pic.save(path/(name+'.png'))
def layer():
 # Render slightly oversize, then crop; empty pixels never enter the asset catalog.
 return render('piece',460/S,0,0,920,500,9 if not fast else 2,save=False)
def start(n,name,action):
 global M,C,poster
 C=palette[n]
 base=layer()
 poster=base.copy()
 namebase='base'+str(n)
 save(namebase,base)
 M=dict(id=n,name=name,action=action,parts=[])
def pair(names,x,y,anim,draw,stack=1):
 global poster
 for v,n in enumerate(names.split()):
  draw(v)
  a=layer();q=a.width/460
  lx,ly,rx,ry=a.getbbox()
  if lx<=0 or ly<=0 or rx>=a.width or ry>=a.height:print('edge',n)
  if not v:poster=Image.alpha_composite(poster,a) if stack>0 else Image.alpha_composite(a,poster)
  ident='build%d_%d'%(M['id'],len(M['parts']))
  save(ident,a.crop((lx,ly,rx,ry)))
  M['parts'].append(dict(name=n,image=ident,x=(rx+lx)/2/q-230,y=(ry+ly)/2/q-125,w=(rx-lx)/q,h=(ry-ly)/q,px=x,py=y,anim=anim,depth=stack))
catalog=[]
def finish():
 assert len(M['parts'])==8
 catalog.append(M)
 im=poster.crop(poster.getbbox());im.thumbnail((635,369),Image.Resampling.LANCZOS)
 save('poster'+str(M['id']),im)
def truck(n):
 f=palette[n];direction=-1 if n in [2,4] else 1
 x=-54*direction if direction>0 else 81
 block(0,44,242,38,ink,0,15)
 block(0,29,249,28,f,6,9)
 block(0,21,261,8,snow,9)
 block(124,41,15,20,gold,18)
 block(-124,41,14,18,ruby,21)
 cab(x,-9,1 if n!=3 else .91,f)
 for i in range(3):block(-15+i*14,39,9,15,lemon,24,3,-30)
 if n==0:
  block(17,8,42,58,teal)
  bar(24,11,84,-71,23,gold);bar(84,-71,151,-5,22,gold)
  bar(42,14,88,-48,7,rim,14);bolt(84,-71);bolt(24,11)
 if n==1:
  bar(35,12,100,-75,23,red)
  bar(100,-75,163,-75,18,red)
  bar(117,-70,73,-23,7,butter,15)
  bolt(101,-75);bolt(159,-75)
 if n==2:
  bar(-109,24,3,1,8,ink);bolt(-109,24)
 if n==3:
  block(-3,53,240,65,black,0,25)
  block(54,-1,98,47,lime)
  for i in range(5):block(38+11*i,0,5,22,ink,20)
 if n==4:
  bar(-101,14,-83,-27,14,teal);bar(1,18,-23,-26,13,teal)
  block(-109,-28,31,35,ink)
 start(n,['挖掘机','起重机','自卸车','推土机','搅拌车'][n],['挖起沙土','吊起货物','卸下货物','清理路面','转动滚筒'][n])
 for ix,xx in enumerate([-78,78]):pair(['后轮 后越野轮','前轮 前越野轮'][ix],xx,60,'wheel',lambda v:wheel(xx,60,v,f,33))
 pair('警示灯 双灯',x,-69,'light',lambda v:lamp(x,-69,v))
 def bucket(v):
  bar(151,-5,167,27,14,ink)
  if not v:
   block(158,39,42,45,gold,8,8,14);block(144,61,57,14,toast,12,5)
   for j in range(3):block(121+j*12,70,8,15,ink,15)
  else:
   for i in [-1,1]:bar(165,21,165+i*21,52,11,red);bar(165+i*21,52,165+i*9,69,9,ink)
  bolt(151,-5)
 def hook(v):
  bar(160,-74,160,31,5,ink);block(160,-1,28,24,gold,6)
  if v: ball(160,47,31,27,ink);block(160,42,59,9,gold,17)
  else:
   block(160,48,59,51,toast,2);bar(136,28,184,66,7,butter,23);bar(184,28,136,66,7,butter,23)
 def dump(v):
  block(-51,-22,146,72 if v else 61,gold if not v else teal,1,10)
  for i in range(5):block(-107+i*28,-21,9,43,orangeColor if not v else pool,23)
  block(-51,-61 if v else -53,154,10,ink,5)
  if v:
   for i in range(4):dot(-94+29*i,-68+i%2*5,14,'728aa1',-12)
 def blade(v):
  bar(97,44,153,57,16,rim)
  if not v:
   block(158,45,25,90,gold,8,8,-13);block(173,84,63,13,ink,5)
  else:
   bar(148,38,184,37,14,teal)
   for y in [31,66]:bar(144,y,196,y,10,red)
   block(150,46,14,59,rim)
  bolt(102,45)
 def mixer(v):
  ball(-48,-24,66,51,teal if v else gold)
  for j in range(3+v):
   a=j*2*pi/(3+v)
   ball(-48+32*cos(a),-24+30*sin(a),14,29,white,34,-a*180/pi+38)
  bolt(-48,-24,15,48)
 orangeColor='e88117'
 names=['铲斗 抓斗','木箱 铁球','货斗 碎石斗','推铲 货叉','三叶筒 四叶筒']
 pair(names[n],*[ (151,-5),(160,-74),(-109,19),(102,45),(-48,-24)][n],['scoop','winch','tilt','blade','drum'][n],[bucket,hook,dump,blade,mixer][n])
 finish()
if "ground" in sys.argv:
 for i in range(5):truck(i)

def travel(n):
 f=palette[n];names=['螺旋桨飞机','直升机','火箭','潜水艇','明轮船']
 def begin():start(n,names[n-5],['加速起飞','垂直升空','点火发射','潜入海底','划水出航'][n-5])
 if n==5:
  ball(6,7,117,42,red)
  ball(-94,-2,65,16,red,0,8);ball(45,-20,44,29,glass,-6)
  block(112,9,22,56,ink,24)
  bar(76,41,63,67,10,ink);wheel(63,68,0,gold,17)
  bar(-81,17,-95,46,7,ink);wheel(-95,46,0,gold,12)
  for x in [-38,0,38]:window(x,-2,.68)
  begin()
  pair('三叶桨 五叶桨',131,9,'spin',lambda v:rotor(131,9,v,53))
  pair('燕尾 立尾',-111,-8,'tiltTail',lambda v:block(-125,-31,33 if v else 49,65,gold if v else teal,0,11,0 if v else 32),-1)
  def wing(v):
   block(-8,32,122 if v else 94,23,teal if v else gold,0,11,6)
   if v:
    for i in [-42,25]:bar(i,33,i-9,67,7,ink)
    block(-18,65,132,16,blue,0,7,5)
   else:bar(-41,36,-60,21,13,pumpkin)
  pair('轻翼 双层翼',-7,32,'wing',wing)
  pair('红航灯 探路灯',48,-56,'light',lambda v:lamp(48,-56,v))
 elif n==6:
  ball(20,6,102,57,pool)
  block(-78,-4,132,27,teal,-2,10,-12)
  ball(76,-7,44,33,ink,17,-23);ball(78,-7,36,27,glass,33,-23)
  bar(4,-34,4,-62,18,ink);window(-14,3,1.24)
  begin()
  def rotorTop(v):
   block(4,-68,254 if v else 200,12,ink,0,5)
   for i in [-1,1]:block(4+i*(115 if v else 88),-68,25,12,gold if v else ruby,7)
   dot(4,-68,13,gold,6)
  pair('短旋翼 长旋翼',4,-68,'rotor',rotorTop)
  pair('红尾桨 蓝尾桨',-137,-15,'spin',lambda v:rotor(-137,-15,v,35))
  def skid(v):
   for i in [-1,1]:bar(18+i*29,35,18+i*48,76,10,ink)
   if v:
    for i in [-1,1]:wheel(18+i*48,74,0,teal,16)
   else:
    block(15,74,145,11,ink);bar(81,74,94,64,11,ink)
  pair('滑橇 起落轮',18,65,'skid',skid,-1)
  pair('信号灯 夜航灯',93,38,'light',lambda v:lamp(93,38,v))
 elif n==7:
  ball(0,-6,49,87,snow);block(0,47,77,18,teal,21);window(0,-10,1.11)
  for i in [-1,1]:ball(i*39,43,21,41,red,0,24*i)
  begin()
  pair('尖头 圆顶',0,-64,'nose',lambda v:ball(0,-70,37 if v else 29,25 if v else 34,gold if v else ruby))
  for j in [-1,1]:
   def pod(v):
    X=j*75
    block(j*50,24,57,16,rim,-11,5)
    ball(X,8,21 if not v else 26,58 if not v else 73,blue if not v else pumpkin)
    block(X,57,35 if not v else 43,13,ink,8)
    block(X,10,39 if not v else 49,12,snow,15)
   pair('左助推 左加力' if j<0 else '右助推 右加力',j*75,55,'jet',pod)
  pair('单喷口 双喷口',0,72,'jet',lambda v:[block(x,73,22 if v else 39,25,ink,0,6) for x in ([-14,14] if v else [0])])
 elif n==8:
  ball(0,14,124,56,gold);block(0,-38,82,32,red)
  for i in [-44,7,58]:window(i,11,1.014)
  block(-113,15,42,19,rim)
  begin()
  def scope(v):
   block(0,-67,13,49,teal);block(14,-87,42,15,ink,9)
   if v:ball(33,-86,12,18,lemon,19)
   else:block(33,-87,9,19,glass,19)
  pair('潜望镜 照明镜',0,-48,'scan',scope)
  pair('静音桨 快速桨',-142,14,'spin',lambda v:rotor(-142,14,v,36))
  pair('短鳍 长鳍',-9,49,'fin',lambda v:ball(-24,55,59 if v else 36,12,red if v else teal,0,-19))
  def sensor(v):
   block(122,9,19,47,ink)
   if v:
    for y in [-4,21]:dot(138,y,13,blue,9)
   else:dot(134,9,20,lemon,7)
  pair('探照灯 双声呐',127,9,'light',sensor)
 elif n==9:
  block(0,31,266,49,ruby,1,18);block(0,7,293,18,snow,1,8);block(0,53,218,16,navy)
  block(28,-17,166,44,snow)
  for i in range(4):block(-26+36*i,-14,22,21,seaBlue,15)
  block(33,-39,175,10,teal,5)
  begin()
  def paddle(v):
   for j in range(6+v*3):
    a=j*pi*2/(6+v*3)
    bar(-72,29,-72+40*cos(a),29+40*sin(a),14,teal if v else toast)
   ring(-72,29,29,5,lemon,12);bolt(-72,29,13)
  pair('六叶轮 九叶轮',-72,29,'drum',paddle)
  pair('短烟囱 双烟囱',-7,-47,'steam',lambda v:[(block(x,-62,23,44,red),block(x,-84,27,9,ink))for x in ([-24,8] if v else [-7])])
  pair('小旗 飘带',93,-43,'tiltTail',lambda v:flag(93,-43,v))
  pair('单窗 双窗',79,33,'light',lambda v:[window(x,33,.72)for x in ([55,94] if v else [75])])
 finish()
navy='235180'
if 'travel' in sys.argv:
 for i in range(5,10):travel(i)
def beast(n):
 f=palette[n]
 def begin():start(n,['机器人','机械狗','独角仙','机械恐龙','螃蟹'][n-10],['挥手巡逻','摇尾快跑','展翅起飞','甩尾前进','横着走'][n-10])
 def claw(x,y,j,v):
  bar(x,y,x+29*j,y-25,14,rim)
  X=x+j*47;Y=y-42
  if not v:
   for i in [-1,1]:
    ball(X+15*i,Y,11,25,red if n==14 else teal,1,-17*i)
   ball(X,Y+12,24,14,red if n==14 else teal,2)
  else:
   block(X,Y,39,39,gold,0,12);bolt(X,Y)
  bolt(x,y,8)
 def foot(x,y,v):
  if v:wheel(x,y+17,1,C,26)
  else:
   block(x,y,25,46,rim);block(x+6,y+26,52,33,C,4,14);block(x+7,y+42,56,9,ink,6)
   bolt(x,y)
 def tail(x,y,v):
  bar(x,y,x-54,y-29 if v else y-15,17,C)
  if v:rotor(x-55,y-35,0,25)
  else:ball(x-54,y-22,16,27,white,0,37)
  bolt(x,y)
 if n==10:
  block(0,19,113,81,pool,0,15);block(0,-38,144,77,teal,0,23)
  visor(0,-39,1.38,27)
  for i in [-1,1]:block(i*74,-41,17,41,gold)
  bar(0,-68,0,-94,6,ink);dot(0,-95,10,ruby)
  for i in [-1,1]:wheel(i*35,69,0,teal,24)
  begin()
  for j in [-1,1]:pair('左钳 左拳' if j<0 else '右钳 右拳',j*58,18,'arm',lambda v:claw(j*58,18,j,v))
  pair('马达 电池',0,19,'motor',lambda v:engine(0,19,v))
  pair('尾巴 风扇',-39,52,'tiltTail',lambda v:tail(-39,52,v),-1)
 if n in [11,13]:
  block(-25,10,167,75,f,0,20);block(-25,37,117,18,cream2,21)
  ball(69,-22,65,57,f,5);ball(104,-6,46,26,cream2,31)
  ball(139,-13,13,12,ink,45)
  dot(82,-37,11,ink,49);dot(85,-42,3,snow,59)
  dot(58,-17,8,pink,48)
  if n==13:
   for i in range(6):ball(-87+i*22,-32-i*2,11,21,pumpkin,-15,25)
  else:
   block(17,4,16,56,ruby,21);dot(17,23,10,gold,39)
  begin()
  for j in [-1,1]:
   x=-72 if j<0 else 43
   pair('后腿 后轮' if j<0 else '前腿 前轮',x,45,'foot',lambda v:foot(x,45,v))
  pair('绒尾 扇尾' if n==11 else '骨尾 风尾',-99,3,'tiltTail',lambda v:tail(-99,3,v))
  def ear(v):
   if n==11:
    ball(33,-35,20,41,wood if v==0 else ink,0,-12 if v==0 else -40);bolt(33,-55,9,38)
   else:
    for i in range(1+2*v):ball(55+18*i,-78,10,25,lemon if v==0 else red,0,25)
  pair('长耳 飞耳' if n==11 else '单角 三角',43,-57,'ear',ear)
 if n==12:
  ball(-9,13,92,72,ruby)
  for x in [-72,-9,53]:
   for j in [-1,1]:bar(x,10,x+20+18*j,81,10,ink,-58)
  ball(78,20,49,42,ink,21);dot(93,7,11,snow,53);dot(96,6,6,black,64)
  begin()
  for j in [-1,1]:
   x=-27+j*32
   def flap(v):
    ball(x+j*39,-23,29,58 if not v else 79,pumpkin if v else blue,0,41*j)
    for d in [12,31]:dot(x+j*(25+d*.68),-10-d,8,lemon,41)
    bolt(x,18,8)
   pair('左蓝翼 左长翼' if j<0 else '右蓝翼 右长翼',x,18,'flap',flap)
  def horn(v):
   bar(102,14,160,-16,17,ink)
   if v:bar(135,0,149,-38,9,ink)
   ball(164,-18,10,23,gold,0,-18);bolt(102,14)
  pair('弯角 叉角',102,14,'blade',horn)
  pair('马达 电池',-4,45,'motor',lambda v:engine(-4,45,v))
 if n==14:
  ball(0,6,96,56,pumpkin)
  for j in [-1,1]:
   bar(32*j,0,39*j,-55,14,pumpkin)
   dot(j*39,-58,21,snow);dot(39*j,-59,13,ink,14);dot(39*j+4,-64,4,snow,22)
   dot(46*j,4,9,pink,45)
  ball(0,11,16,9,ink,46)
  begin()
  for j in [-1,1]:pair('左大钳 左锤' if j<0 else '右大钳 右锤',j*82,12,'arm',lambda v:claw(j*82,12,j,v))
  for j in [-1,1]:
   def crab(v):
    if v:wheel(j*60,61,0,pumpkin,30)
    else:
     for i in range(3):
      X=30+i*27
      bar(j*X,39,j*(X+23),63,12,red)
      bar(j*(X+23),63,j*(X+18),83,11,pumpkin)
      bolt(j*X,39,7)
   pair('左蟹脚 左滚轮' if j<0 else '右蟹脚 右滚轮',54*j,40,'foot',crab)
 finish()
cream2='ffeab8'
if 'friends' in sys.argv:
 for i in range(10,15):beast(i)

def park(n):
 def begin():start(n,['风车','摩天轮','旋转木马','旋转茶杯','灯塔'][n-15],['迎风旋转','升到最高处','上下起伏','公转与自转','照亮航道'][n-15])
 def base(w):
  block(0,86,w,20,teal,0,9);block(0,74,w-20,13,gold)
 def passenger(x,y,v):
  if v:
   for i in [-1,1]:ball(x+i*5,y-24,4,11,snow,1,i*12)
  dot(x,y-12,14,snow if v else gold)
  for i in [-1,1]:dot(x+i*5,y-14,2,ink,13)
  block(x,y+6,49,8,white,20)
  block(x,y+13,45,17,orchid if v else red,16,7)
  dot(x,y+12,4,butter,24)
 if n==15:
  base(165);block(0,12,99,131,cream2,1,13)
  for i in range(6):block(0,-49-i*7,130-i*18,13,red)
  block(0,53,32,42,wood,36,8)
  begin()
  def sails(v):
   for i in range(6 if v else 4):
    a=i*360/(6 if v else 4)+26
    x=sin(a*pi/180);y=cos(a*pi/180)
    bar(0,-23,67*x,67*y-23,7,wood)
    block(x*45,y*45-23,16 if v else 23,45,blue if v else gold,9,5,a)
    dot(50*x,50*y-23,4,snow,16)
   bolt(0,-23,13)
  pair('四叶片 六叶片',0,-23,'spin',sails)
  for i in [-1,1]:
   pair('左齿轮 左花轮' if i<0 else '右齿轮 右花轮',i*58,51,'drum',lambda v:rotor(i*58,51,1,24) if v else wheel(i*58,51,1,toast,19))
  pair('小旗 飘带',0,-68,'tiltTail',lambda v:flag(0,-65,v),-1)
 if n==16:
  base(183)
  for j in [-1,1]:bar(0,-11,j*54,72,13,red)
  ring(0,-11,68,5,teal,0)
  for i in range(8):
   a=i*pi/4
   bar(0,-11,sin(a)*66,cos(a)*66-11,5,toast)
  bolt(0,-11,14);begin()
  for j in range(4):
   x,y=[(-68,-11),(0,-79),(68,-11),(0,57)][j]
   pair(['左小鸡 左小兔','上小鸡 上小兔','右小鸡 右小兔','下小鸡 下小兔'][j],0,-11,'gondola',lambda v:passenger(x,y,v))
 if n==17:
  base(272)
  for j in [-1,0,1]:block(j*85,5,8,145,toast)
  for i in range(9):block(0,-47-i*5,269-27*i,9,red if i%3 else gold)
  for i in range(-5,6):dot(i*24,-41,12,white if i%2==0 else red,21)
  begin()
  def horse(x,v):
   F=pool if v else candy
   ball(x,21,32,14,F)
   for j in [-1,1]:bar(x+17*j,21,x+24*j,43,8,wood)
   ball(x+18,3,11,23,F,6,24)
   ball(x+28,-6,17,11,F,8)
   dot(x+29,-8,3,ink,18);ball(x-29,16,6,14,gold,2,44)
   if v:ball(x,11,16,8,white,15,-24)
  for j in range(3):pair(['左木马 左飞马','中木马 中飞马','右木马 右飞马'][j],85*(j-1),13,'pony',lambda v:horse(85*(j-1),v))
  pair('小旗 飘带',0,-67,'tiltTail',lambda v:flag(0,-67,v))
 if n==18:
  ball(0,66,169,34,orchid);ball(0,57,169,28,candy,6)
  block(0,7,16,97,teal)
  for i in range(-3,4):ball(i*11,-36,21,26,gold if i%2 else candy,0,-i*19)
  begin()
  for j in range(3):pair(['左红杯 左紫杯','中红杯 中紫杯','右红杯 右紫杯'][j],0,36,'cup',lambda v:passenger(102*(j-1),32+13*(j%2),v))
  pair('糖风车 蓝风车',0,-42,'drum',lambda v:rotor(0,-42,v,46))
 if n==19:
  for i in [-1,1]:bar(i*40,65,i*25,-54,10,ink)
  for i in range(5):block(0,60-i*23,91-i*7,26,white if i%2==0 else ruby,3)
  base(182);block(0,-47,106,13,ink);block(0,-67,68,36,lemon);ball(0,-87,49,18,red)
  window(0,18,.88)
  begin()
  pair('金灯 蓝灯',0,-66,'beacon',lambda v:window(0,-66) if v else dot(0,-66,16,gold))
  for i in [-1,1]:
   pair('左浮标 左小船' if i<0 else '右浮标 右小船',i*102,54,'float',lambda v:passenger(i*102,48,0) if v else (ball(i*102,51,21,22,red),block(i*102,51,43,10,snow,18),dot(i*102,28,7,gold)))
  pair('旗帜 风向袋',-42,-46,'tiltTail',lambda v:flag(-42,-46,v))
 finish()
if 'park' in sys.argv:
 for i in range(15,20):park(i)
if len(catalog)==20:
 Path('Island/Workshop.json').write_text(json.dumps(catalog,ensure_ascii=False,indent=1))
