 enum Flags { A = 1, B = 2, C = 4 }; Flags operator|(Flags a, Flags b) { std::cout << '|'; return Flags(int(a) | int(b)); } int operator~(Flags a) { std::cout << '~'; return 100; }
int main(){ Flags f = Flags(A | B); Flags g = f | C; std::cout << f << g << (~A) << (A & B) << (f & ~B) << ' ' << (A < B) << (f == 3); return 0; }
