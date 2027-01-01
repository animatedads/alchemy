int sub(int a,int b){ return a-b; }
int main(){ auto b=std::bind(sub,std::placeholders::_2,std::placeholders::_1); std::cout<<b(1,10); using namespace std::placeholders; int n=1; auto r=std::bind([](int& a,int k){ a+=k; },std::ref(n),_1); r(5); r(6); std::cout<<n; auto s=std::bind(sub,100,_1); std::cout<<s(1); std::function<int(int)> q=std::bind(sub,_1,7); std::cout<<q(9); return 0; }
