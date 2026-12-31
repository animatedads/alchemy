 struct S{ std::istringstream in; std::ostringstream o; S(const std::string& s):in(s){} };
int main(){ S s(" 42 x"); s.o<<"q"<<3; std::cout<<s.o.str(); s.in.str("7"); int k; s.in>>k; std::cout<<k; S t("1"); t.in>>std::ws; std::cout<<char(t.in.peek()); return 0; }
