 #include <complex>
int main(){ struct P { std::complex<double> z; int k; P(double r) : z(r, -r), k(1) {} }; P p(2); P q{3}; std::cout << p.z + q.z << '\n'; struct A { std::complex<float> c; int n; }; A g{{1,2}, 3}; std::cout << g.c << g.n << '\n'; return 0; }
