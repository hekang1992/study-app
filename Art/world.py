from PIL import Image,ImageDraw,ImageFont,ImageFilter
from pathlib import Path
import numpy as np,json,random,sys,subprocess,math
from math import sin,cos,pi
A=Path('Island/Assets.xcassets')
A.mkdir(exist_ok=True)
info=dict(author="xcode",version=1)
(A/'Contents.json').write_text(json.dumps(dict(info=info)))
def asset(name,img):
 icon=name=='AppIcon'
 path=A/(name+('.appiconset' if icon else '.imageset'))
 path.mkdir(exist_ok=True)
 im=dict(filename=name+'.png',idiom='universal')
 if icon:im.update(size='1024x1024',platform='ios')
 else:im.update(scale='1x')
 (path/'Contents.json').write_text(json.dumps(dict(info=info,images=[im])))
 img.save(path/(name+'.png'))
 im=img.copy();im.thumbnail((950,520));im.save('work/'+name+'.png')
white='fff9e8';pink='ff9188';dark='3f2522';wood='ac5930';toast='e99149';butter='ffd76b';red='fa4935';gold='ffb31e';leaf='50b738';green='219257';teal='119c9f';blue='36b9eb';aqua='94ebed'
I=[]; rot=(0,0,0)
def b(x,y,z,w,h,d,f,r=-1,t=0,u=0,v=0):
 I.append([x,y,z,w,h,d,min(r,w*.98,h*.98,d*.98),u,t,v,int(f,16)])
def s(x,y,z,w,f):b(x,y,z,w,w,w,f)
def box(x,y,z,w,h,d,f,r=.075,t=0,u=0,v=0):b(x,y,z,w,h,d,f,r,t,u,v)
def render(name,span=3,angle=13,center=1.3,w=384,h=None,samples=22,sky=None,save=True):
 if not h:h=w
 if fast:w,h,samples=w//2,h//2,3
 lines=[[w,h,span,angle,center,samples]]+I
 data=('\n'.join(' '.join(map(str,l))for l in lines)+'\n').encode()
 img=Image.frombytes('RGBA',(w,h),subprocess.check_output(['work/render'],input=data))
 I.clear()
 if sky:img=Image.alpha_composite(sky(w,h),img).convert('RGB')
 img=img.filter(ImageFilter.GaussianBlur(.42 if not fast else .54))
 if save:asset(name,img)
 return img
def face(z,y,k=1,side=.32):
 for i in [-1,1]:
  x=i*side*k
  b(x,y,z,.082*k,.062*k,.103*k,dark)
  s(x-.019*k,y-.05*k,z+.038*k,.022*k,'ffffff')
  b(i*.53*k,y+.085*k,z-.145*k,.123*k,.041*k,.075*k,pink,-1,0,0,i*21)
def bunny():
 b(0,0,.58,.55,.46,.54,'ffc13c')
 for i in [-1,1]:
  b(.34*i,-.22,.164,.244,.272,.16,white)
  b(.535*i,-.22,.62,.155,.175,.266,white,-1,(-41 if i==1 else 36))
  b(.38*i,.05,2.16,.202,.184,.535,white,-1,14*i)
  b(.39*i,-.07,2.165,.106,.08,.394,'ffafa1',-1,i*14)
 b(0,-.04,.886,.56,.51,.181,'fa6538')
 b(.18,-.545,.784,.181,.129,.234,'ff6731',-1,-35)
 b(0,0,1.433,.86,.668,.691,white)
 face(1.535,-.623)
 b(0,-.674,1.454,.055,.026,.034,'ad5643')
 for i in [-1,1]:b(.038*i,-.673,1.399,.052,.022,.017,dark,-1,-i*20)
 for i in [-1,1]:b(.114*i,-.134,2.232,.081,.084,.184,leaf,-1,52*i)
