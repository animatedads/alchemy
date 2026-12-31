 template<class T> struct P{static void go(){std::cout<<"g";}}; template<> struct P<int*>{static void go(){std::cout<<"p";}}; template<class T> void f(T t){P<T>::go(); P<T> p; p.go();}
int main(){ f(1); int x; f(&x); return 0; }
