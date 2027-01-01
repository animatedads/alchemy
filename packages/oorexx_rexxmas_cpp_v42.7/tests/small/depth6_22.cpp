 #include <sstream>
int main(){ std::istringstream in("12 0x1F 077"); int a, b, c; in >> a >> std::hex >> b >> std::oct >> c; std::cout << a << ' ' << b << ' ' << c << '\n'; return 0; }
