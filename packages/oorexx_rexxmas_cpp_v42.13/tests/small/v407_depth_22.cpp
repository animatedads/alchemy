 int add(int a, int b) { return a + b; } int mul(int a, int b) { return a * b; }
int main(){ int (*ops[2])(int, int) = {add, mul}; int s = 0; for (auto f : ops) s += f(2, 3); std::cout << s << sizeof(ops) / sizeof(ops[0]) << '\n'; return 0; }
