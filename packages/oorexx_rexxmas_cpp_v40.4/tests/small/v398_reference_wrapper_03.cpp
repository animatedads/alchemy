int main(){ int x = 1; std::reference_wrapper<int> r = x; r.get() = 5; std::cout << x; int y = 2; r = y; r.get() = 9; std::cout << x << y; return 0; }
