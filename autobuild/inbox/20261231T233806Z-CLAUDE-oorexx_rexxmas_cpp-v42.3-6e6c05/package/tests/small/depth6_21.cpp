 #include <fstream>
int main(){ { std::ofstream out("s6_e.txt"); out << "7 8\n"; } std::ifstream in("s6_e.txt"); int a = 0, b = 0; in >> a >> b; std::cout << a + b << in.good() << '\n'; in.clear(); double d = 0; in >> d; std::cout << d << in.good() << in.eof() << '\n'; std::remove("s6_e.txt"); return 0; }
