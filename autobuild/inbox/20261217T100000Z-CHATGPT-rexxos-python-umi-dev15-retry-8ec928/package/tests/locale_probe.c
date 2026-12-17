/* Host differential witness against system C.UTF-8; native functions
 * prefix-renamed, no interposition. Strict Unicode scalar domain. */
#define _GNU_SOURCE
#include <locale.h>
#include <langinfo.h>
#include <wchar.h>
#include <stdlib.h>
#include <stdio.h>
#include <stdint.h>
#include <string.h>
#include <errno.h>
char *umi_setlocale(int,const char*);
char *umi_nl_langinfo(nl_item);
struct lconv *umi_localeconv(void);
size_t umi_mbrtowc(wchar_t*,const char*,size_t,mbstate_t*);
size_t umi_mbstowcs(wchar_t*,const char*,size_t);
size_t umi_wcstombs(char*,const wchar_t*,size_t);
#define REQUIRE(x) do{if(!(x)){fprintf(stderr,"FAIL line %d cp=%x\n",__LINE__,cp);return 1;}}while(0)
int main(void){
 unsigned cp=0;uint64_t samples=0;
 REQUIRE(umi_setlocale(LC_ALL,"C")&&strcmp(umi_nl_langinfo(CODESET),"UTF-8"));
 wchar_t w;mbstate_t st={0};errno=0;REQUIRE(umi_mbrtowc(&w,"\xc3\xa9",2,&st)==(size_t)-1&&errno==EILSEQ);
 REQUIRE(!umi_setlocale(LC_ALL,"unapproved"));
 REQUIRE(umi_setlocale(LC_CTYPE,"C.UTF-8")&&setlocale(LC_ALL,"C.UTF-8"));
 REQUIRE(!strcmp(umi_nl_langinfo(CODESET),"UTF-8")&&!strcmp(umi_localeconv()->decimal_point,"."));
 char snapshot[160];strcpy(snapshot,umi_setlocale(LC_ALL,0));REQUIRE(umi_setlocale(LC_ALL,"C")&&umi_setlocale(LC_ALL,snapshot)&&!strcmp(umi_setlocale(LC_ALL,0),snapshot));
 for(cp=1;cp<=0x10ffff;cp++){
  if(cp>=0xd800&&cp<=0xdfff)continue;
  wchar_t input[2]={(wchar_t)cp,0},output[2]={0};
  char ref[8]={0},got[8]={0};
  size_t n=wcstombs(ref,input,sizeof ref),m=umi_wcstombs(got,input,sizeof got);
  REQUIRE(n>=1&&n<=4&&m==n&&!memcmp(ref,got,n+1));
  REQUIRE(umi_wcstombs(0,input,0)==n&&umi_mbstowcs(0,got,0)==1);
  REQUIRE(umi_mbstowcs(output,got,2)==1&&output[0]==input[0]&&output[1]==0);
  memset(&st,0,sizeof st);
  for(size_t i=0;i<n;i++){
   size_t used=umi_mbrtowc(&w,got+i,1,&st);
   REQUIRE(i+1==n?(used==1&&w==input[0]):used==(size_t)-2);
  }
  if(n>1)REQUIRE(umi_wcstombs(got,input,n-1)==0);
  samples++;
 }
 cp=0;
 const char*bad[]={"\xc0\x80","\xc1\xbf","\xe0\x80\x80","\xed\xa0\x80","\xf0\x80\x80\x80","\xf4\x90\x80\x80","\xf5\x80\x80\x80","\x80","\xc2 ","\xe2\x82","\xff"};
 for(size_t i=0;i<sizeof bad/sizeof *bad;i++){errno=0;REQUIRE(umi_mbstowcs(0,bad[i],0)==(size_t)-1&&errno==EILSEQ);}
 wchar_t surrogate[]={0xd800,0};REQUIRE(umi_wcstombs(0,surrogate,0)==(size_t)-1&&errno==EILSEQ);
 printf("PASS %llu Unicode scalar roundtrips, incremental decode, lengths, truncation; 12 malformed cases\n",(unsigned long long)samples);return 0;
}
