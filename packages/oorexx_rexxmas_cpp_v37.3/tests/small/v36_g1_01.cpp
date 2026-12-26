 struct Q{ int v; Q f() && { ++v; return std::move(*this); } int g() const& { return 1; } int g() && { return 2; } }; Q mk(){ return Q{1}; }
int main(){ std::cout<<mk().f().v<<mk().f().f().v; Q q{5}; std::cout<<q.g()<<mk().g()<<std::move(q).f().v; return 0; }
