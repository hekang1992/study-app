from pathlib import Path
from PIL import Image
for asset in 'bunny chick carrot tomato corn boat train tree station star sub fish toast cheese salad slice land0 land2 land4 land5 land6 land7 land8 land9 bond0 bond1 bond2 bond3'.split():
    path=Path('Island/Assets.xcassets')/(asset+'.imageset')/(asset+'.png')
    image=Image.open(path)
    assert image.width>=150 and image.height>=120,asset
    if asset not in ('island','garden','picnic'):
        x,y,X,Y=image.getbbox()
        assert x*y>0 and X<image.width and Y<image.height,(asset,image.getbbox())
print('Artwork OK')
