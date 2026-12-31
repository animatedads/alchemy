#include <cmath>
#include <iomanip>
#include <limits>
int main(){ std::cout<<std::setprecision(17); double v[]={0.1,1e10/3,2.5e-7,123456.789,1e300,5e-320,7.0/9}; for(double x:v) std::cout<<std::sqrt(x)<<" "<<x*x<<" "<<x/3<<" "<<std::log(x)<<" "<<std::sin(x>1e6?1.0:x)<<" "<<std::atan(x)<<" "<<" "<<std::pow(x,0.3)<<"\n"; std::cout<<std::exp(50.5)<<" "<<std::exp(-20.25)<<" "<<std::numeric_limits<double>::max()<<" "<<std::numeric_limits<double>::epsilon()<<" "<<std::numeric_limits<float>::max()<<" "<<1e308*10<<" "<<-1.0/0.0<<" "<<-0.0<<" "<<0.0*-1; return 0; }
