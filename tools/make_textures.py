"""Builds assets/env from the supplied textures, plus original needle/leaf cards."""
from PIL import Image, ImageDraw
import numpy as np, random, math
T="99-texture-hdr/Textures/"; O="assets/env/"
def conv(src,dst,size=1024): Image.open(src).convert("RGB").resize((size,size),Image.LANCZOS).save(O+dst,quality=90)
for k,p in [("grass",T+"aerial_grass_rock_2k_jpg/aerial_grass_rock_"),("rock",T+"rock_ground_02_2k_jpg/rock_ground_02_")]:
    conv(p+"diff_2k.jpg",k+"_diff.jpg"); conv(p+"nor_2k.jpg",k+"_nor.jpg")
conv(T+"brown_planks_03_2k_jpg/brown_planks_03_diff_2k.jpg","wood_diff.jpg",512)
conv("cherry-blossom-trees/textures/bark_color.png","bark_diff.jpg",512)
conv("cherry-blossom-trees/textures/bark_normal.png","bark_nor.jpg",512)
def bleed(im):  # spread colour into transparent texels so mipmaps do not fringe
    a=np.array(im).astype(float); w=a[...,3:]/255
    from scipy.ndimage import distance_transform_edt
    idx=distance_transform_edt(w[...,0]<0.5,return_distances=False,return_indices=True)
    rgb=a[...,:3][idx[0],idx[1]]; return Image.fromarray(np.dstack([rgb,a[...,3]]).astype(np.uint8),"RGBA")
b=Image.open("cherry-blossom-trees/textures/cherry_foliage_plane.png").convert("RGBA").resize((1024,768),Image.LANCZOS)
bleed(b).save(O+"blossom_card.png")
random.seed(4)
# pine pad: twigs carrying separate needle tufts, so sky shows between them
S=1024; im=Image.new("RGBA",(S,S),(0,0,0,0)); d=ImageDraw.Draw(im)
for k in range(17):   # twigs radiating from the middle
    t=k/17*math.tau+random.uniform(-0.15,0.15); r=random.uniform(0.3,0.44)*S
    pts=[(S/2+r*f*math.cos(t+0.18*math.sin(f*5+k)),S/2+r*f*math.sin(t+0.18*math.sin(f*5+k))) for f in (0,0.35,0.7,1.0)]
    d.line(pts,fill=(66,46,30,255),width=7)
    for f in (0.3,0.48,0.66,0.84,1.0):
        cx,cy=S/2+r*f*math.cos(t)+random.uniform(-34,34),S/2+r*f*math.sin(t)+random.uniform(-34,34)
        d.line([(S/2+r*f*math.cos(t),S/2+r*f*math.sin(t)),(cx,cy)],fill=(70,50,32,255),width=4)
        base=random.uniform(0.75,1.2)
        for i in range(46):
            a=random.random()*math.tau; L=random.uniform(30,74)
            c=(int((62+random.randint(0,34))*base),int((100+random.randint(0,44))*base),int(42*base),255)
            d.line([(cx,cy),(cx+L*math.cos(a),cy+L*math.sin(a))],fill=c,width=4)
bleed(im).save(O+"pine_card.png")
# broadleaf / shrub clump
im=Image.new("RGBA",(S,S),(0,0,0,0)); d=ImageDraw.Draw(im)
for _ in range(1100):
    r=random.random()**0.55*0.45*S; t=random.random()*math.tau
    cx,cy=S/2+r*math.cos(t),S/2+r*math.sin(t)
    a=random.random()*math.tau; L=random.uniform(18,34); W=L*0.45; k=random.uniform(0.55,1.25)
    c=(int(68*k),int(100*k),int(40*k),255)
    ca,sa=math.cos(a),math.sin(a)
    d.polygon([(cx+ca*L,cy+sa*L),(cx-sa*W,cy+ca*W),(cx-ca*L,cy-sa*L),(cx+sa*W,cy-ca*W)],fill=c)
bleed(im).save(O+"leaf_card.png")
