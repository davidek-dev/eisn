import pickle,numpy as np,cv2,math,networkx as nx,sys
areas,ways,trees,G,GW,GH,S=pickle.load(open('city.pkl','rb'))
import os
MODE=os.environ['MODE']
if MODE=='disc': CX,CY,RR=1130,1700,1000; X0,X1,Y0,Y1=CX-RR,CX+RR,CY-RR,CY+RR
else: X0,X1,Y0,Y1=125,2135,250,2990
PAD=120; W=X1-X0+2*PAD; Hh=Y1-Y0+2*PAD
off=np.array([PAD-X0,PAD-Y0])
sl=np.zeros((Hh,W),np.uint8)
if MODE=='disc': cv2.circle(sl,(PAD+RR,PAD+RR),RR,1,-1)
else: cv2.rectangle(sl,(PAD,PAD),(W-PAD,Hh-PAD),1,-1)
sl=sl>0
def P(r): return np.round((np.array(r,float)+off)*16).astype(np.int32)
def fill(rs):
    m=np.zeros((Hh,W),np.uint8); cv2.fillPoly(m,[P(r) for r in rs],1,shift=4); return (m>0)&sl
Z=np.zeros((Hh,W),np.float32); M=np.zeros((Hh,W),np.uint8); rng=np.random.default_rng(4)
green=np.zeros((Hh,W),bool)
for r in areas['g']: green|=fill(r)
water=np.zeros((Hh,W),bool)
for r in areas['w']: water|=fill(r)
bay=[(480,-100),(700,200),(790,400),(890,500),(960,585),(1060,690),(1200,735),(1400,780),(1600,815),(1720,838),(1735,690),(1640,650),(1600,600),(1400,520),(1200,440),(1170,300),(1150,-100)]
water|=fill([bay]); green&=~water
road=np.zeros((Hh,W),np.uint8)
wd={'primary':16,'secondary':16,'tertiary':14,'residential':13,'unclassified':13,'pedestrian':12,'service':8,'cycleway':6,'footway':4.5,'path':4}
for t,p,tu,l in ways:
    if tu is None and t in wd and not str(l or '0').startswith('-'): cv2.polylines(road,[P(p)],False,1,int(wd[t]*1.1),shift=4)
road=(road>0)&sl; water&=~road
M[green]=2; Z[green]=1.6; M[road]=1; Z[road]=0; M[~green&~road]=0; Z[~green&~road]=.8
M[water]=3; Z[water]=-7
EX=1.12*S
bl=np.zeros((Hh,W),np.float32)
for h,rs,n,b,part in areas['b']:
    m=fill(rs); a=m.sum()/S/S
    if a<12: continue
    if h is None or (h<=5 and a>900): h=(17+rng.random()*9 if a>260 else 5+rng.random()*4)
    h=max(4,min(h,72))*EX
    ys,xs=np.where(m); y0,y1,x0,x1=ys.min()-1,ys.max()+2,xs.min()-1,xs.max()+2
    c=m[y0:y1,x0:x1].astype(np.uint8); d=cv2.distanceTransform(np.pad(c,1),cv2.DIST_L2,5)[1:-1,1:-1]
    r=min(5.,h*.4); e=np.clip(r-d,0,r); z=h-(r-np.sqrt(np.maximum(r*r-e*e,0)))
    bl[y0:y1,x0:x1]=np.where(c>0,np.maximum(bl[y0:y1,x0:x1],z),bl[y0:y1,x0:x1])
