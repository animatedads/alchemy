 #include <fstream>
int main(){ { std::ofstream out("s6_a.txt"); out << "alpha 1\nbeta 22\n" << 3.5 << '\n'; } std::ifstream in("s6_a.txt"); std::string w; int n, total = 0; while (in >> w >> n) total += n; std::cout << total << w << in.eof() << in.fail() << '\n'; in.clear(); double d = 0; in >> d; std::cout << d << in.good() << '\n'; std::remove("s6_a.txt"); return 0; }
