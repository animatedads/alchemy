#include <iostream>
#include <vector>
#include <string>
#include <deque>
#include <list>
 int main(){ std::vector<int> v; for(int i=0;i<9;i++){ v.push_back(i); std::cout<<v.capacity()<<" "; } v.pop_back(); std::cout<<v.capacity(); v.clear(); std::cout<<v.capacity(); v.resize(20); std::cout<<v.capacity(); std::vector<int> w=v; std::cout<<w.capacity(); std::vector<int> z{1,2,3}; z.reserve(2); std::cout<<z.capacity(); z.reserve(7); std::cout<<z.capacity(); z.shrink_to_fit(); std::cout<<z.capacity()<<"\n"; }
