 #include <algorithm>
int main(){ std::vector<int> v{3,1,2}; int n = 0; auto r = std::ranges::for_each(v, [&n](int x){ n += x; }); auto f = std::for_each(v.begin(), v.end(), [](int){}); std::cout << n << '\n'; return 0; }
