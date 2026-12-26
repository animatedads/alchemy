int main(){ struct{ int a; void operator()(int x)const{std::cout<<x;} } v; v.a=1; v(3); struct{int p,q;} w{1,2}; std::cout<<w.p+w.q<<v.a; return 0; }
