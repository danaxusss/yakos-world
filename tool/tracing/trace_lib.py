"""Helpers to build stroke polylines (points normalised to 0..1, y down)."""
import math
def line(*pts, step=0.05):
    out=[pts[0]]
    for (x0,y0),(x1,y1) in zip(pts,pts[1:]):
        n=max(1,int(math.hypot(x1-x0,y1-y0)/step+0.5))
        out+= [(x0+(x1-x0)*k/n, y0+(y1-y0)*k/n) for k in range(1,n+1)]
    return out
def arc(cx,cy,r,a0,a1,step=0.05,ry=None):
    ry=ry or r
    n=max(2,int(abs(math.radians(a1-a0))*max(r,ry)/step+0.5))
    return [(cx+r*math.cos(math.radians(a0+(a1-a0)*k/n)), cy+ry*math.sin(math.radians(a0+(a1-a0)*k/n))) for k in range(n+1)]
def join(*parts):
    out=[]
    for p in parts:
        if out and math.hypot(out[-1][0]-p[0][0],out[-1][1]-p[0][1])<1e-6: p=p[1:]
        out+=p
    return out
def dot(x,y): return [(x,y-0.015),(x,y+0.015)]
def fmt(strokes): return [[[round(x,3),round(y,3)] for x,y in s] for s in strokes]
