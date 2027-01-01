int main(){ std::string s=R"(a\n"b")"; std::cout<<s<<s.size()<<'\x41'<<"\t|"<<"\101"<<"a" "b"; std::cout<<1'000'000<<0b101<<017<<0x1F<<1e3<<.5<<5.<<10u<<'a'+1; return 0; }
