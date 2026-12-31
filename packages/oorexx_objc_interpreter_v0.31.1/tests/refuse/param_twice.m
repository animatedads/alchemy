// expect DUPLICATE 2
static int f(int a) { int a = 2; return a; }
int main(void) { return f(1); }
