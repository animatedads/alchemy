 struct F{ unsigned a: 3; unsigned b: 5; int c: 4; bool d: 1; }; struct G{ unsigned char x: 2; unsigned char y: 1; };
int main(){ F f{}; f.a = 5; f.b = 7; f.c = -1; f.d = 1; std::cout<<f.a<<f.b<<f.c<<f.d<<sizeof(F); f.a = 9; f.b++; std::cout<<f.a<<f.b; G g{3, 1}; std::cout<<g.x<<g.y<<sizeof(G); return 0; }
