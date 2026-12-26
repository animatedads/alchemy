int next() { static int n=2; return ++n; } int main() { int a=next(); int b=next(); return a*10+b; }
