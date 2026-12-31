 #include <fstream>
int main(){ std::fstream f; f.open("s7_e.txt", std::ios::out | std::ios::trunc); f << "x=1\ny=22\n"; f.close(); f.open("s7_e.txt", std::ios::in); std::string k; int total = 0; while (std::getline(f, k, '=')) { int v; f >> v; total += v; f.ignore(); } std::cout << total << f.is_open(); f.close(); std::cout << f.is_open() << '\n'; std::remove("s7_e.txt"); return 0; }
