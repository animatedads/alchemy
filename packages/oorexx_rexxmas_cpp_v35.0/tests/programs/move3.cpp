#include <iostream>
#include <vector>
#include <utility>
 struct G{int i; G(int k):i(k){} G(const G&o):i(o.i){std::cout<<"y"<<i;} G(G&&o):i(o.i){o.i=0;std::cout<<"m"<<i;} };int main(){ { std::vector<G> v; v.emplace_back(1); v.emplace_back(2); v.emplace_back(3);} std::cout<<"\n"; }
