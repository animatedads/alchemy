 #include <sstream>
int main(){ std::ostringstream o; o << std::setw(6) << std::setfill('*') << 42 << std::hex << std::showbase << 255 << std::dec << std::boolalpha << true << std::fixed << std::setprecision(1) << 2.25; std::cout << o.str() << '\n'; return 0; }
