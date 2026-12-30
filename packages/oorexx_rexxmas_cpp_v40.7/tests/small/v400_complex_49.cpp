 template <class T> struct complex { T re, im; complex operator+(const complex& o) const { return {re + o.re, im + o.im}; } };
int main(){ complex<double> a{1,2}, b{3,4}; auto c = a + b; std::cout << c.re << c.im << '\n'; return 0; }
