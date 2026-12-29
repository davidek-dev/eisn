// Fast clay renderer: light is baked into the map, then every picture column
// is painted front to back once. Camera looks along -y of the (already
// turned) map.
#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include <string.h>
#include <stdint.h>
#include <time.h>
#include <pthread.h>
static int W,H; static float*Z,*S,*A,*GL; static uint8_t*M;
static double now(){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec+t.tv_nsec*1e-9;}
// one light direction: walk the map away from the light, carry the height of the shadow edge
static void sweep(float ax,float el,float w,float soft,float*out,float*hz){
  float dx=cosf(ax),dy=sinf(ax),sl=tanf(el); // light comes from (dx,dy)
  int major=fabsf(dx)>fabsf(dy); 
  if(!major){ int s=dy>0?-1:1; float k=dx/fabsf(dy); float drop=sl*sqrtf(1+k*k); int y=s>0?0:H-1; float*p=hz,*n=hz+W+2;
    memcpy(p,Z+(size_t)y*W,W*4);
    for(y+=s;y>=0&&y<H;y+=s){ float*z=Z+(size_t)y*W,*o=out+(size_t)y*W; int ki=(int)floorf(k); float f=k-ki;
      for(int x=0;x<W;x++){ int a=x+ki,b=a+1; a=a<0?0:a>=W?W-1:a; b=b<0?0:b>=W?W-1:b; float h=p[a]*(1-f)+p[b]*f-drop; float d=(h-z[x])*soft; d=d<0?0:d>1?1:d; o[x]+=w*(1-d); n[x]=h>z[x]?h:z[x]; } float*t=p;p=n;n=t; } }
  else { int s=dx>0?-1:1; float k=dy/fabsf(dx); float drop=sl*sqrtf(1+k*k); int ki=(int)floorf(k); float f=k-ki;
    // process in row blocks is not possible because rows depend on each other per column, so walk columns
    float*p=hz,*n=hz+H+2; int x=s>0?0:W-1; for(int y=0;y<H;y++)p[y]=Z[(size_t)y*W+x];
    for(x+=s;x>=0&&x<W;x+=s){ for(int y=0;y<H;y++){ int a=y+ki,b=a+1; a=a<0?0:a>=H?H-1:a; b=b<0?0:b>=H?H-1:b; float h=p[a]*(1-f)+p[b]*f-drop,z=Z[(size_t)y*W+x]; float d=(h-z)*soft; d=d<0?0:d>1?1:d; out[(size_t)y*W+x]+=w*(1-d); n[y]=h>z?h:z; } float*t=p;p=n;n=t; } }
}
static void blur(float*a,int r,float*tmp){ for(int k=0;k<2;k++){ float inv=1.f/(2*r+1);
  for(int y=0;y<H;y++){ float*s=a+(size_t)y*W,*d=tmp+(size_t)y*W; float v=0; for(int x=-r;x<=r;x++)v+=s[x<0?0:x>=W?W-1:x]; for(int x=0;x<W;x++){d[x]=v*inv; int i=x+r+1,j=x-r; v+=s[i>=W?W-1:i]-s[j<0?0:j];} }
  float*c=calloc(W,4); for(int y=-r;y<=r;y++){float*s=tmp+(size_t)(y<0?0:y>=H?H-1:y)*W; for(int x=0;x<W;x++)c[x]+=s[x];}
  for(int y=0;y<H;y++){ float*d=a+(size_t)y*W; for(int x=0;x<W;x++)d[x]=c[x]*inv; int i=y+r+1,j=y-r; float*p=tmp+(size_t)(i>=H?H-1:i)*W,*q=tmp+(size_t)(j<0?0:j)*W; for(int x=0;x<W;x++)c[x]+=p[x]-q[x]; } free(c);} }
