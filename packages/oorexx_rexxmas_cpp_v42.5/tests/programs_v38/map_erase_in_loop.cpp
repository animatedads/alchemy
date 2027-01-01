#include <iostream>
#include <map>
int main(){ std::map<int,int> m{{1,1},{2,2},{3,3}}; for (auto& p : m) if (p.first == 2) m.erase(2); std::cout << m.size(); }
