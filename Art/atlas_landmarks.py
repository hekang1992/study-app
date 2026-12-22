"""Run from Blender 4.5 with -b --factory-startup -P Art/atlas_landmarks.py.
Keep editable components in the .blend and batch by enamel for the iOS meshes.
Coordinates are in map units, with the camera on the negative Y side.
"""
import bpy, bmesh, json, sys
from math import sin, cos, pi
from pathlib import Path
from mathutils import Matrix, Vector, Euler

base = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(base / 'Art'))
from mesh_export import visit, meshes, models

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0
scene = bpy.context.scene
palette, roots = {}, {}
cream, milk, ink, sky = 'fff1cc','fffaf1','234467','55c5de'
honey, wood, red, leaf = 'ffb633','a85129','e84336','23895d'

def start(name, x, y):
    global group, parent
    group = bpy.data.collections.new(name)
    scene.collection.children.link(group)
    parent = bpy.data.objects.new(name, None)
    group.objects.link(parent)
    parent.location = (x, y, 0)
    roots[name] = parent

def part(name, color, pos, bm, angles=(0,0,0), edge=0):
    if edge:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=edge, segments=3, profile=.5, affect='EDGES')
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    for f in mesh.polygons: f.use_smooth = True
    if color not in palette:
        mat = bpy.data.materials.new('Glaze ' + color)
        mat.diffuse_color = [pow(int(color[i:i+2],16)/255,2.2) for i in (0,2,4)] + [1]
        mat.roughness = .39
        palette[color] = mat
    mesh.materials.append(palette[color])
    node = bpy.data.objects.new(name,mesh)
    group.objects.link(node)
    node.parent = parent
    node.location = pos
    node.rotation_euler = angles

def box(name,c,p,size,r=.025,a=(0,0,0)):
    bm=bmesh.new()
    bmesh.ops.create_cube(bm,size=1,matrix=Matrix.Diagonal((*size,1)))
    part(name,c,p,bm,a,min(r,min(size)*.45))

def ball(name,c,p,size,a=(0,0,0)):
    bm=bmesh.new()
    u,v=(10,6) if parent.name=='daisyPatch' else (16,10)
    bmesh.ops.create_uvsphere(bm,u_segments=u,v_segments=v,radius=1,matrix=Matrix.Diagonal((*size,1)))
    part(name,c,p,bm,a)

def roundel(name,c,p,r,h,a=(0,0,0)):
    bm=bmesh.new()
    bmesh.ops.create_cone(bm,cap_ends=True,segments=28,radius1=r,radius2=r,depth=h)
    part(name,c,p,bm,a,min(h*.3,r*.19,.035))

def turned(name,c,p,profile,detail=32,warp=None):
    bm=bmesh.new()
    rings=[]
    for r,h in profile:
        ring=[]
        for i in range(detail):
            t=i*2*pi/detail
            radius,z=warp(t,r,h) if warp else (r,h)
            ring.append(bm.verts.new((radius*cos(t),radius*sin(t),z)))
        if rings:
            prev=rings[-1]
            for i in range(detail):
                bm.faces.new((prev[i-1],prev[i],ring[i],ring[i-1]))
        rings.append(ring)
    for ring in (rings[0],rings[-1]): bm.faces.new(ring)
    part(name,c,p,bm)

