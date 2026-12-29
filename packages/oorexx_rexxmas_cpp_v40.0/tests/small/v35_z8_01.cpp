 template<int N> struct F{ int r=0; constexpr F()=default; constexpr F(int v):r(v<<N){} friend constexpr bool operator==(F,F)=default; }; using Q=F<4>;
int main(){ Q a=3; std::cout<<Q(4).r<<(a==Q(3))<<Q{5}.r<<F<2>(1).r; return 0; }
