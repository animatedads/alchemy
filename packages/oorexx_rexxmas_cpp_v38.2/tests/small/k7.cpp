#include <iomanip>
#include <cstdio>
int main(){ std::cout<<std::fixed<<std::setprecision(2)<<0.125<<" "<<2.675<<" "<<1.005<<" "<<-0.001<<" "<<1e15/7<<std::setprecision(0)<<" "<<0.5<<" "<<1.5<<" "<<2.5<<" "; printf("%.3f %e %g %5.1f|%-8.2f| %g %.10g",2.0/3,12345.678,1e-5,3.14159,2.5,100000.0,0.1); return 0; }
