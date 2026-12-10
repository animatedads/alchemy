/* Independent numerical north-wrap reference; not ooRexx production code. */
#include <cmath>
#include <iostream>
#include <algorithm>
static constexpr double D=3.14159265358979323846/180.0;
static double norm(double x){x=std::fmod(x,360.0);return x<0?x+360.0:x;}
static double heading(double az,double alt,double x,double y,double equivalent,
                      double roll=0,double cx=576,double cy=768){
 const double f=std::hypot(1152.,1536.)*equivalent/std::hypot(36.,24.);
 const double sx=(x-cx)/f,sy=(cy-y)/f,r=roll*D;
 const double a=sx*std::cos(r)-sy*std::sin(r),b=sx*std::sin(r)+sy*std::cos(r);
 const double q=std::sin(alt*D)*std::sqrt(1+a*a+b*b)/std::sqrt(1+b*b);
 const double pitch=std::asin(q)-std::atan(b);
 return norm(az-std::atan2(a,std::cos(pitch)-b*std::sin(pitch))/D);
}
int main(){
 const double nominal=heading(0.3,18,576,510,26);
 double low=1000,high=-1000;
 int count=0;
 for(int r=-1;r<=1;r++)for(int lens=-1;lens<=1;lens++)
 for(int cx=-1;cx<=1;cx++)for(int cy=-1;cy<=1;cy++)
 for(int dx=-1;dx<=1;dx++)for(int dy=-1;dy<=1;dy++){
  const double az=heading(0.3,18,576+dx*3,510+dy*3,26*(1+lens*0.10),
                          r*10,576+cx*1152*.02,768+cy*1536*.02);
  const double diff=norm(az-nominal+180)-180;
  low=std::min(low,diff);high=std::max(high,diff);count++;
 }
 const double l=norm(nominal+low),h=norm(nominal+high);
 std::cout<<"north-wrap samples="<<count<<" nominal="<<nominal<<" offsets="<<low<<","<<high
          <<" headings="<<l<<","<<h<<"\n";
 if(count!=729 || !(l>350 && h<10 && low<0 && high>0 && l>h))return 2;
 std::cout<<"INDEPENDENT NORTH WRAP REFERENCE PASS (NOT ooRexx execution)\n";
}