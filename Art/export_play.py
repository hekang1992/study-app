"""Blender 4.5, run with -b -P Art/export_play.py -- folder-with-blend-files."""
import bpy,json,sys,struct,base64,hashlib
from pathlib import Path
source=Path(sys.argv[sys.argv.index('--')+1]).resolve()
target=Path(__file__).resolve().parents[1]/'Island'/'ToyMeshes.json'
sys.path.insert(0,str(Path(__file__).resolve().parent))
from mesh_export import visit,meshes,models
for prefix,frame,roots in [('01',1,{'bunny':'Yaya | jump','chick':'Pip | skip'}),('02',44,{'dino':'Tangerine | feet','butterfly':'Papillon | flight'}),('03',1,{'train':'Rail | displacement'}),('06',89,{'toast':'Layer 0','salad':'Layer 1','slice':'Layer 2','cheese':'Layer 3'}),('07',33,{'sub':'Rescue submarine','fish':'Fish 0'})]:
 bpy.ops.wm.open_mainfile(filepath=str(next(source.glob(prefix+'*.blend'))),load_ui=False,use_scripts=False)
 bpy.context.scene.frame_set(frame)
 for name,n in roots.items():models[name]=visit(bpy.data.objects[n],True)
target.write_text(json.dumps(dict(meshes=meshes,models=models),separators=(',',':')))
print('Exported',len(models),'models',len(meshes),'shared meshes',target.stat().st_size)
