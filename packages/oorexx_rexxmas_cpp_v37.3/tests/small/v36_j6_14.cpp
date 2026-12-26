 
int main(){ auto l=[](auto... x){ return (x+...); }; std::cout<<l(1,2,3)<<[](auto x){ return x*2; }(2.5); std::vector<std::function<int(int)>> f; for(int i=0;i<3;++i) f.push_back([i](int x){return x+i;}); for(auto& g:f) std::cout<<g(10); auto comp=[](auto f,auto g){ return [=](auto x){ return f(g(x)); }; }; std::cout<<comp([](int x){return x+1;},[](int x){return x*3;})(4); return 0; }
