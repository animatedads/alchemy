int main(){ union U{int i; short s; double d;}; U x; x.s=5; x.d=2.5; std::cout<<x.d; x.i=7; int* p=&x.i; *p+=1; std::cout<<x.i; return 0; }
