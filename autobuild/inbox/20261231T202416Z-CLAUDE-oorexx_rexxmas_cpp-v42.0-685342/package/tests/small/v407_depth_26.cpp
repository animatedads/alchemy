 const char* one() { return "1"; } const char* two() { return "2"; } void inc(int& x) { ++x; }
int main(){ const char* (*names[])() = {one, two}; void (*acts[])(int&) = {inc, inc, inc}; int n = 0; for (auto a : acts) a(n); std::cout << names[1]() << n << sizeof(acts) / sizeof(acts[0]) << std::size(names) << '\n'; return 0; }
