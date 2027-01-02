 #include <chrono>
int main(){ using namespace std::chrono_literals; auto d = 90min + 30s; std::chrono::duration<double, std::ratio<60>> fm = d; std::cout << fm.count() << '\n'; return 0; }
