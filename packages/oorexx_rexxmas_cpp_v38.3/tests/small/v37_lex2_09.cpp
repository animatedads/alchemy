 constexpr long operator""_km(unsigned long long x){ return x*1000; } constexpr double operator""_km(long double x){ return x*1000; }
int main(){ std::cout<<(3_km)<<(2.5_km); return 0; }
