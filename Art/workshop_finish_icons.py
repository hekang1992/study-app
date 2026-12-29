"""Update the catalogue and pick bounds from workshop_finish.py's output."""
import json, base64
import numpy as np
from PIL import Image
from pathlib import Path

project = Path(__file__).resolve().parents[1]
app = project / 'Island'
sheet = Image.open(project/'work/hands/sheet.png')
parts = json.loads((app/'ModuleList.json').read_text())
assert sheet.size == (2640,2660)
for k in range(31):
    lib = json.loads((app/f'Loose{k}.json').read_text())
    for piece in (p for p in parts if p['kit']==k):
        for node in lib['models']['brick'+str(piece['id'])]['children']:
            if not node['name'].startswith('WorkshopFinish '):
                continue
            data = base64.b64decode(lib['meshes'][node['mesh']]['vertices'])
            pos = np.frombuffer(data,'<f4').reshape(-1,6)[:,:3]+node['p']
            # Keep the saved centre fixed. Include the overhang on both sides.
            extent = np.ceil(2*np.abs(pos).max(axis=0)*1000)/1000
            piece['size'] = np.maximum(piece['size'],extent).tolist()
    if k == 20:
        continue
    i = k if k < 20 else k-1
    x,y=i%5*528,i//5*380
    image=sheet.crop((x,y,x+528,y+380))
    box=image.getbbox()
    assert box and box[0]>0 and box[1]>0 and box[2]<528 and box[3]<380,(i,box)
    image.crop(box).save(app/'Assets.xcassets/Workshop'/f'poster{i}.imageset'/f'poster{i}.png')
(app/'ModuleList.json').write_text(json.dumps(parts,ensure_ascii=False,indent=1))
