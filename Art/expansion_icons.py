"""Run after Blender finishes Art/expansion.py."""
from pathlib import Path
from PIL import Image
import json
root=Path(__file__).resolve().parents[1]
app=root/'Island'
assets=app/'Assets.xcassets'
directory=root/'work/expansion'
kits=json.loads((app/'Workshop.json').read_text())
bricks=json.loads((app/'ModuleList.json').read_text())
def cell(img,i,n,w,h):
    x=i%n*w
    y=i//n*h
    return img.crop((x,y,x+w,y+h))
def save(name,image,folder='Workshop'):
    dest=assets/folder/(name+'.imageset')
    dest.mkdir(exist_ok=True)
    filename=name+'.png'
    assert image.getbbox(),name
    image.save(dest/filename)
    (dest/'Contents.json').write_text(json.dumps(dict(info=dict(author='xcode',version=1),
        images=[dict(filename=filename,idiom='universal',scale='1x')])))
for prefix,w,h in [('poster',520,390),('base',360,260)]:
    img=Image.open(directory/(prefix+'.png'))
    for i in range(10):save(prefix+str(20+i),cell(img,i,5,w,h))
img=Image.open(directory/'bricks.png')
for i,b in enumerate(bricks[277:]):
    tile=cell(img,i,12,184,184)
    save('brick'+str(b['id']),tile,'Loose')
    for part in kits[b['kit']-1]['parts']:
        if part['name']==b['title']:save(part['image'],tile)
