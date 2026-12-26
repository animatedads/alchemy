int f() { static int a[2]; a[0]++; return a[0]; } int main() { f(); return f(); }
