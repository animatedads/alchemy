 template<class It> typename std::iterator_traits<It>::value_type sum(It b,It e){ typename std::iterator_traits<It>::value_type t{}; for(;b!=e;++b) t+=*b; return t; }
int main(){ std::string s="ab"; std::cout<<sum(s.begin(),s.begin()+1); return 0; }
