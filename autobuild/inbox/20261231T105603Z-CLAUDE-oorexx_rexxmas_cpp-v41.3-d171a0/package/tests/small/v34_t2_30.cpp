int main(){ union U{int i; short s; char c;}; U x; x.i=70000; std::cout<<x.s<<" "<<(int)x.c; return 0; }
