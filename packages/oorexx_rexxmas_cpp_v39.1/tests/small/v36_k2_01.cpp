 
int main(){ std::list<int> l(3); std::cout<<l.size()<<l.front(); std::list<std::string> m(2,"a"); std::cout<<m.back(); std::list<int> n(l); std::cout<<n.size(); std::vector<int> v{1,2}; std::list<int> o(v.begin(),v.end()); std::cout<<o.back(); std::list<int> p{4,5}; p.resize(3); std::cout<<p.back(); return 0; }
