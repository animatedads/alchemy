 struct G2{ std::vector<std::shared_ptr<int>> k; }; 
int main(){ auto c=std::make_shared<int>(2); G2 z{{c}}; std::cout<<c.use_count(); G2 y=z; std::cout<<c.use_count(); G2 x=std::move(y); std::cout<<c.use_count(); auto p=std::make_shared<G2>(G2{{c}}); std::cout<<c.use_count(); p.reset(); std::cout<<c.use_count(); return 0; }
