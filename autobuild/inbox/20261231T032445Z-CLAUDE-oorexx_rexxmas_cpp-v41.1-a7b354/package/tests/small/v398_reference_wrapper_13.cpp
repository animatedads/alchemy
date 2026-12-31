int main(){ int a = 3, b = 1, c = 2; std::vector<std::reference_wrapper<int>> v{a, b, c}; std::cout << std::accumulate(v.begin(), v.end(), 0); return 0; }
