int main(){ long long a = -5; unsigned long long b = a; std::cout<<b<<' '<<(a < 0)<<' '<<(b > 0)<<' '<<a / 2<<' '<<a % 3<<' '<<(a >> 1)<<' '<<(b >> 63)<<' '<<-a<<' '<<~a<<' '<<+a; return 0; }
