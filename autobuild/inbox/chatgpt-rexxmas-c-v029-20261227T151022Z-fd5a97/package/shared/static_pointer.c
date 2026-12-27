int *get() { static int x=8; return &x; } int main() { int *p=get(); *p=9; return *get(); }
