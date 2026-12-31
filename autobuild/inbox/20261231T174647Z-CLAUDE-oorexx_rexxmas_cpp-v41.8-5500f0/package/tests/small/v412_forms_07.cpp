 #include <sstream>
int main(){ std::istringstream in("ab cd"); std::string a; in >> a; std::cout << in.tellg(); in.seekg(0, std::ios::end); std::cout << in.tellg() << in.eof(); char c; in.get(c); std::cout << in.eof() << in.fail() << in.tellg(); in.clear(); std::cout << in.tellg(); in.seekg(1); std::cout << in.tellg() << (char)in.peek() << '\n'; return 0; }
