int main(){ std::ifstream in("no_such_file_here"); std::cout << !in << in.is_open() << in.good(); std::string s = "keep"; in >> s; std::cout << s; return 0; }
