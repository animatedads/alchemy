static int n=3; int f() { n+=2; return n; } int main() { f(); int x=f(); return x*10+n; }
