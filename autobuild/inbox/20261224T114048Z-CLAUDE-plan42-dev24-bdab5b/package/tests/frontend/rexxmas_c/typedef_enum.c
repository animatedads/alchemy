typedef unsigned int uint; enum Color { RED=2, GREEN, BLUE=GREEN+3 }; int main() { enum Color c=BLUE; uint x=RED; return c+x; }
