#include <iostream>
#include <vector>
#include <utility>
 int main(){ std::vector<int> v{1,2,3}; auto it=v.insert(v.begin()+1,9); std::cout<<*it; v.insert(v.end(),2,7); std::vector<int> w{5,6}; v.insert(v.begin(),w.begin(),w.end()); for(int x:v) std::cout<<x; it=v.erase(v.begin()+2); std::cout<<*it<<v.size()<<"\n"; }
