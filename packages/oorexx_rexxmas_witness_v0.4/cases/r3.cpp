#include <iostream>
#include <vector>
int main(){std::vector<int> a;a.push_back(1);std::vector<int> b=a;b[0]=9;std::cout<<a[0];return 0;}
