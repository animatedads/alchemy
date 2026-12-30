 template<class T,int N> struct P{static const int v=0;}; template<> struct P<int,2>{static const int v=1;}; template<> struct P<bool,2>{static const int v=2;};
int main(){ std::cout<<P<int,2>::v<<P<int,3>::v<<P<bool,2>::v; return 0; }
