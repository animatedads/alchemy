#include <iostream>
#include <vector>
#include <string>
#include <map>
 int main(){ std::vector<int> v{1,2}; v.reserve(10); auto it=v.begin(); v.push_back(3); std::cout<<*it<<"\n"; }
