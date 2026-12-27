int main(){ int k=10; auto c=[&k](int a,int b){ return a%k<b%k; }; std::set<int,decltype(c)> s(c); s.insert(12); s.insert(3); s.insert(22); std::cout<<s.size()<<*s.begin(); return 0; }
