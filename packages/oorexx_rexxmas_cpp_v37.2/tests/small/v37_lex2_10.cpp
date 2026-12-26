 constexpr std::size_t operator""_len(const char*, std::size_t n){ return n; } constexpr int operator""_c(char c){ return c; } constexpr int operator""_w(wchar_t c){ return c+1; }
int main(){ std::cout<<"ab"_len<<'x'_c<<L'x'_w; return 0; }
