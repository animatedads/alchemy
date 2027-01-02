 template<class T,int... N> struct S; template<class T> struct S<T>{static const int v=0;}; template<class T,int H,int... N> struct S<T,H,N...>{static const int v=H+S<T,N...>::v;};
int main(){ std::cout<<S<int,2,3>::v<<S<int>::v; return 0; }
