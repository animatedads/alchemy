#include <iostream>
#include <vector>
#include <string>
#include <memory>
#include <functional>
#include <optional>
struct G{ int i; G(int k):i(k){} G(G&& o) noexcept:i(o.i){} }; int main(){ std::vector<G> v; v.emplace_back(1); G& r=v[0]; v.emplace_back(2); v.emplace_back(3); std::cout<<r.i; return 0; }
