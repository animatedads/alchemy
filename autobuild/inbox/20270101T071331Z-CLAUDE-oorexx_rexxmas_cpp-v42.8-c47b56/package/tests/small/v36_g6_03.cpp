 struct T{ struct N{ int c=0; }; N root; void add(std::string_view w){ N* n=&root; for(char c:w) ++n->c; } int w() const { const N* n=&root; return n->c; } };
int main(){ T t; std::string w; for(std::istringstream in("tea ten"); in>>w;) t.add(w); std::cout<<t.w(); return 0; }
