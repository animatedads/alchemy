// expect PARSE 2 arc
int main(void) { int (^b)(int) = ^(int case) { return 1; }; return b(1) - 1; }
