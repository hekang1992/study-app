from pathlib import Path
from PIL import Image
import json
out=Path(__file__).resolve().parents[1]/'Island'
img=Image.open(out.parent/'work/flow/modules.png')
assets=out/'Assets.xcassets/Loose'
assets.mkdir(exist_ok=True)
info=dict(author='xcode',version=1)
(assets/'Contents.json').write_text(json.dumps(dict(info=info)))
for item in json.loads((out/'ModuleList.json').read_text()):
 if item['kit']>20:continue  # Written by expansion_icons.py
 i=item['id'];x=i%16*160;y=i//16*160
 part=img.crop((x,y,x+160,y+160));assert part.getbbox(),item
 name='brick'+str(i);p=assets/(name+'.imageset')
 p.mkdir(exist_ok=True)
 part.save(p/(name+'.png'))
 (p/'Contents.json').write_text(json.dumps(dict(info=info,images=[dict(filename=name+'.png',scale='1x',idiom='universal')])))
img.thumbnail((590,660));img.save(out.parent/'work/flow/thumb.png')
