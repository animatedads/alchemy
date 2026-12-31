 #include <charconv>
int main(){ char b[32]; auto r = std::to_chars(b, b + 32, 12345); *r.ptr = 0; int v = 0; std::from_chars(b, r.ptr, v); std::cout << b << v + 1 << '\n'; return 0; }
