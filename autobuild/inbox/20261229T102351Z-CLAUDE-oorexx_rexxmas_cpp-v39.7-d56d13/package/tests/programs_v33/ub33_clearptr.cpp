#include <iostream>
#include <vector>
#include <string>
#include <memory>
#include <functional>
#include <optional>
struct G{ int i; G(int k):i(k){} }; int main(){ std::vector<G> v; v.push_back(G(1)); G* p=&v[0]; v.clear(); std::cout<<p->i; return 0; }
