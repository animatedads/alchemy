 struct S { long long a; unsigned long long b; };
int main(){ S s{1, 2}; s.a += 5; s.b <<= 40; long long* p = &s.a; *p *= 2; auto [x, y] = s; std::cout<<s.a<<' '<<s.b<<' '<<x<<y<<sizeof(S)<<alignof(long long)<<typeid(long long).name()<<typeid(unsigned long long).name()<<typeid(x).name(); return 0; }
