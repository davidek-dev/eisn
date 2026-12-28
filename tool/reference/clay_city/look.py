import numpy as np,cv2,sys
def hexf(h): return (np.array([int(h[i:i+2],16) for i in(1,3,5)])/255.)**2.2
# order: ground road green water building tree route outside
LOOK={
'night':dict(a=['#2c2c30','#1d1d21','#26332f','#15303a','#4b4b52','#3b6156','#F58E84','#0A0A0B'],sun=1.55,sky=.95,sc='#ffe9df',kc='#cfd8ff',glow=8,em=.62,bg='#0A0A0B',bs=.35),
'clay':dict(a=['#e4dccf','#d2c8b9','#a9b8a0','#7fa3ad','#efe7da','#6f9482','#F0675a','#e9e1d5'],sun=.95,sky=.62,sc='#fff1df',kc='#dfe8ff',glow=1.6,em=.15,bg='#e9e1d5',bs=1),
'coral':dict(a=['#f08a80','#dd7a70','#e98176','#c9655c','#f79b92','#e27a70','#16100f','#F58E84'],sun=.86,sky=.60,sc='#fff0ea',kc='#ffdcd8',glow=.0,em=0,bg='#F58E84',bs=1)}
def compose(o,L,bgf=True):
    q=LOOK[L]; h,w=o.shape[:2]; img=np.zeros((h,w,3))
    for m in range(8):
        A=hexf(q['a'][m]); x=o[:,:,m]
        if m==7:
            # ground around the slab: only darkened by shadow
            f=(q['sun']*x[...,0:1]*hexf(q['sc'])+q['sky']*x[...,1:2]*hexf(q['kc'])); full=q['sun']*.6594*hexf(q['sc'])+q['sky']*.85*hexf(q['kc'])
            cov=x[...,3:4]; sh=np.clip(f/np.maximum(cov,1e-6)/full,0,1.0); img+=hexf(q['bg'])*cov*(1-(1-sh)*(.85 if q['bs']==1 else .5)); 
            if q['bs']<1: img+=A*0
            img+=x[...,2:3]*hexf(q['a'][6])*q['glow']*0
        else: img+=A*(q['sun']*x[...,0:1]*hexf(q['sc'])+q['sky']*x[...,1:2]*hexf(q['kc'])+x[...,2:3]*hexf(q['a'][6])*q['glow']*1.6)+ (A*q['em']*x[...,3:4] if m==6 else 0)
    return img
def tone(i): return (np.clip(i,0,1)**(1/2.2)*255).astype(np.uint8)[...,::-1]
if __name__=='__main__':
    n,PW,PH=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]); o=np.fromfile(f'o_{n}.f32',np.float32).reshape(PH,PW,8,4)
    for L in LOOK:
        im=tone(compose(o,L)); im=cv2.fastNlMeansDenoisingColored(im,None,2.2,2.2,3,9) if '-d' in sys.argv else im; cv2.imwrite(f'{L}_{n}.png',im)
