 #include <format>
int main(){ std::string name = "ann"; int n = 3; long long big = -9000000000LL; unsigned u = 4000000000u; short s = -5; std::size_t z = 7; std::cout << std::format("{0} has {1} item{2}; {0}! {{}} {{{1}}}", name, n, n == 1 ? "" : "s") << std::format(" {} {} {} {} {:#x} {:b}", big, u, s, z, u, s) << std::format("{:>{}}", 1, 2).size() << '\n'; return 0; }
