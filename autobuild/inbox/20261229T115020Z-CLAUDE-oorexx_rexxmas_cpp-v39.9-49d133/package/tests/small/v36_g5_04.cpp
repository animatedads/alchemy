 struct T{ void f(std::vector<int>& o) const { o.emplace_back(3); if(o.size()<3) f(o); } };
int main(){ T t; std::vector<int> o; t.f(o); std::cout<<o.size(); return 0; }
