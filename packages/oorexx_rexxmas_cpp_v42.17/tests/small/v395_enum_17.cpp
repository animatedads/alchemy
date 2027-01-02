 enum Flags { A = 1, B = 2, C = 4 }; Flags operator|(Flags a, Flags b) { return static_cast<Flags>(int(a) | int(b)); }
int main(){ Flags f = Flags(A | B); std::cout << f; return 0; }
