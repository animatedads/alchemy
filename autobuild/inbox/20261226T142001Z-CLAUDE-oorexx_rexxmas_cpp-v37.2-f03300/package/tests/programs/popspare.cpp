#include <iostream>
#include <vector>
#include <string>
#include <deque>
#include <list>
 int main(){ std::vector<int> v{1,2,3}; v.pop_back(); auto it=v.begin(); int&r=v.back(); v.push_back(7); r=5; ++it; std::cout<<*it<<v[2]<<"\n"; }
