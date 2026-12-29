#include <iostream>
#include <vector>
#include <string>
#include <deque>
#include <list>
 int main(){ std::vector<int> v{1,2,3}; for(int x: v) if(x==2) v.push_back(7); std::cout<<v.size()<<"\n"; }
