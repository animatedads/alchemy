 #include <fstream>
int main(){ std::ofstream f("/tmp/cov_test.txt"); f << "line1\n" << 42 << '\n'; f.close(); std::ifstream in("/tmp/cov_test.txt"); std::string l; int n; std::getline(in, l); in >> n; std::cout << l << n << in.good() << '\n'; return 0; }
