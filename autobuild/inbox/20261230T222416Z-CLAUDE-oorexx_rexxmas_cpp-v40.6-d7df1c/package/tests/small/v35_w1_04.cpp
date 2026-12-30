 template<class T,class=void> struct S{ static std::string to(const T& t){ return "g"; } }; template<class T> struct S<T,std::void_t<typename T::value_type>>{ static std::string to(const T& c){ std::string s; for(auto it=c.begin();it!=c.end();++it) s+=S<typename T::value_type>::to(*it); return s; } };
int main(){ std::cout<<S<std::vector<int>>::to({1,2}); return 0; }
