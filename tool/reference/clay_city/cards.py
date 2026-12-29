import numpy as np,cv2,sys,math
from fastlook import turn,render,colour
EX={'night':['#6b3a35','#5FA396','#F2F2F0'],'clay':['#cbbba9','#6f9482','#2b2825'],'coral':['#d0736a','#a8534a','#16100f']}
G={'3':['01110','10001','00001','00110','00001','10001','01110'],'0':['01110','10001','10001','10001','10001','10001','01110'],'1':['00100','01100','00100','00100','00100','00100','01110'],'2':['01110','10001','00001','00110','01000','10000','11111'],'4':['00010','00110','01010','10010','11111','00010','00010'],'5':['11111','10000','11110','00001','00001','10001','01110'],'6':['00110','01000','10000','11110','10001','10001','01110'],'7':['11111','00001','00010','00100','01000','01000','01000'],'8':['01110','10001','10001','01110','10001','10001','01110'],'9':['01110','10001','10001','01111','00001','00010','01100'],'.':['0','0','0','0','0','0','1']}
def ball(Z,M,x,y,r,mat,base):
    x0,y0=int(x-r)-1,int(y-r)-1; n=int(2*r)+4; H,W=Z.shape
    if x0<0 or y0<0 or x0+n>=W or y0+n>=H: return
    yy,xx=np.mgrid[y0:y0+n,x0:x0+n]; q=r*r-(xx-x)**2-(yy-y)**2; z=np.where(q>0,base+r*.8+np.sqrt(np.maximum(q,0)),-1e9); s=np.s_[y0:y0+n,x0:x0+n]; u=z>Z[s]; Z[s]=np.where(u,z,Z[s]); M[s]=np.where(u,mat,M[s])
def ring(Z,M,cx,cy,R,step,sz,base,done=39):
    for m in range(39):
        run=5<=m<29 and (m-5)%3==0; walk=5<=m<29 and not run; a=m/39*2*math.pi-math.pi/2+.08
        for i in range(5 if run else 2 if walk else 1):
            q=R+i*step; ball(Z,M,cx+math.cos(a)*q,cy+math.sin(a)*q,sz*(.85+i*.27) if run else sz*.8,6 if run else 9 if m>=34 else 8,base)
def digits(Z,M,t,x,y,p,r,base):
    for ch in t:
        g=G[ch]
        for j,row in enumerate(g):
            for i,b in enumerate(row):
                if b=='1': ball(Z,M,x+i*p,y+j*p*1.17,r,10,base)
        x+=(len(g[0])+1)*p
    return x
def disc(name,a,PW,PH,W,H,scale,cy,rise=1,src=None,text=None):
    z,m=src; c=(z.shape[1]/2,z.shape[0]/2); Z,M=turn(z,m,a,scale,W,H,c); T=np.float32([[1,0,0],[0,1,cy]]); base=-85*scale
    Z=cv2.warpAffine(Z,T,(W,H),borderValue=base); M=cv2.warpAffine(M,T,(W,H),flags=cv2.INTER_NEAREST,borderValue=7)
    ring(Z,M,W/2,H/2+cy,1000*scale*1.105,1000*scale*.092,1000*scale*.026,base)
    if text: digits(Z,M,*text,base)
    return render(name,Z,M,PW,PH,56,0,rise)
def bg(i): return i
if __name__=='__main__':
    d=np.load('city_disc.npz'); src=(d['z'],d['m']); N=('night','clay','coral')
    o,om=disc('d',14,2160,3840,2160,4500,.66,-760,src=src,text=('3.60',250,3130,70,29))
    for l in N: cv2.imwrite(f'out/D_{l}.jpg',colour(o,om,l,extra=EX),[1,90])
    f=np.load('city_full.npz'); z,m=f['z'],f['m']; s=1.26; Z,M=turn(z,m,0,s,2160,5000,(z.shape[1]/2,z.shape[0]/2)); T=np.float32([[1,0,0],[0,1,-800]]); Z=cv2.warpAffine(Z,T,(2160,5000),borderValue=-85*s);M=cv2.warpAffine(M,T,(2160,5000),flags=cv2.INTER_NEAREST,borderValue=7)
    o,om=render('f',Z,M,2160,3840,50,0)
    for l in ('night','clay'): cv2.imwrite(f'out/F_{l}.jpg',colour(o,om,l,extra=EX),[1,90])
    w=np.load('draw_disc.npz'); fr={l:[] for l in N}; z0=np.load('city_disc.npz')['z']; 
    def add(a,sr,rise=1):
        o,om=disc('s',a,1080,1040,1080,1500,.33,0,rise,sr)
        for l in N: fr[l].append(colour(o,om,l,extra=EX))
    for k in range(20):
        q=max(0,int(round((k-6)/13*20))); zz,mm=w['z%d'%max(q-1,0)],w['m%d'%max(q-1,0)]
        full=np.where((src[1]==6)&(mm!=6),2.0,src[0]).astype(np.float32); mk=np.where((src[1]==6)&(mm!=6),1,src[1]).astype(np.uint8)
        add(14,(full,mk),1-(1-min(1,(k+1)/9))**2 if k<8 else 1)
    for k in range(1,25): add(14+15*k,src)
    print(len(fr['night']))
    for l in N:
        r=fr[l]+[fr[l][-1]]*4; cv2.imwrite(f'out/T_{l}.jpg',np.vstack([np.hstack(r[i*8:i*8+8]) for i in range(6)]),[1,82])
    cv2.imwrite('sheet2.png',np.vstack([np.hstack([fr['night'][i] for i in (0,4,9,14,19)]),np.hstack([fr['clay'][i] for i in (2,20,25,30,40)])]))
