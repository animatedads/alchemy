 #include <chrono>
int main(){ using namespace std::chrono_literals; std::chrono::duration<double, std::ratio<60>> fm = 5430s; std::cout << fm.count() << ' ' << std::chrono::duration<double, std::ratio<3600>>(45min).count() << '\n'; std::chrono::duration<double, std::ratio<60>> g = 90min + 30s; std::cout << g.count() << '\n'; return 0; }
