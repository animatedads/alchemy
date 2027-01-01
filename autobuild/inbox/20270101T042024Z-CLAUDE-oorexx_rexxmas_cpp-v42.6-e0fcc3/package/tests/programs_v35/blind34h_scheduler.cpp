#include <iostream>
#include <queue>
#include <functional>
#include <string>
#include <chrono>
#include <vector>
using namespace std::chrono_literals;
class Scheduler{
public:
  using Ms=std::chrono::milliseconds; using Fn=std::function<void(Scheduler&)>;
  void at(Ms t,Fn f){ q.push(Ev{now+t,seq++,std::move(f)}); }
  void run(){ while(!q.empty()){ Ev e=q.top(); q.pop(); now=e.when; e.f(*this); } }
  Ms time()const{return now;}
private:
  struct Ev{ Ms when; int id; Fn f; bool operator>(const Ev& o)const{ return when!=o.when?when>o.when:id>o.id; } };
  std::priority_queue<Ev,std::vector<Ev>,std::greater<Ev>> q; Ms now{0}; int seq=0;
};
int main(){ Scheduler s; int n=0; std::function<void(Scheduler&)> tick=[&](Scheduler& x){ std::cout<<x.time().count()<<" tick "<<++n<<"\n"; if(n<3) x.at(250ms,tick); }; s.at(100ms,tick); s.at(1s,[](Scheduler& x){ std::cout<<x.time().count()<<" done\n"; }); s.at(350ms,[](Scheduler&){ std::cout<<"same time, later\n"; }); s.run(); }
