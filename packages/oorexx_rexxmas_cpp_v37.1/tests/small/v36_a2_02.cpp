 struct S{ char c; double d; };
int main(){ std::cout<<alignof(int)<<alignof(double)<<alignof(S)<<sizeof(long double); return 0; }
