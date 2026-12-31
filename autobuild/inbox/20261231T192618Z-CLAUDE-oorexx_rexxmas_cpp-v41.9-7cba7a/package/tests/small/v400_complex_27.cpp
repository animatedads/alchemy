 #include <complex>
int main(){ std::complex<double> z(3,4); std::ostringstream o; o << z; std::string t = o.str(); std::cout << t << t.size() << std::showpos << z << std::noshowpos << std::left << std::setw(8) << z << '|' << '\n'; return 0; }
