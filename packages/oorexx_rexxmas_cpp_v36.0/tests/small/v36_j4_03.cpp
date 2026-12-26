 
int main(){ struct N{ int v; }; N c{3}; std::function<int(N*)> s=[&](N* n){ return n?1:0; }; std::cout<<s(&c); return 0; }
