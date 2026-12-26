#include <iostream>
#include <vector>
#include <string>
#include <memory>
#include <functional>
#include <optional>
int main(){ std::vector<int> v{1,2,3}; int& r=v[0]; for(int i=0;i<20;i++) v.push_back(i); std::cout<<r; return 0; }
