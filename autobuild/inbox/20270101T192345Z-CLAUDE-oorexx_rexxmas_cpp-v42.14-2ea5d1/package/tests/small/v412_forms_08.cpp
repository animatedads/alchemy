 #include <sstream>
int main(){ std::istringstream in("7"); int n; in >> n; std::cout << in.eof() << in.fail(); in.seekg(0); std::cout << in.eof() << in.fail() << in.tellg(); in >> n; std::cout << n << '\n'; return 0; }
