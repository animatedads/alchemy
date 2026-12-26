 template<class... T> std::size_t which(const std::variant<T...>& v){ return v.index()*10+sizeof...(T); } template<class... T> int cnt(const std::tuple<T...>&){ return (std::is_same_v<T,int>+...); }
int main(){ std::variant<int,std::string> v="x"; std::cout<<which(v)<<cnt(std::tuple<int,char,int>{}); return 0; }
