int main() { int *p = 0; { int x = 3; p = &x; } return *p; }
