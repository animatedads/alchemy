/* Minimal additional ISO C services for the integer-only commissioning guest.
 * Floating decimal conversion is not yet implemented: retire the guest instead
 * of silently producing a wrong number. No filesystem is exposed. */
#define _GNU_SOURCE
#include <string.h>
#include <stdlib.h>
#include <stdio.h>
#include <errno.h>
#include <stdint.h>
#include <inttypes.h>
char *strdup(const char*s){size_t n=strlen(s)+1;char*p=malloc(n);if(p)memcpy(p,s,n);return p;}
char *strtok(char*s,const char*d){static char *save;return strtok_r(s,d,&save);}
int atoi(const char*s){return (int)strtol(s,NULL,10);}
long long strtoll(const char*s,char**e,int b){_Static_assert(sizeof(long)==sizeof(long long),"LP64");return strtol(s,e,b);}
intmax_t strtoimax(const char*s,char**e,int b){return strtol(s,e,b);}
double strtod(const char*s,char**e){(void)s;(void)e; fputs("UNQUALIFIED strtod\n",stderr);abort();}
void __assert_fail(const char*a,const char*f,unsigned l,const char*fn){fprintf(stderr,"ASSERT %s %s:%u %s\n",a,f,l,fn);abort();}
FILE*fopen(const char*p,const char*m){(void)p;(void)m;errno=ENOENT;return NULL;}
int fgetc(FILE*f){return getc(f);}
int fseek(FILE*f,long offset,int whence){(void)f;(void)offset;(void)whence;errno=ESPIPE;return -1;}
static void swap(unsigned char*a,unsigned char*b,size_t s){while(s--){unsigned char t=*a;*a++=*b;*b++=t;}}
static void sift(unsigned char*p,size_t r,size_t n,size_t z,int(*cmp)(const void*,const void*)){
    while(r<n/2){size_t c=r*2+1;if(c+1<n&&cmp(p+c*z,p+(c+1)*z)<0)c++;if(cmp(p+r*z,p+c*z)>=0)break;swap(p+r*z,p+c*z,z);r=c;}
}
void qsort(void*p,size_t n,size_t z,int(*cmp)(const void*,const void*)){
    if(n<2||!z)return;
    if(n>SIZE_MAX/z)abort();
    unsigned char*b=p;
    for(size_t i=n/2;i;i--)sift(b,i-1,n,z,cmp);
    while(n>1){swap(b,b+(--n)*z,z);sift(b,0,n,z,cmp);}
}
/* Older exact symbols used by the upstream core's strict-C99 translation units. */
long long legacy_strtoll(const char*s,char**e,int b) __asm__("strtoll");
long long legacy_strtoll(const char*s,char**e,int b){return strtol(s,e,b);}
intmax_t legacy_strtoimax(const char*s,char**e,int b) __asm__("strtoimax");
intmax_t legacy_strtoimax(const char*s,char**e,int b){return strtol(s,e,b);}
