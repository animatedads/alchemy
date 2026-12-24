struct Pair { int x; int y; }; int main() { struct Pair p; p.x=3; p.y=4; int *q=&p.y; *q=6; return p.x*10+p.y; }
