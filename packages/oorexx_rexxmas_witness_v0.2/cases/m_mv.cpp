#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <queue>
#include <memory>
#include <cstdio>
#include <stdexcept>
int main(){std::map<std::string,int> m; m["b"]=2; m["a"]=1; for(auto&p:m) std::cout<<p.first<<p.second; return 0;}
