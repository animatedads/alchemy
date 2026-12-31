 #include <span>
int main(){ int raw[] = {5, 1, 4, 2, 3}; std::span<int> s(raw); auto first = s.first(2); auto last = s.last(2); auto mid = s.subspan(1, 3); std::sort(mid.begin(), mid.end()); for (int v : s) std::cout << v; std::cout << first.size() << last[1] << s.size_bytes() << mid.front() << mid.back() << s.empty() << std::span<int, 5>(raw).size() << '\n'; return 0; }
