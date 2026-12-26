 template<int N> struct M{ static constexpr int id() requires(N==3) { return N; } int two() const requires (N<3) { return 2; } int f() const noexcept requires (N>0) { return N*2; } };
int main(){ std::cout<<M<3>::id()<<M<2>{}.two()<<M<3>{}.f(); return 0; }
