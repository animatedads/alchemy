 
int main(){ std::unique_ptr<int> a(new int(1)), b(new int(2)); a.swap(b); std::cout<<*a<<*b; std::swap(a,b); std::cout<<*a; std::shared_ptr<int> c=std::make_shared<int>(5),d=c,e; e.swap(c); std::cout<<*e<<(c==nullptr)<<d.use_count(); return 0; }
