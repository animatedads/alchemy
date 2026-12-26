 struct Q{ int v; Q f() && { ++v; return std::move(*this); } };
int main(){ Q q{1}; std::cout<<std::move(q).f().v; return 0; }
