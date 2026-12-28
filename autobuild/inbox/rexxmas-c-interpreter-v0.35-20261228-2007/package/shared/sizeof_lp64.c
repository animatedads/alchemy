struct P { char c; long n; char d; }; int main() { int a[3]; return sizeof(struct P)+sizeof(int)+sizeof(long)+sizeof(char)+sizeof(a)+sizeof(int*); }
