 #include <complex>
int main(){ std::complex<double> arr[3] = {{1,2},{3,4}}; std::array<std::complex<double>, 2> ar{{{1,1},{2,2}}}; std::cout << arr[0] + arr[1] + arr[2] << ar[1] << '\n'; return 0; }
