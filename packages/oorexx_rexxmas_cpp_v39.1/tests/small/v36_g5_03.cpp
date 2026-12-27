 struct T{ struct N{ std::array<std::unique_ptr<N>,3> k{}; int c=4; }; N root; int with() const { const N* n=&root; n=n->k[1].get(); return f(*n); } int f(const N& n) const { return n.c; } };
int main(){ T t; t.root.k[1]=std::make_unique<T::N>(); std::cout<<t.with(); return 0; }
