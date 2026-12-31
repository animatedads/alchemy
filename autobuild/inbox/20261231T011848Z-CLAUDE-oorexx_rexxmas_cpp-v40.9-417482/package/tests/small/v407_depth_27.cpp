 int dbl(int x) { return 2 * x; } int neg(int x) { return -x; }
int main(){ static int (*const table[])(int) = {dbl, neg}; int i = 1; std::cout << table[i](5) << table[0](table[1](2)) << '\n'; return 0; }
