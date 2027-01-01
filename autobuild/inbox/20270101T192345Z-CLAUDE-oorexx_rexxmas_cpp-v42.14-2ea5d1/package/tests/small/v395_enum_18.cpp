 enum Flags { A = 1, B = 2, C = 4 }; Flags mk() { return B; }
int main(){ Flags f = Flags(mk()); std::cout << f; return 0; }
