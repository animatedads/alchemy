#include <iostream>
#include <vector>
#include <utility>
 struct G{int i; G(int k):i(k){} G(const G&o):i(o.i){std::cout<<"y"<<i;} G(G&&o) noexcept:i(o.i){o.i=0;std::cout<<"m"<<i;} ~G(){std::cout<<"~"<<i;}};int main(){ { G a(1); G b(a); G c(std::move(a)); G d=b; G e=std::move(b); std::cout<<a.i<<b.i<<c.i<<d.i<<e.i<<"|"; } std::cout<<"\n"; }
