 #include <functional>
int main(){ std::function<int(int)> f = [](int x){ return x+1; }, g = [](int x){ return x*2; }; f.swap(g); std::cout << f(5) << ' ' << g(5) << '\n'; std::swap(f, g); std::cout << f(5) << ' ' << g(5) << '\n'; return 0; }
