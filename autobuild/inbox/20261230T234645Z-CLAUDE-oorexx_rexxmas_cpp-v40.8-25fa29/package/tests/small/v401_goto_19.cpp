 int f(int n) { if (n == 0) goto zero; if (n == 1) goto one; while (n > 3) { --n; continue; one: return 7; } return n; { zero: return 9; } }
int main(){ int r = f(0) * 100 + f(1) * 10 + f(5); std::cout << r << '\n'; return 0; }
