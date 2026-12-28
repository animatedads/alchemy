 int sum(std::span<const int> s){ int t = 0; for (int x : s) t += x; return t; }
int main(){ int raw[4] = {1, 2, 3, 4}; std::vector<int> v{5, 6, 7}; std::array<int, 3> a{7, 8, 9}; std::span<int> s(raw); std::span<int> t = v; std::span u{a}; std::cout<<s.size()<<s[1]<<t.front()<<t.back()<<u.size()<<sum(v)<<sum(raw)<<sum(a); s[0] = 9; t[2] = 0; u[1] = 1; std::cout<<raw[0]<<v[2]<<a[1]; return 0; }
