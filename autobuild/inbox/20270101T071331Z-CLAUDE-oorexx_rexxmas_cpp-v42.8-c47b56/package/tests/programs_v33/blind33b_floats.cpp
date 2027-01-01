#include <iostream>
#include <cmath>
#include <iomanip>
double newton(double x){ double g=x; for(int i=0;i<40&&std::fabs(g*g-x)>1e-12;i++) g=(g+x/g)/2; return g; }
double simpson(double a,double b,int n){ double h=(b-a)/n,s=0; for(int i=0;i<=n;i++){ double x=a+i*h; double f=std::sin(x); s+=f*(i==0||i==n?1:(i%2?4:2)); } return s*h/3; }
int main(){ std::cout<<std::setprecision(10)<<newton(2)<<" "<<std::setprecision(6)<<simpson(0,3.14159265358979,20)<<" "<<std::round(2.5)<<std::floor(-1.5)<<std::trunc(-1.5)<<" "<<std::hypot(3,4)<<" "<<std::fmod(7.5,2)<<" "<<(0.1f+0.2f)<<" "<<1.0/3<<" "<<1e20<<" "<<(int)3.99<<"\n"; return 0; }
