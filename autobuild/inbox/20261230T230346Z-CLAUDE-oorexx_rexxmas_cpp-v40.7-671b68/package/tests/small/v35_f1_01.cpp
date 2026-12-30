 template<class T> struct P{static const int v=0;}; template<> struct P<int*>{static const int v=1;};
int main(){ std::cout<<P<int>::v<<P<int*>::v; return 0; }
