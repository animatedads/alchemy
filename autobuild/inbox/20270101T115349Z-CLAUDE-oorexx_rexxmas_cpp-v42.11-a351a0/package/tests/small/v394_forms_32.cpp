int main(){ std::vector<int> t{1,2,3,4}; auto b = std::span<int>{t}; std::cout << b.size(); return 0; }
