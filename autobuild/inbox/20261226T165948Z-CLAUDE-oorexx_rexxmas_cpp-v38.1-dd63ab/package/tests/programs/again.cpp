#include <iostream>
#include <vector>
#include <string>
#include <map>
 int main(){ std::vector<int> v{1,2,3}; for(auto it=v.begin();it!=v.end();++it) std::cout<<*it; v.push_back(4); int s=0; for(auto it=v.begin();it!=v.end();++it) s+=*it; std::cout<<s<<"\n"; }
