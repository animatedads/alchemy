/* Hosted differential probe for the exact freestanding object (renamed exports). */
#define _GNU_SOURCE
#include <assert.h>
#include <stdint.h>
#include <stddef.h>
#include <stdio.h>
#include <string.h>
#include <wchar.h>
#include <unistd.h>
#include <sys/wait.h>
#include <signal.h>
#define DECL(n) extern __typeof__(n) umi_##n
DECL(memcpy);DECL(memmove);DECL(memset);DECL(memcmp);DECL(memchr);DECL(memrchr);DECL(strlen);DECL(strcmp);DECL(strncmp);DECL(strcpy);DECL(strncpy);DECL(strchr);DECL(strrchr);DECL(strcspn);DECL(strpbrk);DECL(strstr);DECL(strtok_r);DECL(wcslen);DECL(wcscmp);DECL(wcsncmp);DECL(wcscpy);DECL(wcsncpy);DECL(wcschr);DECL(wcsrchr);DECL(wmemchr);DECL(wmemcmp);DECL(wcstok);DECL(wcscoll);DECL(wcsxfrm);
extern void *umi___memcpy_chk(void*,const void*,size_t,size_t),*umi___memmove_chk(void*,const void*,size_t,size_t),*umi___memset_chk(void*,int,size_t,size_t);
extern char *umi___strcpy_chk(char*,const char*,size_t),*umi___strncat_chk(char*,const char*,size_t,size_t);
extern void umi___explicit_bzero_chk(void*,size_t,size_t);
static uint32_t rng=0x8146a501;static uint32_t next(void){rng^=rng<<13;rng^=rng>>17;rng^=rng<<5;return rng;}
static int sign(int v){return (v>0)-(v<0);}
static ptrdiff_t off(const void*p,const void*b){return p?(const char*)p-(const char*)b:-1;}
int main(void){
 for(unsigned k=0;k<50000;k++){
  unsigned char a[128],b[128],x[128],y[128]; wchar_t wa[65],wb[65],wx[65],wy[65];
  for(unsigned i=0;i<128;i++){a[i]=next();b[i]=next();}size_t n=next()%65,m=next()%65,j=next()%64;int c=next()&255;
  memcpy(x,a,128);memcpy(y,a,128);assert(umi_memcpy(x,b,n)==x);memcpy(y,b,n);assert(!memcmp(x,y,128));
  assert(umi_memmove(x+j,x+3,n)==x+j);memmove(y+j,y+3,n);assert(!memcmp(x,y,128));
  assert(umi_memset(x+j,c,n)==x+j);memset(y+j,c,n);assert(!memcmp(x,y,128));
  assert(sign(umi_memcmp(a,b,n))==sign(memcmp(a,b,n)));assert(off(umi_memchr(a,c,n),a)==off(memchr(a,c,n),a));assert(off(umi_memrchr(a,c,n),a)==off(memrchr(a,c,n),a));
  a[n]=b[m]=0;char *s=(char*)a,*t=(char*)b;assert(umi_strlen(s)==strlen(s));assert(sign(umi_strcmp(s,t))==sign(strcmp(s,t)));assert(sign(umi_strncmp(s,t,j))==sign(strncmp(s,t,j)));
  assert(off(umi_strchr(s,c),s)==off(strchr(s,c),s));assert(off(umi_strrchr(s,c),s)==off(strrchr(s,c),s));assert(umi_strcspn(s,t)==strcspn(s,t));assert(off(umi_strpbrk(s,t),s)==off(strpbrk(s,t),s));assert(off(umi_strstr(s,t),s)==off(strstr(s,t),s));
  memset(x,0x7b,128);memset(y,0x7b,128);umi_strcpy((char*)x,s);strcpy((char*)y,s);assert(!memcmp(x,y,128));umi_strncpy((char*)x,t,j);strncpy((char*)y,t,j);assert(!memcmp(x,y,128));
  x[127]=y[127]=0;char *sx,*sy;char *p=umi_strtok_r((char*)x,",;",&sx),*q=strtok_r((char*)y,",;",&sy);while(p&&q){assert(!strcmp(p,q));p=umi_strtok_r(NULL,",;",&sx);q=strtok_r(NULL,",;",&sy);}assert(!p&&!q);
  for(unsigned i=0;i<65;i++){wa[i]=(wchar_t)(next()%30000);wb[i]=(wchar_t)(next()%30000);wx[i]=wy[i]=17;}wa[n]=wb[m]=0;wchar_t wc=next()%30000;
  assert(umi_wcslen(wa)==wcslen(wa));assert(sign(umi_wcscmp(wa,wb))==sign(wcscmp(wa,wb)));assert(sign(umi_wcsncmp(wa,wb,j))==sign(wcsncmp(wa,wb,j)));assert(sign(umi_wmemcmp(wa,wb,j))==sign(wmemcmp(wa,wb,j)));assert(sign(umi_wcscoll(wa,wb))==sign(wcscoll(wa,wb)));
  assert(off(umi_wcschr(wa,wc),wa)==off(wcschr(wa,wc),wa));assert(off(umi_wcsrchr(wa,wc),wa)==off(wcsrchr(wa,wc),wa));assert(off(umi_wmemchr(wa,wc,j),wa)==off(wmemchr(wa,wc,j),wa));
  umi_wcscpy(wx,wa);wcscpy(wy,wa);assert(!memcmp(wx,wy,sizeof wx));umi_wcsncpy(wx,wb,j);wcsncpy(wy,wb,j);assert(!memcmp(wx,wy,sizeof wx));
  /* Guarantee termination for tokenizer after bounded copies. */wx[64]=wy[64]=0;wchar_t *wxsave,*wysave,*wp=umi_wcstok(wx,L",;",&wxsave),*wq=wcstok(wy,L",;",&wysave);while(wp&&wq){assert(!wcscmp(wp,wq));wp=umi_wcstok(NULL,L",;",&wxsave);wq=wcstok(NULL,L",;",&wysave);}assert(!wp&&!wq);
  assert(umi_wcsxfrm(wx,wa,65)==wcsxfrm(wy,wa,65));assert(!wcscmp(wx,wy));assert(umi_wcsxfrm(wx,wa,0)==wcsxfrm(wy,wa,0));
 }
 char a[16]="a",b[16]="abc";assert(umi___strcpy_chk(a,b,16)==a);assert(umi___strncat_chk(a,"defg",3,16)==a&&!strcmp(a,"abcdef"));assert(umi___memcpy_chk(a,b,4,16)==a&&!strcmp(a,b));assert(umi___memmove_chk(a+1,a,4,15)==a+1&&!strcmp(a,"aabc"));assert(umi___memset_chk(a,'x',4,16)==a&&!memcmp(a,"xxxx",4));umi___explicit_bzero_chk(a,16,16);for(int i=0;i<16;i++)assert(!a[i]);
 for(int i=0;i<6;i++){pid_t p=fork();assert(p>=0);if(!p){switch(i){case 0:umi___memcpy_chk(a,b,2,1);break;case 1:umi___memmove_chk(a,b,2,1);break;case 2:umi___memset_chk(a,0,2,1);break;case 3:umi___strcpy_chk(a,b,3);break;case 4:strcpy(a,"a");umi___strncat_chk(a,b,3,4);break;case 5:umi___explicit_bzero_chk(a,2,1);break;}_exit(99);}int status;assert(waitpid(p,&status,0)==p&&WIFSIGNALED(status)&&WTERMSIG(status)==SIGILL);}
 puts("PASS 50000 generated differential suites, 6 checked-copy successes, 6 overflow traps");
}
