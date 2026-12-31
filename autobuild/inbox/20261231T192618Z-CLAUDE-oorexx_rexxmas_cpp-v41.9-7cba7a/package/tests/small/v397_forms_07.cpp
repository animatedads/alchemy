int main(){ std::vector<int> a{1,2,3}, b(3); auto [in, out] = std::ranges::copy(a, b.begin()); std::cout << (in == a.end()) << (out == b.end()) << b[2]; return 0; }
