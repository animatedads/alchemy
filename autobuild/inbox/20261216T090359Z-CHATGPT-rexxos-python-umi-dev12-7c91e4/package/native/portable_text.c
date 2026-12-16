/* Architecture Tom Dyer. CPython/RexxOS portable byte and wide-character ABI.
 * No host locale, OS calls or allocator. GCC/glibc checked copies trap on overflow.
 * wchar_t is the target ABI's 32-bit signed integer, not UTF-16. */
#include <stddef.h>
#include <stdint.h>
#include <wchar.h>
void *memcpy(void*d,const void*s,size_t n){unsigned char*a=d;const unsigned char*b=s;for(size_t i=0;i<n;i++)a[i]=b[i];return d;}
void *memmove(void*d,const void*s,size_t n){unsigned char*a=d;const unsigned char*b=s;if((uintptr_t)a>(uintptr_t)b){while(n){--n;a[n]=b[n];}}else for(size_t i=0;i<n;i++)a[i]=b[i];return d;}
void *memset(void*d,int c,size_t n){unsigned char*a=d;for(size_t i=0;i<n;i++)a[i]=(unsigned char)c;return d;}
int memcmp(const void*a,const void*b,size_t n){const unsigned char*x=a,*y=b;for(size_t i=0;i<n;i++)if(x[i]!=y[i])return (int)x[i]-y[i];return 0;}
void *memchr(const void*p,int c,size_t n){const unsigned char*s=p;for(size_t i=0;i<n;i++)if(s[i]==(unsigned char)c)return (void*)(s+i);return 0;}
void *memrchr(const void*p,int c,size_t n){const unsigned char*s=p;while(n){--n;if(s[n]==(unsigned char)c)return (void*)(s+n);}return 0;}
size_t strlen(const char*s){size_t n=0;while(s[n])n++;return n;}
int strcmp(const char*a,const char*b){while(*a&&*a==*b){a++;b++;}return (unsigned char)*a-(unsigned char)*b;}
int strncmp(const char*a,const char*b,size_t n){while(n){if(*a!=*b||!*a)return (unsigned char)*a-(unsigned char)*b;a++;b++;n--;}return 0;}
char *strcpy(char*d,const char*s){char*r=d;while((*d++=*s++)){}return r;}
char *strncpy(char*d,const char*s,size_t n){size_t i=0;while(i<n&&s[i]){d[i]=s[i];i++;}while(i<n)d[i++]=0;return d;}
char *strchr(const char*s,int c){char k=(char)c;for(;;s++){if(*s==k)return (char*)s;if(!*s)return 0;}}
char *strrchr(const char*s,int c){char k=(char)c;const char*r=0;for(;;s++){if(*s==k)r=s;if(!*s)return (char*)r;}}
size_t strcspn(const char*s,const char*r){size_t n=0;while(s[n]&&!strchr(r,s[n]))n++;return n;}
char *strpbrk(const char*s,const char*r){size_t n=strcspn(s,r);return s[n]?(char*)(s+n):0;}
char *strstr(const char*s,const char*t){if(!*t)return (char*)s;for(;*s;s++){const char*a=s,*b=t;while(*b&&*a==*b){a++;b++;}if(!*b)return (char*)s;}return 0;}
char *strtok_r(char*s,const char*delim,char**save){if(!s)s=*save;while(*s&&strchr(delim,*s))s++;if(!*s){*save=s;return 0;}char*r=s;s+=strcspn(s,delim);if(*s)*s++=0;*save=s;return r;}
size_t wcslen(const wchar_t*s){size_t n=0;while(s[n])n++;return n;}
int wcscmp(const wchar_t*a,const wchar_t*b){while(*a&&*a==*b){a++;b++;}return (*a>*b)-(*a<*b);}
int wcsncmp(const wchar_t*a,const wchar_t*b,size_t n){while(n){if(*a!=*b||!*a)return (*a>*b)-(*a<*b);a++;b++;n--;}return 0;}
wchar_t *wcscpy(wchar_t*d,const wchar_t*s){wchar_t*r=d;while((*d++=*s++)){}return r;}
wchar_t *wcsncpy(wchar_t*d,const wchar_t*s,size_t n){size_t i=0;while(i<n&&s[i]){d[i]=s[i];i++;}while(i<n)d[i++]=0;return d;}
wchar_t *wcschr(const wchar_t*s,wchar_t c){for(;;s++){if(*s==c)return (wchar_t*)s;if(!*s)return 0;}}
wchar_t *wcsrchr(const wchar_t*s,wchar_t c){const wchar_t*r=0;for(;;s++){if(*s==c)r=s;if(!*s)return (wchar_t*)r;}}
wchar_t *wmemchr(const wchar_t*s,wchar_t c,size_t n){for(size_t i=0;i<n;i++)if(s[i]==c)return (wchar_t*)(s+i);return 0;}
int wmemcmp(const wchar_t*a,const wchar_t*b,size_t n){for(size_t i=0;i<n;i++)if(a[i]!=b[i])return (a[i]>b[i])-(a[i]<b[i]);return 0;}
wchar_t *wcstok(wchar_t*s,const wchar_t*d,wchar_t**save){if(!s)s=*save;if(!s)return 0;while(*s&&wcschr(d,*s))s++;if(!*s){*save=0;return 0;}wchar_t*r=s;while(*s&&!wcschr(d,*s))s++;if(*s){*s++=0;*save=s;}else *save=0;return r;}
/* C locale only; the caller must not advertise other collation locales. */
int wcscoll(const wchar_t*a,const wchar_t*b){return wcscmp(a,b);}
size_t wcsxfrm(wchar_t*d,const wchar_t*s,size_t n){size_t l=wcslen(s);if(n>l)wcscpy(d,s);return l;}
static void checked(size_t n,size_t cap){if(n>cap)__builtin_trap();}
void *__memcpy_chk(void*d,const void*s,size_t n,size_t cap){checked(n,cap);return memcpy(d,s,n);}
void *__memmove_chk(void*d,const void*s,size_t n,size_t cap){checked(n,cap);return memmove(d,s,n);}
void *__memset_chk(void*d,int c,size_t n,size_t cap){checked(n,cap);return memset(d,c,n);}
char *__strcpy_chk(char*d,const char*s,size_t cap){size_t l=strlen(s);if(l>=cap)__builtin_trap();return strcpy(d,s);}
char *__strncat_chk(char*d,const char*s,size_t n,size_t cap){size_t i=0,j=0;while(i<cap&&d[i])i++;if(i==cap)__builtin_trap();while(j<n&&s[j]){if(j>=cap-i-1)__builtin_trap();j++;}memcpy(d+i,s,j);d[i+j]=0;return d;}
void __explicit_bzero_chk(void*d,size_t n,size_t cap){checked(n,cap);volatile unsigned char*p=d;while(n--)*p++=0;}