def house(barn):
    roof, tile, trim = (('c53730','ff6141','ffb239') if barn else ('215194','397bea','6ac6fb'))
    wall = 'ffc05a' if barn else 'ffdda1'
    box('Brick course',wood,(0,0,.09),(1.66,1.27,.18),.07)
    box('Stucco',wall,(0,0,.62),(1.58,1.2,1.06),.064)
    box('Attic',wall,(0,0,1.09),(.99,1.18,.99),.035,(0,pi/4,0))
    for side in [-1,1]:
        angle=(0,side*.68,0)
        box('Eave',roof,(side*.465,0,1.42),(1.22,1.56,.14),.058,angle)
        for j in range(7):
            box('Barrel tile',tile if j%2 else roof,(side*.48,(j-3)*.215,1.49),
                (1.23,.207,.12),.058,angle)
        box('Gable border',cream,(side*.465,-.794,1.44),(1.26,.10,.16),.043,angle)
        box('Quoin',cream,(side*.71,-.59,.62),(.113,.10,1.03))
        box('Window frame',milk,(side*.494,-.61,.66),(.32,.09,.405))
        box('Window',ink,(side*.494,-.665,.66),(.259,.035,.333))
        box('Reflection',sky,(side*.494,-.687,.693),(.195,.023,.18))
        box('Planter',wood,(side*.494,-.71,.434),(.36,.17,.104))
        for k in range(-1,2):
            ball('Plants',leaf,(side*.494+k*.101,-.74,.517),(.063,.06,.067))
            ball('Blossoms',red if k else honey,(side*.494+k*.102,-.78,.56),(.044,.037,.046))
    roundel('Ridge',trim,(0,0,1.89),.093,1.70,(pi/2,0,0))
    box('Chimney',cream,(.54,.30,1.62),(.27,.285,.66),.044)
    box('Chimney rim',roof,(.54,.30,1.96),(.35,.35,.134),.04)
    box('Flue',ink,(.54,.30,2.028),(.18,.18,.018))
    for r,c,y in [(.225,cream,-.645),(.174,ink,-.70),(.129,sky,-.732)]:
        roundel('Attic skylight',c,(0,y,1.305),r,.066,(pi/2,0,0))
    for a in (0,pi/2):
        box('Glazing bars',cream,(0,-.77,1.305),(.046,.032,.309),.013,(0,a,0))
    box('Door frame',cream,(0,-.642,.50),(.57,.134,.90),.048)
    box('Door',roof if barn else '117a86',(0,-.723,.48),(.453,.056,.772),.026)
    if barn:
        for side in [-1,1]:
            box('Cross buck',cream,(0,-.764,.485),(.064,.037,.801),.014,(0,.51*side,0))
    else:
        roundel('Porthole',honey,(0,-.762,.675),.105,.033,(pi/2,0,0))
        roundel('Porthole glass',ink,(0,-.787,.675),.077,.035,(pi/2,0,0))
        ball('Knob',honey,(.141,-.777,.39),(.045,)*3)
    box('Step',cream,(0,-.80,.065),(.68,.35,.13),.05)

start('blueCottage',-2,1.8)
house(False)
start('orchardBarn',1.8,1.8)
house(True)
start('pennantTower',-3,-1)
turned('Stone drum',cream,(0,0,0),[(.37,0),(.43,.04),(.43,.15),(.385,.19),(.365,1.12),(.43,1.19),(.43,1.30)])
roundel('Pale gold belt',honey,(0,0,1.17),.442,.09)
for a in (-.84,.24,1.32):
    for r,c,y in [(.126,wood,.366),(.084,ink,.383)]:
        roundel('Round window',c,(y*sin(a),-y*cos(a),.755),r,.04,(pi/2,0,a))
turned('Tiled spire',red,(0,0,1.26),[(.50,0),(.535,.038),(.527,.096),(.32,.322),(.33,.36),(.279,.389),(.083,.672),(.02,.7)])
roundel('Mast',wood,(0,0,2.00),.025,.447)
ball('Finial',honey,(0,0,1.926),(.09,)*3)
box('Pennant',sky,(.153,0,2.14),(.306,.05,.168),.024)
start('orchardApple',-1.6,-1)
turned('Dimpled apple','f33935',(0,0,0),[(.02,.026),(.122,.002),(.18,.026),(.24,.141),
    (.271,.272),(.252,.38),(.21,.444),(.14,.465),(.075,.449),(.018,.417)],30,
    lambda t,r,z:(r*(1+.03*cos(5*t)),z+.008*cos(5*t)))
