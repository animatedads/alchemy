 struct B{ virtual int f(){ return 1; } }; struct D: B{ int f() override { return 2; } int g() const { return 3; } int h(){ return 4; } };
int main(){ D d; B* b = &d; B& r = d; const D* cd = &d; std::cout<<b->f()<<r.f()<<cd->g()<<static_cast<D*>(b)->h()<<(b == &d)<<(static_cast<void*>(b) == static_cast<void*>(&d)); return 0; }
