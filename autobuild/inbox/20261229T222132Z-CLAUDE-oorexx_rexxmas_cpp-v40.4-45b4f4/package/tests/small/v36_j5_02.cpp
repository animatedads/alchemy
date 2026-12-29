 
int main(){ struct N{ int v; }; auto s=[](N* n){ return n?1:0; }; N c{1}; std::cout<<s(&c); return 0; }
