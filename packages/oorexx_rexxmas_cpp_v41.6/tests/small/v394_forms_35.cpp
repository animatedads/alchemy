int main(){ std::vector<int> t{1,2,3,4}; auto b = std::span<int>{t}; std::cout << b.size() << std::span<int>{}.size() << std::span<int>{t.data(), 2}.size(); b[1] = 7; std::cout << t[1]; return 0; }
