 template <typename T> concept Num = std::integral<T> || std::floating_point<T>; template <typename T> T add(T a, T b) { return a + b; } auto twice(Num auto x) { return x * 2; }
int main(){ std::cout << add(1, 2) << add(1.5, 2.5) << add(std::string("a"), std::string("b")) << twice(4) << '\n'; return 0; }
