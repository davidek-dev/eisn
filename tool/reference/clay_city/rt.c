#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include <string.h>
#include <pthread.h>
#include <stdint.h>
static int W,H,PW,PH,SPP; static float*Z,*N,*B1; static uint8_t*M; static int bw,bh; static float ZM=-1e9; static float *out;
#define BS 16
#define NM 8
static float cx,cy,scale; static float D[3],U[3],V[3];
typedef struct{uint64_t s;}R; static inline float rf(R*r){r->s^=r->s<<13;r->s^=r->s>>7;r->s^=r->s<<17;return (r->s>>40)*(1.f/16777216.f);}
// march: returns 1 on hit
static int march(float ox,float oy,float oz,float dx,float dy,float dz,int*ix,int*iy,float*hz,int*side){
  if(fabsf(dx)<1e-6f)dx=1e-6f; if(fabsf(dy)<1e-6f)dy=1e-6f;
  float t=0; if(oz>ZM){ if(dz>=0)return 0; t=(ZM-oz)/dz; }
  int x,y; int sx=dx>0?1:-1, sy=dy>0?1:-1; float ix1=1/dx,iy1=1/dy; int sd=0;
  for(int g=0;g<6000;g++){
    float px=ox+dx*t,py=oy+dy*t; x=(int)floorf(px+sx*1e-3f); y=(int)floorf(py+sy*1e-3f);
    if(x<0||y<0||x>=W||y>=H){ if((x<0&&sx<0)||(y<0&&sy<0)||(x>=W&&sx>0)||(y>=H&&sy>0))return 0; // step in
      float tx=((x+(sx>0))-ox)*ix1,ty=((y+(sy>0))-oy)*iy1; t=(tx<ty?tx:ty); continue;}
    float z=oz+dz*t; if(z>ZM&&dz>0)return 0;
    int bx=x/BS,by=y/BS; float ex=((sx>0?(bx+1)*BS:bx*BS)-ox)*ix1, ey=((sy>0?(by+1)*BS:by*BS)-oy)*iy1; float te=ex<ey?ex:ey; float ze=oz+dz*te; float mz=z<ze?z:ze;
    if(mz>B1[by*bw+bx]){ t=te; sd=ex<ey?1:2; continue; }
    float h=Z[y*W+x]; if(z<=h){*ix=x;*iy=y;*hz=z;*side=1;return 1;}
    float tx=((x+(sx>0))-ox)*ix1,ty=((y+(sy>0))-oy)*iy1; float tn=tx<ty?tx:ty; float zn=oz+dz*tn;
    if(zn<=h){*ix=x;*iy=y;*hz=h;*side=0;return 1;}
    t=tn;
  } return 0;}
