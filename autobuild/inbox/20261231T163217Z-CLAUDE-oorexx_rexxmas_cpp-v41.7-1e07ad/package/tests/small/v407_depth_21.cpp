 int add(int a, int b) { return a + b; } int mul(int a, int b) { return a * b; }
int main(){ int (*ops[])(int, int) = {add, mul}; std::cout << ops[0](2, 3) << ops[1](2, 3) << '\n'; return 0; }
