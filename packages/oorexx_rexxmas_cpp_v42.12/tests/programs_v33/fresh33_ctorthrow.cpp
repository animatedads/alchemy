#include <iostream>
#include <stdexcept>
struct M{ int i; M(int k):i(k){ std::cout<<"M"<<i; } ~M(){ std::cout<<"m"<<i; } };
struct T{ M a; M b; T(int k):a(k),b(k+1){ std::cout<<"T"; if(k==5) throw std::logic_error("five"); } ~T(){ std::cout<<"t"; } };
int main(){ try{ T x(1); T y(5); std::cout<<"never"; }catch(const std::logic_error& e){ std::cout<<" "<<e.what(); } std::cout<<"\n"; return 0; }
