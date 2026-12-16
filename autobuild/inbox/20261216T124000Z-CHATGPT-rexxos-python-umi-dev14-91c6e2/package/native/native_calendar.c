/* Architecture Tom Dyer. UTC only Gregorian civil calendar.
 * No local-time authority beyond UTC, no timezone database. */
#define _GNU_SOURCE
#include <time.h>
#include <stdint.h>
#include <limits.h>
#include <errno.h>
#include <wchar.h>
#include <stdio.h>
#include <string.h>
static int64_t divfloor(int64_t a,int64_t b){int64_t q=a/b;return a%b<0?q-1:q;}
static int64_t days(int64_t y,unsigned m,unsigned d){
 y-=m<=2;int64_t era=divfloor(y,400),yoe=y-era*400;
 unsigned mp=m>2?m-3:m+9;int64_t doy=(153*mp+2)/5+d-1;
 return era*146097+yoe*365+yoe/4-yoe/100+doy-719468;
}
struct tm *gmtime_r(const time_t*t,struct tm*r){
 int64_t day=divfloor(*t,86400);
 if(day<days((int64_t)INT_MIN+1900,1,1)||day>=days((int64_t)INT_MAX+1901,1,1)){errno=EOVERFLOW;return 0;}
 int64_t z=day+719468,era=divfloor(z,146097),doe=z-era*146097;
 int64_t yoe=(doe-doe/1460+doe/36524-doe/146096)/365, y=yoe+era*400;
 int64_t doy=doe-(365*yoe+yoe/4-yoe/100),mp=(5*doy+2)/153;
 unsigned d=(unsigned)(doy-(153*mp+2)/5+1),m=(unsigned)(mp+(mp<10?3:-9));y+=m<=2;
 int64_t sec=*t%86400;if(sec<0)sec+=86400;
 int64_t wd=(day+4)%7;if(wd<0)wd+=7;
 memset(r,0,sizeof *r);r->tm_year=(int)(y-1900);r->tm_mon=(int)m-1;r->tm_mday=d;r->tm_yday=(int)(day-days(y,1,1));r->tm_wday=(int)wd;r->tm_hour=sec/3600;r->tm_min=sec/60%60;r->tm_sec=sec%60;r->tm_zone="UTC";return r;
}
struct tm *localtime_r(const time_t*t,struct tm*r){return gmtime_r(t,r);}
time_t mktime(struct tm*r){
 int64_t y=(int64_t)r->tm_year+1900+divfloor(r->tm_mon,12);
 unsigned m=(unsigned)(r->tm_mon-divfloor(r->tm_mon,12)*12+1);
 int64_t d=days(y,m,1)+(int64_t)r->tm_mday-1;
 time_t t=d*86400+(int64_t)r->tm_hour*3600+(int64_t)r->tm_min*60+r->tm_sec;
 return gmtime_r(&t,r)?t:(time_t)-1;
}
void tzset(void){}
size_t wcsftime(wchar_t*out,size_t max,const wchar_t*fmt,const struct tm*t){
 static const char*wd[]={"Sun","Mon","Tue","Wed","Thu","Fri","Sat"};
 static const char*mo[]={"Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"};
 if(!max)return 0;
 size_t k=0;
 while(*fmt){if(*fmt!='%'){if(k+1>=max)return 0;out[k++]=*fmt++;continue;}fmt++;
  char b[64];const char*s=b;int n=0;
  switch(*fmt){
  case '%':s="%";break;case 'n':s="\n";break;case 't':s="\t";break;
  case 'Y':n=snprintf(b,sizeof b,"%04lld",(long long)t->tm_year+1900);break;
  case 'y':{int y=(int)(((int64_t)t->tm_year+1900)%100);n=snprintf(b,sizeof b,"%02d",y<0?y+100:y);break;}
  case 'm':n=snprintf(b,sizeof b,"%02d",t->tm_mon+1);break;
  case 'd':n=snprintf(b,sizeof b,"%02d",t->tm_mday);break;
  case 'H':n=snprintf(b,sizeof b,"%02d",t->tm_hour);break;
  case 'I':n=snprintf(b,sizeof b,"%02d",t->tm_hour%12?t->tm_hour%12:12);break;
  case 'M':n=snprintf(b,sizeof b,"%02d",t->tm_min);break;
  case 'S':n=snprintf(b,sizeof b,"%02d",t->tm_sec);break;
  case 'j':n=snprintf(b,sizeof b,"%03d",t->tm_yday+1);break;
  case 'w':n=snprintf(b,sizeof b,"%d",t->tm_wday);break;
  case 'u':n=snprintf(b,sizeof b,"%d",t->tm_wday?t->tm_wday:7);break;
  case 'a':if(t->tm_wday<0||t->tm_wday>6)return 0;s=wd[t->tm_wday];break;
  case 'b':if(t->tm_mon<0||t->tm_mon>11)return 0;s=mo[t->tm_mon];break;
  case 'p':s=t->tm_hour<12?"AM":"PM";break;
  case 'z':s="+0000";break;case 'Z':s="UTC";break;
  default:errno=EINVAL;return 0;
  }
  if(n<0||(size_t)n>=sizeof b)return 0;
  while(*s){if(k+1>=max)return 0;out[k++]=(unsigned char)*s++;}
  fmt++;
 }
 out[k]=0;return k;
}
