 struct T{ struct N{ int c=0; }; N root; void add(){ N* n=&root; ++n->c; } int w() const { const N* n=&root; return n->c; } };
int main(){ T t; t.add(); t.add(); t.add(); std::cout<<t.w(); return 0; }
