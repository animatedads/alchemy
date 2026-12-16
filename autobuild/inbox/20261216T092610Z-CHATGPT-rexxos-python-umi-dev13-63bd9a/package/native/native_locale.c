/* Architecture Tom Dyer. Explicit C and C.UTF-8 locale ABI, single activity.
 * No filesystem locale database, environment search, or locale aliases other
 * than POSIX and C.utf8. UTF-8 decoding is strict and restartable. */
#define _GNU_SOURCE
#include <locale.h>
#include <langinfo.h>
#include <wchar.h>
#include <stddef.h>
#include <stdint.h>
#include <stdlib.h>
#include <limits.h>
#include <errno.h>
#include <string.h>

static char c_locale[]="C",u_locale[]="C.UTF-8",ascii[]="ANSI_X3.4-1968",utf8[]="UTF-8",empty[]="",dot[]=".";
static unsigned locales;
enum { CATEGORIES=6 };
static const char*category_names[CATEGORIES]={"LC_CTYPE","LC_NUMERIC","LC_TIME","LC_COLLATE","LC_MONETARY","LC_MESSAGES"};
static char all_name[160];
static int locale_id(const char*s){
 if(!*s||!strcmp(s,"C")||!strcmp(s,"POSIX"))return 0;
 if(!strcmp(s,"C.UTF-8")||!strcmp(s,"C.utf8"))return 1;
 return -1;
}
static char *query_all(void){
 if(!locales)return c_locale;
 if(locales==((1u<<CATEGORIES)-1))return u_locale;
 size_t n=0;
 for(unsigned i=0;i<CATEGORIES;i++){
  const char*s=category_names[i];while(*s)all_name[n++]=*s++;
  all_name[n++]='=';s=(locales&(1u<<i))?u_locale:c_locale;while(*s)all_name[n++]=*s++;
  if(i+1<CATEGORIES)all_name[n++]=';';
 }
 all_name[n]=0;return all_name;
}
char *setlocale(int cat,const char*s){
 if(cat!=LC_ALL&&(cat<0||cat>=CATEGORIES))return 0;
 if(s){
  int id=locale_id(s);
  if(id<0){
   if(cat!=LC_ALL)return 0;
   /* Restore a composite value from a prior LC_ALL query atomically. */
   unsigned candidate=0;
   for(unsigned i=0;i<CATEGORIES;i++){
    size_t k=strlen(category_names[i]);if(strncmp(s,category_names[i],k)||s[k]!='=')return 0;s+=k+1;
    const char*end=strchr(s,';');if(!end)end=s+strlen(s);
    char v[16];size_t z=(size_t)(end-s);if(!z||z>=sizeof v)return 0;memcpy(v,s,z);v[z]=0;
    int x=locale_id(v);if(x<0)return 0;if(x)candidate|=1u<<i;
    if(i+1<CATEGORIES){if(*end!=';')return 0;s=end+1;}else if(*end)return 0;
   }
   locales=candidate;
  }else {
   unsigned mask=cat==LC_ALL?((1u<<CATEGORIES)-1):(1u<<cat);
   if(id)locales|=mask;else locales&=~mask;
  }
 }
 return cat==LC_ALL?query_all():((locales&(1u<<cat))?u_locale:c_locale);
}
static int is_utf8(void){return !!(locales&(1u<<LC_CTYPE));}
char *nl_langinfo(nl_item i){
 static char date[]="%m/%d/%y",datetime[]="%a %b %e %H:%M:%S %Y",tm[]="%H:%M:%S",ampm[]="%I:%M:%S %p",am[]="AM",pm[]="PM",yes[]="^[yY]",no[]="^[nN]";
 static char *day[]={"Sunday","Monday","Tuesday","Wednesday","Thursday","Friday","Saturday"};
 static char *abday[]={"Sun","Mon","Tue","Wed","Thu","Fri","Sat"};
 static char *mon[]={"January","February","March","April","May","June","July","August","September","October","November","December"};
 static char *abmon[]={"Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"};
 if(i==CODESET)return is_utf8()?utf8:ascii;
 if(i==RADIXCHAR)return dot;
 if(i==D_FMT)return date;
 if(i==D_T_FMT)return datetime;
 if(i==T_FMT)return tm;
 if(i==T_FMT_AMPM)return ampm;
 if(i==AM_STR)return am;
 if(i==PM_STR)return pm;
 if(i==YESEXPR)return yes;
 if(i==NOEXPR)return no;
 if(i>=DAY_1&&i<=DAY_7)return day[i-DAY_1];
 if(i>=ABDAY_1&&i<=ABDAY_7)return abday[i-ABDAY_1];
 if(i>=MON_1&&i<=MON_12)return mon[i-MON_1];
 if(i>=ABMON_1&&i<=ABMON_12)return abmon[i-ABMON_1];
 return empty;
}
struct lconv *localeconv(void){
 static struct lconv v={.decimal_point=dot,.thousands_sep=empty,.grouping=empty,.int_curr_symbol=empty,.currency_symbol=empty,.mon_decimal_point=empty,.mon_thousands_sep=empty,.mon_grouping=empty,.positive_sign=empty,.negative_sign=empty,.int_frac_digits=CHAR_MAX,.frac_digits=CHAR_MAX,.p_cs_precedes=CHAR_MAX,.p_sep_by_space=CHAR_MAX,.n_cs_precedes=CHAR_MAX,.n_sep_by_space=CHAR_MAX,.p_sign_posn=CHAR_MAX,.n_sign_posn=CHAR_MAX,.int_p_cs_precedes=CHAR_MAX,.int_p_sep_by_space=CHAR_MAX,.int_n_cs_precedes=CHAR_MAX,.int_n_sep_by_space=CHAR_MAX,.int_p_sign_posn=CHAR_MAX,.int_n_sign_posn=CHAR_MAX};
 return &v;
}
typedef struct {uint32_t code;uint8_t rem,total;uint16_t reserved;} state;
_Static_assert(sizeof(mbstate_t)>=sizeof(state)&&sizeof(wchar_t)==4,"wide ABI");
static mbstate_t internal;
static void save(mbstate_t*p,state s){memset(p,0,sizeof *p);memcpy(p,&s,sizeof s);}
static size_t invalid(mbstate_t*p){save(p,(state){0});errno=EILSEQ;return (size_t)-1;}
size_t mbrtowc(wchar_t*out,const char*s,size_t n,mbstate_t*ps){
 if(!ps)ps=&internal;
 if(!s){s="";n=1;out=0;}
 state st;memcpy(&st,ps,sizeof st);
 if(!n)return (size_t)-2;
 if(st.rem>3||st.total>3||st.rem>st.total||st.reserved)return invalid(ps);
 size_t i=0;
 if(!st.rem){
  unsigned c=(unsigned char)s[i++];
  if(c<128){if(out)*out=(wchar_t)c;save(ps,(state){0});return c?1:0;}
  if(!is_utf8())return invalid(ps);
  if(c>=0xc2&&c<=0xdf)st=(state){c&31,1,1,0};
  else if(c>=0xe0&&c<=0xef)st=(state){c&15,2,2,0};
  else if(c>=0xf0&&c<=0xf4)st=(state){c&7,3,3,0};
  else return invalid(ps);
 }else if(!is_utf8())return invalid(ps);
 while(st.rem&&i<n){
  unsigned c=(unsigned char)s[i++];
  if(c<0x80||c>0xbf)return invalid(ps);
  if(st.rem==st.total&&((st.total==2&&st.code==0&&c<0xa0)||(st.total==2&&st.code==13&&c>0x9f)||(st.total==3&&st.code==0&&c<0x90)||(st.total==3&&st.code==4&&c>0x8f)))return invalid(ps);
  st.code=(st.code<<6)|(c&63);st.rem--;
 }
 if(st.rem){save(ps,st);return (size_t)-2;}
 if(out)*out=(wchar_t)st.code;
 save(ps,(state){0});return i;
}
size_t mbstowcs(wchar_t*out,const char*s,size_t n){
 mbstate_t ps={0};size_t k=0;
 while(!out||k<n){
  wchar_t w;size_t used=mbrtowc(&w,s,4,&ps);if(used==(size_t)-1||used==(size_t)-2){errno=EILSEQ;return (size_t)-1;}
  if(!used){if(out)out[k]=0;return k;}
  if(out)out[k]=w;
  k++;s+=used;
 }
 return k;
}
static size_t encode(wchar_t w,unsigned char*b){
 uint32_t v=(uint32_t)w;if(v<128){b[0]=(unsigned char)v;return 1;}
 if(!is_utf8()||v>0x10ffff||(v>=0xd800&&v<=0xdfff))return 0;
 if(v<0x800){b[0]=(unsigned char)(0xc0|(v>>6));b[1]=(unsigned char)(0x80|(v&63));return 2;}
 if(v<0x10000){b[0]=(unsigned char)(0xe0|(v>>12));b[1]=(unsigned char)(0x80|((v>>6)&63));b[2]=(unsigned char)(0x80|(v&63));return 3;}
 b[0]=(unsigned char)(0xf0|(v>>18));b[1]=(unsigned char)(0x80|((v>>12)&63));b[2]=(unsigned char)(0x80|((v>>6)&63));b[3]=(unsigned char)(0x80|(v&63));return 4;
}
size_t wcstombs(char*out,const wchar_t*s,size_t n){
 size_t k=0;
 while(!out||k<n){
  unsigned char b[4];size_t z=encode(*s,b);
  if(!z){errno=EILSEQ;return (size_t)-1;}
  if(out&&z>n-k)return k;
  if(out)memcpy(out+k,b,z);
  if(!*s)return k;
  if(k>SIZE_MAX-z){errno=EOVERFLOW;return (size_t)-1;}k+=z;s++;
 }
 return k;
}
