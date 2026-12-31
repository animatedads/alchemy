 #include <format>
int main(){ std::cout << std::format("[{:d}] [{:5}] [{:>7}] [{:s}] [{:x}] [{:#x}] [{}]", true, false, true, false, true, true, !true) << std::format("[{:b}] [{:#B}] [{:o}] [{:#o}] [{:#o}] [{:X}] [{:#X}] [{:#x}] [{:#010x}] [{:+05}] [{: }] [{:+}] [{:-}]", 10, 10, 8, 8, 0, 255, 255, 0, 255, 42, 42, -42, -42) << '\n'; return 0; }
