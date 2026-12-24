#include <iostream>
#include <string>
#include <vector>
#include <map>
int main() {
std::map<int,int> m; m[3]=1; m[1]=2; for(auto&p:m) std::cout << p.first << p.second;
return 0; }