M[bl>0]=4; Z=np.where(bl>0,bl,Z)
# trees: mapped ones, plus loose ones on the parks
tp=[(x+off[0],y+off[1]) for x,y in trees]
ys,xs=np.where(green&~road&(bl==0)); k=rng.permutation(len(ys))[:26000]; kept=[]
occ=cv2.dilate(((bl>0)|road|water|~sl).astype(np.uint8),np.ones((13,13)))
cell={}
for i in k:
    x,y=xs[i],ys[i]
    if occ[y,x]: continue
    c=(x//22,y//22)
    if any((c[0]+a,c[1]+b) in cell and math.hypot(cell[(c[0]+a,c[1]+b)][0]-x,cell[(c[0]+a,c[1]+b)][1]-y)<20 for a in(-1,0,1) for b in(-1,0,1)): continue
    if rng.random()<.55: cell[c]=(x,y); tp.append((x,y))
yy,xx=np.mgrid[-16:17,-16:17]
for x,y in tp:
    x,y=int(x),int(y); 
    if not(20<x<W-20 and 20<y<Hh-20) or not sl[y,x] or bl[y,x]>0: continue
    r=6+rng.random()*4.5; q=r*r-xx**2-yy**2; z=np.where(q>0,5+r+np.sqrt(np.maximum(q,0)),-99)
    s=np.s_[y-16:y+17,x-16:x+17]; u=z>Z[s]; Z[s]=np.where(u,z,Z[s]); M[s]=np.where(u,5,M[s])
# route
big=max(nx.connected_components(G),key=len); G=G.subgraph(big).copy(); ids=list(G.nodes); pp=np.array([G.nodes[i]['p'] for i in ids])
near=lambda q: ids[int(np.argmin(((pp-q)**2).sum(1)))]
wp=[(1000,1720),(990,1900),(960,2060),(640,2060),(560,2200),(700,2430),(1000,2520),(1240,2500),(1500,2440),(1790,2330),(1800,2050),(1790,1700),(1780,1450),(1770,1150),(1690,960),(1180,1000),(950,1100),(950,1300),(1000,1500),(1000,1720)] if MODE=='disc' else [(1000,1500),(950,1300),(880,900),(800,700),(880,560),(1080,715),(1400,790),(1690,850),(1785,1050),(1770,1200),(1780,1470),(1815,1800),(1835,2180),(1840,2380),(1835,2640),(1450,2660),(1240,2670),(1000,2690),(900,2700),(700,2430),(560,2200),(640,2060),(1000,2080),(990,1900),(1000,1720),(1000,1500)]
N=[near(q) for q in wp]; path=[]
for a,b in zip(N,N[1:]):
    p=nx.shortest_path(G,a,b,weight='weight'); path+=p if not path else p[1:]
pt=np.array([G.nodes[i]['p'] for i in path])+off
d=np.r_[0,np.cumsum(np.hypot(*np.diff(pt,axis=0).T))]; k=np.r_[True,np.diff(d)>0]; pt,d=pt[k],d[k]; L=d[-1]; t=np.arange(0,L,3.)
c=np.c_[np.interp(t,d,pt[:,0]),np.interp(t,d,pt[:,1])]
g=cv2.getGaussianKernel(25,5)[:,0]; c=np.c_[[np.convolve(np.pad(c[:,j],12,'edge'),g,'valid') for j in(0,1)]].T
print('route km',L/S/1000); np.save('route.npy',c)
def withroute(a,b):
    Z2,M2=Z.copy(),M.copy(); q=c[int(a*len(c)):int(b*len(c))]
    ln=np.ones((Hh,W),np.uint8); cv2.polylines(ln,[np.round(q*16).astype(np.int32)],False,0,1,shift=4)
    ds=cv2.distanceTransform(ln,cv2.DIST_L2,5); r=13.; tube=np.where(ds<r,2+np.sqrt(np.maximum(r*r-ds*ds,0)),-99)
    u=(ds<r); Z2[u]=tube[u]; M2[u]=6
    clear=(ds<r+9)&(M2==5); Z2[clear]=1; M2[clear]=2
    e=cv2.distanceTransform(np.pad(sl.astype(np.uint8),1),cv2.DIST_L2,5)[1:-1,1:-1]; rr=9
    w=np.clip(rr-e,0,rr); Z2-= np.where(sl,rr-np.sqrt(np.maximum(rr*rr-w*w,0)),0)
    Z2[~sl]=-85; M2[~sl]=7
    return Z2.astype(np.float32),M2
import pickle as pk
z,m=withroute(.06,.94); np.savez_compressed(f'city_{MODE}.npz',z=z,m=m); 
# city without the route, and the order of the route, for the drawing animation
z0,m0=withroute(0,0.0001); ls=[]
for k in range(1,21): ls.append(withroute(.06,.06+.88*k/20))
np.savez_compressed(f'draw_{MODE}.npz',**{f'z{k}':np.where(l[1]==6,l[0],0).astype(np.float32) for k,l in enumerate(ls)},**{f'm{k}':l[1] for k,l in enumerate(ls)}) if MODE=='disc' else None
print(W,Hh)
