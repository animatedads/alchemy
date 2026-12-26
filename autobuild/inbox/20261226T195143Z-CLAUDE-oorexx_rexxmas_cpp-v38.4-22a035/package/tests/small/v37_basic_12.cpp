 struct S{ char c; double d; }; struct alignas(16) T{ char c; };
int main(){ std::cout<<alignof(char)<<alignof(short)<<alignof(int)<<alignof(long)<<alignof(double)<<alignof(long double)<<alignof(std::max_align_t)<<alignof(S)<<sizeof(S)<<alignof(T)<<sizeof(T); return 0; }
