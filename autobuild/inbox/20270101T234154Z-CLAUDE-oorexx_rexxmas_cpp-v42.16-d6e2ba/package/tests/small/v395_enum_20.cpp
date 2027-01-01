 enum Flags { A = 1, B = 2, C = 4 }; int operator~(Flags a) { std::cout << '~'; return 100; }
int main(){ std::cout << (~A) << (A & B); return 0; }
