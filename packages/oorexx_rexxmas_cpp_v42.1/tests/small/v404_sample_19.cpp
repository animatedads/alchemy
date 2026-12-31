 #include <chrono>
int main(){ auto t0 = std::chrono::steady_clock::now(); std::chrono::milliseconds ms(1500); auto s = std::chrono::duration_cast<std::chrono::seconds>(ms); std::chrono::duration<double> d = ms; std::cout << s.count() << d.count() << (ms > std::chrono::seconds(1)) << '\n'; return 0; }
