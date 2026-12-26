 int e = 4; int f(); extern int e; int f(){ return e + 1; } extern "C" { int cf(int x){ return x; } } extern "C" int cg(int);
int main(){ extern int e; std::cout<<e<<f(); return 0; }
