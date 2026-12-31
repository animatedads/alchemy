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
struct G{int i;G(int k):i(k){std::cout<<"+"<<i;}G(const G&o):i(o.i){std::cout<<"c"<<i;}~G(){std::cout<<"-"<<i;}};G&s(){static G g(8);return g;} int main(){std::cout<<"a";s();std::cout<<"b";s().i=9;std::cout<<"c";}
