 struct P{ int x, y; }; P make(){ return {5, 6}; }
int main(){ auto [a, b] = P{3, 4}; auto&& [c, d] = make(); const auto [e, f] = std::make_pair(std::string("s"), 2); std::cout<<a<<b<<c<<d<<e<<f; int arr[2] = {1, 2}; auto& [r0, r1] = arr; r0 = 9; std::cout<<arr[0]; return 0; }
