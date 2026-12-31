 struct F{ unsigned a:1; signed b:4; }; 
int main(){ F f{1,-3}; std::cout<<f.a<<f.b; signed x=-2; std::cout<<x; return 0; }
