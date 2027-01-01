#include <iostream>
#include <vector>
#include <utility>
 struct G{int i; G(int k):i(k){} G(const G&o):i(o.i){std::cout<<"y"<<i;} G(G&&o) noexcept:i(o.i){o.i=0;std::cout<<"m"<<i;} ~G(){std::cout<<"~"<<i;}};int main(){ { std::vector<G> v; G a(1); v.push_back(a); std::cout<<"|"; v.push_back(std::move(a)); std::cout<<"|"; v.push_back(G(3)); std::cout<<"|"; v.emplace_back(4); std::cout<<"|"; v.emplace_back(5);} std::cout<<"\n"; }
