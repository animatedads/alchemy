 namespace n { struct P{ int v; friend bool operator==(const P& x, const P& y){ return x.v == y.v; } friend std::string to_s(const P& p){ return "P" + std::to_string(p.v); } friend void swap(P& x, P& y){ std::cout<<"s"; std::swap(x.v, y.v); } }; } n::P a{1}, b{2};
int main(){ std::cout<<(a == b)<<to_s(a); swap(a, b); std::cout<<a.v; return 0; }
