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
struct P{std::string n;int a;}; int main(){std::vector<P>v{{"b",2},{"a",2},{"c",1}};std::stable_sort(v.begin(),v.end(),[](const P&x,const P&y){return x.a<y.a;});for(auto&p:v)std::cout<<p.n<<p.a;}
