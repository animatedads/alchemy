struct Pair { int x; int y; }; int main() { struct Pair p; struct Pair *q=&p; q->x=5; (*q).y=9; return p.x*10+p.y; }
