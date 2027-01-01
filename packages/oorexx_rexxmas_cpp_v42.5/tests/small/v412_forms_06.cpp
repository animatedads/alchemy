 #include <sstream>
int main(){ std::istringstream in("ab cd"); std::string a, b; in >> a >> b; std::cout << in.eof() << in.fail() << in.tellg() << in.fail() << in.eof() << '\n'; return 0; }
