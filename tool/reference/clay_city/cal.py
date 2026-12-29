import numpy as np,cv2,math,json
from cards import render,colour,ball
from look import LOOK
YP=1.42
T={1:27,2:27,3:30,4:0,5:27,6:33,7:0,8:30,9:30,10:33,11:33,12:27,13:36,14:0,15:33,16:30,17:39,18:0,19:30,20:45,21:0,22:36,23:33,24:42,25:0,26:33,27:48,28:0,29:39,30:36,31:45}
# extra materials: 8 done, 9 routine done, 10 routine planned, 11 missed
EX={'night':['#4a9384','#b4c2aa','#4c5450','#1a1a1d']}
LOOK['calnight']=dict(LOOK['night'],a=['#19191c']+LOOK['night']['a'][1:4]+['#55555d']+LOOK['night']['a'][5:7]+['#0A0A0B'],bg='#0A0A0B',glow=9,xem=.06); EX['calnight']=EX['night']
def soft(Z,M,cx,cy,hw,hh,a,h,mat,r=26,bev=12,base=0):
    n=int(hw*1.6)+30; x0,y0=int(cx)-n,int(cy)-n; yy,xx=np.mgrid[y0:y0+2*n,x0:x0+2*n]; u=(xx-cx)*math.cos(a)+(yy-cy)*math.sin(a); v=-(xx-cx)*math.sin(a)+(yy-cy)*math.cos(a)
    q=np.hypot(np.maximum(np.abs(u)-hw+r,0),np.maximum(np.abs(v)-hh+r,0))-r+np.minimum(np.maximum(np.abs(u)-hw+r,np.abs(v)-hh+r),0); d=-q
    s=np.s_[y0:y0+2*n,x0:x0+2*n]; ins=d>0
    if h<0: Z[s]=np.where(ins,h,Z[s]); M[s]=np.where(ins,mat,M[s]); return
    b=min(bev,h*.6); e=np.clip(b-d,0,b); z=base+h-(b-np.sqrt(np.maximum(b*b-e*e,0))); Z[s]=np.where(ins,np.maximum(z,Z[s]),Z[s]); M[s]=np.where(ins,mat,M[s])
def month(az,el,PW,PH,W,H,pitch,k,rise,sel=None,first=1,ndays=31,today=17,shift=0):
    Z=np.zeros((H,W),np.float32); M=np.full((H,W),7,np.uint8); a=math.radians(az); pos={}
    for n in range(1,ndays+1):
        i=(n-1+first)%7; j=(n-1+first)//7; X=(i-3)*pitch; Y=(j-2)*pitch*YP; cx=W/2+X*math.cos(a)-Y*math.sin(a); cy=H/2+X*math.sin(a)+Y*math.cos(a)+shift
        m=T[n]; t=max(0,min(1,rise*2.2-(j*7+i)/34*1.2)); t=1-(1-t)**3; hw=pitch*.41
        if n==16: soft(Z,M,cx,cy,hw,hw,a,-60*min(1,rise*2),11); h=0
        elif m==0: h=16; soft(Z,M,cx,cy,hw*.42,hw*.42,a,h,9 if n<today else 10,r=hw*.42)
        else: h=max(10,(8+(m-22)*k)*t); soft(Z,M,cx,cy,hw,hw,a,h,6 if n==today else 8 if n<today else 4)
        se,ce=math.sin(math.radians(el)),math.cos(math.radians(el)); pos[n]=((cx-W/2+PW/2)/2,((cy-H/2)*se-max(h,0)*ce+PH/2)/2)
    o,om=render('c',Z,M,PW,PH,el,0); return colour(o,om,'calnight',extra=EX),pos
if __name__=='__main__':
    fr=[]
    for f in range(15):
        A,p=month(-24,50,1560,2240,2300,3200,184,9.5,(f+1)/15,shift=70); fr.append(A)
    cv2.imwrite('cal.png',A); json.dump({k:[round(v[0]/2,1),round(v[1]/2,1)] for k,v in p.items()},open('calpos.json','w'))
    cv2.imwrite('out/K.jpg',np.vstack([np.hstack(fr[r*5:r*5+5]) for r in range(3)]),[1,86])
