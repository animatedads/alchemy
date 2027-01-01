 struct A{ std::unique_ptr<int> p; explicit A(int x):p(new int(x)){} A(const A& o):p(new int(*o.p+10)){} A(A&&) noexcept = default; };
int main(){ std::vector<A> v; v.push_back(A(1)); v.push_back(A(2)); v.emplace_back(3); std::cout<<*v[0].p<<*v[2].p; return 0; }
