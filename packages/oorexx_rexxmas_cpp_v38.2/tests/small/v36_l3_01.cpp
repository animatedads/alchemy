 template<int N> struct F{ int r{}; template<int G> constexpr operator F<G>() const { return F<G>{r*G/N}; } };
int main(){ F<8> a{3}; F<4> b=a; std::cout<<b.r; return 0; }
