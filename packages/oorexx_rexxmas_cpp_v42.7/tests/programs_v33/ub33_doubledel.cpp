#include <iostream>
#include <vector>
#include <string>
#include <memory>
#include <functional>
#include <optional>
struct G{ int i; G(int k):i(k){} ~G(){} }; int main(){ G* p=new G(1); G* q=p; delete p; delete q; return 0; }
