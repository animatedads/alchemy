 struct S{ std::istringstream in; S(const std::string& s):in(s){} int g(){ int v; in>>v; return v; } };
int main(){ S s(" 42 x"); std::cout<<s.g(); return 0; }
