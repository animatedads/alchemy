int main(){ int x = 1; std::array<std::reference_wrapper<int>, 2> a{x, x}; a[1].get() = 4; std::cout << x << a.size(); return 0; }
