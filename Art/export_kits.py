"""Export analytic solid geometry for products and food from the original 3D design files."""
import workshop as m
from world import I, carrot, tomato, corn,render
import json
from pathlib import Path
out={}
def save(key):
 out[key]=[[round(x,6) for x in row] for row in I]
 I.clear()
def start(n,name,action):
 global current,part
 current=n;part=0;m.C=m.palette[n]
 save('base'+str(n))
def pair(names,x,y,anim,draw,stack=1):
 global part
 for option in (0,1):
  draw(option);save('build%d_%d'%(current,part));part+=1
m.start=start;m.pair=pair;m.finish=lambda:None
for i in range(20):[m.truck,m.travel,m.beast,m.park][i//5](i)
for fun in [carrot,tomato,corn]:
 fun();save(fun.__name__)
Path('Island/ToySolids.json').write_text(json.dumps(out,separators=(',',':')))
print('solids',len(out),sum(map(len,out.values())))
