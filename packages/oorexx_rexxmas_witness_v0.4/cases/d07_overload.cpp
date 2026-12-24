#include <iostream>
int f(int){return 1;}int f(double){return 2;}int f(const char*){return 3;}int main(){std::cout<<f(1)<<f(1.5)<<f("a");return 0;}