def chick():
 b(0,0,.686,.676,.564,.626,'ffcf34')
 face(.79,-.522,.84)
 b(0,-.596,.661,.131,.112,.068,'ff8124')
 for i in [-1,1]:
  b(.667*i,0,.616,.146,.19,.265,'ffb62e',-1,i*51)
  b(.23*i,-.09,.101,.166,.194,.087,'ff8320')
  b(.059*i,-.037,1.31,.07,.068,.162,'ffb529',-1,i*34)
def greens(z,k=1):
 for i in [-1,1,0]:
  b(.24*i*k,0,z+.17*k,.145*k,.138*k,(.43 if i==0 else .395)*k,leaf if i else '85ce35',-1,48*i)
def carrot():
 b(0,0,.843,.405,.396,.639,'ff7920')
 b(0,0,.49,.256,.269,.474,'ff791a')
 b(0,0,1.021,.457,.436,.444,'ff851c')
 for x,y,z in [(-.212,-.36,.995),(.18,-.341,.763),(-.12,-.235,.475)]:b(x,y,z,.104,.035,.022,'dc5415')
 greens(1.384)
def tomato():
 b(0,0,.63,.71,.654,.61,'ff4434')
 for j in range(5):
  k=j*72;a=k*pi/180
  b(-.244*sin(a),.244*cos(a),1.21,.111,.27,.064,'54b530',-1,0,-14,k)
 b(.02,0,1.33,.069,.075,.18,green,-1,13)
def corn():
 b(0,0,.83,.398,.4,.731,gold)
 for i in range(10):
  a=i*pi/5
  for j in range(7):
   R=.34*(1-(max(j-4,0)/4)**2)
   b(R*sin(a),R*cos(a),.438+j*.175,.115,.117,.115,['ffbf21','ffdb44'][i%2])
 for i in [-1,1]:b(i*.25,-.197,.568,.216,.245,.613,leaf if i>0 else green,-1,i*27)
def veggies():
 carrot();render('carrot',2.33,11,.99)
 tomato();render('tomato',1.88,15,.76)
 corn();render('corn',1.99,11,.826)
 for i in range(3):b(.4*(i-1),-.2*(i%2),.22,.26,.19,.159,'ffd490',-1,23-17*i)
 render('seed',1.69,24,.19)
 greens(.26,1.31);b(0,0,.265,.082,.07,.254,leaf);render('sprout',1.98,9,.519)
 for n in ['pot','soup']:
  b(0,0,.404,1.028,.817,.514,'e74428')
  for j in range(22):
   a=j*.024
   b(0,0,.307+a,1.003+.08*a,.817+.056*a,.221,red)
  b(0,0,.881,1.1,.867,.126,'ffdf91')
  b(0,0,.96,.954,.744,.087,'ffb12c' if n=='soup' else '753322')
  for i in [-1,1]:
   box(1.113*i,0,.684,.31,.206,.111,'bb3e22',.103)
   s(.52*i,-.739,.551,.051,'ffe6ac')
  if n=='soup':
   for j in range(8):s(.64*cos(2*pi*j/8),.448*sin(2*pi*j/8),1.007,.104,[leaf,gold,red][j%3])
  render(n,3.05,28,.582,560)
 box(.21,0,.61,.63,.546,.55,'2bbfd4',.321)
 box(.21,0,1.051,.622,.528,.085,'85f2ee')
 for i in range(22):
  a=i*pi/21;b(.784*cos(a)+.184,0,.779+.981*sin(a),.102,.11,.136,teal)
 box(-.666,0,.83,.122,.143,.661,'32c7d6',.084,-50)
 b(-1.103,0,1.22,.29,.272,.13,butter,-1,-53)
 render('can',3,17,.894)
 s(0,0,1,.682,'ffd43f');face(1.166,-.61,.813)
 b(0,-.672,.989,.081,.027,.061,dark)
 for i in range(10):
  a=i*36;b(.939*sin(a*pi/180),0,1+.939*cos(a*pi/180),.085,.091,.166,'ffac24',-1,a)
 render('sun',2.53,6,1)
 b(0,0,.357,1,.48,.32,red);b(0,0,.472,1.008,.5,.203,white)
 box(0,0,1.236,.043,.046,.76,wood)
 for j in range(12):
  a=.644-j*.052;box(-a/2-.049,0,.786+j*.094,a/2,.078,.07,white)
  if j<8:box(a/2+.056,0,.786+j*.094,a/2,.076,.062,gold)
 box(.183,0,1.866,.181,.057,.102,red)
 render('boat',2.34,15,1)
 bunny();render('bunny',3.025,11,1.321,650)
 chick();render('chick',2.025,11,.713)
 bunny();icon=render('icon',2.225,10,1.516,1024,save=False);bg=Image.new('RGB',icon.size,'#78dbc4');bg.paste(icon,mask=icon.getchannel('A'));asset('AppIcon',bg)
