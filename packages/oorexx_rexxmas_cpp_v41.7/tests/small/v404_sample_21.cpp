 #include <ranges>
int main(){ std::vector<int> v{1,2,3,4,5,6}; auto r = v | std::views::filter([](int x){ return x % 2 == 0; }) | std::views::transform([](int x){ return x * x; }) | std::views::take(2); for (int x : r) std::cout << x; for (int x : std::views::iota(1, 4) | std::views::reverse) std::cout << x; std::cout << std::ranges::count_if(v, [](int x){ return x > 3; }) << '\n'; return 0; }
