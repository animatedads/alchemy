/* Architecture: Tom Dyer | Coding: ChatGPT (GPT-6.2)
 * Native DSP leaf: PCM16LE/16kHz waveform -> timestamped RMS and F0.
 * Matching the v0.6 capture's 64 ms centred Hann-free YIN-style window,
 * fixed overlap, 3rd-order Butterworth SOS, zero-phase odd extension.
 * No animation or sentiment decisions. */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include <string.h>
#define N 1024
#define PAD 21
#define T (N+2*PAD)
#define MAXL 229
#define RATE 16000
static const double sos[3][5]={
 {0.05707684768292545,0.1141536953658509,0.05707684768292545,-0.7495715451342327,0.41659878241503545},
 {1,0,-1,-1.2781684027118991,0.2937234400767063},
 {1,-2,1,-1.9785944997501839,0.9790646364304785}};
static const double zi[3][2]={
 {0.2851991164327495,-0.08551490221759708},
 {-0.34227596411567573,-0.3422759641156747},{0,0}};
static void filt(double *a){
 double x0=a[0];
 for(int s=0;s<3;s++){
   double z0=zi[s][0]*x0,z1=zi[s][1]*x0;
   for(int i=0;i<T;i++){double x=a[i],y=sos[s][0]*x+z0;
     z0=sos[s][1]*x-sos[s][3]*y+z1;z1=sos[s][2]*x-sos[s][4]*y;a[i]=y;}
 }
}
static double clamp(double x,double min,double max){return fmax(min,fmin(max,x));}
static void reverse(double *a){for(int i=0;i<T/2;i++){double x=a[i];a[i]=a[T-1-i];a[T-1-i]=x;}}
static double pitch(const double *frame,double *conf){
 double a[T],f[N],mu=0,v=0,cm[MAXL+1]={0},sum=0;
 for(int i=0;i<PAD;i++){a[i]=2*frame[0]-frame[PAD-i];a[PAD+N+i]=2*frame[N-1]-frame[N-2-i];}
 memcpy(a+PAD,frame,N*sizeof(double));filt(a);reverse(a);filt(a);reverse(a);
 for(int i=0;i<N;i++)mu+=a[PAD+i];
 mu/=N;
 for(int i=0;i<N;i++){f[i]=a[PAD+i]-mu;v+=f[i]*f[i];}
 *conf=0;if(sqrt(v/N)<.004)return 0;
 for(int lag=1;lag<=MAXL;lag++){double d=0;for(int i=0;i<N-MAXL;i++){double e=f[i]-f[i+lag];d+=e*e;}d/=(N-MAXL);sum+=d;cm[lag]=d/(sum/lag+1e-12);}
 int best=0;for(int lag=32;lag<MAXL;lag++)if(cm[lag]<=cm[lag-1]&&cm[lag]<cm[lag+1]){
  if(cm[lag]<.18){best=lag;break;}if(!best||cm[lag]<cm[best])best=lag;
 }
 if(!best)return 0;
 *conf=clamp(1-cm[best],0,1);
 if(*conf<.72)return 0;
 double delta=.5*(cm[best-1]-cm[best+1])/(cm[best-1]-2*cm[best]+cm[best+1]+1e-12);
 double f0=RATE/(best+clamp(delta,-.5,.5));return f0>=70&&f0<=500?f0:0;
}
int main(int argc,char **argv){
 if(argc<3||argc>4){fprintf(stderr,"usage: %s PCM16LE FEATURES_TSV [step-ms=20]\n",argv[0]);return 2;}
 int step=argc==4?atoi(argv[3]):20;if(step<5||step>100)return 2;
 FILE *in=fopen(argv[1],"rb");if(!in)return 3;
 if(fseek(in,0,SEEK_END))return 3;
 long bytes=ftell(in);if(bytes<2||bytes%2||bytes>RATE*2L*300){fprintf(stderr,"invalid PCM or longer than 300s\n");return 3;}
 rewind(in);unsigned char *b=malloc((size_t)bytes);if(!b||fread(b,1,bytes,in)!=(size_t)bytes)return 3;fclose(in);
 FILE *out=fopen(argv[2],"w");if(!out)return 4;long samples=bytes/2;double duration=(double)samples*1000/RATE;
 fprintf(out,"duration_ms\t%.6f\n",duration);
 for(int t=0;t<duration;t+=step){
  long center=(long)t*RATE/1000;double a[N],v=0,confidence=0;
  for(int i=0;i<N;i++){long j=center-N/2+i;int sample=0;if(j>=0&&j<samples){unsigned k=b[2*j]|(b[2*j+1]<<8);sample=k>=32768?(int)k-65536:(int)k;}a[i]=sample/32768.0;v+=a[i]*a[i];}
  double p=pitch(a,&confidence);
  fprintf(out,"%d\t%.9f\t%.9f\t%.9f\n",t,p,confidence,sqrt(v/N));
 }
 free(b);return fclose(out)?5:0;
}
