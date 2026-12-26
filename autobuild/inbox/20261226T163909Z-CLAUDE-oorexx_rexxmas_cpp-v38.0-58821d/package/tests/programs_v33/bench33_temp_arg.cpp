#include <iostream>
#include <string>
#include <vector>
#include <map>
#include <set>
#include <algorithm>
#include <memory>
#include <functional>
#include <stdexcept>
#include <sstream>
#include <utility>
struct G{int i;G(int k):i(k){std::cout<<"+"<<i;}G(const G&o):i(o.i){std::cout<<"c"<<i;}~G(){std::cout<<"-"<<i;}};int h(const G&g){return g.i;} int main(){int a=h(G(2));std::cout<<"|"<<a;}
