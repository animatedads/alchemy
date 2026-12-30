 #include <functional>
int main(){ auto add = [](int a, int b, int c) { return a*100 + b*10 + c; }; auto f = std::bind_front(add, 1); std::cout << f(2,3) << ' ' << std::bind_front(add, 4, 5)(6) << ' ' << std::bind_front(add, 7, 8, 9)() << '\n'; return 0; }
