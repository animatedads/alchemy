#include <iostream>
#include <vector>
#include <string>
#include <memory>
#include <functional>
#include <optional>
int main(){ std::vector<int> v{1,2,3}; for(int x:v){ if(x==2) for(int k=0;k<9;k++) v.push_back(k); std::cout<<x; } return 0; }
