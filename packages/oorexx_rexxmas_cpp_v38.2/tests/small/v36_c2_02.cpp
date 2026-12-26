int main(){ auto c=std::make_shared<int>(2); std::vector<std::shared_ptr<int>> k({c}); std::cout<<c.use_count(); return 0; }
