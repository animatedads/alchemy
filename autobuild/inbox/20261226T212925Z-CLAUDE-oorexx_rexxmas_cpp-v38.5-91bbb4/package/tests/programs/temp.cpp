#include <iostream>
#include <vector>
#include <utility>
 struct G{int i; G(int k):i(k){} ~G(){std::cout<<"~"<<i;}}; void f(G g){std::cout<<g.i;} void h(const G&g){std::cout<<g.i;} G mk(int k){ return G(k);} int main(){ f(G(1)); std::cout<<"|"; h(G(2)); std::cout<<"|"; G x(3); f(x); std::cout<<"|"; h(mk(4)); std::cout<<"|"; mk(5); std::cout<<"|"; G(6); std::cout<<"|"; int z=mk(7).i; std::cout<<z<<"\n"; }
