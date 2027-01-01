 #include <sstream>
int main(){ std::istringstream in("12 0x1F 077 ff 0X10 0x 10"); int a, b, c, d, e, f, g; in >> a >> std::hex >> b >> std::oct >> c >> std::hex >> d >> e >> f; std::cout << a << ' ' << b << ' ' << c << ' ' << d << ' ' << e << ' ' << f << in.fail() << '\n'; return 0; }
