 struct M{ long c; }; constexpr M operator""_e(long double v){ return M{static_cast<long>(v*100+0.5L)}; } constexpr M operator""_e(unsigned long long v){ return M{long(v)*100}; } struct K{ double v; }; K operator""_km(long double x){ return K{double(x*1000.0L)}; } long k(M m){ return m.c; }
int main(){ std::cout<<k(1200.75_e)<<' '<<k(3_e)<<' '<<(1.5_km).v; return 0; }
