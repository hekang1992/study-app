"""Blender 4.5, run -b --factory-startup -P Art/dock_models.py."""
import bpy, bmesh, json, sys
from pathlib import Path
from math import pi, sin, cos
from mathutils import Vector
base=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(base/'Art'))
from island_shapes import start, part, box, ball, roundel, turned, roots
from mesh_export import visit, models, meshes

navy='163758'
slate='305675'
blue='138699'
gold='ffad27'
cream='fff3d9'
light='9bebe8'
signal='fa4b32'
brass='c86417'
wood='b97340'
colors=['e84944','ee9511','098d9f','8354d3']
shadows=['a5303b','bb5b11','0b596c','523c97']

def plate(name,c,x,d,h,points,thickness,bevel):
    bm=bmesh.new()
    rings=[[bm.verts.new((u,-side,v)) for u,v in points] for side in (-thickness/2,thickness/2)]
    for r in rings:bm.faces.new(r)
    for i in range(len(points)):
        bm.faces.new((rings[0][i-1],rings[0][i],rings[1][i],rings[1][i-1]))
    part(name,c,(x,-d,h),bm,edge=bevel)

def badge(k,z,front,size):
    if k==0:
        pts=[(.95*sin(t)**3,(13*cos(t)-5*cos(2*t)-2*cos(3*t)-cos(4*t)+2)/16) for t in (j*pi/16 for j in range(32))]
    elif k==1:
        pts=[(sin(i*pi/5)*r,cos(i*pi/5)*r) for i,r in enumerate([1,.54]*5)]
    elif k==2:
        pts=[(sin(i*pi/12),cos(i*pi/12)) for i in range(24)]
    else:
        pts=[(0,1.06),(.96,0),(0,-1.06),(-.96,0)]
    plate('Enamel emblem',cream,0,front,z,[(x*size,y*size) for x,y in pts],.042,.008)

for i,(paint,trim) in enumerate(zip(colors,shadows)):
    start('cargo'+str(i),-3+i*2,3.6)
    box('Container shell',paint,(0,0,.455),(1.48,1.04,.91),.105)
    box('Recessed panel',trim,(0,-.515,.458),(1.23,.052,.697),.025)
    box('Door',paint,(0,-.545,.458),(1.15,.046,.63),.02)
    for side in [-1,1]:
        box('Corner channel',trim,(side*.637,0,.456),(.096,1.066,.843),.031)
        for y in (-.41,.41):
            for z in (.105,.803):
                box('Casting',navy,(side*.671,y,z),(.161,.257,.143),.04)
                roundel('Rivet',cream,(side*.67,-.541,z),.026,.016,(pi/2,0,0))
        for n in range(3):
            box('Louvre',trim,(side*.45,-.57,.377+.081*n),(.107,.018,.032),.009)
    box('Top keeper',slate,(0,0,.9),(.8,.5,.02),.009)
    for side in [-1,1]:
        roundel('Locking rod',navy,(side*.354,-.572,.449),.017,.577)
        for h in [.218,.681]:box('Hinge',cream,(side*.354,-.596,h),(.071,.037,.036),.01)
        box('Guide rail',trim,(side*.557,0,.881),(.065,.904,.05),.015)
    badge(i,.46,.587,.305)
    start('berth'+str(i),-3+i*2,5.4)
    box('Stripe',trim,(0,0,-.30),(1.65,1.42,.60),.083)
    box('Rubber rest',navy,(0,0,-.061),(1.70,1.44,.122),.042)
    box('Identification',paint,(0,-.71,-.341),(1.55,.09,.486),.044)
    for x in [-.63,.63]:
        roundel('Bolt',cream,(x,-.76,-.355),.034,.015,(pi/2,0,0))
    for side in [-1,1]:
        box('Bumper',navy,(side*.779,-.724,-.313),(.097,.099,.471),.032)
        box('Reflector',cream,(side*.779,-.772,-.31),(.07,.018,.105),.008)
    badge(i,-.342,.775,.21)

start('spreader',0,0)
box('Magnetic pad',navy,(0,0,.057),(.91,.48,.114),.048)
box('Magnet',gold,(0,0,.182),(.77,.424,.218),.06)
for i in [-1,0,1]:
    box('Safety stripe',navy,(i*.18,-.214,.179),(.083,.023,.185),.009,(0,-.45,0))
for s in [-1,1]:
    roundel('Cable socket',slate,(s*.26,0,.304),.069,.093)
for side in [-1,1]:
    box('Clamp',slate,(.455*side,0,.11),(.105,.43,.183),.03)
    roundel('Pivot',cream,(.458*side,-.219,.119),.037,.035,(pi/2,0,0))
start('trolley',0,1)
box('Bogie',navy,(0,0,.45),(1.8,.91,.49),.096)
box('Cab',blue,(0,-.43,.56),(1.54,.74,.93),.164)
box('Windshield',navy,(0,-.785,.635),(1.29,.081,.56),.039)
box('Tinted glass','52bdd5',(0,-.826,.64),(1.14,.031,.423),.014)
for u in (-.37,.17):
    box('Gloss',light,(u,-.847,.65),(.085,.018,.36),.008,(0,.4,0))
