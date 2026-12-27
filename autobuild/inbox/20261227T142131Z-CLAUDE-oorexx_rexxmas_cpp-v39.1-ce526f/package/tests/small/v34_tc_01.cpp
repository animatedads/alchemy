 using S=std::set<int>;
int main(){ std::set<int> a{1,2}; std::cout<<(a==std::set<int>{1,2})<<(a==std::set<int>{1,3})<<(a!=S{1,2}); return 0; }
