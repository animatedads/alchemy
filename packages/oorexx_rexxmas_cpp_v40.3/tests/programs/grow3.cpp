#include <iostream>
#include <vector>
#include <string>
#include <deque>
#include <list>
 struct G{int i; G(int k):i(k){} G(const G&o):i(o.i){std::cout<<"y"<<i;} ~G(){std::cout<<"~"<<i;}};int main(){ { std::vector<G> v; G a(1),b(2),c(3); v.push_back(a); std::cout<<"|"; v.push_back(b); std::cout<<"|"; v.push_back(c); std::cout<<"|"; } std::cout<<"\n"; }