roundel('Stem',wood,(.014,0,.498),.023,.184,(0,.23,0))
ball('Leaf',leaf,(.11,0,.54),(.135,.066,.042),(0,-.45,.1))
ball('Glaze',milk,(-.117,-.194,.397),(.046,.014,.027),(.53,0,-.56))

start('picnicStack',1.2,-1)
# Individual profiles meet at their support surfaces, including the lettuce's flat centre.
turned('Plate',milk,(0,0,0),[(1.05,0),(1.26,.03),(1.48,.115),(1.51,.16),
    (1.48,.2),(1.422,.204),(1.18,.123),(.96,.116)],48)
turned('Glazed rim','38afbf',(0,0,0),[(1.48,.118),(1.51,.133),(1.515,.172),(1.5,.182),(1.49,.182)],48)
turned('Heel','db722a',(0,0,.116),[(.75,0),(.91,.048),(1.01,.17),(1,.263),(.95,.303)],40)
roundel('Pattie','904221',(0,0,.536),1.006,.234)
box('Cheddar',honey,(0,0,.701),(1.737,1.737,.096),.045,(0,0,.32))
roundel('Tomato',red,(0,0,.83),1.006,.162)
def ruffle(t,r,z):
    k=max(0,(r-.68)*2.3)
    return r+.052*sin(t*12)*k,z+.066*k*cos(t*12)
turned('Ruffled lettuce','81c836',(0,0,.911),[(.68,0),(.96,.035),(1.1,.018),(1.14,.06),
    (1.11,.118),(.96,.12),(.68,.14)],72,ruffle)
turned('Brioche','f39332',(0,0,1.051),[(.69,0),(.99,.03),(1.018,.09),(.995,.22),
    (.92,.32),(.77,.417),(.52,.492),(.24,.53),(.025,.54)],44)
for j in range(19):
    t=2.4*j
    r=.75*((j+.5)/19)**.5
    ball('Sesame',cream,(r*cos(t),r*sin(t),1.594-.259*r*r-.107*r**4),
         (.071,.029,.017),(0,.55*r,t+.47*sin(t*3)))
start('daisyPatch',3,-1)
for j,(x,y,h,c) in enumerate([(-.21,-.014,.229,'ff7391'),(0,.111,.314,honey),(.21,-.045,.184,milk)]):
    roundel('Stem',leaf,(x,y,h/2),.023,h)
    for k in [-1,1]:
        ball('Leaf','43af64',(x+.074*k,y,.077),(.11,.066,.052),(0,-.44*k,0))
    for k in range(5):
        a=k*2*pi/5+j
        ball('Petal',c,(x+.071*cos(a),y+.071*sin(a),h+.028*sin(a)),(.072,.053,.053),(0,-.17,a))
    ball('Pollen',honey if c!=honey else wood,(x,y-.01,h+.036),(.058,)*3)

# Small plots. The axle and paddles are independent so the game can turn them.
start('gardenMill',-3,-3.8)
turned('Plaster',cream,(0,0,0),[(.39,0),(.445,.039),(.445,.13),(.412,.155),(.323,1.05),(.35,1.1)])
roundel('Base trim','da7640',(0,0,.122),.451,.085)
roundel('Lintel',wood,(0,0,1.053),.374,.088)
turned('Dutch cap','c53b33',(0,0,1.082),[(.417,0),(.451,.036),(.442,.092),(.379,.165),(.28,.298),(.108,.393),(.018,.425)])
ball('Cap knob',honey,(0,0,1.52),(.065,)*3)
box('Oak frame',wood,(0,-.4,.313),(.275,.067,.406),.032)
box('Door','287796',(0,-.443,.309),(.20,.04,.342),.016)
ball('Latch',honey,(.047,-.465,.312),(.026,)*3)
for a in [-1.32,1.32]:
    for r,c,d in [(.117,wood,.372),(.083,sky,.39)]:
        roundel('Side glass',c,(d*sin(a),-d*cos(a),.655),r,.031,(pi/2,0,a))
