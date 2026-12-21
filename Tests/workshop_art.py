from pathlib import Path
import json
from PIL import Image
root=Path('Island')
models=json.loads((root/'Workshop.json').read_text())
assert len(models)==len({m['name'] for m in models})==20
heads=set()
for n,m in enumerate(models):
 def asset(name):
  im=Image.open(root/'Assets.xcassets'/'Workshop'/(name+'.imageset')/(name+'.png'))
  assert im.getbbox() and im.width>=30
  return im.tobytes()
 base=asset('base'+str(n));heads.add(hash(base))
 assert len(m['parts'])==8
 assert len(set(p['name'] for p in m['parts']))==8
 for i in range(0,8,2):
  a,b=m['parts'][i:i+2]
  assert asset(a['image'])!=asset(b['image'])
  for v in (a,b):
   assert abs(v['x'])+v['w']/2<225 and abs(v['y'])+v['h']/2<120,(n,v)
 assert asset('poster'+str(n))
assert len(heads)==20
print('PASS 20 distinct bodies, 160 part choices, 20 thumbnails, bounds and variant check')
