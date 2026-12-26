 template<class T, std::size_t N> requires (N>0) class R{ T a[N]; public: struct it{ int k; }; using vt=it; int n() const { return N; } }; template<class T,int N> requires(N==0) struct Z{ int k=2; }; template<class T> requires (sizeof(T)>2) int h(T x){ struct Q{ T v; }; return Q{x}.v; }
int main(){ R<int,3> r; std::cout<<r.n(); Z<int,0> z; std::cout<<z.k<<h(3); return 0; }
