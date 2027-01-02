int main(){ int x = 1, y = 2; std::vector<std::reference_wrapper<int>> v{x, y}; x = 7; std::cout << v[0] << v.size(); return 0; }
