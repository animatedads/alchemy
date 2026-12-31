 enum Flags { A = 1, B = 2, C = 4 };
int main(){ Flags f = Flags(A | B); std::cout << f; return 0; }
