 struct complex { double re, im; }; complex operator*(complex x, complex y) { return {x.re*y.re - x.im*y.im, x.re*y.im + x.im*y.re}; } bool operator==(complex x, complex y) { return x.re == y.re && x.im == y.im; }
int main(){ complex a{1,2}, b{3,4}; complex c = a * b; std::cout << c.re << c.im << (a == b) << '\n'; return 0; }
