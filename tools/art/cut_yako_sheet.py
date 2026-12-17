# Cuts the Yako character sheet into separate transparent PNGs.
# Usage: python3 tools/art/cut_yako_sheet.py assets/characters/yako/character_sheet.png <out_dir>
# Section bounds and names match the 4488x5608 sheet approved on 2026-12-17.
import sys,os; from PIL import Image; import numpy as np; from scipy import ndimage as ndi
src,out=sys.argv[1],sys.argv[2]; os.makedirs(out,exist_ok=True)
rgb=np.array(Image.open(src).convert('RGB'))
im=rgb.astype(int)
fg=(im.min(2)<225)|((im.max(2)-im.min(2))>40)
secs=[(100,1208),(1232,2020),(2045,3070),(3097,4045),(4072,4934),(4962,5608)]
names=[
 ['turnaround_front','turnaround_three_quarter_left','turnaround_side_left','turnaround_three_quarter_right','turnaround_back'],
 ['expression_happy','expression_laughing','expression_surprised','expression_thinking','expression_curious','expression_proud','expression_thumbs_up','expression_sleepy','expression_sad'],
 ['pose_waving','pose_pointing','pose_jumping','pose_clapping','pose_thumbs_up','pose_high_five','pose_running','pose_walking'],
 ['learning_reading','learning_drawing','learning_counting','learning_listening'],
 ['values_dua','values_sharing','values_giving','values_washing_hands','values_djellaba','values_ramadan_lantern'],
 ['app_icon','app_avatar'],
]
merge={4:[(2,3)]}
for i,(y0,y1) in enumerate(secs):
    m=fg[y0:y1]
    lab,n=ndi.label(ndi.binary_dilation(m,iterations=5))
    objs=ndi.find_objects(lab)
    big=[];small=[]
    for k,s in enumerate(objs):
        area=(m[s]&(lab[s]==k+1)).sum()
        bb=[s[1].start,s[0].start,s[1].stop,s[0].stop]
        if area<300: continue
        if bb[1]<60 and bb[3]-bb[1]<170 and bb[0]<2100: continue
        (big if area>50000 else small).append({'bb':bb,'ids':[k+1],'area':area})
    def d(b,sm):
        cx,cy=(sm[0]+sm[2])/2,(sm[1]+sm[3])/2
        return max(b[0]-cx,0,cx-b[2])+max(b[1]-cy,0,cy-b[3])
    for sm in small:
        best=min(big,key=lambda b:d(b['bb'],sm['bb']))
        if d(best['bb'],sm['bb'])<250:
            best['ids']+=sm['ids']; b=best['bb'];s=sm['bb']
            best['bb']=[min(b[0],s[0]),min(b[1],s[1]),max(b[2],s[2]),max(b[3],s[3])]
    big.sort(key=lambda b:b['bb'][0])
    for a,b in reversed(merge.get(i,[])):
        A,B=big[a],big[b]; A['ids']+=B['ids']
        A['bb']=[min(A['bb'][0],B['bb'][0]),min(A['bb'][1],B['bb'][1]),max(A['bb'][2],B['bb'][2]),max(A['bb'][3],B['bb'][3])]
        del big[b]
    assert len(big)==len(names[i]),(i,len(big))
    for spr,name in zip(big,names[i]):
        P=16
        x0,yy0,x1,yy1=spr['bb']
        x0=max(x0-P,0);x1=min(x1+P,rgb.shape[1]);yy0=max(yy0-P,0);yy1=min(yy1+P,y1-y0)
        L=lab[yy0:yy1,x0:x1]; own=np.isin(L,spr['ids'])
        crop=im[y0+yy0:y0+yy1,x0:x1]
        light=(crop.min(2)>=225)&((crop.max(2)-crop.min(2))<=40)
        # background = light pixels connected to the outside, plus anything not owned
        cand=light|~own
        cl,_=ndi.label(cand)
        edges=[cl[0],cl[:,0],cl[:,-1]] if name=='values_washing_hands' else [cl[0],cl[-1],cl[:,0],cl[:,-1]]
        border=set(np.unique(np.concatenate(edges)))-{0}
        bg=np.isin(cl,list(border))
        if name=='values_washing_hands':
            solid=ndi.binary_fill_holes(ndi.binary_closing(~light&own,iterations=20))
            bg&=~solid
        alpha=np.where(bg,0,255).astype(float)
        # soft edge: pixels next to background fade by lightness
        edge=(~bg)&ndi.binary_dilation(bg,iterations=2)
        w=crop.min(2)
        soft=np.clip((255-w)/ (255-200),0,1)*255
        alpha[edge]=np.maximum(soft[edge],0)
        alpha[edge & ~own]=0
        rgba=np.dstack([crop.astype(np.uint8),alpha.astype(np.uint8)])
        # trim
        ys,xs=np.where(rgba[...,3]>0)
        rgba=rgba[max(ys.min()-4,0):ys.max()+5,max(xs.min()-4,0):xs.max()+5]
        Image.fromarray(rgba,'RGBA').save(f'{out}/{name}.png',optimize=True)
        print(name,rgba.shape[1],'x',rgba.shape[0])
