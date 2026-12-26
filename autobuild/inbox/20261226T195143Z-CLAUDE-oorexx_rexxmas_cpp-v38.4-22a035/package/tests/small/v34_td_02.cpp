int main(){ std::set<int> a{1,2}; auto d=std::set<int>{1,2}; std::cout<<(a==d)<<d.size()<<d.count(2); return 0; }
