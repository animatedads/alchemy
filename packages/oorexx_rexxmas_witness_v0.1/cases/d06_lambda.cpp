#include <iostream>
int main(){int x=1;auto f=[x](int y){return x+y;};auto g=[&x]{x+=5;};x=10;g();std::cout<<f(1)<<" "<<x;return 0;}
