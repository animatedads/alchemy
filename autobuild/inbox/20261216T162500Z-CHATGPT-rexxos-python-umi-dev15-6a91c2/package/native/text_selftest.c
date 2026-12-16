/* Same standard ABI routines as the measured closure; BIOS3 witness. */
#include <stdint.h>
#include <stddef.h>
#include <string.h>
#include <wchar.h>
extern char *strtok_r(char*,const char*,char**);
extern void *memrchr(const void*,int,size_t);
extern void *__memcpy_chk(void*,const void*,size_t,size_t);
extern void *__memmove_chk(void*,const void*,size_t,size_t);
extern void *__memset_chk(void*,int,size_t,size_t);
extern char *__strcpy_chk(char*,const char*,size_t);
extern char *__strncat_chk(char*,const char*,size_t,size_t);
extern void __explicit_bzero_chk(void*,size_t,size_t);
int text_selftest(void){
 uint32_t rng=0xdeadbeef;unsigned char a[128],b[128];
 for(unsigned k=0;k<1000;k++){
  for(unsigned i=0;i<128;i++){rng^=rng<<13;rng^=rng>>17;rng^=rng<<5;a[i]=(unsigned char)rng;}
  if(memcpy(b,a,128)!=b||memcmp(a,b,128))return 0;
  unsigned n=rng%64;memmove(b+17,b,n);for(unsigned i=0;i<n;i++)if(b[17+i]!=a[i])return 0;
  memset(b,0x83,128);if(memchr(b,0x83,128)!=b||memrchr(b,0x83,128)!=b+127)return 0;
  char s[32],t[32];strcpy(s,"alpha,beta;alpha");if(strlen(s)!=16||strcmp(s,"alpha,beta;alpha")||strncmp(s,"alphaX",5)||strchr(s,',')!=s+5||strrchr(s,'a')!=s+15||strcspn(s,",;")!=5||strpbrk(s,",;")!=s+5||strstr(s,"beta")!=s+6)return 0;
  strncpy(t,s,5);t[5]=0;if(strcmp(t,"alpha"))return 0;
  char *saveb=0,*pb=strtok_r(s,",;",&saveb);if(!pb||strcmp(pb,"alpha"))return 0;pb=strtok_r(0,",;",&saveb);if(!pb||strcmp(pb,"beta"))return 0;pb=strtok_r(0,",;",&saveb);if(!pb||strcmp(pb,"alpha")||strtok_r(0,",;",&saveb))return 0;
  wchar_t w[32],v[32];wcscpy(w,L"a,\u03b2;a");if(wcslen(w)!=5||wcscmp(w,L"a,\u03b2;a")||wcsncmp(w,L"a,\u03b3",2)||wcschr(w,L'\u03b2')!=w+2||wcsrchr(w,L'a')!=w+4||wmemchr(w,L';',5)!=w+3||wmemcmp(w,L"a,\u03b2;a",5)||wcscoll(w,L"z")>=0)return 0;
  wcsncpy(v,w,6);if(wcscmp(v,w)||wcsxfrm(v,w,32)!=5||wcscmp(v,w))return 0;
  wchar_t *save=0,*p=wcstok(v,L",;",&save);if(!p||wcscmp(p,L"a"))return 0;p=wcstok(0,L",;",&save);if(!p||wcscmp(p,L"\u03b2"))return 0;p=wcstok(0,L",;",&save);if(!p||wcscmp(p,L"a")||wcstok(0,L",;",&save))return 0;
  __strcpy_chk(s,"abc",32);__strncat_chk(s,"def",2,32);if(strcmp(s,"abcde"))return 0;
  __memcpy_chk(t,s,6,32);__memmove_chk(t+1,t,6,31);if(strcmp(t,"aabcde"))return 0;__memset_chk(t,1,32,32);__explicit_bzero_chk(t,32,32);for(unsigned i=0;i<32;i++)if(t[i])return 0;
 }
 return 1;
}