static float SUN[3];
static void norm(float*v){float l=1/sqrtf(v[0]*v[0]+v[1]*v[1]+v[2]*v[2]);v[0]*=l;v[1]*=l;v[2]*=l;}
static void*work(void*a){ int id=(int)(long)a;
 for(int py=id;py<PH;py+=2)for(int px=0;px<PW;px++){ R r={0x9E3779B97F4A7C15ull*(uint64_t)(py*PW+px+1)^0x1234567}; for(int k=0;k<4;k++)rf(&r);
  float*o=out+(size_t)(py*PW+px)*NM*4;
  for(int s=0;s<SPP;s++){ float u=(px+(s%8+rf(&r))/8.f-PW/2.f)*scale, v=-(py+((s/8)%8+rf(&r))/8.f-PH/2.f)*scale;
   float ox=cx+U[0]*u+V[0]*v-D[0]*4000,oy=cy+U[1]*u+V[1]*v-D[1]*4000,oz=U[2]*u+V[2]*v-D[2]*4000; int x,y,sd;float hz;
   if(!march(ox,oy,oz,D[0],D[1],D[2],&x,&y,&hz,&sd)){o[7*4+3]+=1;o[7*4]+=SUN[2];o[7*4+1]+=.85f;continue;}
   int m=M[y*W+x]; if(sd&&m==7){o[7*4+3]+=1;o[7*4]+=SUN[2];o[7*4+1]+=.85f;continue;} if(sd&&hz<-9)m=0; float t=(hz-oz)/D[2]; float hx=ox+D[0]*t,hy=oy+D[1]*t; float n[3];
   float gx=N[2*(y*W+x)],gy=N[2*(y*W+x)+1];
   if(sd){ n[0]=gx;n[1]=gy;n[2]=0.02f; if(gx*gx+gy*gy<1e-4f){n[0]=-D[0];n[1]=-D[1];} norm(n); if(n[0]*D[0]+n[1]*D[1]>0){ /*facing away: use view*/ n[0]=-D[0];n[1]=-D[1];n[2]=0;norm(n);} hx+=n[0]*1.2f;hy+=n[1]*1.2f; }
   else { int x0=x>0?x-1:x,x1=x<W-1?x+1:x,y0=y>0?y-1:y,y1=y<H-1?y+1:y; float a=(Z[y*W+x0]-Z[y*W+x1])*.5f,b=(Z[y0*W+x]-Z[y1*W+x])*.5f; if(fabsf(a)>3)a=0; if(fabsf(b)>3)b=0; n[0]=a;n[1]=b;n[2]=1;norm(n); hz+=.25f; }
   float l[3]={SUN[0]+(rf(&r)-.5f)*.2f,SUN[1]+(rf(&r)-.5f)*.2f,SUN[2]+(rf(&r)-.5f)*.12f}; norm(l); float c=l[0]*n[0]+l[1]*n[1]+l[2]*n[2]; int qx,qy,qs;float qz; float sun=0,sky=0,gl=0;
   if(c>0&&!march(hx,hy,hz,l[0],l[1],l[2],&qx,&qy,&qz,&qs))sun=c;
   for(int j=0;j<2;j++){ float z=2*rf(&r)-1,ph=6.2831853f*rf(&r),q=sqrtf(1-z*z); float d[3]={n[0]+q*cosf(ph),n[1]+q*sinf(ph),n[2]+z}; norm(d);
    if(!march(hx,hy,hz,d[0],d[1],d[2],&qx,&qy,&qz,&qs))sky+=.5f*(d[2]>0?.55f+.45f*d[2]:.3f); else if(M[qy*W+qx]==6)gl+=.5f; else sky+=.5f*.13f; }
   o[m*4]+=sun;o[m*4+1]+=sky;o[m*4+2]+=gl;o[m*4+3]+=1; } } return 0;}
int main(int c,char**v){ const char*n=v[1]; W=atoi(v[2]);H=atoi(v[3]);PW=atoi(v[4]);PH=atoi(v[5]);SPP=atoi(v[6]); float az=atof(v[7])*M_PI/180,el=atof(v[8])*M_PI/180; scale=atof(v[9]); float shy=atof(v[10]),shx=c>11?atof(v[11]):0;
 char f[99]; size_t P=(size_t)W*H; Z=malloc(P*4);N=malloc(P*8);M=malloc(P); FILE*q; sprintf(f,"z_%s.f32",n);q=fopen(f,"rb");fread(Z,4,P,q);fclose(q);sprintf(f,"n_%s.f32",n);q=fopen(f,"rb");fread(N,8,P,q);fclose(q);sprintf(f,"m_%s.u8",n);q=fopen(f,"rb");fread(M,1,P,q);fclose(q);
 bw=(W+BS-1)/BS;bh=(H+BS-1)/BS;B1=malloc(bw*bh*4);for(int i=0;i<bw*bh;i++)B1[i]=-1e9;for(int y=0;y<H;y++)for(int x=0;x<W;x++){float z=Z[y*W+x];float*b=&B1[y/BS*bw+x/BS];if(z>*b)*b=z;if(z>ZM)ZM=z;} ZM+=1;
 // camera looks north-ish: az rotates around z ; grid y grows south
 D[0]=sinf(az)*cosf(el);D[1]=-cosf(az)*cosf(el);D[2]=-sinf(el); U[0]=cosf(az);U[1]=sinf(az);U[2]=0; V[0]=sinf(az)*sinf(el);V[1]=-cosf(az)*sinf(el);V[2]=cosf(el);
 cx=W/2.f+V[0]*0;cy=H/2.f; cx+=U[0]*shx-V[0]/V[2]*0-D[0]/cosf(el)*shy;cy+=U[1]*shx-D[1]/cosf(el)*shy;
 float sa=az-1.15f,se=.72f; SUN[0]=sinf(sa)*cosf(se);SUN[1]=-cosf(sa)*cosf(se);SUN[2]=sinf(se);
 out=calloc((size_t)PW*PH*NM*4,4); pthread_t t[2];for(long i=0;i<2;i++)pthread_create(&t[i],0,work,(void*)i);for(int i=0;i<2;i++)pthread_join(t[i],0);
 for(size_t i=0;i<(size_t)PW*PH*NM*4;i++)out[i]/=SPP; sprintf(f,"o_%s.f32",n);q=fopen(f,"wb");fwrite(out,4,(size_t)PW*PH*NM*4,q);fclose(q);}
