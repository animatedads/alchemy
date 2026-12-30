 template<class F> auto f(F g){ std::vector<int> r{1,2}; std::vector<std::decay_t<decltype(g(*r.begin()))>> v; for(int x:r) v.push_back(g(x)); return v; }
int main(){ std::cout<<f([](int x){return std::string(x,'*');}).size(); return 0; }
