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
int main(){std::vector<int>v{4,1,3,1,5};std::cout<<std::count(v.begin(),v.end(),1)<<(std::find(v.begin(),v.end(),3)-v.begin())<<*std::max_element(v.begin(),v.end());std::sort(v.begin(),v.end(),std::greater<int>());for(int x:v)std::cout<<x;std::vector<int>w(5);std::transform(v.begin(),v.end(),w.begin(),[](int x){return x*x;});std::cout<<w[0]<<w[4]<<std::any_of(w.begin(),w.end(),[](int x){return x>20;});}
