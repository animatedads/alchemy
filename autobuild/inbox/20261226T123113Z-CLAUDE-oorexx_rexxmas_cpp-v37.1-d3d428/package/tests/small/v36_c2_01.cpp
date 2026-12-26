 struct G{ std::vector<std::shared_ptr<int>> k; G(std::initializer_list<std::shared_ptr<int>> l):k(l){} };
int main(){ auto c=std::make_shared<int>(2); G g{c}; std::cout<<c.use_count(); return 0; }
