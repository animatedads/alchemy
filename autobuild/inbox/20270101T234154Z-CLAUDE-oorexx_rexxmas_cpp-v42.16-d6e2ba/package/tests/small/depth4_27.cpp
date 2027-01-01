 #include <array>
int main(){ auto a = std::to_array({1, 2, 3}); int r[2] = {4, 5}; auto b = std::to_array(r); std::cout << a.size() << a[2] << b[1] << b.size() << '\n'; return 0; }
