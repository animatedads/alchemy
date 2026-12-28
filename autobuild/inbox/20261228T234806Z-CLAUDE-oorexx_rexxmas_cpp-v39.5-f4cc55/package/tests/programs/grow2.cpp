#include <iostream>
#include <vector>
#include <string>
#include <deque>
#include <list>
 struct G{int i; G(int k):i(k){std::cout<<"c"<<i;} ~G(){std::cout<<"~"<<i;}};int main(){ { std::vector<G> v; v.reserve(3); v.emplace_back(1); v.emplace_back(2); v.push_back(G(3)); std::cout<<"|"; v.emplace_back(4); std::cout<<"|"; v.pop_back(); } std::cout<<"\n"; }
