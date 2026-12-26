#include <iomanip>
int main(){ double a=0.1,b=0.2; std::cout<<(a+b==0.3)<<(0.1f+0.2f==0.3f)<<(a*3==0.3)<<(1.0/3*3==1.0)<<" "; double s=0; for(int i=0;i<10;i++) s+=0.1; std::cout<<(s==1.0)<<" "; std::cout<<std::setprecision(17)<<s<<" "<<a+b<<" "<<1.0/3; return 0; }
