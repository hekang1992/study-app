"""Render one map tile and four counting toys with the island's miniature renderer."""
from world import *
from archipelago import tree, daisy, bush

def cake():
    box(0,0,.47,.66,.42,.38,'d58132',.19)
    for i in range(-3,4):
        box(i*.163,-.40,.47,.069,.073,.33,'ffbe58',.06,i*3)
    for i in range(7):
        b((i-3)*.206,-.08,.86,.23,.47,.22,'ffdfb4')
    for i in range(3):
        b(.03*(-1)**i,0,1.02+i*.18,.72-.15*i,.48,.24,['fff1db','ffacbb','fff1db'][i])
    for x in (-.4,0,.4):
        box(x,-.463,1.03,.07,.038,.027,'e84962',.025,33)
    s(.08,-.04,1.63,.226,'ee3244')
    b(.245,-.024,1.81,.165,.064,.068,'449837',-1,26)

def ring():
    for i in range(40):
        a=i*pi/20
        x,z=.615*cos(a),1+.615*sin(a)
        b(x,0,z,.334,.264,.334,'dc7727')
        b(x,-.14,z+.04,.316,.206,.316,'ff77a4')
        if i%3==0:
            box(x,-.338,z+.05,.082,.032,.036,[butter,white,aqua,'bb3356'][i%4],.031,37*i)

def cookie():
    b(0,0,1,.938,.27,.938,'bc612d')
    b(0,-.06,1.035,.895,.26,.884,'fca84d')
    for i in range(8):
        a=i*pi*.763
        r=.245 if i%3==0 else .645
        b(r*cos(a),-.301+r*.116,1+r*sin(a),.128,.064,.117,'703222',-1,41*i)
    for i in range(14):
        a=i*pi/7
        s(.79*cos(a),-.173,1+.79*sin(a),.038,'ffd588')

def pop():
    box(0,0,.401,.112,.09,.369,'e69343',.086)
    box(0,0,1.201,.579,.261,.746,'fc572e',.223)
    box(0,-.01,1.393,.586,.275,.574,'ff7593',.247)
    for x in [-.179,.179]:
        box(x,-.263,1.423,.089,.028,.364,'f14779',.026)
    box(0,-.01,.687,.577,.275,.103,'fff3d9',.088)

def island():
    for size,pos,shade in [(2.66,-.48,'78ded6'),(2.59,-.434,'ddfff7'),(2.463,-.382,'ffcb73'),(2.329,-.311,'ffe59f'),(2.189,-.233,'acdb55')]:
        b(0,0,pos,size,size*.716,.383,shade)
    tree(-1.63,.542,.91,.027,True)
    tree(1.45,.854,.87,.025,False)
    for i in [-1,1]:
        bush(i*1.63,-.24,.011,.74)
        at(daisy,i*1.42,-.943,.14,.51)
    for x,y,z,color,sign in [(-.65,-.41,.691,'00acaa',1),(.65,-.41,.691,'fc7050',-1),(0,-.37,1.841,'ffb121',0)]:
        box(x,y,z,.612,.54,.591,color,.143)
        box(x,y-.536,z,.53,.038,.51,white,.037)
        if sign:
            box(x,y-.583,z,.339,.044,.094,color,.043)
            if sign==1: box(x,y-.582,z,.094,.044,.339,color,.043)
        else:
            for k in [-1,1]: box(x,y-.59,z+.159*k,.33,.049,.075,color,.041)
    render('land9',5.8,27,.80,692,537,27)

if __name__=='__main__':
    island()
    for i,fn in enumerate([cake,ring,cookie,pop]):
        fn()
        render('bond'+str(i),2.16,9,1,256,256,25)