fast='--fast' in sys.argv
if 'sprites' in sys.argv:veggies()
def at(fn,x,y,z=0,k=1,angle=0):
 start=len(I);a=angle*pi/180;fn()
 for ob in I[start:]:
  X,Y,Z=ob[:3];ob[:3]=[x+k*(X*cos(a)-Y*sin(a)),y+k*(X*sin(a)+Y*cos(a)),z+Z*k]
  for j in range(3,7):ob[j]*=k
  ob[9]+=angle
def daisy():
 for i in range(6):a=i*pi/3;s(.13*cos(a),.13*sin(a),.087-.047*sin(a),.095,white)
 s(0,-.034,.149,.093,gold)
def bush(x,y,z,size):
 for i in range(4):
  s(x+size*.32*(i-1.5),y+size*.1*(i%2),z+size*.15,size*random.uniform(.31,.58),random.choice(['77c832','44bc61','5bc53d']))
def tree(x,y,k=1,z=0,pine=False):
 b(x,y,z+.52*k,.14*k,.14*k,.68*k,'9f542e')
 if pine:
  for j in range(3):
   sz=.65-.111*j;b(x,y,z+k*(.86+j*.424),sz*k,sz*k,.57*k,['17885a','1aa461','5cc545'][j])
 else:
  clr=random.choice(['7fcb30','5ac137','45be45','8ed338'])
  for dx,dy,dz,r0 in [(0,0,1.66,.77),(-.4,0,1.32,.54),(.37,.041,1.35,.58),(0,-.26,1.33,.54)]:s(x+dx*k,y+dy*k,z+dz*k,r0*k,clr)
  for dx,dy,dz in [(-.29,-.69,1.71),(.32,-.681,1.48),(.196,-.614,2.06)]:s(x+dx*k,y+dy*k,z+k*dz,k*.124,'ff6937')
def fence(n):
 for i in range(n):box(.58*i,0,.376,.114,.078,.402,'fff0cc',.075)
 for z in [.23,.53]:box(.29*(n-1),.077,z,.29*n,.067,.072,'edcc99',.04)
