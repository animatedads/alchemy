 #include <sstream>
int main(){ std::istringstream in("10 2.5 word\nline two"); int i; double d; std::string w, l; in >> i >> d >> w; std::getline(in, l); std::getline(in, l); std::cout << i << d << w << l << in.eof() << '\n'; return 0; }