typedef struct{float ax,el,w,soft;int sun;}Job; static Job J[64]; static int nj; static float*TS[2],*TA[2],*HB[2];
static void*wk(void*v){long id=(long)v; for(int i=id;i<nj;i+=2)sweep(J[i].ax,J[i].el,J[i].w,J[i].soft,J[i].sun?TS[id]:TA[id],HB[id]);return 0;}
int main(int c,char**v){ // base W H out.ppmf PW PH el shifty
  W=atoi(v[2]);H=atoi(v[3]);int PW=atoi(v[4]),PH=atoi(v[5]);float el=atof(v[6])*M_PI/180,sh=atof(v[7]); float rise=c>8?atof(v[8]):1,dec=c>9?atof(v[9]):.05f,gm=c>10?atof(v[10]):1.3f; size_t P=(size_t)W*H; char f[200];
  Z=malloc(P*4);M=malloc(P);GL=calloc(P,4); for(int i=0;i<2;i++){TS[i]=calloc(P,4);TA[i]=calloc(P,4);HB[i]=malloc((W+H+8)*8);}
  FILE*q; sprintf(f,"%s_z.f32",v[1]);q=fopen(f,"rb");if(fread(Z,4,P,q)!=P)return 1;fclose(q);sprintf(f,"%s_m.u8",v[1]);q=fopen(f,"rb");if(fread(M,1,P,q)!=P)return 1;fclose(q);
  if(rise<1)for(size_t i=0;i<P;i++)if(Z[i]>3&&(M[i]==4||M[i]==5))Z[i]*=rise;
  double t0=now(); float sa=-2.45f; // light from the upper left
  for(int i=0;i<6;i++)J[nj++]=(Job){sa+(i%3-1)*.06f,.66f+(i/3-.5f)*.1f,1/6.f,.5f,1};
  for(int i=0;i<8;i++){J[nj++]=(Job){i*.7854f+.2f,.45f,.45f/8,.25f,0};J[nj++]=(Job){i*.7854f+.6f,.95f,.55f/8,.25f,0};}
  pthread_t t[2];for(long i=0;i<2;i++)pthread_create(&t[i],0,wk,(void*)i);for(int i=0;i<2;i++)pthread_join(t[i],0);
  S=TS[0];A=TA[0];for(size_t i=0;i<P;i++){S[i]+=TS[1][i];A[i]+=TA[1][i];GL[i]=M[i]==6;}
  float*tmp=TS[1]; blur(GL,W/110,tmp); double t1=now();
  // paint: out = PW*PH * (mat, sun, sky, glow, h)
  float*O=calloc((size_t)PW*PH*4,4);uint8_t*OM=malloc((size_t)PW*PH);memset(OM,255,(size_t)PW*PH);for(size_t i=0;i<(size_t)PW*PH;i++){O[i*4]=.613f;O[i*4+1]=.88f;}
  float se=sinf(el),ce=cosf(el); float L[3]={cosf(sa)*cosf(.66f),sinf(sa)*cosf(.66f),sinf(.66f)}; int x0=(W-PW)/2;
  for(int px=0;px<PW;px++){ int x=px+x0; if(x<1||x>=W-1)continue; int top=PH; float pz=Z[(size_t)(H-2)*W+x];
    for(int y=H-2;y>0;y--){ size_t i=(size_t)y*W+x; float z=Z[i]; float sy=(y-H/2)*se-z*ce+PH/2+sh; int s=(int)sy; if(s<0)s=0; if(s>=top){pz=z;continue;}
      float wall=z-pz; uint8_t m=M[i];
      if(wall>2.5f){ // a wall facing the camera
        float gx=(Z[i-1]-Z[i+1]);int far=12; float a=0,b=0; for(int k=1;k<=far;k++){ int l=x-k<0?0:x-k,r=x+k>=W?W-1:x+k; a+=Z[(size_t)y*W+l]<z-2; b+=Z[(size_t)y*W+r]<z-2; int yf=y+k>=H?H-1:y+k; size_t j=(size_t)yf*W; a-=Z[j+l]>z-2; b-=Z[j+r]>z-2; } (void)gx;
        float nx=(b-a)/far; if(nx>.9f)nx=.9f; if(nx<-.9f)nx=-.9f; float ny=sqrtf(1-nx*nx); float nl=nx*L[0]+ny*L[1]; if(nl<0)nl=0; int yf=y+3>=H?H-1:y+3; size_t j=(size_t)yf*W+x; float sb=S[j],ab=A[j],g=GL[(size_t)(y+6>=H?H-1:y+6)*W+x]; if(m<6&&z<=1.6f*1.7f+4&&pz<-9)m=0;
        for(int s2=s;s2<top;s2++){ float up=(top-s2)/(ce>0?ce:1); float hh=up/(wall+1); if(hh>1)hh=1; float*o=O+((size_t)s2*PW+px)*4; o[0]=nl*(sb+(1-sb)*hh*.5f); o[1]=(.26f+.34f*hh)*(.55f+.45f*ab); o[2]=g*expf(-up*dec)*gm; OM[(size_t)s2*PW+px]=m; } }
      else { float gx=(Z[i-1]-Z[i+1])*.5f,gy=(Z[i-W]-Z[i+W])*.5f; if(fabsf(gx)>2.5f)gx=0; if(fabsf(gy)>2.5f)gy=0; float n=1/sqrtf(gx*gx+gy*gy+1); float nl=(gx*L[0]+gy*L[1]+L[2])*n; if(nl<0)nl=0;
        for(int s2=s;s2<top;s2++){ float*o=O+((size_t)s2*PW+px)*4; o[0]=nl*S[i];o[1]=.12f+.76f*A[i];o[2]=m==6?0:GL[i]*(z<12?1:.12f);OM[(size_t)s2*PW+px]=m; } }
      top=s; pz=z; if(!top)break; } }
  double t2=now(); fprintf(stderr,"light %.0f ms, paint %.0f ms, map %dx%d, picture %dx%d\n",(t1-t0)*1e3,(t2-t1)*1e3,W,H,PW,PH);
  sprintf(f,"%s_o.f32",v[1]);q=fopen(f,"wb");fwrite(O,16,(size_t)PW*PH,q);fclose(q);sprintf(f,"%s_om.u8",v[1]);q=fopen(f,"wb");fwrite(OM,1,(size_t)PW*PH,q);fclose(q);}