box('Mullion',navy,(0,-.857,.649),(.063,.029,.465),.01)
box('Sun visor',gold,(0,-.45,1.037),(1.68,.912,.13),.058)
for side in [-1,1]:
    for r,c,y in [(.168,navy,-.54),(.11,brass,-.595),(.052,cream,-.631)]:
        roundel('Rail wheel',c,(side*.812,y,.48),r,.091,(pi/2,0,0))
    box('Headlamp',cream,(side*.497,-.789,.236),(.201,.08,.081),.037)
    roundel('Fairlead',navy,(side*.26,0,.089),.083,.178)
roundel('Beacon base',navy,(0,-.44,1.143),.123,.08)
ball('Beacon',signal,(0,-.44,1.22),(.088,.088,.097))

for side in [-1,1]:
    box('Side mirror',navy,(side*.806,-.692,.672),(.127,.149,.28),.045)
    box('Mirror glass',light,(side*.809,-.759,.68),(.085,.035,.184),.011)
    roundel('Wiper joint',slate,(side*.314,-.86,.441),.037,.029,(pi/2,0,0))
    box('Wiper',navy,(side*.202,-.871,.516),(.279,.023,.024),.011,(0,side*.56,0))
    for k in range(3):box('Intake',navy,(side*(.079+.075*k),-.806,.247),(.04,.031,.076),.012)
start('dockFrame',0,-3)
for side in [-1,1]:
    x=5.15*side
    box('Tower',gold,(x,.461,2.003),(.41,.62,5.41),.082)
    box('Tower recess',brass,(x,.141,2.49),(.166,.035,3.287),.017)
    box('Shoe',navy,(x,.46,-.32),(.857,1.52,.62),.10)
    for k in range(3):
        box('Foot warning',gold,(x+(k-1)*.175,-.303,-.157),(.081,.033,.125),.013,(0,-.54,0))
    for rail in [-1,1]:
        box('Safety cage',brass,(x+.166*rail,.061,2.338),(.036,.047,3.485),.013)
    box('Collar',slate,(x,.46,.168),(.561,.784,.454),.083)
    box('Diagonal brace',brass,(side*4.64,.58,4.016),(1.63,.32,.227),.058,(0,side*pi/4,0))
    for j in range(10):
        box('Ladder rung',cream,(x,.085,.732+.36*j),(.345,.091,.053),.018)
    for r,c,y in [(.16,navy,-.235),(.099,cream,-.29)]:
        roundel('Wheel',c,(x,y,-.31),r,.208,(pi/2,0,0))
box('Main girder',gold,(0,.56,4.776),(11.12,.612,.74),.093)
box('Lower rail',navy,(0,.533,4.44),(11.2,.675,.121),.042)
box('Top rail',slate,(0,.535,5.126),(11.21,.669,.111),.038)
for n in range(-10,11):
    box('Truss',brass,(n*.49,.24,4.79),(.116,.091,.698),.028,(0,(-1)**n*.739,0))
for x in (-5.2,5.2):
    box('Buffer',signal,(x,.178,4.8),(.411,.226,.626),.087)
    roundel('Warning light',cream,(x,.03,4.85),.11,.096,(pi/2,0,0))

start('pier',0,-6)
box('Foundation',navy,(0,0,-1.027),(11.52,2.56,.51),.117)
for i in range(31):
    box('Oiled timber',['eeb76c','fad288','f3c47b'][i%3],((i-15)*.371,0,-.696),(.363,2.55,.177),.023)
box('Edge',wood,(0,-1.256,-.798),(11.52,.194,.277),.043)
for j in range(-5,6):
    roundel('Bolt',cream,(j,-1.361,-.809),.05,.025,(pi/2,0,0))
for x in [-4.61,-2.42,0,2.42,4.61]:
    for z in [-1.423,-1.54]:
        roundel('Rope band',cream,(x,-.83,z),.236,.053)
    roundel('Piling',wood,(x,-.83,-1.478),.222,.782)
    roundel('Steel shoe',navy,(x,-.83,-1.32),.245,.159)

bpy.context.view_layer.update()
bpy.ops.wm.save_as_mainfile(filepath=str(base/'Blender/14_CargoHarbor.blend'),compress=True)
for name,root in roots.items():
    colors={}
    for obj in root.children:colors.setdefault(obj.data.materials[0].name,[]).append(obj)
    for pieces in colors.values():
        if len(pieces)<2:continue
        with bpy.context.temp_override(active_object=pieces[0],selected_editable_objects=pieces):
            bpy.ops.object.join()
    bpy.context.view_layer.update()
    models[name]=visit(root,True)
(base/'Island/DockModels.json').write_text(json.dumps(dict(models=models,meshes=meshes),separators=(',',':')))
print('Built',len(models),'harbour models')
