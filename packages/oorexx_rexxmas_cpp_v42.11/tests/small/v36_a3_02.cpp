 struct M{ int c; friend bool operator<(const M& a,const M& b){ return a.c<b.c; } }; struct A{ M p{1},q{5}; const M& operator[](std::string_view k) const { return k=="p"?p:q; } };
int main(){ A a; std::cout<<std::max(a["p"],a["q"]).c; return 0; }
