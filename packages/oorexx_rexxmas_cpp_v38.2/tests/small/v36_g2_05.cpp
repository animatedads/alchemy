 struct Q{ int v; int g() const& { return 1; } int g() && { return 2; } int g() & { return 3; } Q& h(){ return *this; } };
int main(){ Q q{1}; std::cout<<q.g(); const Q& r=q; std::cout<<r.g()<<Q{1}.g()<<std::move(q).g()<<Q{2}.h().g(); return 0; }
