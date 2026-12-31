 #include <chrono>
int main(){ using namespace std::chrono_literals; std::chrono::duration<double> x = 1500ms; std::cout << x.count() << ' ' << std::chrono::duration<double, std::milli>(2s).count() << '\n'; return 0; }
