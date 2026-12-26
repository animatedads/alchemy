#include <iostream>
#include <sstream>
#include <map>
#include <set>
#include <string>
#include <algorithm>
#include <vector>
#include <iterator>
int main(){
  std::istringstream in("The cat saw the dog. The dog, it seems, saw a Cat!\nNo more.");
  std::map<std::string,int> n; std::map<int,std::set<std::string>,std::greater<int>> by; std::string line; int ln=0;
  while(std::getline(in,line)){ ++ln; std::istringstream w(line); std::string t; while(w>>t){ t.erase(std::remove_if(t.begin(),t.end(),[](unsigned char c){return !std::isalpha(c);}),t.end()); std::transform(t.begin(),t.end(),t.begin(),[](unsigned char c){return std::tolower(c);}); if(!t.empty()) ++n[t]; } }
  for(auto& [w,c]:n) by[c].insert(w);
  for(auto& [c,s]:by){ std::cout<<c<<":"; std::copy(s.begin(),s.end(),std::ostream_iterator<std::string>(std::cout,",")); std::cout<<"\n"; }
  std::vector<std::pair<std::string,int>> v(n.begin(),n.end()); std::stable_sort(v.begin(),v.end(),[](auto& a,auto& b){return a.second>b.second;}); std::cout<<v.front().first<<" "<<v.back().first<<" "<<ln<<"\n";
}