def house(farm=True):
 wall='f05239' if farm else 'ffdc96';roof='187274' if farm else 'd9452a'
 box(0,0,1,1.56,1.27,1.1,wall,.11)
 for j in range(14):box(0,0,2.03+j*.085,1.56-.103*j,1.265,.075,wall,.027)
 for i in [-1,1]:
  box(i*1.477,-1.26,1,.075,.079,1.012,white)
  box(.881*i,0,2.586,1.154,1.55,.12,roof,.087,38*i)
  for j in range(9):
   box(.88*i,-1.38+j*.344,2.69,1.153,.176,.146,['339698','1b8887'][j%2] if farm else ['ff6843','f65d39'][j%2],.115,38*i)
  box(i*.867,-1.604,2.62,1.158,.086,.114,white,.078,38*i)
  box(i*1.063,-1.29,1.036,.261,.062,.372,white)
  box(i*1.063,-1.364,1.036,.206,.056,.31,'60c1d0')
  box(i*1.063,-1.432,1.036,.041,.036,.336,white)
  box(i*1.063,-1.437,1.036,.229,.03,.039,white)
  box(i*1.063,-1.41,.606,.317,.154,.116,wood)
  for j in range(3):s(i*1.063+.185*(j-1),-1.473,.764,.112,leaf if j%2==0 else gold)
 box(0,0,3.386,.162,1.617,.143,roof,.108)
 box(0,-1.285,.759,.699,.082,.825,white)
 box(0,-1.37,.714,.583,.056,.73,'ae432b' if farm else teal)
 if farm:
  for i in [-1,1]:box(0,-1.435,.719,.823,.041,.052,white,.04,49*i)
  box(0,-1.441,.738,.044,.035,.74,white,.033)
 else:
  s(.346,-1.494,.695,.088,gold)
  for i in range(9):
   color=[red,white][i%2];x=.34*(i-4)
   box(x,-1.604,1.692,.172,.425,.074,color,.056,0,19)
   b(x,-1.979,1.51,.174,.077,.17,color)
  for i in range(3):s(.334*(i-1),-.33,3.948+(.135 if i==1 else 0),.38,white)
  box(0,-.325,3.656,.467,.271,.305,white,.125)
 b(0,-1.295,2.39,.387,.091,.389,white);b(0,-1.352,2.39,.295,.087,.298,butter)
 for i in [-1,1]:box(0,-1.438,2.39,.031,.031,.26,wood,.02,45*i)
 box(1.235,.66,2.651,.217,.231,.619,wall);box(1.235,.66,3.22,.271,.265,.131,white)
def mill():
 box(0,0,1.27,.61,.611,1.31,'ffebac',.37);b(0,0,2.61,.847,.81,.65,'f76036')
 s(0,0,3.27,.133,butter)
 box(0,-.598,.535,.221,.089,.419,wood)
def fan():
 for j in range(4):
  a=j*90+32
  box(0,0,0,.044,.053,1.24,wood,.04,a)
  box(.879*sin(a*pi/180),-.02,.879*cos(a*pi/180),.167,.063,.529,white,.062,a)
 s(0,-.083,0,.212,gold)
def sea(w,h):
 img=Image.new('RGBA',(w,h));d=ImageDraw.Draw(img)
 R=random.Random(7)
 for y in range(h):
  t=y/h;d.line((0,y,w,y),fill=(int(84-57*t),int(219-43*t),int(226+2*t)))
 for i in range(470):
  x=R.randint(0,w);y=R.randint(0,h);q=R.uniform(.002,.019)*w
  d.rounded_rectangle((x,y,x+q,y+w*.00145),w*.00072,fill='#'+R.choice(['73dfe8','a0f0ec','30c4df','87e7ee']))
 return img
