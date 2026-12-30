 
int main(){ enum E{A, B = 5, C}; enum class F: unsigned char{X = 200, Y}; int i = B; E e = static_cast<E>(6); F f = F::Y; std::cout<<i<<e<<(C + 1)<<int(f)<<(A < B)<<static_cast<int>(F::X)<<sizeof(F)<<sizeof(E)<<static_cast<std::underlying_type_t<F>>(f) + 0; return 0; }
