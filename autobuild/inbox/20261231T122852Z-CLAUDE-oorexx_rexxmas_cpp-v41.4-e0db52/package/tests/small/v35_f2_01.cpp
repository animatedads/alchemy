 template<class T> struct P{static const int v=0;}; template<class T> struct P<T*>{static const int v=1+P<T>::v;};
int main(){ std::cout<<P<int>::v<<P<int*>::v<<P<int**>::v; return 0; }
