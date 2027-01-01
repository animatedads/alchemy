 enum Flags { A = 1, B = 2, C = 4 }; 
int main(){ Flags f = A; Flags g = Flags(f); std::cout << g; return 0; }
