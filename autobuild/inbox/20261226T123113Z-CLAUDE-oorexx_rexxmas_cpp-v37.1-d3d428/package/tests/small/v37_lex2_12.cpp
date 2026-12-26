 template<char... C> constexpr int operator""_bin(){ return sizeof...(C); }
int main(){ std::cout<<10_bin<<1'0_bin; return 0; }