roundel('Spindle',wood,(0,-.43,.94),.067,.241,(pi/2,0,0))
start('gardenSails',-3,-4.395)
parent.location.z=.94
for j in range(4):
    a=j*pi/2
    def sail_piece(label,c,x,h,size,front):
        box(label,c,(cos(a)*x+sin(a)*h,front,cos(a)*h-sin(a)*x),size,.012,(0,a,0))
    sail_piece('Beam',wood,0,.4,(.052,.057,.80),0)
    sail_piece('Linen',milk,.093,.525,(.177,.052,.554),0)
    for k in range(3):
        sail_piece('Stitch',honey,.093,.34+.171*k,(.176,.015,.027),-.031)
    sail_piece('Tip','ff643b',.093,.766,(.182,.018,.067),-.034)
roundel('Hub',red,(0,-.045,0),.135,.14,(pi/2,0,0))
ball('Copper bolt',honey,(0,-.121,0),(.074,.049,.074))

start('gardenBeacon',-.8,-3.8)
roundel('Foundation',ink,(0,0,.066),.458,.132)
for j in range(4):
    r=.398-.033*j
    turned('Painted masonry',red if j%2==0 else milk,(0,0,.132+.24*j),[(r,0),(r-.033,.24)])
for j in (0,1):
    z=.483+.476*j
    for r,c,d in [(.095,honey,.357-.065*j),(.068,ink,.377-.065*j)]:
        roundel('Porthole',c,(0,-d,z),r,.035,(pi/2,0,0))
roundel('Gallery',ink,(0,0,1.14),.399,.098)
roundel('Lantern floor',honey,(0,0,1.204),.28,.031)
for i in range(6):
    a=pi/6+i*pi/3
    roundel('Brass frame',ink,(.248*cos(a),.248*sin(a),1.365),.018,.322)
turned('Lantern roof',red,(0,0,1.52),[(.326,0),(.35,.027),(.329,.078),(.088,.237),(.018,.249)])
ball('Finial',honey,(0,0,1.79),(.061,)*3)
start('gardenPond',1.55,-3.8)
turned('Pebble rim','ebbc71',(0,0,0),[(.785,0),(.832,.022),(.833,.066),(.792,.108),(.75,.102),(.716,.069)],40)
roundel('Water','35c8e1',(0,0,.093),.745,.045)
for i in range(11):
    a=2*pi*i/11
    ball('Cobble',cream if i%2 else 'ffd788',(.80*cos(a),.80*sin(a),.103),(.092,.141,.057),(0,0,a))
for x,y,r in [(-.395,.429,.14),(-.552,.237,.085),(.415,-.439,.107)]:
    roundel('Lily pad','45b456',(x,y,.131),r,.025)
for j in range(6):
    a=2*pi*j/6
    ball('Water lily','ff86aa',(-.395+.056*cos(a),.429+.056*sin(a),.176),(.053,.028,.028),(0,-.30,a))
ball('Lily centre',honey,(-.395,.429,.197),(.041,.041,.025))

bpy.context.view_layer.update()
bpy.ops.wm.save_as_mainfile(filepath=str(base/'Blender/13_IslandLandmarks.blend'),compress=True)
# Batch only the runtime export. No loss of editability of the Blender original.
for name, root in roots.items():
    groups={}
    for obj in root.children:
        groups.setdefault(obj.data.materials[0].name,[]).append(obj)
    for pieces in groups.values():
        if len(pieces)<2: continue
        with bpy.context.temp_override(active_object=pieces[0],selected_editable_objects=pieces):
            bpy.ops.object.join()
    bpy.context.view_layer.update()
    models[name]=visit(root,True)
    print(name,len(models[name]['children']),'materials')
(base/'Island/AtlasLandmarks.json').write_text(json.dumps(dict(models=models,meshes=meshes),separators=(',',':')))
