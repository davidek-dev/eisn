import numpy as np,cv2,subprocess,sys
from look import LOOK,hexf,tone
def turn(z,m,a,scale,W,H,ctr):
    # map cells -> render cells: scale render cells per map cell, turned by a degrees
    A=cv2.getRotationMatrix2D(ctr,a,scale); A[0,2]+=W/2-ctr[0]; A[1,2]+=H/2-ctr[1]
    Z=cv2.warpAffine(z,A,(W,H),flags=cv2.INTER_LINEAR if scale>.7 else cv2.INTER_AREA,borderValue=-85.)*scale
    M=cv2.warpAffine(m,A,(W,H),flags=cv2.INTER_NEAREST,borderValue=7); return Z.astype(np.float32),M
def render(name,Z,M,PW,PH,el,sh,rise=1,dec=.05,gm=1.3):
    H,W=Z.shape; Z.tofile(name+'_z.f32'); M.tofile(name+'_m.u8')
    r=subprocess.run(['./fast',name,str(W),str(H),str(PW),str(PH),str(el),str(sh),str(rise),str(dec),str(gm)],capture_output=True,text=True); print(r.stderr.strip())
    o=np.fromfile(name+'_o.f32',np.float32).reshape(PH,PW,4); m=np.fromfile(name+'_om.u8',np.uint8).reshape(PH,PW); m[m==255]=7; return o,m
def colour(o,m,L,ss=2,extra=None):
    q=dict(LOOK[L]); a=list(q['a'])+(extra[L] if extra else []); T=np.array([hexf(x) for x in a]); al=T[np.minimum(m,len(a)-1)]
    lit=q['sun']*o[...,0:1]*hexf(q['sc'])+q['sky']*o[...,1:2]*hexf(q['kc']); full=q['sun']*.613*hexf(q['sc'])+q['sky']*.88*hexf(q['kc'])
    g=o[...,2:3]*hexf(q['a'][6])*q['glow']*.34
    im=al*(lit+g); im+=(m==6)[...,None]*al*q['em']
    for i in range(8,len(a)): im+=(m==i)[...,None]*al*(q['em']*q.get('xem',.8))
    bg=(m==7)[...,None]; sh=np.clip(lit/full,0,1); im=np.where(bg,hexf(q['bg'])*(1-(1-sh)*(.85 if q['bs']==1 else .5)),im)
    h,w=im.shape[:2]; im=im.reshape(h//ss,ss,w//ss,ss,3).mean((1,3)); return tone(im)
if __name__=='__main__':
    W0,H0=map(int,open('dim').read().split()); z=np.fromfile('z_hid.f32',np.float32).reshape(H0,W0); m=np.fromfile('m_hid.u8',np.uint8).reshape(H0,W0)
    s=2/2.95; Z,M=turn(z,m,24,s,2160,3000,(W0/2,H0/2)); o,om=render('t',Z,M,2160,3000,57,0)
    cv2.imwrite('sheet.png',np.vstack([np.hstack([cv2.resize(colour(o,om,l),(700,972),interpolation=cv2.INTER_AREA) for l in('night','clay')]),np.hstack([cv2.resize(cv2.imread(f'P_{l}.png'),(700,972),interpolation=cv2.INTER_AREA) for l in('night','clay')])])[:,:])
