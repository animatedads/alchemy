int main(){ int x = 1, y = 2; std::vector<std::reference_wrapper<int>> v{x, y}; for (int& r : v) r += 1; std::cout << x << y; return 0; }