def island():
 random.seed(9)
 for a,d,z,color in [(8.93,6.31,-.62,'61deda'),(8.68,6.075,-.569,'c3fff1'),(8.44,5.94,-.523,'ffca72'),(8.28,5.781,-.393,'ffe5a0'),(7.872,5.48,-.272,'70bb41'),(7.75,5.393,-.169,'a9db45')]:
  b(0,0,z-.685,a,d,.863,color)
 for j in range(76):
  x=random.uniform(-5,5);y=(abs(x)*.36-2.242)+sin(x)*.23
  b(x,y,-.064,.709,.571,.082,'ffe198')
 for i in range(6):b(0,-2.48-i*.396,-.127,.674,.38,.13,'ffe198')
 for i in range(10):box(-.08,-4.02-.258*i,-.142,.848,.124,.123,['e99f51','ffbb6e'][i%2],.043)
 for i in [-1,1]:
  for j in range(3):box(i*.745,-4.164-j*1.091,-.049,.094,.096,.319,wood)
 for x,y,k in [(-6.017,1.62,.92),(-5.568,2.66,1.14),(-4.236,3.68,1.12),(-2.551,4.119,.842),(-1.5,3,.79),(1.55,3.52,1.2),(2.74,3.37,1.02),(4.36,3.461,1.15),(5.22,2.715,.94),(6.12,1.241,.96),(6.69,.218,.69),(-6.77,-.13,.617)]:tree(x,y,k,-.24,y>2.6)
 at(house,-3.428,.752,-.106,1.053,11)
 at(lambda:house(False),3.574,.712,-.111,.962,-12)
 at(mill,0,2.341,-.034,.85)
 at(lambda:fence(5),-6.16,-1.324,-.199,.64,-24)
 at(lambda:fence(5),4.384,-1.926,-.177,.656,18)
 for j in range(3):
  box(-3.468,-1.704-.506*j,-.121,.992,.22,.072,'a4562c',.053)
  for i in range(5):at(lambda:greens(.09),-4.24+.386*i,-1.704-.506*j,-.066,.352)
 for x,y in [(-6.167,-.649),(5.72,-.34),(-1.686,1.33),(1.599,1.35),(3.84,-2.42),(-5.141,-2.04),(-1.56,-3.418),(5.214,-1.287)]:
  bush(x,y,-.116,.882)
 for i in range(78):
  x=random.uniform(-6.6,6.6);y=random.uniform(-3.84,1.4)
  if x*x/42+y*y/18>1 or (abs(x)<1.2 and y<0):continue
  at(daisy,x,y,-.032-.12*(x*x/42+y*y/18),random.uniform(.39,.775))
 for x,y in [(-7.391,-2.166),(7.536,-2.361),(-8.311,2.063),(7.76,2.969)]:
  for i in range(3):s(x+i*.441,y+.244*sin(i*3.8),-.725,.61-.12*i,'89b6ae')
 render('island',24,33,.44,2880,2160,31,sea)
 fan();render('fan',3.13,0,0,384)
def garden():
 random.seed(48)
 box(0,0,-.34,18,20,.34,'9fde58')
 for j in range(5): b(-7+j*4,9,0,5,3,2.991,['68c763','74d75d'][j%2])
 for i in range(14):
  tree(-10+i*1.56,5+sin(i*.7),random.uniform(1.1,2.19),0,i%3==1)
 at(house,-6.26,5,.06,1.29,12)
 at(lambda:fence(36),-10,2.5,0,1)
 for side in [-1,1]:
  tree(8.711*side,.597,1.97)
  tree(8.916*side,-6,1.674)
  bush(8*side,-3,.12,2.191)
 for x in range(-8,9,2):bush(x,2.192,0,1.01)
 for i in range(123):
  x=random.uniform(-10,10);y=random.uniform(-8,4)
  if abs(x)<6.2 and -3<y<1.8:continue
  if i%2==0:at(daisy,x,y,.033,random.uniform(.41,1.08))
  else:at(lambda:greens(0),x,y,.013,.362)
 for i in [-1,0,1]:
  x=i*4.103
  box(x,-.902,.199,1.871,1.765,.232,'ae602d',.206)
  box(x,-.902,.375,1.895,1.801,.165,'ffb457',.123)
  box(x,-.902,.494,1.7,1.619,.122,'94441f',.12)
  for j in range(132):
   b(x+random.uniform(-1.563,1.563),random.uniform(-2.358,.581),.601,.122,.095,random.uniform(.02,.087),random.choice(['a5582d','8b4121','b6642e','994522']))
 render('garden',24,37,.485,2688,2016,22)
