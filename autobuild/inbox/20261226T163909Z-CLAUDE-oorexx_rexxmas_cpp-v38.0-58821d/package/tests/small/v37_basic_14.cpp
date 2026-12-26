 
int main(){ const int c = 5; int const d = 6; const int* p = &c; int const* q = &d; int v = 1; int* const r = &v; const int* const t = &v; *r = 2; p = q; std::cout<<*p<<*t<<v; volatile int vol = 3; vol++; std::cout<<vol; const volatile int cv = 4; std::cout<<cv; return 0; }
