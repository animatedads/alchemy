 #include <mutex>
int main(){ std::once_flag f; int n = 0; for (int i = 0; i < 3; ++i) { try { std::call_once(f, [&](int k) { ++n; if (n < 2) throw k; }, i); } catch (int e) { std::cout << 'e' << e; } } std::cout << n << '\n'; return 0; }
