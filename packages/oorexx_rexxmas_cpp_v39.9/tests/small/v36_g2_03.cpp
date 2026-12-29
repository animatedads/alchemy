 struct Q{ int v; Q f() && { ++v; return std::move(*this); } };
int main(){ std::cout<<Q{1}.f().v; return 0; }
