#include <iostream>
#include <functional>
#include <vector>
#include <memory>
#include <algorithm>
#include <string>
struct Listener{ virtual ~Listener()=default; virtual void on(const std::string& e)=0; };
class Log:public Listener{ std::string n; public: explicit Log(std::string s):n(std::move(s)){} ~Log()override{std::cout<<"~"<<n<<"\n";} void on(const std::string& e)override{std::cout<<n<<"<-"<<e<<"\n";} };
class Subject{
  std::vector<std::weak_ptr<Listener>> ls;
public:
  void add(const std::shared_ptr<Listener>& l){ls.push_back(l);}
  size_t fire(const std::string& e){
    ls.erase(std::remove_if(ls.begin(),ls.end(),[](const auto& w){return w.expired();}),ls.end());
    for(auto& w:ls) if(auto s=w.lock()) s->on(e);
    return ls.size();
  }
};
int main(){
  Subject s; auto a=std::make_shared<Log>("a"); s.add(a);
  { auto b=std::make_shared<Log>("b"); s.add(b); std::cout<<s.fire("one")<<"\n"; }
  std::cout<<s.fire("two")<<" "<<a.use_count()<<"\n"; a.reset(); std::cout<<s.fire("three")<<"\n";
}
