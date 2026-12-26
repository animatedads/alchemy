 template<class T, std::size_t N> requires (N>0) class R{ T a[N]; public: struct it{ int k; }; using vt=it; int n() const { return N; } }; template<class T,int N> requires(N==0) struct Z{};
int main(){ R<int,3> r; std::cout<<r.n(); return 0; }
