#include <iostream>
struct A{int x;};int main(){A a;a.x=1;A b=a;b.x=5;std::cout<<a.x<<b.x;return 0;}
