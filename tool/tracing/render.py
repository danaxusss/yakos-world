"""Draws a tracing pack as a PNG to check shapes: python3 tool/tracing/render.py <pack.json> <out.png> (needs Pillow)."""
import json,sys
from PIL import Image,ImageDraw
d=json.load(open(sys.argv[1])); items=d['items']; S=120; cols=10
rows=(len(items)+cols-1)//cols
im=Image.new('RGB',(cols*S,rows*S),'white'); dr=ImageDraw.Draw(im)
for k,it in enumerate(items):
    ox,oy=(k%cols)*S,(k//cols)*S
    dr.rectangle([ox,oy,ox+S-1,oy+S-1],outline='#ddd')
    cols_=['red','blue','green','orange']
    for si,s in enumerate(it['strokes']):
        pts=[(ox+x*S,oy+y*S) for x,y in s]
        dr.line(pts,fill=cols_[si%4],width=4)
        dr.ellipse([pts[0][0]-4,pts[0][1]-4,pts[0][0]+4,pts[0][1]+4],fill='black')
im.save(sys.argv[2])
