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

from island_shapes import (scene, roots, start, box, ball, roundel, turned,
                           cream, milk, ink, sky, honey, wood, red, leaf)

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
        for i in range(3):
            box('Tile lap',trim if i==1 else roof,(side*(.197+i*.278),0,1.79-i*.225),(.036,1.52,.051),.014,angle)
        box('Pane divider',cream,(side*.494,-.710,.67),(.028,.025,.316),.01)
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
for i in range(12):
    a=i*pi/6
    ball('Eave stud',honey,(.482*cos(a),.482*sin(a),1.269),(.042,.042,.036))
start('orchardApple',-1.6,-1)
turned('Dimpled apple','f33935',(0,0,0),[(.02,.026),(.122,.002),(.18,.026),(.24,.141),
    (.271,.272),(.252,.38),(.21,.444),(.14,.465),(.075,.449),(.018,.417)],30,
    lambda t,r,z:(r*(1+.03*cos(5*t)),z+.008*cos(5*t)))
roundel('Stem',wood,(.014,0,.498),.023,.184,(0,.23,0))
ball('Leaf',leaf,(.11,0,.54),(.135,.066,.042),(0,-.45,.1))
ball('Glaze',milk,(-.117,-.194,.397),(.046,.014,.027),(.53,0,-.56))

ball('Leaf vein','91c442',(.115,-.004,.574),(.097,.012,.012),(0,-.45,.1))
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
for i in range(18):
    a=pi*i/9
    ball('Rim dot','38afbf',(1.337*cos(a),1.337*sin(a),.174),(.038,.038,.017))
start('daisyPatch',3,-1)
for j,(x,y,h,c) in enumerate([(-.21,-.014,.229,'ff7391'),(0,.111,.314,honey),(.21,-.045,.184,milk)]):
    roundel('Stem',leaf,(x,y,h/2),.023,h)
    for k in [-1,1]:
        ball('Leaf','43af64',(x+.074*k,y,.077),(.11,.066,.052),(0,-.44*k,0))
    for k in range(5):
        a=k*2*pi/5+j
        ball('Petal',c,(x+.071*cos(a),y+.071*sin(a),h+.028*sin(a)),(.072,.053,.053),(0,-.17,a))
    for side in [-1,1]:
        ball('Bud leaf','96cf50',(x+.065*side,y-.035,.095),(.067,.035,.031),(0,-.52*side,0))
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
for i in range(9):
    a=pi*i/4.5
    ball('Cornice button',honey,(.406*cos(a),.406*sin(a),1.126),(.04,.04,.042))
roundel('Spindle',wood,(0,-.43,.94),.067,.241,(pi/2,0,0))
start('gardenSails',-3,-4.395)
roots['gardenSails'].location.z=.94
for j in range(4):
    a=j*pi/2
    def sail_piece(label,c,x,h,size,front):
        box(label,c,(cos(a)*x+sin(a)*h,front,cos(a)*h-sin(a)*x),size,.012,(0,a,0))
    sail_piece('Beam',wood,0,.4,(.052,.057,.80),0)
    sail_piece('Linen',milk,.093,.525,(.177,.052,.554),0)
    for k in range(3):
        sail_piece('Stitch',honey,.093,.34+.171*k,(.176,.015,.027),-.031)
    sail_piece('Edge seam',wood,.17,.53,(.021,.022,.523),-.033)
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
for j in range(8):
    a=j*pi/4
    roundel('Baluster',ink,(.363*cos(a),.363*sin(a),1.251),.012,.136)
    box('Railing',ink,(.336*cos(a+pi/8),.336*sin(a+pi/8),1.317),(.022,.281,.021),.008,(0,0,a+pi/8))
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

for i in range(3):
    ball('Ripple',milk,(.28+i*.095,.44-.04*i,.117),(.061,.015,.008))

# Farm crops share one mesh per material and a contact point at soil level.
start('carrot',-3,-6)
turned('Root','ff891f',(0,0,0),[(.019,.005),(.083,.077),(.187,.29),(.319,.67),(.394,1.04),(.383,1.209),(.273,1.327),(.065,1.38)],36)
for j in range(4):
    ball('Root groove','db5419',((1 if j%2 else -1)*.061,-[.171,.258,.32,.374][j],.33+j*.236),(.114,.019,.023))
for i in range(5):
    t=2*pi*i/5
    ball('Leaf','42a747' if i%2 else '7abb2c',(.115*cos(t),.115*sin(t),1.565),(.09,.07,.33),(0,.36,t))
start('tomato',0,-6)
turned('Tomato','ef4230',(0,0,0),[(.1,.009),(.348,.038),(.563,.174),(.691,.419),(.70,.705),(.647,.899),(.499,1.079),(.299,1.172),(.052,1.095)],42,
    lambda t,r,z:(r*(1+.052*cos(t*6)),z))
for i in range(6):
    a=i*pi/3
    ball('Calyx','42933c',(.23*cos(a),.23*sin(a),1.177),(.248,.086,.042),(0,.17,a))
roundel('Stalk','42842d',(0,0,1.241),.047,.223,(0,.24,0))
ball('Reflection','ff9c76',(-.327,-.544,.884),(.102,.03,.052),(.4,-.2,-.5))
start('corn',3,-6)
turned('Cob','ffb432',(0,0,0),[(.14,.025),(.312,.239),(.331,1.102),(.25,1.386),(.028,1.536)])
for j in range(8):
    for i in range(10):
        t=2*pi*i/10+j*.047
        r=.327-.011*(j-4)**2 if j>=5 else .309
        ball('Kernel',['ffd14e','ffbf30','ffdf6c'][(i+j*3)%3],(r*cos(t),r*sin(t),.268+j*.158),(.118,.113,.119),(0,0,t))
for s in [-1,1]:
    ball('Husk','48a73e',(s*.256,-.106,.43),(.192,.295,.51),(0,.53*s,0))
    ball('Silk','a5d740',(s*.267,-.372,.412),(.033,.029,.37),(0,.58*s,0))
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
