 #include <functional>
int main(){ std::function<int()> f = []{ return 1; }, g; f.swap(g); std::cout << (f ? 1 : 0) << (g ? 1 : 0) << g() << '\n'; swap(f, g); std::cout << f() << static_cast<bool>(g) << '\n'; return 0; }
