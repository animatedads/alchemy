 void f(std::vector<std::shared_ptr<int>> v){ std::cout<<v[0].use_count(); }
int main(){ auto c=std::make_shared<int>(2); std::vector<std::shared_ptr<int>> k={c}; std::cout<<c.use_count(); f({c,c}); std::cout<<c.use_count(); return 0; }
