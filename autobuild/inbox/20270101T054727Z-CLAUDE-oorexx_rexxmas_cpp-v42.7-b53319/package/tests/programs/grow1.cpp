#include <iostream>
#include <vector>
#include <string>
#include <deque>
#include <list>
 struct G{int i; G(int k):i(k){std::cout<<"c"<<i;} ~G(){std::cout<<"~"<<i;}};int main(){ { std::vector<G> v; v.push_back(G(1)); std::cout<<"|"; v.push_back(G(2)); std::cout<<"|"; v.push_back(G(3)); std::cout<<"|"; v.push_back(G(4)); std::cout<<"|"; } std::cout<<"\n"; }
