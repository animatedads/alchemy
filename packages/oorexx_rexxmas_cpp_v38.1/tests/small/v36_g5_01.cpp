 struct T{ struct N{ std::array<std::unique_ptr<N>,3> k{}; int c=0; }; N root; int with(std::string_view p) const { const N* n=&root; for(char c:p){ n=n->k[c%2].get(); if(!n) return 7; } return 1; } };
int main(){ T t; std::cout<<t.with("te"); return 0; }
