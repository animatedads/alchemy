#include <iostream>
#include <vector>
#include <string>
#include <deque>
#include <list>
 int main(){ std::vector<int> v{1,2,3}; int&r=v[1]; v.push_back(7); std::cout<<r<<"\n"; }
