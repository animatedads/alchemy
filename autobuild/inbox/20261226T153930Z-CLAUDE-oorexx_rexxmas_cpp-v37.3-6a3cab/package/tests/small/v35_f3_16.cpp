 struct Deg{double v; bool operator==(const Deg&)const=default;}; Deg operator""_deg(long double x){return Deg{(double)x};} Deg operator""_deg(unsigned long long x){return Deg{(double)x};}
int main(){ std::cout<<(5.0_deg).v<<(90_deg==90.0_deg); return 0; }
