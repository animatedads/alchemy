 using namespace std::literals;
int main(){ auto v = "abc"sv; std::cout<<v.size()<<"ab\0cd"sv.size()<<"ab\0cd"s.size(); return 0; }
