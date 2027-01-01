 #include <fstream>
int main(){ std::fstream f("s7_a.txt", std::ios::in | std::ios::out | std::ios::trunc); f << "hello world"; f.seekp(6); f << "THERE"; f.seekg(0); std::string a, b; f >> a >> b; std::cout << a << b << f.tellg() << f.eof() << '\n'; f.clear(); f.seekg(0); std::stringstream ss; ss << f.rdbuf(); std::cout << ss.str().size() << '\n'; f.close(); std::remove("s7_a.txt"); return 0; }
