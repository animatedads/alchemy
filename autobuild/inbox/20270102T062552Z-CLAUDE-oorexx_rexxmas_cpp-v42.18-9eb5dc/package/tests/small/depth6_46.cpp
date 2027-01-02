 #include <fstream>
int main(){ std::ofstream o("s6_l.txt"); o << "abc" << std::flush; o.close(); std::ifstream in("s6_l.txt"); std::string s; in >> s; std::cout << s.size() << '\n'; in.close(); std::remove("s6_l.txt"); return 0; }
