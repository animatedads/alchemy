struct Pair { int x; int y; }; struct Box { struct Pair p; int tag; }; int main() { struct Box b; b.p.x=3; b.tag=7; return b.p.x+b.tag; }
