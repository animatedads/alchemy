struct Pair { int x; int y; }; int main() { struct Pair p; struct Pair q; p.x=3; p.y=4; q=p; q.x=8; return p.x*10+q.x; }
