int main(){ int x = 1; auto rw = std::ref(x); auto f = [](int& a){ a = 9; }; f(rw); std::cout << x; rw.get() = 4; std::cout << x << rw.get(); return 0; }
