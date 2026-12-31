 struct R { int q; }; int f(const void* a) { const R* x = (const R*)a; return x->q; }
int main(){ R r = {40}; std::cout << f(&r); return 0; }
