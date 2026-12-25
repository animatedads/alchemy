#include <iostream>
#include <string>
#include <vector>
#include <map>
#include <set>
#include <algorithm>
#include <memory>
#include <functional>
#include <stdexcept>
#include <sstream>
#include <utility>
int main(){std::set<int>s{1,2,3,4,5,6};for(auto it=s.begin();it!=s.end();){if(*it%2)it=s.erase(it);else ++it;}for(int x:s)std::cout<<x;std::map<int,int>m{{1,2},{3,4}};m.erase(1);std::cout<<m.size()<<m.count(3)<<m.begin()->second;}
