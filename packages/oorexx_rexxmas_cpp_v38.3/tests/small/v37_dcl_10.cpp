 auto [a, b] = std::pair(1, 2.5); int arr[3] = {1, 2, 3}; auto [c, x, unused] = arr; std::tuple<std::string, int, char> t{"abc", 4, 'q'}; auto& [y, p, q] = t; struct S{ int f; std::string s; }; S sv{5, "z"}; const auto& [f1, s1] = sv; std::map<int, int> m{{0, 7}, {1, 8}};
int main(){ std::cout<<a<<b<<c<<x<<y.size()<<p<<q<<m[0]<<m[1]<<f1<<s1; return 0; }
