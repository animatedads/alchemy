struct Pair { int x; }; int main() { int *p=0; { struct Pair a; a.x=9; p=&a.x; } return *p; }
