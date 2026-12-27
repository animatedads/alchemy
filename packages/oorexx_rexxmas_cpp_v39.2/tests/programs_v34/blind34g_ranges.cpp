#include <iostream>
#include <ranges>
#include <vector>
#include <algorithm>
#include <string>
#include <numeric>
struct Emp{std::string name;int age;double pay;};
int main(){
  std::vector<Emp> v{{"Ann",41,10.5},{"Bob",29,8},{"Cy",35,9.25},{"Di",29,12}};
  std::ranges::sort(v,{},&Emp::age); for(auto& e:v) std::cout<<e.name<<" "; std::cout<<"\n";
  for(auto s:v|std::views::filter([](const Emp& e){return e.pay>9;})|std::views::transform([](const Emp& e){return e.name+"!";})) std::cout<<s; std::cout<<"\n";
  auto it=std::ranges::find(v,"Cy",&Emp::name); std::cout<<(it-v.begin())<<" "<<it->pay<<"\n";
  std::cout<<std::accumulate(v.begin(),v.end(),0.0,[](double a,const Emp& e){return a+e.pay;})<<"\n";
  std::cout<<std::ranges::max_element(v,{},&Emp::pay)->name<<" "<<std::ranges::count_if(v,[](auto& e){return e.age<30;})<<"\n";
}
