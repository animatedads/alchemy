 
int main(){ struct S{ std::string_view n; } s{"abc"}; for(char c:s.n) std::cout<<c; S t; t.n="zz"; for(char c:t.n) std::cout<<c; std::optional<std::string_view> o="qq"; for(char c:*o) std::cout<<c; return 0; }
