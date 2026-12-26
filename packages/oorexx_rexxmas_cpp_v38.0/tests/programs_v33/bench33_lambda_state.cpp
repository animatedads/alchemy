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
int main(){int n=0;auto inc=[&n](int k)mutable{n+=k;return n;};auto cp=[n]()mutable{return ++n;};std::cout<<inc(2)<<inc(3)<<cp()<<cp()<<n;std::function<int()>f=cp;std::cout<<f()<<f()<<cp();}
