#include <iostream>
#include <vector>
#include <string>
#include <map>
 int main(){ std::vector<int> v; v.reserve(4); v.push_back(1); int &r=v[0]; int*p=&v[0]; v.push_back(2); r=9; std::cout<<*p<<v.size()<<"\n"; }
