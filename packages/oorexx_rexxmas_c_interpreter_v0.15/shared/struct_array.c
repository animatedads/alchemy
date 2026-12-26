struct Pair { int x; int y; }; int main() { struct Pair a[2]; a[0].x=3; a[1].x=4; struct Pair *p=a; return (p+1)->x+a[0].x; }
