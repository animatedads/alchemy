#include <iostream>
#include <vector>
#include <string>
#include <memory>
#include <functional>
#include <optional>
struct G{ int a; int b; }; int main(){ G g; g.a=1; G h=g; std::cout<<h.b; return 0; }
