/* Independent C++/libjpeg verification of bounded JPEG warm-core centroid and
   pinhole projection; NOT an ooRexx substitute, NOT a production media API.
   User photograph stays private; this program never writes image bytes. */
#include <cstdio>
#include <cstdlib>
#include <cmath>
#include <jpeglib.h>
#include <string>
#include <iostream>
#include <limits>
#include <tuple>
#include <array>
static constexpr double PI=3.14159265358979323846, D=PI/180.0;
static auto attitude(double X,double Y,double eq=26,double rollDeg=0,double cx=576,double cy=768) {
 const double focal=std::hypot(1152.0,1536.0)*eq/std::hypot(36.0,24.0);
 const double sx=(X-cx)/focal, sy=(cy-Y)/focal, roll=rollDeg*D;
 const double a=sx*std::cos(roll)-sy*std::sin(roll);
 const double b=sx*std::sin(roll)+sy*std::cos(roll);
 const double moonAlt=11.9130042*D,moonAz=88.8206708;
 const double q=std::sin(moonAlt)*std::sqrt(1+a*a+b*b)/std::sqrt(1+b*b);
 const double pitch=std::asin(q)-std::atan(b);
 const double relativeAz=std::atan2(a,std::cos(pitch)-b*std::sin(pitch));
 double yaw=std::fmod(moonAz-relativeAz/D+360.0,360.0);
 return std::pair<double,double>(yaw,pitch/D);
}
int main(int argc,char**argv){
 if(argc!=2){std::cerr<<"usage: reference_jpeg_oracle JPEG\n";return 2;}
 FILE* f=std::fopen(argv[1],"rb");if(!f){std::perror("jpeg");return 2;}
 jpeg_decompress_struct dec{}; jpeg_error_mgr err{};
 dec.err=jpeg_std_error(&err); jpeg_create_decompress(&dec);
 jpeg_stdio_src(&dec,f); jpeg_read_header(&dec,TRUE);
 dec.out_color_space=JCS_RGB; jpeg_start_decompress(&dec);
 const unsigned w=dec.output_width,h=dec.output_height,ch=dec.output_components;
 if(w!=1152||h!=1536||ch!=3){std::cerr<<"invalid input dimensions\n";return 2;}
 JSAMPARRAY row=(*dec.mem->alloc_sarray)((j_common_ptr)&dec,JPOOL_IMAGE,w*ch,1);
 double sum=0,sumx=0,sumy=0;int count=0;
 while(dec.output_scanline<h){
  unsigned y=dec.output_scanline; jpeg_read_scanlines(&dec,row,1);
  if(y<460||y>=505)continue;
  for(unsigned x=520;x<565;x++){
   const int r=row[0][3*x],g=row[0][3*x+1],b=row[0][3*x+2];
   if(r>=224&&g>=218&&r-b>=14&&g-b>=10){
     const double weight=std::min(r-b,g-b);
     sum+=weight;sumx+=weight*x;sumy+=weight*y;count++;
   }
  }
 }
 jpeg_finish_decompress(&dec);jpeg_destroy_decompress(&dec);std::fclose(f);
 if(count<6){std::cerr<<"insufficient warm disk pixels\n";return 2;}
 const double x=sumx/sum,y=sumy/sum;
 auto [yaw,pitch]=attitude(x,y);
 double loYaw=1000,hiYaw=-1000,loPitch=1000,hiPitch=-1000;
 int samples=0;
 for(int roll=-1;roll<=1;roll++)for(int lens=-1;lens<=1;lens++)
 for(int cx=-1;cx<=1;cx++)for(int cy=-1;cy<=1;cy++)
 for(int dx=-1;dx<=1;dx++)for(int dy=-1;dy<=1;dy++){
   auto [a,b]=attitude(x+dx*3,y+dy*3,26*(1+0.1*lens),roll*10,
                        576+cx*1152*0.02,768+cy*1536*0.02);
   loYaw=std::min(loYaw,a);hiYaw=std::max(hiYaw,a);
   loPitch=std::min(loPitch,b);hiPitch=std::max(hiPitch,b);samples++;
 }
 printf("JPEG %ux%u disk_count=%d weighted_centroid=(%.6f,%.6f) weight=%.0f\n",w,h,count,x,y,sum);
 printf("nominal_camera_bearing_true=%.6f deg, pitch=%.6f deg\n",yaw,pitch);
 printf("SENSITIVITY %d corner_samples; bearing %.6f..%.6f true; pitch %.6f..%.6f deg\n",
        samples,loYaw,hiYaw,loPitch,hiPitch);
 if(count!=48||std::abs(x-541.8009313)>0.02||std::abs(y-480.1303842)>0.02||
    std::abs(yaw-90.50)>0.05||std::abs(pitch+2.09)>0.06||samples!=729){
   std::cerr<<"FAIL source-independent reference values mismatch\n";return 2;}
 puts("C++ IMAGE/NUMERIC REFERENCE PASS (NOT an ooRexx execution)");return 0;
}