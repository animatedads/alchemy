 template <class T> T twice(T x) { return x + x; }
int main(){ std::cout << twice(std::complex<double>(1,2)) << twice(std::complex<float>(1,2)) << std::complex<double>(std::complex<float>(1,2)) << (char)10; return 0; }
