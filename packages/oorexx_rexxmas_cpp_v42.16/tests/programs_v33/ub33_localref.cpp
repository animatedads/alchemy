#include <iostream>
#include <vector>
#include <string>
#include <memory>
#include <functional>
#include <optional>
struct G{ int i; G(int k):i(k){} }; G& mk(){ G g(3); return g; } int main(){ G& r=mk(); std::cout<<r.i; return 0; }
