 struct Q{ int v; Q f() && { ++v; return std::move(*this); } }; Q mk(){ return Q{1}; }
int main(){ std::cout<<mk().f().v; return 0; }
