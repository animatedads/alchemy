#include <iostream>
#include <vector>
#include <string>
#include <deque>
#include <list>
 int main(){ std::vector<int> v{1,2,3}; auto it=v.begin(); ++it; v.push_back(7); std::cout<<*it<<"\n"; }
