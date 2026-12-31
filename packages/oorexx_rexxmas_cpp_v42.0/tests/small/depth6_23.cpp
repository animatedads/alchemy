 #include <sstream>
int main(){ std::istringstream in("abc 3.5e2 -7 true"); std::string w; double d; int e; bool t; in >> w >> d >> e >> std::boolalpha >> t; std::cout << w << ' ' << d << ' ' << e << ' ' << t << in.eof() << '\n'; std::istringstream bad("x"); int q = 5; bad >> q; std::cout << q << bad.fail() << '\n'; return 0; }
