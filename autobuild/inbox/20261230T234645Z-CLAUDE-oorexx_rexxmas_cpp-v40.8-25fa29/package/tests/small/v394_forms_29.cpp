 void f(std::span<char> x) { x[0] = '!'; std::cout << x.size(); }
int main(){ std::string s = "abcd"; f(s); std::string t = s; f(std::span<char>(t).subspan(1)); std::cout << s << t; const std::string c = "xy"; std::span<const char> v(c); std::cout << v[1] << v.size(); return 0; }
