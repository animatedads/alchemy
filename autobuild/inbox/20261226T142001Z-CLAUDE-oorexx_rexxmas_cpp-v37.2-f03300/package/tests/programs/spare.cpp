#include <iostream>
#include <vector>
#include <string>
#include <map>
 int main(){ std::vector<int> v; v.push_back(1);v.push_back(2);v.push_back(3); auto it=v.begin(); v.push_back(4); std::cout<<*it<<"\n"; }
