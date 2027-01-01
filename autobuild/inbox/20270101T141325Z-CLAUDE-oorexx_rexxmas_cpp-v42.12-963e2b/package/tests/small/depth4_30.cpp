 #include <array>
int main(){ auto a = std::to_array({1, 2, 3}); int r[2] = {4, 5}; auto b = std::to_array(r); b[0] = 9; auto c = std::to_array({1.5, 2.5}); auto d = std::to_array<long>({1, 2}); std::cout << a.size() << a[2] << b[1] << b.size() << r[0] << b[0] << c[1] << sizeof(d) << d[1] << (a == std::array<int, 3>{1, 2, 3}) << '\n'; return 0; }
