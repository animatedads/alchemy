 #include <span>
int main(){ std::array<int, 4> a{4,1,3,2}; std::span<int> s(a); std::ranges::sort(s); std::cout << s.front() << s.subspan(1, 2).back() << s.size_bytes() << a[0] << '\n'; std::string_view sv = "hello world"; std::cout << sv.substr(6) << sv.find('o') << sv.starts_with("he") << sv.ends_with("x") << '\n'; return 0; }
