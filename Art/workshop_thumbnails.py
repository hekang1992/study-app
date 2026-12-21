from PIL import Image
from pathlib import Path
import sys
src=Path(sys.argv[1])
dest=Path(__file__).resolve().parents[1]/'Island/Assets.xcassets/Workshop'
def split(file,w,h,cols,keys):
 im=Image.open(src/file)
 for i,k in enumerate(keys):
  x=i%cols*w;y=i//cols*h
  a=im.crop((x,y,x+w,y+h))
  a=a.crop(a.getbbox())
  a.save(dest/(k+'.imageset')/(k+'.png'))
split('icons.png',148,148,16,['build%d_%d'%(i,j)for i in range(20)for j in range(8)])
split('shelf.png',540,308,5,['poster%d'%i for i in [*range(12),13,12,*range(14,20)]])
