#include <iostream>
#include <functional>
#include <memory>
#include <string>
#include <vector>
struct Base{ virtual ~Base(){ std::cout<<"~Base "; } virtual std::string name() const { return "base"; } void run(){ before(); std::cout<<name()<<" "; after(); } protected: virtual void before(){} virtual void after(){ std::cout<<"; "; } };
struct Loud:Base{ std::string name() const override { return "loud-"+Base::name(); } protected: void before() override { std::cout<<"! "; } };
struct Counted:Loud{ int& n; Counted(int& k):n(k){} ~Counted() override { std::cout<<"n"<<n<<" "; } void after() override { ++n; Loud::after(); } };
int main(){ int n=0; std::vector<std::shared_ptr<Base>> v{std::make_shared<Base>(),std::make_shared<Loud>(),std::make_shared<Counted>(n)}; for(auto& p:v) p->run(); v[2]->run(); std::cout<<n<<"\n"; if(auto c=std::dynamic_pointer_cast<Loud>(v[1])) std::cout<<c.use_count()<<" "; if(!dynamic_cast<Counted*>(v[1].get())) std::cout<<"no\n"; return 0; }
