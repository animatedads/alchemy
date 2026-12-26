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
struct G{int i;G(int k):i(k){std::cout<<"+"<<i;}G(const G&o):i(o.i){std::cout<<"c"<<i;}~G(){std::cout<<"-"<<i;}};struct K{G a;G b;K():a(1),b(2){throw 5;}~K(){std::cout<<"K";}};int main(){try{K k;}catch(int e){std::cout<<e;}}
