 template<int N> struct F{ int r{}; constexpr F()=default; constexpr F(double d):r(d*N){} static F mk(int k){ F f; f.r=k; return f; } template<int G> constexpr operator F<G>() const { if constexpr(G>=N) return F<G>::mk(1); else return F<G>::mk(r*G/N); } };
int main(){ F<8> a=3.25; F<4> b=a; std::cout<<b.r; return 0; }
