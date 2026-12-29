 enum Flags { A = 1, B = 2, C = 4 }; Flags operator|(Flags a, Flags b) { return Flags(int(a) | int(b)); }
int main(){ Flags f = Flags(3); std::cout << f; return 0; }