def picnic():
 random.seed(55)
 box(0,0,-.31,18,20,.31,'9edd51')
 for i in range(15):tree(-11+i*1.653,5+sin(i*7),random.uniform(1.33,2.328),0,i%4==1)
 at(lambda:house(False),-6.3,4,0,1.53,13)
 for i in range(-9,10,2):bush(i,2.135,0,1.483)
 for i in range(60):at(daisy,random.uniform(-10,10),random.uniform(-3,3),.076,.82)
 box(0,-5,.361,14,5,.368,'fff0c7',.236)
 for i in range(27):box(i-13,-5,.726,.252,4.983,.014,'ffbaa0',.01)
 for j in range(10):
  box(0,-.5-j,.727,13.9,.243,.015,'ffbaa0',.01)
  for i in range(27):box(i-13,-.5-j,.741,.248,.244,.016,'ff9985',.009)
 b(0,-2.13,.74,3.21,1.85,.112,'e69947')
 b(0,-2.13,.795,3.04,1.76,.113,'ffd186')
 render('picnic',24,37,.485,2496,1872,22)
for fn in [island,garden,picnic]:
 if fn.__name__ in sys.argv:fn()
def decoration():
 import glob
 face=glob.glob('/System/Library/AssetsV2/com_apple_MobileAsset_Font8/*/AssetData/PingFang.ttc')[0]
 font=ImageFont.truetype(face,144,index=11)
 img=Image.new('RGBA',(920,257))
 for i,a in enumerate('芽芽奇趣岛'):
  tile=Image.new('RGBA',(224,224));d=ImageDraw.Draw(tile)
  for yy,stroke,f in [(116,19,'#126776'),(110,19,'#228c84'),(101,17,'#fffbdd'),(101,4,['#15956a','#46b83b','#ff8523','#ff6740','#109ab8'][i])]:
   d.text((112,yy),a,font=font,anchor='mm',fill=f,stroke_width=stroke,stroke_fill=f)
  img.alpha_composite(tile.rotate([8,-4,6,0,-9][i],resample=Image.Resampling.BICUBIC),(31+156*i,[27,9,14,8,24][i]))
 asset('logo',img)
 for i in range(5):
  a=i*72
  b(sin(a*pi/180)*.31,0,1+cos(a*pi/180)*.31,.223,.176,.394,'ffae1e',-1,a)
 s(0,-.025,1,.423,'ffd528')
 for i in [-1,1]:s(i*.143,-.421,1.044,.046,dark)
 render('star',1.64,3,1)
 for i in [-1,0,1]:b(.36*i,0,.73,.37,.412,.294 if i else .524,white)
 render('cloud',1.7,6,.746)
if 'decoration' in sys.argv:decoration()


def bay():
 random.seed(91)
 for sign in [-1,1]:
  x=sign*9.17
  b(x,4,-.81,3.5,3,.925,'80dfd0')
  b(x,4,-.558,3.24,2.49,.825,'ffeea1')
  b(x,4,-.396,2.918,2.214,.869,'92d952')
  tree(x+sign*.38,3.6,1.57,.36)
  tree(x-sign*1.49,4.2,.89,.35,True)
  bush(x-sign*1.46,3.4,.33,1.28)
  for j in range(6):s(x-1.5+j*.67,-6+sin(j),-.32,.811,'74afa6')
  for j in range(3):at(lambda:greens(.49),x-1.73+j*1.51,-6,.273,1.18)
  for j in range(3):
   X=sign*(3.12+j*2.076); Y=-6.05+sin(4*j)
   b(X,Y,.02,.72,.326,.332,'ff9250' if sign>0 else gold)
   s(X-sign*.419,Y-.211,.157,.057,dark)
   for d in [-1,1]:b(X+sign*.743,Y,.041+d*.094,.265,.141,.184,'ff7838',-1,-d*sign*25)
   for d in range(3):s(X-sign*(.84+d*.29),Y+sin(d)*.22,.124,.04+.02*d,'aeeefa')
 render('bay',24,33,.44,2304,1728,19,sea)
if 'bay' in sys.argv:bay()
