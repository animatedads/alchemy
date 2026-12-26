struct V{ int d[2]={1,2}; int e[2]={3,4}; int* begin(){ return d; } int* end(){ return d+2; } const int* begin() const { return e; } const int* end() const { return e+2; } };
int main(){ V a; for(int x:a) std::cout<<x; for(int x:static_cast<const V&>(a)) std::cout<<x; for(int x:std::as_const(a)) std::cout<<x; const V& r=a; for(int x:r) std::cout<<x; std::cout<<*V().begin(); return 0; }
