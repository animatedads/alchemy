 #include <format>
int main(){ std::cout << std::format("[{:10}] [{:<10}] [{:>10}] [{:^10}] [{:*^11}] [{:-<6}] [{:.2}] [{:6.3}]", "abc", "abc", "abc", "abc", "abc", "ab", "abcdef", "abcdef") << std::format("[{:3}] [{:>3}] [{:c}] [{:d}] [{:x}] [{:^5}]", 'x', 'x', 'y', 'A', 'A', 'z') << '\n'; return 0; }
