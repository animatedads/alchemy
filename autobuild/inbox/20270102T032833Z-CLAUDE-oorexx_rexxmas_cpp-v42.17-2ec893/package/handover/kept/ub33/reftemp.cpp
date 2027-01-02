#include <iostream>
#include <vector>
#include <string>
#include <memory>
#include <functional>
#include <optional>
struct G{ int i; G(int k):i(k){} ~G(){ i=-1; } }; const G& id(const G& g){ return g; } int main(){ const G& r=id(G(3)); std::cout<<r.i; return 0; }
