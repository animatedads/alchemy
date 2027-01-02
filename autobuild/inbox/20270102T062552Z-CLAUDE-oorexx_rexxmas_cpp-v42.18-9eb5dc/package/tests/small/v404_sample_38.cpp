 #include <iomanip>
int main(){ std::cout << std::quoted("a b") << std::left << std::setw(5) << 7 << '|' << std::right << std::setw(5) << 7 << '|' << std::scientific << 1234.5 << std::defaultfloat << ' ' << 1e-5 << ' ' << 100000.0 << ' ' << 1e6 << '\n'; return 0; }
