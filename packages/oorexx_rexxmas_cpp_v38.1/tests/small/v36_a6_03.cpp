 template<class It> int sum(It b){ typename std::iterator_traits<It>::value_type t{}; std::cout<<t.size(); return 1; }
int main(){ std::list<std::string> l{"a","b"}; std::cout<<sum(l.begin()); return 0; }
