#include <iostream>
int n(){static int k=0;return ++k;}int g=4;int main(){n();n();std::cout<<n()<<g;return 0;}
