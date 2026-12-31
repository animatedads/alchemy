 #include <format>
int main(){ std::cout << std::format("{}|{:5}|{:<5}|{:^5}|{:05}|{:x}|{:#b}|{:+}", 42, 42, 42, 42, 42, 255, 5, 7) << std::format("|{:.3f}|{:e}|{:8.2f}|{}", 3.14159, 1234.5, 2.5, 0.1) << std::format("|{1}{0}{1}|", 'a', 'b') << std::format("{:>6}|{}|{:c}", "ab", true, 65) << '\n'; return 0; }
