#include <iostream>
#include <vector>
#include <string>
#include <memory>
#include <functional>
#include <optional>
struct G{ int i; G(int k):i(k){} ~G(){} }; struct H{ const G* g; H(const G& x):g(&x){} int see() const { return g->i; } }; int main(){ H h(G(7)); std::cout<<h.see(); return 0; }
