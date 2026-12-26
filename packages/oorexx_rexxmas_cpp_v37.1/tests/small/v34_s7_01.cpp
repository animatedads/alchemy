template<class... T> constexpr std::size_t cnt(){ return sizeof...(T); }
int main(){ std::cout<<cnt<int,char,double>()<<cnt<>(); return 0; }
