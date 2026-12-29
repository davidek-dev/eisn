import numpy as np,cv2,math
import cards; from cards import *
W0,H0=map(int,open('dim').read().split()); z=np.fromfile('z_hid.f32',np.float32).reshape(H0,W0); m=np.fromfile('m_hid.u8',np.uint8).reshape(H0,W0)
def go(PW,PH,s,el,a,fx,fy,text=True):
    k=PW/2160; W,H=PW,int(7000*k); s=s*k; se=math.sin(math.radians(el)); corner=(W0-330.,H0-330.); base=-85*s
    A=cv2.getRotationMatrix2D(corner,a,s); A[0,2]+=fx*W-corner[0]; Y=H/2+(fy*PH-PH/2)/se; A[1,2]+=Y-corner[1]
    Z=cv2.warpAffine(z,A,(W,H),borderValue=-85.)*s; Z=Z.astype(np.float32); M=cv2.warpAffine(m,A,(W,H),flags=cv2.INTER_NEAREST,borderValue=7)
    def gy(sy): return H/2+(sy-PH/2+base*math.cos(math.radians(el)))/se
    if text:
        p=74*k; x=230*k
        for ch in '3.94':
            g=G[ch]
            for j,row in enumerate(g):
                for i,b in enumerate(row):
                    if b=='1': ball(Z,M,x+i*p,gy(2640*k+j*p),30*k,10,base)
            x+=(len(g[0])+1)*p
        # the training itself as one line of balls
        for q in range(39):
            run=5<=q<29 and (q-5)%3==0; ball(Z,M,(230+q*44.6)*k,gy(2400*k),(19 if run else 10)*k,6 if run else 9 if q>=34 else 8,base)
    return render('n',Z,M,PW,PH,el,0,1,.016/k,4.2)
o,om=go(2160,3840,1.74,32,-58,.30,.52)
for l in ('night','clay','coral'): cv2.imwrite(f'out/N_{l}.jpg',colour(o,om,l,extra=EX),[1,90])
go(1440,2560,1.74,32,-58,.30,.52)
cv2.imwrite('sheet.png',np.hstack([cv2.resize(cv2.imread(f'out/N_{l}.jpg'),(540,960),interpolation=cv2.INTER_AREA) for l in('night','clay','coral')]))
