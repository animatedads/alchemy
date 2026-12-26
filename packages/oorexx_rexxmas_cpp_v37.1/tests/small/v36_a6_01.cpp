 template<class It> typename std::iterator_traits<It>::value_type sum(It b,It e){ typename std::iterator_traits<It>::value_type t{}; for(;b!=e;++b) t+=*b; return t; }
int main(){ std::list<std::string> l{"a","b"}; std::cout<<sum(l.begin(),l.end()); return 0; }
