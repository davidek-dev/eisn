import osmium,numpy as np,cv2,math,networkx as nx,re,pickle
F='/tmp/osm/pyrosm/data/Helsinki.osm.pbf'
W0,S0,E0,N0=24.9351762,60.1641550,24.9534145,60.1791130
S=2.0 # cells per metre
kx=111320*math.cos(math.radians(60.17)); ky=111320*1.0008
P=60 # metre margin
def xy(lon,lat): return ((lon-W0)*kx+P)*S,((N0-lat)*ky+P)*S
GW=int(((E0-W0)*kx+2*P)*S); GH=int(((N0-S0)*ky+2*P)*S); print(GW,GH)
H=np.zeros((GH,GW),np.float32); M=np.zeros((GH,GW),np.uint8) # 0 ground 1 road 2 green 3 water 4 building 5 tree 6 route
SH=4
def poly(img,rings,val):
    pts=[np.round(np.array(r)*2**SH).astype(np.int32) for r in rings]
    m=np.zeros((GH,GW),np.uint8); cv2.fillPoly(m,pts,1,lineType=8,shift=SH); img[m>0]=val; return m
areas={'g':[],'w':[],'b':[],'pl':[]}; roads=[]; trees=[]; G=nx.Graph(); ways=[]
class A(osmium.SimpleHandler):
    def area(s,a):
        t=a.tags; rs=[]
        for o in a.outer_rings():
            rs.append([xy(n.lon,n.lat) for n in o])
            for i in a.inner_rings(o): rs.append([xy(n.lon,n.lat) for n in i])
        if not rs: return
        if 'building' in t or 'building:part' in t:
            lv=t.get('height') or ''; h=None
            m=re.match(r'[\d.]+',lv); 
            if m: h=float(m[0])
            m=re.match(r'[\d.]+',t.get('building:levels') or '')
            if h is None and m: h=float(m[0])*3.5+1.5
            areas['b'].append((h,rs,t.get('name',''),t.get('building'),'building:part' in t))
        elif t.get('natural')=='water' or t.get('landuse') in('basin','pond'): areas['w'].append(rs)
        elif t.get('landuse') in('grass','forest','village_green') or t.get('leisure') in('park','garden','pitch','playground') or t.get('natural') in('scrub','wood','heath','wetland'): areas['g'].append(rs)
    def node(s,n):
        if n.tags.get('natural')=='tree': trees.append(xy(n.location.lon,n.location.lat))
    def way(s,w):
        t=w.tags
        try: pts=[(n.ref,xy(n.lon,n.lat)) for n in w.nodes]
        except Exception: return
        if 'highway' in t:
            ways.append((t['highway'],[p for _,p in pts],t.get('tunnel'),t.get('layer')))
            if t['highway'] not in('steps','corridor','construction','platform','elevator') and t.get('tunnel') is None and t.get('indoor') is None and int(re.match(r'-?\d+',t.get('layer') or '0')[0])>=0:
                for (a,p),(b,q) in zip(pts,pts[1:]):
                    d=math.dist(p,q)/S; f=1 if t['highway'] in('footway','path','pedestrian','cycleway','residential') else 1.4
                    G.add_edge(a,b,weight=d*f,d=d); G.nodes[a]['p']=p; G.nodes[b]['p']=q
        if t.get('natural')=='coastline': areas.setdefault('c',[]).append([p for _,p in pts])
        if t.get('natural')=='tree_row':
            for (a,p),(b,q) in zip(pts,pts[1:]):
                n=max(1,int(math.dist(p,q)/S/9)); trees.extend([(p[0]+(q[0]-p[0])*i/n,p[1]+(q[1]-p[1])*i/n) for i in range(n)])
A().apply_file(F,locations=True)
print({k:len(v) for k,v in areas.items()},len(trees),sum(b[0] is None for b in areas['b']))
for h,rs,n,b,p in areas['b']:
    if n and h: print(n,h,end='; ')
pickle.dump((areas,ways,trees,G,GW,GH,S),open('city.pkl','wb'))
im=np.full((GH,GW,3),235,np.uint8)
def dr(rs,c): cv2.fillPoly(im,[np.array(r,np.int32) for r in rs],c)
for r in areas['g']: dr(r,(190,225,190))
for r in areas['w']: dr(r,(230,190,150))
for t,p,tu,l in ways: cv2.polylines(im,[np.array(p,np.int32)],False,(150,150,150) if tu is None else (200,200,240),3)
for h,rs,*_ in areas['b']: dr(rs,(90,90,90) if h else (150,120,200))
for c in areas.get('c',[]): cv2.polylines(im,[np.array(c,np.int32)],False,(255,0,0),8)
for x,y in trees: cv2.circle(im,(int(x),int(y)),5,(40,150,40),-1)
for i in range(0,GW,200): cv2.putText(im,str(i),(i,40),0,1,(0,0,255),2)
for i in range(0,GH,200): cv2.putText(im,str(i),(0,i),0,1,(0,0,255),2)
cv2.imwrite('plan.png',cv2.resize(im,None,fx=.5,fy=.5,interpolation=cv2.INTER_AREA))
