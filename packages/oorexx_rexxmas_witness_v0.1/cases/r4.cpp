#include <iostream>
#include <vector>
void f(std::vector<int> v){v[0]=9;}int main(){std::vector<int> a;a.push_back(1);f(a);std::cout<<a[0];return 0;}
