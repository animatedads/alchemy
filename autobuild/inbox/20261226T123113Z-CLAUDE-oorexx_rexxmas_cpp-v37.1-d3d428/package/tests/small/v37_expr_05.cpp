 int x = 1; struct S{ int n = 0; int inc(){ return ++n; } };
int main(){ const int c = 5; int& r = const_cast<int&>(static_cast<const int&>(x)); r = 6; const int* cp = &x; *const_cast<int*>(cp) = 7; std::cout<<x; const S s{}; std::cout<<const_cast<S&>(s).inc()<<std::as_const(x); return 0; }
