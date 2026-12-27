#include <iostream>
#include <vector>
#include <utility>
 struct G{int i; G(int k):i(k){} ~G(){std::cout<<"~"<<i;}}; int main(){ { std::vector<G> v; v.reserve(5); for(int i=1;i<6;i++) v.emplace_back(i); std::cout<<"|"; v.pop_back(); std::cout<<"|"; v.clear(); std::cout<<"|"<<v.size(); v.emplace_back(9);} std::cout<<"\n"; }
